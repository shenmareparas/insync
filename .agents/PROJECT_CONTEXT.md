# InSync Project Context

## Overview

InSync is an unofficial fork based on Syncplay (version `1.7.7`, milestone `Yoitsu`, release `120`). It is a Python client/server application with native SwiftUI (macOS) and WinUI 3 (Windows) frontends that synchronizes media playback position, play/pause state, playlists, and text chat across multiple instances of supported media players over the Internet. InSync is not a file-sharing service; each participant plays their own local media file or stream.

- License: Apache License 2.0 (`LICENSE`), with third-party notices in `syncplay/resources/third-party-notices.txt`.
- Upstream project: `https://syncplay.pl/` (not affiliated with or endorsed by Syncplay).
- Branding: UI-facing names and icons use **InSync**; the internal `syncplay/` package and wire protocol stay compatible with upstream.

## Tech Stack & Dependencies

- Language: Python 3 (`python_requires=">=3.4"` in `setup.py`; CI builds target Python 3.8, 3.10, and 3.11).
- Core networking & concurrency (`requirements.txt`):
  - `twisted[tls]>=16.4.0` (event loop, TCP/TLS endpoints, `LineReceiver` protocol, `adbapi`)
  - `certifi>=2018.11.29`, `pem>=21.2.0` (TLS certificate handling)
  - `appnope>=0.1.0` (macOS App Nap prevention)
  - `pypiwin32>=223`, `zope.interface>=4.4.0` (Windows)
- GUI (`requirements_gui.txt`):
  - `PySide2>=5.11.0` (Windows and non-macOS Python < 3.12)
  - `PySide6` (macOS and non-Windows Python >= 3.12)
  - `requests>=2.20.0` (macOS)
- Vendored packages (`syncplay/vendor/`):
  - `Qt.py` — Unified Qt shim across `PySide6`, `PySide2`, `PySide`, `PyQt5`, `PyQt4`
  - `qt5reactor.py` — Integrates Twisted reactor with Qt's event loop
  - `python_mpv_jsonipc/` — JSON IPC wrapper for mpv-based players
  - `darkdetect/` — OS dark mode detection (macOS / Windows)

## Entrypoints

- Client script: `syncplayClient.py` -> `syncplay.ep_client:main` -> `SyncplayClientManager.run()` (`syncplay/clientManager.py`)
- Server script: `syncplayServer.py` -> `syncplay.ep_server:main` (`syncplay/ep_server.py`)
- Package console/GUI entrypoints defined in `setup.py`:
  - `syncplay` -> `syncplay.ep_client:main`
  - `syncplay-server` -> `syncplay.ep_server:main`

## Architecture & Module Map

### 1. Networking & Wire Protocol (`syncplay/protocols.py`)
- `JSONCommandProtocol(LineReceiver)`: Newline-delimited UTF-8 JSON commands (`Hello`, `Set`, `List`, `State`, `Error`, `Chat`, `TLS`).
- `SyncClientProtocol` and `SyncServerProtocol`: Client and server protocol state machines, ping/RTT smoothing (`PingService`), ignore-on-the-fly synchronization guards, and opportunistic `startTLS` negotiation.

### 2. Client Core (`syncplay/client.py`, `syncplay/clientManager.py`)
- `SyncplayClient`: Coordinates protocol updates, player state polling/correction (slowdown, rewind, fast-forward thresholds), room management, readiness, autoplay, and OSD notifications.
- `SyncClientFactory`: Reconnecting client factory.
- `SyncplayUser` / `SyncplayUserlist`: Tracks users, rooms, readiness, and file metadata in the current session.
- `UiManager`: Mediates messages, errors, playlists, and UI updates between `SyncplayClient` and the active UI (`MainWindow` or `ConsoleUI`).
- `SyncplayPlaylist`: Shared playlist synchronization, auto-advance, looping, and watched-item integration.
- `FileSwitchManager`: Scans `mediaSearchDirectories` to auto-switch local files matching room state.

