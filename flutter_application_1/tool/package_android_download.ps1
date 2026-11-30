$ErrorActionPreference = 'Stop'

$web = Split-Path $PSScriptRoot -Parent
$mobile = Join-Path (Split-Path $web -Parent) 'ecosort_lobby'
$config = Join-Path $web 'web/supabase.local.json'
if (!(Test-Path -LiteralPath $config)) {
    throw 'Set up web/supabase.local.json before packaging the APK.'
}
if (!(Test-Path -LiteralPath (Join-Path $mobile 'android/key.properties'))) {
    throw 'Configure Android release signing in ecosort_lobby/android/key.properties before packaging the APK.'
}

Push-Location $mobile
try {
    flutter build apk --release "--dart-define-from-file=$config"
    if ($LASTEXITCODE -ne 0) { throw 'The Android build failed.' }
} finally {
    Pop-Location
}

$apk = Join-Path $mobile 'build/app/outputs/flutter-apk/app-release.apk'
$versionLine = Select-String -LiteralPath (Join-Path $mobile 'pubspec.yaml') -Pattern '^version:\s*(\S+)' |
    Select-Object -First 1
[pscustomobject]@{
    Apk = $apk
    Version = $versionLine.Matches[0].Groups[1].Value
    Sha256 = (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash.ToLowerInvariant()
}
