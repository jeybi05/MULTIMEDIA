$ErrorActionPreference = 'Stop'

$web = Split-Path $PSScriptRoot -Parent
$mobile = Join-Path (Split-Path $web -Parent) 'ecosort_lobby'
$config = Join-Path $web 'web/supabase.local.json'
if (!(Test-Path -LiteralPath $config)) {
    throw 'Set up web/supabase.local.json before packaging the APK.'
}

Push-Location $mobile
try {
    flutter build apk --release "--dart-define-from-file=$config"
    if ($LASTEXITCODE -ne 0) { throw 'The Android build failed.' }
} finally {
    Pop-Location
}

$downloads = Join-Path $web 'web/downloads'
New-Item -ItemType Directory -Force -Path $downloads | Out-Null
Copy-Item -LiteralPath (Join-Path $mobile 'build/app/outputs/flutter-apk/app-release.apk') `
    -Destination (Join-Path $downloads 'ecosort.apk')
