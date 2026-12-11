$ErrorActionPreference = 'Stop'
$privateRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\apf3-demo'
$stateFile = Join-Path $privateRoot 'processes.json'
if (!(Test-Path $stateFile)) {
    Write-Output 'No hay un registro de procesos de demo activo.'
    exit 0
}

$state = Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
$items = @(
    @{ Name = 'monitor'; Info = $state.monitor },
    @{ Name = 'tunnel'; Info = $state.tunnel },
    @{ Name = 'api'; Info = $state.api }
)
$allStopped = $true
foreach ($item in $items) {
    $info = $item.Info
    if (!$info -or !$info.pid) { continue }
    $process = Get-CimInstance Win32_Process -Filter "ProcessId=$($info.pid)" -ErrorAction SilentlyContinue
    if (!$process) { Write-Output "$($item.Name): ya estaba detenido."; continue }

    $sameExecutable = [string]::Equals($process.ExecutablePath, $info.path, [StringComparison]::OrdinalIgnoreCase)
    $sameCommand = $process.CommandLine -and $process.CommandLine -like "*$([string]$info.marker)*"
    if ($sameExecutable -and $sameCommand) {
        Stop-Process -Id $info.pid -Force
        Write-Output "$($item.Name): detenido (PID $($info.pid))."
    } else {
        $allStopped = $false
        Write-Warning "$($item.Name): PID reutilizado o proceso distinto; no se detuvo. Revisa manualmente."
    }
}

if ($allStopped) {
    Remove-Item -LiteralPath $stateFile -Force
    Write-Output 'La base SQLite, los respaldos y los logs privados permanecen en su ubicación.'
} else {
    Write-Warning "Se conservó el registro para revisar los procesos restantes: $stateFile"
}
