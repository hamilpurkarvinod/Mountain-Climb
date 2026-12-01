param(
    [ValidateRange(5556,5584)][int]$Port = 5568,
    [ValidateRange(1,6)][int]$World = 1,
    [ValidateRange(0,2)][int]$Quality = 0
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$project = Split-Path -Parent $PSScriptRoot
$common = Join-Path (Split-Path -Parent $project) 'common'
$sdk = (Resolve-Path -LiteralPath (Join-Path $common 'android-sdk')).Path
$env:JAVA_HOME = (Resolve-Path -LiteralPath (Join-Path $common 'jdk')).Path
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$avdRoot = Join-Path $project '.godot/android-smoke'
$apk = (Resolve-Path -LiteralPath (Join-Path $project 'build/android/SwitchbackSignal.apk')).Path
$env:ANDROID_AVD_HOME = $avdRoot
$env:ANDROID_USER_HOME = $avdRoot
$adb = Join-Path $sdk 'platform-tools/adb.exe'
$serial = "emulator-$Port"
if ((& $adb devices) -match "^$serial\s") { throw "$serial is already in use" }
$avdName = 'SwitchbackSmoke'
New-Item -ItemType Directory -Path $avdRoot -Force | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $avdRoot "$avdName.ini"))) {
    'no' | & "$sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd --name $avdName --package 'system-images;android-37.0;google_apis_playstore;x86_64'
    if ($LASTEXITCODE) { throw 'Could not create the smoke-test emulator. Install the Android 37 x86-64 Google Play image in the shared SDK.' }
}
$build = Join-Path $project 'build'
$emulator = Start-Process "$sdk\emulator\emulator.exe" -ArgumentList @('-avd',$avdName,'-port',$Port,'-no-window','-no-snapshot','-no-boot-anim','-gpu','host','-memory','2048','-cores','4') -RedirectStandardOutput (Join-Path $build 'android-host-emulator.log') -RedirectStandardError (Join-Path $build 'android-host-emulator-error.log') -WindowStyle Hidden -PassThru

function Capture([string]$name) {
    & $adb -s $serial shell screencap -p /data/local/tmp/switchback-smoke.png
    if ($LASTEXITCODE) { throw 'Screenshot capture failed' }
    & $adb -s $serial pull /data/local/tmp/switchback-smoke.png (Join-Path $build $name)
    if ($LASTEXITCODE) { throw 'Screenshot pull failed' }
}

try {
    $booted = $false
    for ($i = 0; $i -lt 90 -and -not $booted; $i++) {
        if ($emulator.HasExited) { throw 'The emulator exited during boot' }
        if ((& $adb devices) -match "^$serial\s+device") {
            $booted = ((& $adb -s $serial shell getprop sys.boot_completed) -eq '1')
        }
        if (-not $booted) { Start-Sleep -Seconds 2 }
    }
    if (-not $booted) { throw 'The emulator did not finish booting' }
    & $adb -s $serial shell wm dismiss-keyguard
    & $adb -s $serial install -r $apk
    if ($LASTEXITCODE) { throw 'APK install failed' }
    Start-Sleep -Seconds 10
    $package = 'org.switchbacksignal.game'
    $records = @{}
    for ($worldIndex = 1; $worldIndex -lt $World; $worldIndex++) {
        for ($stageIndex = 1; $stageIndex -le 5; $stageIndex++) {
            $records["campaign-$worldIndex-$stageIndex"] = @{ticks=3600;stars=1}
        }
    }
    $fixture = @{wallet=0;records=$records;upgrades=@{};vehicle=0;settings=@{quality=$Quality;fps=$true;touch=$true;last_stage="campaign-$World-1"}}
    $fixture | ConvertTo-Json -Depth 8 -Compress | & $adb -s $serial shell "run-as $package sh -c 'cat > files/profile.json'"
    if ($LASTEXITCODE) { throw 'Could not install the isolated benchmark save' }
    & $adb -s $serial shell am start -S -W -n "$package/com.godot.game.GodotAppLauncher"
    if ($LASTEXITCODE) { throw 'App launch failed' }
    $rendered = $false
    for ($i = 0; $i -lt 22 -and -not $rendered; $i++) {
        Start-Sleep -Seconds 4
        Capture 'android-host-menu.png'
        $bitmap = [Drawing.Bitmap]::new((Join-Path $build 'android-host-menu.png'))
        try {
            # Sample the course sky outside the menu to distinguish it from the boot splash.
            if ($bitmap.Width -gt $bitmap.Height) {
                $pixel = $bitmap.GetPixel([int]($bitmap.Width * 0.14), [int]($bitmap.Height * 0.15))
                $rendered = ([Math]::Max($pixel.B, $pixel.R) - $pixel.G) -gt 9 -or ($pixel.B - $pixel.R) -gt 12
            }
            $width = $bitmap.Width
            $height = $bitmap.Height
        } finally {
            $bitmap.Dispose()
        }
        if ($i -eq 7 -and -not $rendered) {
            & $adb -s $serial shell am start -S -W -n "$package/com.godot.game.GodotAppLauncher"
        }
    }
    $log = & $adb -s $serial logcat -d -s godot Godot AndroidRuntime
    $log | Set-Content (Join-Path $build 'android-game.log')
    $log | Select-String 'Godot Engine|OpenGL|OnGodotMainLoopStarted|Program linking failed|FATAL|SCRIPT ERROR'
    if (-not $rendered -or ($log -match 'Program linking failed|FATAL EXCEPTION|SCRIPT ERROR')) {
        throw 'The Android game did not reach a rendered menu without errors'
    }
    & $adb -s $serial shell input keyevent 66
    Start-Sleep -Seconds 2
    Capture 'android-host-hud.png'
    $x = [int]($width * 0.90)
    $y = [int]($height * 0.91)
    $boostY = [int]($height * 0.785)
    & $adb -s $serial shell input swipe $x $boostY $x $boostY 750
    & $adb -s $serial shell input swipe $x $y $x $y 5500
    Capture 'android-host-drive.png'
} finally {
    if ((& $adb devices) -match "^$serial\s+device") { & $adb -s $serial emu kill }
    elseif (-not $emulator.HasExited) { Stop-Process -Id $emulator.Id }
}
