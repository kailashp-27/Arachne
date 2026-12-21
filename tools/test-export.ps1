param([string]$Executable = "")
$ErrorActionPreference = 'Stop'
$arachneRoot = Split-Path -Parent $PSScriptRoot
if (-not $Executable) { $Executable = Join-Path $arachneRoot 'build\windows\Arachne.exe' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
$env:APPDATA = Join-Path $arachneRoot '.tools\runtime'
foreach ($arachneMode in @('tutorial', 'practice', 'checkpoint', 'missions', 'freeroam', 'chase')) {
    $arachneLog = Join-Path $arachneRoot "artifacts\export-$arachneMode.log"
    # GUI executables need an explicit wait to obtain their actual exit status.
    $arachneProcess = Start-Process -FilePath $Executable -WorkingDirectory (Split-Path $Executable) -ArgumentList @('--headless', '--quit-after', '240', '--log-file', "`"$arachneLog`"", '--', '--test', "--smoke=$arachneMode") -Wait -PassThru -WindowStyle Hidden
    if ($arachneProcess.ExitCode -ne 0) { throw "Export smoke failed: $arachneMode (exit $($arachneProcess.ExitCode))" }
    if (-not (Test-Path -LiteralPath $arachneLog)) { throw "Missing export log: $arachneMode" }
    if (Select-String -LiteralPath $arachneLog -Pattern 'SCRIPT ERROR|ERROR:' -Quiet) { throw "Export reported errors: $arachneMode" }
    if (-not (Select-String -LiteralPath $arachneLog -SimpleMatch "MODE READY: $arachneMode" -Quiet)) { throw "Mode did not finish loading: $arachneMode" }
    Write-Output "PASS  Windows export: $arachneMode"
}