### 3. Server Core (`syncplay/server.py`, `syncplay/ep_server.py`)
- `SyncFactory`: Twisted server `Factory` managing server salt, password, MOTD templates, TLS options, feature advertisements (`getFeatures()`), and room/stats managers.
- `RoomManager` / `PublicRoomManager`: Manages rooms (`Room`, `ControlledRoom`) and `Watcher` instances; supports isolated public rooms, permanent rooms, and SQLite-backed persistence (`RoomDBManager`, `StatsDBManager`, `StatsRecorder`).
- `ep_server.py`: Parses server configuration and binds IPv4/IPv6 `TCP4ServerEndpoint` / `TCP6ServerEndpoint`.

### 4. Media Player Backends (`syncplay/players/`)
- `BasePlayer` / `DummyPlayer` (`basePlayer.py`): Defines the player interface (`askForStatus`, `displayMessage`, `drop`, `run`, `setPaused`, `setPosition`, `setSpeed`, `openFile`, `getDefaultPlayerPathsList`, `isValidPlayerPath`, `getIconPath`, `getExpandedPath`).
- `PlayerFactory` (`playerFactory.py`): Discovers available player classes via `syncplay.players.getAvailablePlayers()` (`syncplay/players/__init__.py`).
- Supported backends:
  - `MpvPlayer` (`mpv.py`) — Uses `python_mpv_jsonipc` JSON IPC
  - `MpvnetPlayer` (`mpvnet.py`) — Subclasses `MpvPlayer`
  - `MementoPlayer` (`memento.py`) — Subclasses `MpvPlayer`
  - `IinaPlayer` (`iina.py`) + `ipc_iina.py` — Subclasses `MpvPlayer` with macOS IINA IPC
  - `VlcPlayer` (`vlc.py`) — Uses `VLCProtocol` / `VLCClientFactory` over TCP socket with `syncplay/resources/lua/intf/syncplay.lua`
  - `MPCHCAPIPlayer` (`mpc.py`) and `MpcBePlayer` (`mpcbe.py`) — Windows MPC-HC / MPC-BE web/API integration
  - `MplayerPlayer` (`mplayer.py`) — Slave-mode process IPC

### 5. UI, Configuration & Watched Tracking
- `syncplay/ui/__init__.py` (`getUi`): Selects `MainWindow` (`syncplay/ui/gui.py`) or `ConsoleUI` (`syncplay/ui/consoleUI.py`), sets `QT_PREFERRED_BINDING` (`PySide6`, `PySide2`, `PySide`, `PyQt5`, `PyQt4`).
- `syncplay/ui/ConfigurationGetter.py`: CLI argument parsing, `.syncplay` / `syncplay.ini` config loading/saving, relative config loading, `qt5reactor.install()`, `appnope.nope()` on macOS, and direct-to-`MainWindow` launch on macOS when `host` and `playerPath` are already configured.
- `syncplay/ui/GuiConfiguration.py`: `ConfigDialog` for host/port/username/room/player/privacy/watched settings, using SF Symbol sidebar icons and macOS-aligned footer buttons on macOS.
- `syncplay/ui/gui.py`: `MainWindow` (with unified macOS toolbar and `Cmd+,` Settings action), `ConsoleInGUI`, `AboutDialog`, `CertificateDialog`, `UserlistItemDelegate`.
- `syncplay/ui/json_bridge.py`: Headless stdio JSON-RPC UI bridge (`JsonBridgeUI`, enabled via `SYNCPLAY_JSON_BRIDGE=1`) for native frontends. Implements the full `UiManager` contract with UTF-8 pipe handling, `showUserList` dict serialization, `syncplay.players.getAvailablePlayers()` discovery (filtering `IinaPlayer` off macOS), `save_config`/`reconnect`, and `connection_state` events.
- `windows/SyncplayWin/`: Native Windows 11 WinUI 3 frontend (.NET 8 + Windows App SDK `1.7.251107005`, `CommunityToolkit.Mvvm`, Mica backdrop, unpackaged with `EnableMsixTooling=true`). Split into:
  - `src/SyncplayWin.Core/` (`net8.0`): Models, `RepoPathResolver` (auto-detects bundled `core\syncplay-core.exe` or falls back to `syncplayClient.py`), `BridgeEventParser`, `SyncplayBridgeService` (forwards non-JSON stdout/stderr and supports `RestartAsync`), `MainViewModel`, `SettingsViewModel`.
  - `src/SyncplayWin/` (`net8.0-windows10.0.19041.0`): `App`, `MainWindow`, `ChatPage`, `PlaylistPage`, `RoomsPage`, `SettingsPage` (left-aligned `MaxWidth="480"` Pivot tabs with live `InfoBar` status updates), `StreamUrlDialog`, `SeekDialog`, `FilePickerHelper`.
  - `tests/SyncplayWin.Tests/` (`net8.0` xUnit): Unit tests for view models, event parsing, server address parsing, and repo resolution.
