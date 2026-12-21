param([switch]$Templates)
$ErrorActionPreference = 'Stop'
$arachneRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $arachneRoot
$arachneVersion = '4.7.2'
New-Item -ItemType Directory -Path '.tools\godot' -Force | Out-Null
$arachneEditorHash = '731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953'
if (-not (Test-Path -LiteralPath '.tools\godot.zip')) {
    # This mirror is linked by Godot's official downloads.godotengine.org service.
    $arachneUrl = "https://godot-releases.nbg1.your-objectstorage.com/$arachneVersion-stable/Godot_v$arachneVersion-stable_win64.exe.zip"
    Invoke-WebRequest -Uri $arachneUrl -OutFile '.tools\godot.zip.tmp'
    Move-Item -LiteralPath '.tools\godot.zip.tmp' -Destination '.tools\godot.zip'
}
$arachneHash = (Get-FileHash -LiteralPath '.tools\godot.zip' -Algorithm SHA256).Hash.ToLowerInvariant()
if ($arachneHash -ne $arachneEditorHash) { throw 'Editor archive does not match the pinned SHA-256. Remove the incomplete archive and retry.' }
Expand-Archive -LiteralPath '.tools\godot.zip' -DestinationPath '.tools\godot' -Force
New-Item -ItemType File -Path '.tools\godot\_sc_' -Force | Out-Null
if ($Templates) {
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw 'Python 3 is required only for the optional resumable template downloader.' }
    & python (Join-Path $PSScriptRoot 'fetch_windows_templates.py')
    if ($LASTEXITCODE -ne 0) { throw 'Template download failed. Run bootstrap again to resume verified blocks.' }
}
Write-Output 'Godot 4.7.2 is ready. Run .\Play.ps1 to play.'
