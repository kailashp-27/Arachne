param([string]$Godot = "", [switch]$SkipTests)
$ErrorActionPreference = 'Stop'
$arachneRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $arachneRoot
if (-not $Godot) { $Godot = Join-Path $arachneRoot '.tools\godot\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath '.tools\templates\windows_release_x86_64.exe')) { throw 'Run tools\bootstrap.ps1 -Templates first.' }
if (-not $SkipTests) { & "$PSScriptRoot\test.ps1" -Godot $Godot }
New-Item -ItemType Directory -Path 'build\windows' -Force | Out-Null
$env:APPDATA = Join-Path $arachneRoot '.tools\runtime'
& $Godot --headless --path $arachneRoot --export-release 'Windows Desktop' 'build/windows/Arachne.exe' --log-file artifacts/export.log
if ($LASTEXITCODE -ne 0) { throw 'Windows export failed' }
Copy-Item -LiteralPath 'README.md', 'ASSETS.md' -Destination 'build\windows'
New-Item -ItemType Directory -Path 'build\windows\docs' -Force | Out-Null
Copy-Item -LiteralPath 'docs\VERIFICATION.md' -Destination 'build\windows\docs'
& "$PSScriptRoot\test-export.ps1"
Get-FileHash -LiteralPath 'build\windows\Arachne.exe' -Algorithm SHA256 | Format-List
Write-Output 'Built build\windows\Arachne.exe'