- `syncplay/watched.py`: Client-side watched episode tracking, `EpisodeFilenameParser`, `WatchedManager`, and `WatchedHistoryImportExportHelper`.

### 6. Localization & Constants
- `syncplay/constants.py`: Default ports (`8999`), sync thresholds, regexes, CLI/chat command aliases, OS-specific defaults via `getValueForOS()`.
- `syncplay/messages.py` + `syncplay/messages_<locale>.py`: Translation dictionaries for `de`, `en`, `es`, `es_ES`, `eo`, `fi`, `fr`, `it`, `pt_PT`, `pt_BR`, `tr`, `ru`, `zh_CN`, `ko`, accessed via `getMessage()`. `getMissingStrings()` checks key parity against `messages_en.py`.
- `syncplay/utils.py`: OS detection (`isWindows`, `isLinux`, `isMacOS`, `isBSD`, `isWindowsConsole`), runtime temp dirs (`getRuntimeDir`), filename/duration comparison, controlled room password helpers, and resource path resolution.

## Native Mac client

The Swift package targets macOS 26 and later. Build with Xcode 27. Paths below are relative to `macos/SyncplayMac/Sources/SyncplayMac/`.

| File | Responsibility |
| --- | --- |
| `SyncplayMacApp.swift` | Shared session delegate, per-window identity, focused menu commands, and deferred app termination |
| `MainWindowView.swift` | Two-column navigation, participants, room status, and unified toolbar |
| `SessionViews.swift` | Chat draft and messages, playlist actions, and searchable rooms |
| `AuxiliaryViews.swift` | Join Room and Open Stream URL sheets |
| `SettingsView.swift` | Connection, Media Player, Playback & Sync, Chat, and Privacy preferences |
| `SyncplayBridge.swift` | Main-actor state, Python process, UTF-8 event stream, and shutdown coordination |

### Playback and window lifetime

The Swift bridge first looks for an executable at `Contents/Resources/core/insync-core` and launches it with `--no-gui`. Otherwise it locates the checkout from the Swift source path and starts `.venv/bin/python syncplayClient.py --no-gui`. Both paths set `SYNCPLAY_JSON_BRIDGE=1`. The local pipe carries newline-delimited JSON. Keep these events separate from the network protocol.

- `connection_state` drives connection status. The core reports `playback_state` when the paused flag changes. The toolbar and Playback menu derive their next action from that flag.
- All session windows share one bridge. Settings does not count as a session window. Closing the last session window or quitting sends one `disconnect` and closes stdin. A reopened window waits for cleanup.
- Python dispatches `client.stop(False)` on the reactor. The client drops its player and flushes watched history. The Mac bridge waits up to five seconds before requesting termination of its own core process.
- `SessionLifecycleTests.swift` launches a temporary shell stand-in. Python tests cover the command handler, client cleanup, and IINA arguments. Verify actual player ownership separately.

## Build, Packaging, Testing & CI

