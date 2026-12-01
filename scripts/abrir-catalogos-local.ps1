param([string]$Device = 'emulator-5554')
$ErrorActionPreference = 'Stop'
$mobileProjectRoot = Split-Path -Parent $PSScriptRoot
$catalogWorkspaceRoot = [IO.Path]::GetFullPath((Join-Path $mobileProjectRoot '../../..'))
$flutterCatalogTool = Join-Path $catalogWorkspaceRoot 'outputs/toolchains/flutter/bin/flutter.bat'
$androidCatalogSdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
$adbCatalogTool = Join-Path $androidCatalogSdk 'platform-tools/adb.exe'
if (-not (Test-Path -LiteralPath $flutterCatalogTool)) { throw 'No se encuentra el SDK Flutter del workspace. Consulta docs/catalogos-consola.md.' }
if (-not (Test-Path -LiteralPath $adbCatalogTool)) { throw 'No se encuentra el SDK Android. Abre Android Studio y revisa su instalación.' }
try { $null = Invoke-RestMethod -Uri 'http://localhost:8000/health' -TimeoutSec 5 }
catch { throw 'Primero inicia la API administrativa local en el puerto 8000.' }
$catalogDevices = & $adbCatalogTool devices
if (-not ($catalogDevices -match ('^' + [regex]::Escape($Device) + '\s+device\b'))) {
    throw 'Abre el emulador medium_phone desde Android Studio y vuelve a ejecutar este archivo.'
}
$previousAndroidCatalogHome = $env:ANDROID_HOME
$previousCatalogJavaHome = $env:JAVA_HOME
$previousFlutterCatalogAnalytics = $env:FLUTTER_SUPPRESS_ANALYTICS
Push-Location $mobileProjectRoot
try {
    $env:ANDROID_HOME = $androidCatalogSdk
    $catalogJavaHome = Join-Path $env:ProgramFiles 'Android/Android Studio/jbr'
    if (Test-Path -LiteralPath $catalogJavaHome) { $env:JAVA_HOME = $catalogJavaHome }
    $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
    & $flutterCatalogTool run --no-pub -d $Device --dart-define=USE_MOCKS=true --dart-define=CONNECT_ADMIN_CATALOGS=true --dart-define=CATALOG_API_BASE_URL=http://10.0.2.2:8000
} finally {
    Pop-Location
    $env:ANDROID_HOME = $previousAndroidCatalogHome
    $env:JAVA_HOME = $previousCatalogJavaHome
    $env:FLUTTER_SUPPRESS_ANALYTICS = $previousFlutterCatalogAnalytics
}
