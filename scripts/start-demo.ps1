param([switch]$LocalOnly)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$backendRoot = Join-Path $repoRoot 'backend'
$frontendRoot = Join-Path $repoRoot 'frontend'
$privateRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\apf3-demo'
$manifestFile = Join-Path $privateRoot '.cesarcontrol-demo-managed'
$credentialsFile = Join-Path $privateRoot 'credentials.json'
$stateFile = Join-Path $privateRoot 'processes.json'
$runtimeRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\runtime'
$php = Join-Path $runtimeRoot 'php-8.4.28\php.exe'
$cloudflared = Join-Path $runtimeRoot 'cloudflared.exe'
$pythonLauncher = Get-Command py.exe -ErrorAction SilentlyContinue
$logs = Join-Path $privateRoot 'logs'

if (!(Test-Path $manifestFile) -or !(Test-Path $credentialsFile)) {
    & (Join-Path $PSScriptRoot 'prepare-demo.ps1')
}
if (!(Test-Path $php) -or (!$LocalOnly -and !(Test-Path $cloudflared))) {
    throw "Faltan PHP o cloudflared en $runtimeRoot. Revisa docs/PROY_FINAL/operacion-demo.md."
}
if (!(Test-Path (Join-Path $frontendRoot 'node_modules'))) {
    throw 'Faltan las dependencias del frontend; ejecuta npm ci en frontend antes de iniciar.'
}
if (Test-Path $stateFile) {
    throw "Ya existe un registro de procesos de demo en $stateFile. Usa scripts/stop-demo.ps1 antes de reiniciar."
}
if (Test-NetConnection -ComputerName 127.0.0.1 -Port 8000 -InformationLevel Quiet) {
    throw 'El puerto 8000 ya está ocupado; no se detuvo ni reemplazó el proceso existente.'
}

New-Item -ItemType Directory -Path $logs -Force | Out-Null
$credentials = Get-Content -LiteralPath $credentialsFile -Raw -Encoding UTF8 | ConvertFrom-Json
$env:DEMO_ADMIN_PASSWORD = $credentials.admin.password
$env:DEMO_MANAGER_PASSWORD = $credentials.gerente.password
$env:DEMO_SELLER_PASSWORD = $credentials.vendedor.password
$env:APF3_DEMO_SEED = 'true'

Push-Location $backendRoot
try {
    & $php artisan migrate --force *> (Join-Path $logs 'migrate.log')
    if ($LASTEXITCODE -ne 0) { throw 'Fallaron las migraciones sobre la base SQLite aislada.' }
    & $php artisan db:seed --class=Apf3DemoSeeder --force *> (Join-Path $logs 'seed.log')
    if ($LASTEXITCODE -ne 0) { throw 'Falló el seeder APF3 en la base SQLite aislada.' }
} finally {
    Pop-Location
}

$env:VITE_API_URL = '/api'
$npmCommand = Get-Command npm.cmd -ErrorAction Stop
$buildProcess = Start-Process -FilePath $npmCommand.Source -ArgumentList 'run build' -WorkingDirectory $frontendRoot -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput (Join-Path $logs 'frontend-build.stdout.log') -RedirectStandardError (Join-Path $logs 'frontend-build.stderr.log')
Remove-Item Env:\VITE_API_URL -ErrorAction SilentlyContinue
if ($buildProcess.ExitCode -ne 0) { throw "Falló el build de React (código $($buildProcess.ExitCode)); revisa los logs privados." }

$dist = Join-Path $frontendRoot 'dist'
$public = Join-Path $backendRoot 'public'
if (!(Test-Path (Join-Path $dist 'index.html')) -or !(Test-Path (Join-Path $dist 'assets'))) {
    throw 'El build de React no contiene index.html y assets.'
}
New-Item -ItemType Directory -Path (Join-Path $public 'assets') -Force | Out-Null
Copy-Item -Path (Join-Path $dist 'assets\*') -Destination (Join-Path $public 'assets') -Force
foreach ($name in @('index.html', 'logo.png', 'icons.svg', 'favicon.svg')) {
    $source = Join-Path $dist $name
    if (Test-Path $source) { Copy-Item -LiteralPath $source -Destination (Join-Path $public $name) -Force }
}

$apiStdout = Join-Path $logs 'api.stdout.log'
$apiStderr = Join-Path $logs 'api.stderr.log'
$router = Join-Path $backendRoot 'demo-router.php'
$publicDir = Join-Path $backendRoot 'public'
$apiArgs = "-S 127.0.0.1:8000 -t `"$publicDir`" `"$router`""
$apiProcess = Start-Process -FilePath $php -ArgumentList $apiArgs -WorkingDirectory $backendRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput $apiStdout -RedirectStandardError $apiStderr

