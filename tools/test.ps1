param([string]$Godot = "", [switch]$SkipTrajectories)
$ErrorActionPreference = 'Stop'
$arachneRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $arachneRoot
if (-not $Godot) { $Godot = Join-Path $arachneRoot '.tools\godot\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $Godot)) { throw 'Run tools\bootstrap.ps1 first, or pass -Godot with a 4.7.2 executable.' }
New-Item -ItemType Directory -Path 'artifacts' -Force | Out-Null
# Only this child process uses the sandbox-local AppData directory.
$env:APPDATA = Join-Path $arachneRoot '.tools\runtime'
& $Godot --headless --path $arachneRoot --editor --import --quit --log-file artifacts/import.log
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
if (Select-String -Path 'artifacts/import.log' -Pattern 'SCRIPT ERROR|Parse Error' -Quiet) { throw 'Script import reported errors' }
& $Godot --headless --path $arachneRoot --script tests/run_tests.gd --log-file artifacts/tests.log -- --test
if ($LASTEXITCODE -ne 0) { throw 'Integration tests failed' }
if (Select-String -Path 'artifacts/tests.log' -Pattern 'SCRIPT ERROR|Parse Error' -Quiet) { throw 'Tests reported script errors' }
if (-not $SkipTrajectories) {
    foreach ($arachneFps in @(30, 60, 144)) {
        & $Godot --headless --path $arachneRoot --fixed-fps $arachneFps --script tests/trajectory.gd --log-file "artifacts/trajectory-$arachneFps.log" -- "--probe-tag=$arachneFps"
        if ($LASTEXITCODE -ne 0) { throw "Trajectory failed at $arachneFps rendered FPS" }
    }
    $arachneReference = Get-Content -Raw 'artifacts/trajectory-30.json' | ConvertFrom-Json
    foreach ($arachneFps in @(60, 144)) {
        $arachneResult = Get-Content -Raw "artifacts/trajectory-$arachneFps.json" | ConvertFrom-Json
        foreach ($arachneField in @('position', 'velocity')) {
            for ($arachneAxis = 0; $arachneAxis -lt 3; $arachneAxis++) {
                if ([Math]::Abs($arachneReference.$arachneField[$arachneAxis] - $arachneResult.$arachneField[$arachneAxis]) -gt 0.02) {
                    throw "Frame-rate independence failed: $arachneFps FPS $arachneField"
                }
            }
        }
    }
    Write-Output 'PASS  30/60/144 rendered FPS trajectories agree within 0.02 units'
}
Write-Output 'Arachne verification complete.'
