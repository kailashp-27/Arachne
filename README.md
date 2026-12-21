<div align="center">

# A R A C H N E

*A forgotten city. A golden thread. A sky that belongs to you.*

![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2_standard-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-Typed_GDScript-355570)
![Renderer](https://img.shields.io/badge/Renderer-Compatibility_(OpenGL_3.3)-6B8E9B)
![Offline](https://img.shields.io/badge/Play-100%25_Local_&_Offline-EDCD9A)
![Assets](https://img.shields.io/badge/Assets-100%25_Procedural-5BE3D6)

<br>

![Arachne Main Menu](docs/screenshots/menu.jpg)

</div>

---

**Arachne** is a local, third-person 3D silk-grappling traversal game about restoring a mythic skyline through luminous threads. Built with **Godot 4.7.2 standard / typed GDScript**, it runs completely offline with 100% procedural geometry, shaders, and synthesized PCM audio—no accounts, servers, or external media packs required.

## Highlights

- **Momentum-driven silk grappling:** Cast to walls, roofs, or gilded aiming posts within 95 m with catenary sag, dynamic tension vibration, swept anti-tunneling collision, ledge mantling, wall kicks, and upward recovery zips.
- **Acrobatic trick & combo system:** Chain **Silk Dive-Bombs**, **Dive Slingshots**, **Apex Somersault Flips**, **Loop-the-Loops**, and **Architectural Grazes** for a 1x–8x combo multiplier.
- **Holographic Silk Phantom ghosts:** Race your personal best (cyan) or calibrated **Gold / Silver / Bronze pace ghosts** with live split deltas, plus an ambient **Silk Echo** companion patrolling Free Roam.
- **Three distinct districts in a 768 m city:**
  - **Loom Quarter** — warm terracotta masonry workshops, ventilation stacks, and textile banners.
  - **Canal Ward** — central stone waterway, mooring bollards, bridges, and reflective mist.
  - **Crown Heights** — soaring marble facades, gilded balustrades, and 9 m golden spires.
- **Interactive Photo Mode (`F2`):** Freeze mid-swing with 6-DOF free-cam flight, 18°–110° optical zoom, Dutch roll tilt, Rule-of-Thirds grid, clean UI toggle, PNG snapshots with shutter SFX, and live **Dawn / Noon / Dusk / Night** atmosphere switching.
- **Full Keyboard/Mouse & Gamepad support:** Remappable bindings, persistent arrow-key fallbacks, analog sticks/triggers, dual-motor vibration haptics, and auto-focused menus for controller navigation.
- **Dynamic procedural soundscape:** Synthesized PCM sound effects, adaptive district music stems, momentum wind roar, canal water wash, and high-altitude breeze.

---

## Game Modes

All modes are unlocked immediately from the main menu.

| Mode | Scope | Description |
|---|---|---|
| **Swing Garden** | 9 guided lessons + Free Practice | Safe elevated terraces with zero fall penalties to learn movement, casting, reeling, linking, and recovery—or skip straight into the city. |
| **Checkpoint Run** | 6 courses × 6 ordered rings | Timed skyline routes with Gold/Silver/Bronze medals, live split deltas, and holographic personal-best or author pace ghosts. Street falls add +3 s. |
| **Delivery & Rescue** | 6 deliveries + 6 rescues | Land at beacons and press `F` (`X` on gamepad). Rescues reduce air control by 35%; hard impacts fail fragile loads and rescues. |
| **Free Roam** | 60 Lost Threads | Unhurried exploration (40 common, 15 rare, 5 landmark) with interactive atlas filtering, custom waypoints, an ambient **Silk Echo** companion, and 6 cosmetic unlocks at 5/10/20/30/45/60 threads. |
| **Sentinel Chase** | 3 pursuits + 3 escapes | Outfly or lock onto bronze sentinels. Pursuits require sustained proximity and line of sight; escapes end cleanly at survival time or fail after 3 s of close capture contact. |

First activity completions gradually weave luminous patterns across three rooftop shrines.

---

## Acrobatic Mastery & Records

- **Silk Dive-Bomb (`C` / `Ctrl` / `B` midair, unattached):** Tuck into a high-speed dive with boosted gravity and lower drag. Pull out to trigger a **Dive Slingshot** that converts vertical speed into forward surge.
- **Apex Somersault Flip (`Space` / `A` midair, unattached):** Perform a 360° pitch tuck roll with a forward/upward momentum impulse.
- **Centrifugal Loop-the-Loop:** Reel upward around an anchor above 14 m/s to whip over the top in a full vertical loop.
- **Architectural Graze:** Pass within 2.4 m of building geometry above 16 m/s for near-miss rewards.
- **Style Multipliers:** Chain tricks midair (1x–8x). Safe rooftop landings bank points; crashes or timeouts reset the active combo.
- **The Weaver's Chronicles (Hall of Records):** Accessible from the main menu and pause screen with four tabs: **Courses (6)**, **Missions (12)**, **Sentinel Chase (6)**, and **Style & Mastery** (restoration stats, banked style points, peak combo, and active ghost selector).

---

## Controls

| Action | Keyboard & Mouse | Gamepad / Controller |
|---|---|---|
| Move / Steer | `WASD` or Arrow Keys | Left Analog Stick / D-Pad |
| Look / Aim | Mouse | Right Analog Stick |
| Cast & hold silk | Left Mouse Button | `RT` / `RB` |
| Detach / Release silk | Release LMB *(or click in toggle)* | Release `RT` / `RB` *(or press in toggle)* |
| Reel in silk | `Left Shift` | `LT` / `LB` |
| Reel out silk / Silk Dive | `C` / `Ctrl` | `B` |
| Jump / Mantle / Wall-kick / Flip | `Space` | `A` |
| Upward silk recovery zip | `E` | `Y` |
| Receive / Deliver cargo | `F` | `X` |
| Quick restart activity | `R` | `R3` (Right Stick Click) |
| Pause / Resume | `Esc` | `Start` |
| City atlas (map & waypoints) | `Tab` | `Back` / `Select` / `View` |
| Photo mode & free-cam | `F2` | Pause Menu |
| Toggle telemetry HUD | `F4` | — |
| Practice tuning panel | `F3` | — |

> **Tip:** The reticle turns mint when a valid anchor is in sight. Aim slightly above your travel path, swing through the bottom of the arc, hold `Shift` to gather speed, and release into the next gap. If you drop to street level, grapple a high visible wall, reel up, and finish with `E` (or `Y`).

### Settings & Comfort

Includes remappable keyboard actions (`Esc` and `F3` reserved; arrow keys remain protected fallbacks), toggle-vs-hold grapple, mouse & controller sensitivity, invert Y, vibration toggle, FOV, UI scale, fullscreen, master/SFX/music volumes, **5 reticle styles** (Dynamic, Dot, Crosshair, Diamond, Brackets), **high-contrast HUD text outlines**, **ghost runner selector** (Personal Best, Gold/Silver/Bronze Pace, Off), **atmosphere selector** (Dynamic, Dawn, Noon, Dusk, Night), and motion-comfort toggles (reduced camera motion, camera banking, radial wind lines, landing camera dip, and velocity FOV pulse).

---

## Quick Start

### Run the standalone Windows build
If you have a prebuilt release, double-click `build/windows/Arachne.exe` (self-contained executable with embedded game data; keep this README and [`ASSETS.md`](ASSETS.md) alongside it when sharing).

### Run from source
Double-click [`Play.cmd`](Play.cmd) or run `./Play.ps1` in PowerShell. These launch the pinned Godot 4.7.2 runtime from `.tools/godot/`.

On a fresh clone:

```powershell
git clone https://github.com/kailashp-27/Arachne.git
cd Arachne
./tools/bootstrap.ps1   # Downloads & SHA-256 verifies Godot 4.7.2 standard
./Play.ps1              # Launch game
```

Other options:
- **Open in Godot Editor:** `./Play.ps1 -Editor` (or import [`project.godot`](project.godot) directly in Godot **4.7.2 standard** and press `F5`).
- Python 3 is **never** needed to play; it is only used by `./tools/bootstrap.ps1 -Templates` to fetch the Windows export template members with CRC verification.

---

## Develop, Test & Build

```powershell
./tools/test.ps1                  # Import, run integration suite & 30/60/144 FPS determinism check
./tools/bootstrap.ps1 -Templates  # Fetch pinned Windows export templates (one-time)
./tools/build.ps1                 # Export and smoke-test build/windows/Arachne.exe
./tools/test-export.ps1           # Smoke-test all 6 modes on the exported binary
```

Optional deeper checks:

```powershell
$godot = '.\.tools\godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --fixed-fps 30 --script tests/soak.gd -- --test
& $godot --path . --resolution 1920x1080 --script tests/benchmark.gd -- --test
& $godot --path . -- --test --preview=menu
```

Available `--preview=` targets include `menu`, `checkpoint`, `missions`, `freeroam`, `chase`, `map`, `settings`, `activities`, `wardrobe`, `records`, and `results`.

### Latest Verification Baseline

See [`docs/VERIFICATION.md`](docs/VERIFICATION.md) for the full report and open human playtest acceptance gates.

| Check | Result |
|---|---|
| Engine integration suite | **277 passed, 0 failed** |
| 30 / 60 / 144 FPS trajectory determinism | Agree within **0.0149 units** (budget `< 0.02`) |
| 10-minute simulated soak test | 72,000 ticks, 300 relocations, ≤ 25 chunks, 53.2 MB final static memory |
| 1080p benchmark (AMD Radeon 680M) | **98.6 avg FPS** · p50 9.75 ms · p95 15.12 ms · 298 draw calls |
| Windows standalone export | All 6 modes smoke-tested (`tutorial`, `practice`, `checkpoint`, `missions`, `freeroam`, `chase`) |

---

## Project Architecture

```text
Arachne/
├── assets/          # Original vector icon (assets/icon.svg)
├── content/         # Editable .tres Resources (city, movement, 6 courses, 12 missions, 6 chases, 6 cosmetics)
├── docs/            # Verification report and README screenshots
├── scenes/          # Main scene (main.tscn)
├── src/
│   ├── audio/       # Procedural PCM sound effects, adaptive district stems & ambience
│   ├── content/     # Content definitions, catalog, and validator
│   ├── core/        # Game loop, input bindings, atomic profile saves, session clock
│   ├── modes/       # Shared mode lifecycle: tutorial, checkpoint, delivery, freeroam, chase
│   ├── player/      # Silk grappling controller, acrobatics, trick combo & swing math
│   ├── ui/          # HUD, compass ribbon, interactive atlas, Hall of Records, settings, wardrobe
│   └── world/       # Chunked procedural city, geometry helpers & holographic SilkPhantom runner
├── tests/           # Integration tests, determinism probe, 10-min soak & 1080p benchmark
└── tools/           # Bootstrap, build, test, export smoke-test & content generator scripts
```

Every mode shares a clean lifecycle: `start(context)`, `physics_update(delta)`, `finish(result)`, and `stop()`.

### Saves

Progress, settings, style mastery, and compatible ghosts are stored locally in Godot's `user://` directory (typically `%APPDATA%/Godot/app_userdata/Arachne/` on Windows). Writes are atomic with automatic `.bak` backup recovery if a primary save is malformed. Automated tests run in isolated `artifacts/test-profile/` folders and never modify player saves.

---

## Assets & License Notes

All city geometry, shaders, interface artwork, icon vector, and synthesized audio are original procedural assets created for this project. No external commercial art, stock music, or font files are redistributed. See [`ASSETS.md`](ASSETS.md) for the full asset manifest and the Godot Engine MIT notice.

## Status

This is a playable **0.1 foundation** containing all planned systems and activity counts. Automated tests verify simulation stability, state transitions, and determinism; remaining release gates include sustained hands-on traversal playtesting, route/medal threshold calibration, and a bespoke visual polish pass.
