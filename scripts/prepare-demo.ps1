$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$privateRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\apf3-demo'
$backendRoot = Join-Path $repoRoot 'backend'
$envFile = Join-Path $backendRoot '.env'
$manifestFile = Join-Path $privateRoot '.cesarcontrol-demo-managed'
$credentialsFile = Join-Path $privateRoot 'credentials.json'
$credentialsTextFile = Join-Path $privateRoot 'credenciales-demo.txt'
$databaseFile = Join-Path $privateRoot 'cesarcontrol-demo.sqlite'
$runtimeRoot = Join-Path $env:LOCALAPPDATA 'CesarControl\runtime'
$php = Join-Path $runtimeRoot 'php-8.4.28\php.exe'
$composer = Join-Path $runtimeRoot 'composer.phar'

if (!(Test-Path $php) -or !(Test-Path $composer)) {
    throw "PHP 8.4.28 y Composer no están instalados en $runtimeRoot. Revisa docs/PROY_FINAL/operacion-demo.md."
}
if ((Test-Path $privateRoot) -and !(Test-Path $manifestFile)) {
    throw "La carpeta privada ya existe sin el marcador de esta demo; no se modificó: $privateRoot"
}
if (!(Test-Path $privateRoot)) {
    New-Item -ItemType Directory -Path $privateRoot -Force | Out-Null
    Set-Content -LiteralPath $manifestFile -Value 'CesarControl APF3 isolated SQLite demo; managed by scripts/prepare-demo.ps1' -Encoding ASCII
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    & icacls.exe $privateRoot /inheritance:r /grant:r "$($identity):(OI)(CI)F" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'No se pudieron limitar los permisos de la carpeta privada de demo.' }
}

if (!(Test-Path $credentialsFile)) {
    function New-DemoPassword {
        $bytes = New-Object byte[] 24
        $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
        try { $generator.GetBytes($bytes) } finally { $generator.Dispose() }
        return [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    }

    $credentials = [ordered]@{
        admin = [ordered]@{ email = 'admin.demo@cesarcontrol.test'; password = (New-DemoPassword) }
        gerente = [ordered]@{ email = 'gerencia.demo@cesarcontrol.test'; password = (New-DemoPassword) }
        vendedor = [ordered]@{ email = 'ventas.demo@cesarcontrol.test'; password = (New-DemoPassword) }
    }
    $credentials | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $credentialsFile -Encoding UTF8
    @(
        'Accesos sintéticos para la demostración local de CesarControl.'
        'No compartir este archivo ni incluirlo en capturas o reportes.'
        ''
        "Administrador: $($credentials.admin.email)"
        "Contraseña: $($credentials.admin.password)"
        ''
        "Gerente: $($credentials.gerente.email)"
        "Contraseña: $($credentials.gerente.password)"
        ''
        "Vendedor: $($credentials.vendedor.email)"
        "Contraseña: $($credentials.vendedor.password)"
    ) | Set-Content -LiteralPath $credentialsTextFile -Encoding UTF8
}

if (!(Test-Path $envFile)) {
    Copy-Item -LiteralPath (Join-Path $backendRoot '.env.example') -Destination $envFile
}
$envText = Get-Content -LiteralPath $envFile -Raw -Encoding UTF8
$databasePath = $databaseFile.Replace('\', '/')
$settings = [ordered]@{
    APP_NAME = 'CesarControl'
    APP_ENV = 'local'
    APP_DEBUG = 'false'
    APP_URL = 'http://127.0.0.1:8000'
    APP_LOCALE = 'es'
    APP_FALLBACK_LOCALE = 'es'
    APP_TIMEZONE = 'America/Lima'
    DB_CONNECTION = 'sqlite'
    DB_DATABASE = $databasePath
    SESSION_DRIVER = 'file'
    CACHE_STORE = 'file'
    QUEUE_CONNECTION = 'sync'
    LOG_LEVEL = 'warning'
    CORS_ALLOWED_ORIGINS = 'http://127.0.0.1:8000'
    APF3_DEMO_SEED = 'true'
    CLIENT_DOCUMENTS_DISK = 'local'
}
foreach ($key in $settings.Keys) {
    $line = "$key=$($settings[$key])"
    $pattern = "(?m)^$([regex]::Escape($key))=.*$"
    if ($envText -match $pattern) {
        $envText = [regex]::Replace($envText, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $line })
    } else {
        $envText += "`n$line"
    }
}
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($envFile, $envText, $utf8NoBom)

$appKeyLine = Get-Content -LiteralPath $envFile | Where-Object { $_ -match '^APP_KEY=' } | Select-Object -First 1
if ($appKeyLine -eq 'APP_KEY=') {
    Push-Location $backendRoot
    try {
        & $php artisan key:generate --force --no-interaction | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo generar APP_KEY para el entorno local.' }
    } finally {
        Pop-Location
    }
}

Write-Output 'Entorno aislado preparado.'
Write-Output "Base SQLite sintética: $databaseFile"
Write-Output "Credenciales privadas: $credentialsTextFile"
