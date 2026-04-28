$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$localTemp = Join-Path $projectRoot ".local_tmp"
$pubCache = Join-Path $projectRoot ".pub-cache"
$androidUserHome = "C:\Users\shubh\AppData\Local\AhiraAndroidHome"
$androidSdk = "C:\Users\shubh\AppData\Local\Android\Sdk"
$javaHome = "C:\Program Files\Android\Android Studio\jbr"

New-Item -ItemType Directory -Force -Path $localTemp | Out-Null
New-Item -ItemType Directory -Force -Path $pubCache | Out-Null
New-Item -ItemType Directory -Force -Path $androidUserHome | Out-Null

$env:TEMP = $localTemp
$env:TMP = $localTemp
$env:PUB_CACHE = $pubCache
$env:ANDROID_USER_HOME = $androidUserHome
$env:ANDROID_SDK_HOME = $androidUserHome
$env:ANDROID_SDK_ROOT = $androidSdk
$env:ANDROID_HOME = $androidSdk
$env:HOME = $androidUserHome
$env:USERPROFILE = $androidUserHome
$env:JAVA_HOME = $javaHome
$env:GRADLE_OPTS = "-Duser.home=$androidUserHome"
$env:JAVA_TOOL_OPTIONS = "-Duser.home=$androidUserHome"
$env:Path = "$javaHome\bin;$androidSdk\platform-tools;$androidSdk\emulator;$env:Path"

Write-Host "TEMP=$env:TEMP"
Write-Host "TMP=$env:TMP"
Write-Host "PUB_CACHE=$env:PUB_CACHE"
Write-Host "ANDROID_USER_HOME=$env:ANDROID_USER_HOME"
Write-Host "ANDROID_SDK_ROOT=$env:ANDROID_SDK_ROOT"

& "C:\flutter\bin\flutter.bat" clean
if (Test-Path (Join-Path $projectRoot "build")) {
    Remove-Item -Recurse -Force (Join-Path $projectRoot "build") -ErrorAction SilentlyContinue
}
if (Test-Path (Join-Path $projectRoot "android\build")) {
    Remove-Item -Recurse -Force (Join-Path $projectRoot "android\build") -ErrorAction SilentlyContinue
}
if (Test-Path (Join-Path $projectRoot "android\app\build")) {
    Remove-Item -Recurse -Force (Join-Path $projectRoot "android\app\build") -ErrorAction SilentlyContinue
}

& "C:\flutter\bin\flutter.bat" pub get
& "C:\flutter\bin\flutter.bat" run
