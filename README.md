<!-- markdownlint-disable MD033 MD041 -->
<p align="center">
  <img src="syncplay/resources/hicolor/256x256/apps/syncplay.png" width="112" height="112" alt="InSync logo">
</p>

<h1 align="center">InSync</h1>

<p align="center">
  Watch together in your favorite media player.<br>
  When someone pauses, plays, or skips ahead, everyone in the room follows.
</p>

<p align="center">
  <sub>Unofficial fork based on <a href="https://syncplay.pl/">Syncplay</a> (Apache License 2.0). Not affiliated with or endorsed by the Syncplay project.</sub>
</p>

<p align="center">
  <a href="#windows">Windows</a> &middot;
  <a href="#homebrew">Homebrew</a> &middot;
  <a href="#quick-start">Quick start</a> ·
  <a href="#running-from-source">Build from source</a> ·
  <a href="#testing">Testing</a> ·
  <a href="https://syncplay.pl/">Upstream Syncplay</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/chat-dark.png">
    <img src="docs/screenshots/chat-light.png" width="900" alt="InSync on macOS showing room chat, participant readiness, and playback controls">
  </picture>
</p>

<p align="center"><sub>Native macOS client · Chat &amp; Activity · Sample room</sub></p>

## Windows

Download InSync 1.7.7 for Windows 11. Choose [x64 for Intel or AMD](https://github.com/shenmareparas/insync/releases/download/v1.7.7/SyncplayWin-Portable-win-x64.zip) or [ARM64 for Windows on Arm](https://github.com/shenmareparas/insync/releases/download/v1.7.7/SyncplayWin-Portable-win-arm64.zip). The ARM64 interface runs natively and uses Windows emulation for the bundled x64 backend.

1. Extract the entire ZIP into a new folder, such as `%LOCALAPPDATA%\Programs\InSync`.
2. Open **InSync.exe**. Keep the `core` folder beside it. No separate Python or .NET installation is required.
3. Install a supported player such as mpv or VLC, then follow [Quick start](#quick-start).

**Upgrading from SyncplayWin.exe?** Close the old app, extract the new build into a clean folder and pin `InSync.exe` to Start again. The [release notes and checksums](https://github.com/shenmareparas/insync/releases/tag/v1.7.7) cover both portable downloads.

## Homebrew

### Build from source with Homebrew

On macOS 26 or later, install Xcode 27 and select it as the active developer directory. Homebrew builds the native Swift app locally and installs its Python environment. The first install downloads dependencies from PyPI.

```bash
brew tap shenmareparas/insync https://github.com/shenmareparas/insync.git
brew install --formula shenmareparas/insync/insync-player
insync-player
```

Use `insync-player` to launch the app. The Homebrew cask named `insync` belongs to a different product. Install a compatible player separately, for example with `brew install mpv`.

To update after a new formula version is published, run `brew update && brew upgrade insync-player`. To remove the app and its private environment, run `brew uninstall insync-player`.

### Prebuilt Mac app

The first Apple silicon build is pending. Use the source formula above until a [Mac release](https://github.com/shenmareparas/insync/releases) includes `InSync-arm64.zip` and the tap contains `Casks/insync-mac.rb`. You can follow the [release workflow](https://github.com/shenmareparas/insync/actions/workflows/macos-release.yml).

<details>
<summary>Installation after publication (Apple silicon, macOS 26 or later)</summary>

The app includes its Python backend. You only need Homebrew and a compatible media player.

```bash
brew tap shenmareparas/insync https://github.com/shenmareparas/insync.git
brew install --cask shenmareparas/insync/insync-mac
open -a InSync
```

Install a player separately, for example with `brew install mpv`. The app is ad-hoc signed and has not been notarized by Apple. macOS may block first launch. Only approve it in System Settings → Privacy & Security if you trust the release.

Run `brew upgrade --cask insync-mac` to update or `brew uninstall --cask insync-mac` to remove it.

</details>

## Quick start

1. Build or install InSync (or [upstream Syncplay](https://syncplay.pl/download/) for compatible clients) and a compatible player on each computer.
2. Choose a display name. Have everyone join the same server and enter the same room name.
3. Open the same video in each player. Mark yourself ready, then start playback.

**Everyone needs access to the video.** InSync exchanges playback updates and room messages. It does not upload or distribute your media.

Use **mpv**, **IINA** (via `iina-cli`), **VLC**, **MPC-HC**, **MPC-BE**, or **mplayer2**. The Python client runs on macOS, Windows, and Linux. This repository also includes [SwiftUI](macos/SyncplayMac) and [WinUI 3](windows/SyncplayWin) clients.

## Inside a room

| Shared playlist | Settings |
| :---: | :---: |
| [![Shared playlist with the current video highlighted](docs/screenshots/playlist.png)](docs/screenshots/playlist.png) | [![Mac settings with profile and server controls](docs/screenshots/settings.png)](docs/screenshots/settings.png) |

- **Playback sync** keeps players aligned and corrects drift as you watch.
- **Readiness and chat** let you check who is ready and coordinate breaks without leaving the room.
- **Shared playlists** let everyone follow the same queue. Each viewer still needs access to each item.
- **Server choice** lets you use a public server or [host your own](#self-hosting).

The screenshots show the native Mac client with sample data. Other clients use their own platform controls.

## Running from source

Run commands from the repository root. Use [uv](https://docs.astral.sh/uv/) to create a Python environment. Skip `uv venv` if you already have a project `.venv`.

```bash
uv venv
uv pip install -r requirements.txt -r requirements_gui.txt
```

### Python desktop client

```bash
uv run python syncplayClient.py
```

### Native macOS Client (Swift)

Use **macOS 26 or later** and Xcode 27 for the macOS 27 SDK. The app starts the Python core using this checkout’s `.venv/bin/python`. Keep the checkout and environment available after building.

```bash
swift build --package-path macos/SyncplayMac -c release
swift run --package-path macos/SyncplayMac -c release SyncplayMac
```

The toolbar’s Play/Pause button follows the player’s reported state. All session windows share one player. Closing the last session window or pressing ⌘Q asks the core to disconnect and close its player.

<details>
<summary>Mac keyboard shortcuts</summary>

| Action | Shortcut |
| --- | --- |
| Chat, shared playlist, rooms | ⌘1, ⌘2, ⌘3 |
| Open media or stream URL | ⌘O, ⌘U |
| Join a room or toggle readiness | ⌘J, ⌘R |
| Play or pause | ⌥⌘P |
| Add media to the playlist | ⇧⌘O |
| Settings | ⌘, |

</details>

### Native Windows client (WinUI 3)

Use the .NET 8 SDK on Windows 10 or 11. The example targets x64.

```powershell
dotnet build windows/SyncplayWin/src/SyncplayWin/SyncplayWin.csproj -c Debug -p:Platform=x64
```

See [Packaging](docs/packaging.md) for the portable Windows bundle and macOS app bundles.

## Self-hosting

For a server-only installation, create a virtual environment and install `requirements.txt`. The server does not need a desktop player.

```bash
uv pip install -r requirements.txt
uv run python syncplayServer.py --help
uv run python syncplayServer.py
```

Share the server address and room name with your group. See the [server manual](docs/syncplay-server.1) for configuration options.

## Testing

Run the Python suite after installing the development dependencies.

```bash
uv pip install -r requirements_dev.txt
uv run python -m pytest -q
```

Run the relevant native suite on its target platform.

```bash
# macOS
swift test --package-path macos/SyncplayMac
```

```powershell
# Windows
dotnet test windows/SyncplayWin/tests/SyncplayWin.Tests/SyncplayWin.Tests.csproj
```

The Mac lifecycle tests use a temporary stand-in for the core. For a live check, open an independent video before starting InSync. Close the last session window and verify that only the session video closes. Repeat with ⌘Q.

## Contributing

For a bug report, include your OS, client, player version, and steps to reproduce the issue. For a pull request, describe the behavior change, list the tests you ran, and include screenshots for visible changes. Remove private room names and file paths from logs and screenshots.

## License

InSync is an unofficial fork based on [Syncplay](https://syncplay.pl/). This repository and all files included in it (unless stated otherwise in the file header) are licensed under the [Apache License, Version 2.0](https://www.apache.org/licenses/LICENSE-2.0.html). See [LICENSE](LICENSE) for details and [third-party-notices.txt](syncplay/resources/third-party-notices.txt) for third-party attributions.

Notable modifications in this fork compared to upstream Syncplay:

- UI-facing rebrand to **InSync** with custom app icons (`syncplay/resources/`, `windows/SyncplayWin/src/SyncplayWin/Assets/`).
- Added native SwiftUI macOS frontend (`macos/SyncplayMac/`), native WinUI 3 Windows frontend (`windows/SyncplayWin/`), and stdio JSON bridge (`syncplay/ui/json_bridge.py`).
- Added headless `pytest` test suite (`tests/`).
- Removed upstream CI/packaging scripts (`.github/workflows/build.yml`, `buildPy2app.py`, `buildPy2exe.py`, `appdmg.py`, `ci/`).

The "Syncplay" name and original logos are not licensed under Apache 2.0 (Section 6). This fork is not affiliated with or endorsed by the Syncplay project.
