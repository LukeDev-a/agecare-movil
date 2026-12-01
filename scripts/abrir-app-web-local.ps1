param([switch]$Rebuild, [switch]$Foreground)
$ErrorActionPreference = 'Stop'
$mobileWebRoot = Split-Path -Parent $PSScriptRoot
$mobileWorkspace = [IO.Path]::GetFullPath((Join-Path $mobileWebRoot '../../..'))
$mobileFlutter = Join-Path $mobileWorkspace 'outputs/toolchains/flutter/bin/flutter.bat'
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Instala Node.js o utiliza el mismo entorno de la consola administrativa.' }
try { $null = Invoke-RestMethod -Uri 'http://localhost:8000/health' -TimeoutSec 5 }
catch { Write-Warning 'La API no responde en el puerto 8000. La app puede abrirse; los catálogos necesitarán la API para cargar.' }
try {
    $mobileCors = Invoke-WebRequest -Uri 'http://localhost:8000/api/v1/admin/games-apps/active?item_type=game' -Headers @{Origin='http://localhost:8080'} -TimeoutSec 5
    if ([string]$mobileCors.Headers['Access-Control-Allow-Origin'] -ne 'http://localhost:8080') { Write-Warning 'La API todavía no autoriza localhost:8080. La app se abrirá, pero los catálogos pueden mostrar un error. Consulta docs/app-web-local.md.' }
} catch { Write-Warning 'No se pudo comprobar el acceso a los catálogos. Puedes abrir la app y volver a intentar cuando la API esté disponible.' }
$oldWebAnalytics = $env:FLUTTER_SUPPRESS_ANALYTICS
Push-Location $mobileWebRoot
try {
    if ($Rebuild -or -not (Test-Path -LiteralPath 'build/web/main.dart.js')) {
        if (-not (Test-Path -LiteralPath $mobileFlutter)) { throw 'No se encuentra el SDK local de Flutter.' }
        $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
        & $mobileFlutter build web --no-pub --no-wasm-dry-run --no-web-resources-cdn --dart-define=USE_MOCKS=true --dart-define=CONNECT_ADMIN_CATALOGS=true --dart-define=CONNECT_LOCAL_ACCOUNTS=true --dart-define=CATALOG_API_BASE_URL=http://localhost:8000
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar la app para el navegador.' }
    }
    try {
        $mobileExisting = Invoke-WebRequest -Uri 'http://127.0.0.1:8080/' -TimeoutSec 2
        if ([string]$mobileExisting.Headers['X-AgeCare-Preview'] -eq 'mobile-web') {
            Write-Host 'La app ya está encendida: http://localhost:8080'
            return
        }
        throw 'El puerto 8080 responde, pero pertenece a otro servidor. No se cerró ni reemplazó.'
    } catch {
        if ($_.Exception.Message -like 'El puerto 8080 responde*') { throw }
    }
    if ($Foreground) {
        & node (Join-Path $PSScriptRoot 'serve-mobile-web.mjs')
    } else {
        $mobileLogDir = Join-Path $mobileWorkspace 'outputs'
        $null = New-Item -ItemType Directory -Force -Path $mobileLogDir
        $mobileNode = (Get-Command node).Source
        $mobileServer = Join-Path $PSScriptRoot 'serve-mobile-web.mjs'
        $mobileProcess = Start-Process -FilePath $mobileNode -ArgumentList ('"'+$mobileServer+'"') -WorkingDirectory $mobileWebRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $mobileLogDir 'mobile-web.stdout.log') -RedirectStandardError (Join-Path $mobileLogDir 'mobile-web.stderr.log')
        $mobileReady = $false
        for ($mobileAttempt = 0; $mobileAttempt -lt 20; $mobileAttempt++) {
            Start-Sleep -Milliseconds 250
            try {
                $mobileProbe = Invoke-WebRequest -Uri 'http://127.0.0.1:8080/' -TimeoutSec 2
                if ([string]$mobileProbe.Headers['X-AgeCare-Preview'] -eq 'mobile-web') { $mobileReady = $true; break }
            } catch { }
            if ($mobileProcess.HasExited) { break }
        }
        if (-not $mobileReady) { throw 'No se pudo iniciar la app web. Revisa outputs/mobile-web.stderr.log o si el puerto 8080 está ocupado.' }
        Write-Host 'App encendida: http://localhost:8080. Puedes cerrar esta terminal; el servidor seguirá funcionando.'
    }
} finally {
    Pop-Location
    $env:FLUTTER_SUPPRESS_ANALYTICS = $oldWebAnalytics
}
