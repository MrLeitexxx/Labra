# Builds everything for a release into build\release. See docs/RELEASE.md.
#   pwsh tool/release.ps1              all
#   pwsh tool/release.ps1 -Only Android   or   -Only Windows
param([ValidateSet('All', 'Android', 'Windows')][string]$Only = 'All')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
Set-Location $root\app

function Invoke-Checked([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program $($Arguments -join ' ') failed" }
}

if ((Get-Content pubspec.yaml -Raw) -notmatch '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)') {
    throw 'pubspec.yaml needs a version such as 1.0.0+1'
}
$version = $Matches[1]
if ((Get-Content lib\app.dart -Raw) -notmatch "appVersion = '$([regex]::Escape($version))'") {
    throw "lib/app.dart needs the version $version too"
}
$out = Join-Path $root 'build\release'
New-Item -ItemType Directory -Force $out | Out-Null

if ($Only -ne 'Android') {
    $inno = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $inno) { throw 'Inno Setup 6 is missing: winget install JRSoftware.InnoSetup' }
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    $runtime = & $vswhere -latest -products * -find 'VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT' |
        Where-Object { $_ -notmatch 'onecore|debug' } | Select-Object -Last 1
    if (-not $runtime) { throw 'The Visual C++ runtime files of Visual Studio are missing' }

    Invoke-Checked flutter @('build', 'windows', '--release')
    $app = Join-Path (Get-Location) 'build\windows\x64\runner\Release'
    # So that the app also starts on computers without the Visual C++ runtime.
    foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
        Copy-Item (Join-Path $runtime $dll) $app
    }
    Copy-Item $root\LICENSE (Join-Path $app 'LICENSE.txt')
    Invoke-Checked $inno @('/Q', "/DAppVersion=$version", "/DSourceDir=$app", "/DOutputDir=$out", 'windows\installer\labra.iss')
}

if ($Only -ne 'Windows') {
    if (-not (Test-Path android/key.properties)) { throw 'android/key.properties is missing. See docs/RELEASE.md' }
    Invoke-Checked flutter @('build', 'apk', '--release')
    Copy-Item build\app\outputs\flutter-apk\app-release.apk "$out\Labra-$version-android.apk"
    Invoke-Checked flutter @('build', 'appbundle', '--release')
    Copy-Item build\app\outputs\bundle\release\app-release.aab "$out\Labra-$version-play-store.aab"
}
Get-ChildItem $out | Select-Object Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