- The [Homebrew formula](../Formula/insync-player.rb) builds a pinned revision under `libexec`. Its private virtual environment must stay alongside the sources.
- The [Mac workflow](../.github/workflows/macos-release.yml) runs from `master` and generates the Apple silicon cask from [its template](../macos/insync-mac.rb.in) after packaging. See the [release instructions](../docs/packaging.md#prebuilt-apple-silicon-cask).

- Run the [Mac setup and tests](../README.md#native-macos-client-swift) from the repository root. SwiftPM builds an executable. A local `build/Syncplay.app` still relies on the checkout and its virtual environment.

- Linux/BSD install: `GNUmakefile` (`make install`, `install-client`, `install-server`, `SINGLE_USER=true` option; `Makefile` delegates to `gmake`).
- Windows native WinUI 3 builds: `windows/SyncplayWin/` (`dotnet publish windows/SyncplayWin/src/SyncplayWin/SyncplayWin.csproj -c Release -r win-x64 --self-contained true -p:Platform=x64 -o dist/SyncplayWin-Portable`, and `-r win-arm64 -p:Platform=ARM64 -o dist/SyncplayWin-Portable-arm64`), paired with a PyInstaller `--onedir` frozen backend at `core/syncplay-core.exe` (bundle `syncplay/resources` into both `core/_internal/resources/` and `core/_internal/syncplay/resources/` so VLC's `syncplay.lua` resolves when frozen). Packaged as `dist/SyncplayWin-Portable-win-x64.zip` and `dist/SyncplayWin-Portable-win-arm64.zip` (note: on an x64 Windows host, PyInstaller produces an x64 `syncplay-core.exe` that runs under Windows 11 on ARM64 emulation).
- The [InSync 1.7.7 release](https://github.com/shenmareparas/insync/releases/tag/v1.7.7) includes portable Windows x64 and ARM64 builds, the refreshed source archive and SHA-256 checksums.
- Automated Tests (`tests/`, `pytest.ini`, `requirements_dev.txt`, `windows/SyncplayWin/tests/`):
  - Headless `pytest` suite (76 tests on Windows) covering `utils.py`, `messages.py`, `watched.py` (normalizing expected history keys with `os.path.normcase()` on Windows), `ConfigurationGetter.py`, `protocols.py` (Twisted `StringTransport`), `server.py`, `client.py`, `json_bridge.py`, and mocked `players/` backends.
  - Run locally via `.venv`: `.\.venv\Scripts\pytest.exe tests/test_json_bridge.py -v` (or `uv run --with-requirements requirements.txt --with-requirements requirements_dev.txt pytest -v`).
  - .NET unit tests: `dotnet test windows/SyncplayWin/tests/SyncplayWin.Tests/SyncplayWin.Tests.csproj`.

## Working Conventions & Constraints

- Use `syncplay.vendor.Qt` for all Qt imports; guard binding-specific behavior with `IsPySide6`, `IsPySide2`, or `IsPySide`.
- Never block the Twisted/Qt event loop; thread callbacks must marshal through `reactor.callFromThread` or Qt signals.
- Keep platform-specific logic behind `syncplay.utils` OS helpers and `constants.getValueForOS()`.
- Maintain wire protocol backward compatibility using `meetsMinVersion` and server `featureList` flags.
- When adding or modifying UI/log strings, update `syncplay/messages_en.py` and verify formatting placeholders and `getMissingStrings()`.
- Formatting: Python is formatted with `ruff format` (excluding `syncplay/vendor/`), and C# (`windows/SyncplayWin/SyncplayWin.sln`) is formatted with `dotnet format`.
- Never modify or reformat `LICENSE` or vendored third-party license files (such as `syncplay/vendor/python_mpv_jsonipc/LICENSE.md`).
- Use **InSync** for user-facing titles and new artwork; do not reuse upstream Syncplay release tags for fork commits.
- Note: Upstream CI and legacy packaging scripts (`.github/workflows/build.yml`, `buildPy2app.py`, `buildPy2exe.py`, `appdmg.py`, `ci/`) were removed in this fork.
- Note: `.agents/` is tracked in this repository; `dist/` and `.venv/` remain untracked/ignored.