try {
    $healthy = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Seconds 1
        try {
            $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/health' -TimeoutSec 3
            if ($health.status -eq 'ok' -and $health.database -eq 'ok') { $healthy = $true; break }
        } catch { }
    }
    if (!$healthy) { throw 'El health check local no confirmó la API y la base SQLite.' }

    $demoUrl = 'http://127.0.0.1:8000'
    $tunnelProcess = $null
    if (!$LocalOnly) {
        $tunnelStdout = Join-Path $logs 'tunnel.stdout.log'
        $tunnelStderr = Join-Path $logs 'tunnel.stderr.log'
        $tunnelProcess = Start-Process -FilePath $cloudflared -ArgumentList @('tunnel', '--no-autoupdate', '--url', 'http://127.0.0.1:8000') -WorkingDirectory $privateRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput $tunnelStdout -RedirectStandardError $tunnelStderr
        $demoUrl = $null
        for ($attempt = 0; $attempt -lt 60; $attempt++) {
            Start-Sleep -Seconds 1
            $text = @()
            foreach ($log in @($tunnelStdout, $tunnelStderr)) {
                if (Test-Path $log) { $text += Get-Content -LiteralPath $log -Raw }
            }
            $match = [regex]::Match(($text -join "`n"), 'https://[a-z0-9-]+\.trycloudflare\.com')
            if ($match.Success) { $demoUrl = $match.Value; break }
            if ($tunnelProcess.HasExited) {
                throw 'cloudflared terminó antes de crear el Quick Tunnel; revisa los logs privados y usa -LocalOnly para la demo local.'
            }
        }
        if (!$demoUrl) { throw 'cloudflared no entregó una URL Quick Tunnel en 60 segundos.' }
    }

    if (!$pythonLauncher) { throw 'No se encontró Python Launcher (py.exe) para mantener el monitor independiente.' }
    $pythonExe = (& $pythonLauncher.Source -3 -c 'import sys; print(sys.executable)' | Select-Object -First 1).Trim()
    if (!(Test-Path $pythonExe)) { throw 'No se encontró el intérprete Python 3 usado para el monitor.' }
    $monitorScript = Join-Path $repoRoot 'scripts\monitor.py'
    $monitorLog = Join-Path $privateRoot 'monitor.csv'
    $monitorStdout = Join-Path $logs 'monitor.stdout.log'
    $monitorStderr = Join-Path $logs 'monitor.stderr.log'
    $monitorProcess = Start-Process -FilePath $pythonExe -ArgumentList @($monitorScript, '--url', "$demoUrl/api/health", '--interval', '60', '--warning-ms', '1200', '--critical-after', '3', '--log-path', $monitorLog) -WorkingDirectory $repoRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput $monitorStdout -RedirectStandardError $monitorStderr

    [ordered]@{
        url = $demoUrl
        api = [ordered]@{ pid = $apiProcess.Id; path = $php; marker = $router }
        tunnel = if ($tunnelProcess) { [ordered]@{ pid = $tunnelProcess.Id; path = $cloudflared; marker = '127.0.0.1:8000' } } else { $null }
        monitor = [ordered]@{ pid = $monitorProcess.Id; path = $pythonExe; marker = $monitorScript }
        started_utc = [DateTime]::UtcNow.ToString('o')
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $stateFile -Encoding UTF8

    Remove-Item Env:\DEMO_ADMIN_PASSWORD, Env:\DEMO_MANAGER_PASSWORD, Env:\DEMO_SELLER_PASSWORD, Env:\APF3_DEMO_SEED -ErrorAction SilentlyContinue
    if ($demoUrl.StartsWith('https://')) { Write-Output "Demo HTTPS: $demoUrl/login" }
    else { Write-Output "Demo local: $demoUrl/login (solo en esta PC)" }
    Write-Output 'API local: http://127.0.0.1:8000/api/health (enlazada únicamente a loopback)'
    Write-Output "Monitor independiente: $monitorLog (cada 60 s)"
    Write-Output 'Para detener solo los procesos de esta demo: scripts/stop-demo.ps1'
} catch {
    if ($monitorProcess -and !$monitorProcess.HasExited) { Stop-Process -Id $monitorProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($tunnelProcess -and !$tunnelProcess.HasExited) { Stop-Process -Id $tunnelProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($apiProcess -and !$apiProcess.HasExited) { Stop-Process -Id $apiProcess.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item Env:\DEMO_ADMIN_PASSWORD, Env:\DEMO_MANAGER_PASSWORD, Env:\DEMO_SELLER_PASSWORD, Env:\APF3_DEMO_SEED -ErrorAction SilentlyContinue
    throw
}
