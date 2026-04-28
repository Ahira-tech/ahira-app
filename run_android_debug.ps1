$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$androidDir = Join-Path $projectRoot "android"
$localTemp = Join-Path $projectRoot ".local_tmp"
$pubCache = Join-Path $projectRoot ".pub-cache"
$gradleHome = Join-Path $projectRoot ".gradle-local"
$androidUserHome = "C:\Users\shubh\AppData\Local\AhiraAndroidHome"
$androidSdk = "C:\Users\shubh\AppData\Local\Android\Sdk"
$javaHome = "C:\Program Files\Android\Android Studio\jbr"
$adb = Join-Path $androidSdk "platform-tools\adb.exe"
$apkCandidates = @(
    (Join-Path $projectRoot "android\app\build\outputs\flutter-apk\app-debug.apk"),
    (Join-Path $projectRoot "android\app\build\outputs\apk\debug\app-debug.apk"),
    (Join-Path $projectRoot "build\app\outputs\flutter-apk\app-debug.apk")
)

New-Item -ItemType Directory -Force -Path $localTemp | Out-Null
New-Item -ItemType Directory -Force -Path $pubCache | Out-Null
New-Item -ItemType Directory -Force -Path $gradleHome | Out-Null
New-Item -ItemType Directory -Force -Path $androidUserHome | Out-Null

$env:TEMP = $localTemp
$env:TMP = $localTemp
$env:PUB_CACHE = $pubCache
$env:GRADLE_USER_HOME = $gradleHome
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
Write-Host "GRADLE_USER_HOME=$env:GRADLE_USER_HOME"
Write-Host "ANDROID_USER_HOME=$env:ANDROID_USER_HOME"
Write-Host "ANDROID_SDK_ROOT=$env:ANDROID_SDK_ROOT"
Write-Host "JAVA_HOME=$env:JAVA_HOME"

& "C:\flutter\bin\flutter.bat" clean
& "C:\flutter\bin\flutter.bat" pub get

Push-Location $androidDir
try {
    & ".\gradlew.bat" assembleDebug
} finally {
    Pop-Location
}

$apkPath = $apkCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $apkPath) {
    throw "Debug APK not found in expected output locations."
}

Write-Host "Using APK: $apkPath"

& $adb start-server | Out-Null
& $adb devices
& $adb install -r $apkPath
& $adb shell am start -n "com.ahira.app/.MainActivity"
