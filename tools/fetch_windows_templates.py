"""Download only Windows x64 members of Godot's official template archive.

Uses validated HTTP ranges from the mirror linked by godotengine.org, a cached
ZIP directory, and bounded retryable blocks. zipfile verifies each member CRC.
Python is a build-time convenience only; the game has no Python dependency.
"""
from __future__ import annotations

import io
import pathlib
import time
import urllib.error
import urllib.request
import zipfile

VERSION = "4.7.2"
ARCHIVE_SIZE = 1281349702
URL = f"https://godot-releases.nbg1.your-objectstorage.com/{VERSION}-stable/Godot_v{VERSION}-stable_export_templates.tpz"
ROOT = pathlib.Path(__file__).resolve().parents[1]
CACHE = ROOT / ".tools" / "template-ranges"
BLOCK = 4 * 1024 * 1024


def fetch(start: int, count: int) -> bytes:
    CACHE.mkdir(parents=True, exist_ok=True)
    cached = CACHE / f"{start}-{count}.bin"
    if cached.exists() and cached.stat().st_size == count:
        return cached.read_bytes()
    for attempt in range(4):
        try:
            request = urllib.request.Request(URL, headers={"Range": f"bytes={start}-{start + count - 1}"})
            with urllib.request.urlopen(request, timeout=45) as response:
                expected = f"bytes {start}-{start + count - 1}/{ARCHIVE_SIZE}"
                if response.status != 206 or response.headers.get("Content-Range") != expected:
                    raise RuntimeError("Official mirror returned an unexpected archive range")
                data = response.read(count + 1)
            if len(data) != count:
                raise RuntimeError("Incomplete archive range")
            cached.write_bytes(data)
            if count > 1024:
                print(f"Fetched {count / 1048576:.2f} MiB at archive offset {start}", flush=True)
            return data
        except (OSError, RuntimeError, urllib.error.URLError):
            if attempt == 3:
                raise
            time.sleep(1 + attempt)
    raise AssertionError("unreachable")


class RemoteZip(io.RawIOBase):
    def __init__(self):
        self.position = 0
        self.footer_start = ARCHIVE_SIZE - 65536
        local_footer = ROOT / ".tools" / "templates-footer.part"
        self.footer = local_footer.read_bytes() if local_footer.exists() and local_footer.stat().st_size == 65536 else fetch(self.footer_start, 65536)

    def seekable(self):
        return True

    def tell(self):
        return self.position

    def seek(self, offset, whence=0):
        self.position = offset if whence == 0 else self.position + offset if whence == 1 else ARCHIVE_SIZE + offset
        return self.position

    def read(self, count=-1):
        count = min(ARCHIVE_SIZE - self.position, count if count >= 0 else ARCHIVE_SIZE)
        if count <= 0:
            return b""
        if self.position >= self.footer_start:
            offset = self.position - self.footer_start
            data = self.footer[offset:offset + count]
        else:
            pieces = []
            remaining = count
            cursor = self.position
            while remaining:
                size = min(BLOCK, remaining)
                pieces.append(fetch(cursor, size))
                cursor += size
                remaining -= size
            data = b"".join(pieces)
        self.position += len(data)
        return data


def main():
    output = ROOT / ".tools" / "templates"
    output.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(RemoteZip()) as archive:
        for name in ("windows_debug_x86_64.exe", "windows_release_x86_64.exe"):
            entry = next(info for info in archive.infolist() if info.filename == "templates/" + name)
            target = output / name
            if target.exists() and target.stat().st_size == entry.file_size:
                import zlib
                if zlib.crc32(target.read_bytes()) == entry.CRC:
                    print(f"Already verified: {name}", flush=True)
                    continue
            print(f"Downloading {name} ({entry.compress_size / 1048576:.1f} MiB)", flush=True)
            payload = archive.read(entry)
            temporary = target.with_suffix(".tmp")
            temporary.write_bytes(payload)
            temporary.replace(target)
            print(f"CRC verified and saved {name}", flush=True)


if __name__ == "__main__":
    main()
