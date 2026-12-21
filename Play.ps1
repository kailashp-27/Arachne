param([switch]$Editor)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$arachneGodot = Join-Path $PSScriptRoot '.tools\godot\Godot_v4.7.2-stable_win64.exe'
if (-not (Test-Path -LiteralPath $arachneGodot)) { throw 'Run tools\bootstrap.ps1 first, or open project.godot in Godot 4.7.2.' }
if ($Editor) { & $arachneGodot --path $PSScriptRoot --editor }
else { & $arachneGodot --path $PSScriptRoot }
