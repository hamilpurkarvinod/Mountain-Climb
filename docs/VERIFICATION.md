# Verification and limits

Exports were produced on Windows with the standard Godot 4.7.2 editor and 4.7.2.stable export templates in `../common/godot/4.7.2`. Android also used the shared Android SDK Build Tools 36.0.0 and JetBrains JDK 25.0.4.

## Test commands

Run from `Mountain-Climb`.

```powershell
.\tools\godot.cmd -Action Test
.\tools\godot.cmd -Action DriveTest
.\tools\godot.cmd -Action CampaignTest
foreach ($platform in 'Web','Android','Windows','Linux','macOS') {
    .\tools\godot.cmd -Action Export -Platform $platform
}
.\build\windows\SwitchbackSignal.console.exe --headless --quit-after 90 --log-file build/windows-headless.log
.\build\windows\SwitchbackSignal.console.exe --quit-after 120 --log-file build/windows-render.log
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\smoke-web.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\smoke-android.ps1 -World 4 -Quality 1
```

The rules suite passed 117 assertions covering campaign data and progression, unique routes, ordered checkpoints, medal targets, shortcut gate integrity, timed hazards, Trail and Chase framing, graphics migration, coin accounting, upgrades, persistence, ghost interpolation, stunt scoring and charge, grounded boost input, and controls. The scripted driver sends Godot input actions and steers the stock Kestrel through the real physics simulation. It finished all 30 campaign stages and all three training routes. In the campaign sweep, 27 stages needed zero recoveries. Redstone Leap needed four, Caldera Circuit needed one, and Vapor Shortcut needed two. Targeted physics runs recorded 42 stunt points on Redstone Leap and 78 on Summit Signal. The detailed output is in `build/CampaignTest.log`, `build/DriveTest.log`, and `build/Test.log`.

| Course | Time | Coins |
| --- | ---: | ---: |
| Juniper Relay | 23.65 s | 18 |
| Copper Narrows | 35.58 s | 24 |
| Frostline Station | 58.95 s | 21 |

## Platform evidence

| Platform | Debug export | Runtime verification |
| --- | --- | --- |
| Windows x86-64 | `build/windows/SwitchbackSignal.exe` | Packaged startup passed headless and with OpenGL 3.3 on NVIDIA GeForce MX450. Full course tests ran in the Windows Godot runtime. |
| Web | `build/web/index.html` | Chrome on Windows rendered the campaign menu, drove Rime Runway with keyboard input, and opened the pause screen. Reload from the service worker cache passed after stopping the local server. Evidence images are `build/web-menu.png`, `build/web-drive.png`, and `build/web-pause.png`. |
| Android ARM64 and x86-64 | `build/android/SwitchbackSignal.apk` | Debug signing passed. An Android 37 x86-64 emulator using the host GPU rendered World 4, started Basalt Watch, and accelerated with the touch throttle. Evidence images are `build/android-host-menu.png` and `build/android-host-drive.png`. ARM64 devices remain untested. |
| Linux x86-64 | `build/linux/SwitchbackSignal.x86_64` | Export only. There was no installed Linux distribution available for a runtime test. |
| macOS | `build/macos/SwitchbackSignal.zip` | Unsigned export only. A macOS host is needed for runtime testing, signing, and notarization. |

Export logs are in `build/export-*.log`. Windows requires the matching `SwitchbackSignal.pck` alongside the executable. Android Build Tools reported a Java 25 native-access warning during APK signing and finished successfully.

The software-rendered Android emulator hit a GLES shader uniform limit. The hardware-accelerated emulator passed after a relaunch once its first-boot system activities had settled. The optional manual relaunch commands are below.

```powershell
$adb = '..\common\android-sdk\platform-tools\adb.exe'
& $adb -s emulator-5568 shell am force-stop org.switchbacksignal.game
& $adb -s emulator-5568 shell am start -W -n org.switchbacksignal.game/com.godot.game.GodotAppLauncher
```

## Performance observations

These readings are from the campaign build before the arcade appearance refresh. Each is a snapshot from the in-game debug overlay near the start of a stage. Average FPS, frame-time percentiles, and physical phone benchmarks remain unmeasured.

| Test setup | Course and preset | Driving readout | Visual compromises |
| --- | --- | ---: | --- |
| Chrome, Intel Iris Xe, ANGLE Direct3D 11, about 984 × 553 game area | Rime Runway, Low | 59 FPS | Lower 3D resolution, sparse scenery, plain basin surface, and no dynamic shadows or tire spray. |
| Chrome, SwiftShader software smoke check while the emulator was booting | Rime Runway, Low | 6 FPS | Movement was visibly choppy despite Low mode. The reading is a fallback smoke observation with host load. |
| Android 37 x86-64 emulator, host GeForce MX450, 640 × 320 capture | Basalt Watch, Medium | 44–47 FPS in two captures | Shorter shadows and draw distance, fewer particles, and reduced 3D resolution. Lava highlights and tire spray remained visible. The final capture shows the corrected touch labels. |

The Web software capture is `build/web-drive-software.png`. Chrome's software run can be repeated using `-Software` with `tools/smoke-web.ps1`. The Android smoke fixture writes only to the isolated emulator's debug profile and seeds the earlier stages to reach Volcano Ridge.

## Remaining limits

- This campaign ships 30 stages, three training routes, three vehicles, procedural stylized visuals, and original synthesized driving and event audio.
- Physical gamepad testing, real touch hardware testing, browser coverage beyond Chrome, and frame-rate benchmarks on mid-range Android devices are still pending. Input unit tests exercise the unified input path independently of physical devices.
- Local progress stays on the device or browser origin. Store releases and online service integrations are future work.
- Console ports are a later milestone requiring platform-holder approval, platform SDKs, and per-console build and runtime tests.
