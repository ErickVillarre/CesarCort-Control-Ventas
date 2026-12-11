$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$privateRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\apf3-demo'
$stateFile = Join-Path $privateRoot 'processes.json'
$logs = Join-Path $privateRoot 'logs'
$cloudflared = Join-Path $env:LOCALAPPDATA 'CesarControl\runtime\cloudflared.exe'

if (!(Test-Path $stateFile)) { throw 'Inicia la demo local primero con scripts/start-demo.ps1 -LocalOnly.' }
if (!(Test-Path $cloudflared)) { throw "No se encontró cloudflared en $cloudflared." }
$state = Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
if ($state.tunnel) { throw 'El estado ya contiene un Quick Tunnel. Usa la URL guardada o detén el demo antes de reiniciar.' }
$apiProcess = Get-CimInstance Win32_Process -Filter "ProcessId=$($state.api.pid)" -ErrorAction SilentlyContinue
if (!$apiProcess -or ![string]::Equals($apiProcess.ExecutablePath, $state.api.path, [StringComparison]::OrdinalIgnoreCase) -or !$apiProcess.CommandLine.Contains([string]$state.api.marker)) {
    throw 'La API local registrada no está activa; no se inició cloudflared.'
}
$health = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/health' -TimeoutSec 5
if ($health.status -ne 'ok' -or $health.database -ne 'ok') { throw 'La API o la base local no superó health check.' }

$tunnelStdout = Join-Path $logs 'tunnel.stdout.log'
$tunnelStderr = Join-Path $logs 'tunnel.stderr.log'
$tunnelProcess = Start-Process -FilePath $cloudflared -ArgumentList @('tunnel', '--no-autoupdate', '--url', 'http://127.0.0.1:8000') -WorkingDirectory $privateRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput $tunnelStdout -RedirectStandardError $tunnelStderr
$demoUrl = $null
try {
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        Start-Sleep -Seconds 1
        $text = @()
        foreach ($log in @($tunnelStdout, $tunnelStderr)) {
            if (Test-Path $log) { $text += Get-Content -LiteralPath $log -Raw }
        }
        $match = [regex]::Match(($text -join "`n"), 'https://[a-z0-9-]+\.trycloudflare\.com')
        if ($match.Success) { $demoUrl = $match.Value; break }
        if ($tunnelProcess.HasExited) { throw 'cloudflared terminó antes de crear el enlace; revisa los logs privados.' }
    }
    if (!$demoUrl) { throw 'No se recibió una URL Quick Tunnel en 60 segundos.' }

    $monitorInfo = $state.monitor
    $monitorProcess = Get-CimInstance Win32_Process -Filter "ProcessId=$($monitorInfo.pid)" -ErrorAction SilentlyContinue
    if ($monitorProcess -and [string]::Equals($monitorProcess.ExecutablePath, $monitorInfo.path, [StringComparison]::OrdinalIgnoreCase) -and $monitorProcess.CommandLine -like "*$([string]$monitorInfo.marker)*") {
        Stop-Process -Id $monitorInfo.pid -Force
    }

    $monitorScript = Join-Path $repoRoot 'scripts\monitor.py'
    $monitorLog = Join-Path $privateRoot 'monitor.csv'
    $monitorStdout = Join-Path $logs 'monitor.stdout.log'
    $monitorStderr = Join-Path $logs 'monitor.stderr.log'
    $monitorProcess = Start-Process -FilePath $monitorInfo.path -ArgumentList @($monitorScript, '--url', "$demoUrl/api/health", '--interval', '60', '--warning-ms', '1200', '--critical-after', '3', '--log-path', $monitorLog) -WorkingDirectory $repoRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput $monitorStdout -RedirectStandardError $monitorStderr

    $state.url = $demoUrl
    $state.tunnel = [ordered]@{ pid = $tunnelProcess.Id; path = $cloudflared; marker = '127.0.0.1:8000' }
    $state.monitor = [ordered]@{ pid = $monitorProcess.Id; path = $monitorInfo.path; marker = $monitorScript }
    $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $stateFile -Encoding UTF8
    Write-Output "Demo HTTPS: $demoUrl/login"
    Write-Output "Monitor independiente ahora verifica el enlace público cada 60 s: $monitorLog"
} catch {
    if ($tunnelProcess -and !$tunnelProcess.HasExited) { Stop-Process -Id $tunnelProcess.Id -Force -ErrorAction SilentlyContinue }
    throw
}
