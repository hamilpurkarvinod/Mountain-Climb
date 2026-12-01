# Switchback Signal

Switchback Signal is an original offline 3D driving game with 30 campaign stages across six worlds. Start with Rime Runway in Alpine Pass. Clear each stage to unlock the next, bank coins, and chase your saved best-run ghost. Visit the garage to tune the Kestrel, Tern, or Moraine. The original three courses are available under **Training Routes** using **Previous** from Alpine Pass, with existing records preserved.

## Run on Windows

Open PowerShell and run the source with the workspace's shared Godot 4.7.2 editor.

```powershell
cd C:\ws_hvinod\ws_proj\Mountain-Climb
.\tools\godot.cmd -Action Run
```

Choose **Drive**, then hold **W** or **Up** to start the timer. Use **A/D** or **Left/Right** to steer, **S** or **Down** to brake and reverse, **R** to recover, **Shift** to boost, and **Esc** to pause. For the exported build, open `build\windows\SwitchbackSignal.exe` and keep the adjacent `.pck` beside it.

### Set up a fresh workspace

1. Put this project and a sibling directory named `common` under the same parent directory.
2. Download the [standard Godot 4.7.2 editor and matching export templates](https://godotengine.org/download/archive/4.7.2-stable/). On Windows, extract the two editor executables to `common\godot\4.7.2`.
3. For a portable Windows editor, create an empty `_sc_` beside the executable. Extract the contents of the templates archive's `templates` folder into `common\godot\4.7.2\editor_data\export_templates\4.7.2.stable`. The archive is ZIP-format.
4. Run `tools\godot.cmd -Action Editor` or import `project.godot` in the editor and press **F6** with `game.tscn` open or **F5** to run the project. On Linux and macOS, use the standard native editor from the same release and open `project.godot`.

The game uses the Godot runtime alone. After installation, native play needs no network. Web needs a local or HTTPS host for its first load. Save data on Web belongs to the browser profile and site origin.

## Build and test

```powershell
.\tools\godot.cmd -Action Test
.\tools\godot.cmd -Action DriveTest
.\tools\godot.cmd -Action CampaignTest
foreach ($platform in 'Windows','Web','Android','Linux','macOS') {
    .\tools\godot.cmd -Action Export -Platform $platform
}
.\tools\serve-web.cmd
```

The last command serves the Web build at `http://localhost:8060/`. Stop it with Ctrl+C. To start a single export, replace the loop with a command such as `.\tools\godot.cmd -Action Export -Platform Android`. Use the Windows build script for the verified Web export. It configures the service worker to cache the playable build on the first visit.

On Linux or macOS, with the native Godot executable available as `godot`, the equivalent commands are:

```sh
godot --headless --path . --script res://tests/rules_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/drive_test.gd
mkdir -p build/linux
touch build/.gdignore
godot --headless --path . --export-debug Linux build/linux/SwitchbackSignal.x86_64
```

Use the preset and output names from the table below for other targets. Install matching export templates through **Editor > Manage Export Templates** or the portable directory.

| Preset | Output | Requirements |
| --- | --- | --- |
| Windows | `build/windows/SwitchbackSignal.exe` | Windows x86-64 and a compatible GPU. Keep the PCK alongside the EXE. The console companion is useful for logs. |
| Web | `build/web/index.html` | WebAssembly, WebGL 2, and a local or HTTPS origin. Serve the entire output folder. This preset uses a single thread and includes a service worker. |
| Android | `build/android/SwitchbackSignal.apk` | Android SDK Build Tools and JDK configured under **Editor Settings > Export > Android**. On this host those paths are `common/android-sdk` and `common/jdk`. Godot recommends JDK 17 for the widest compatibility. This debug preset uses the prebuilt template and exports ARM64 and x86-64. Test installation with ADB on a device or emulator. |
| Linux | `build/linux/SwitchbackSignal.x86_64` | Linux x86-64 with compatible graphics drivers. Keep the PCK alongside the binary. Run `chmod +x SwitchbackSignal.x86_64` after extracting if needed. |
| macOS | `build/macos/SwitchbackSignal.zip` | Unzip the application on a Mac. This debug export is unsigned. Public distribution requires an appropriate signing identity, notarization, and testing on macOS. |

The shared Gradle installation is available for other projects. This game's prebuilt Android template export does not invoke Gradle. A release Android build requires a game-specific signing key and store configuration.

See the [campaign and medal targets](docs/CAMPAIGN.md), [controls and architecture](docs/DESIGN.md), [verification and limits](docs/VERIFICATION.md), [asset credits](ASSETS.md), and [engine notices](GODOT-LICENSES.txt).
