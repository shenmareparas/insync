# InSync Agents

Read [PROJECT_CONTEXT.md](./PROJECT_CONTEXT.md) first for repository architecture, dependencies, entrypoints, branding rules, and cross-platform constraints.

## Available Agents

| Agent | Focus Area | Primary Files | Definition |
| :--- | :--- | :--- | :--- |
| Sync & Protocol Engineer | Twisted networking, JSON wire protocol, TLS, room & playlist state | `syncplay/protocols.py`, `syncplay/client.py`, `syncplay/server.py`, `syncplay/ep_server.py` | [sync-protocol-engineer.md](./agents/sync-protocol-engineer.md) |
| Player Integration Engineer | Media player backends, IPC/sockets/Lua, path & OSD handling | `syncplay/players/*`, `syncplay/resources/lua/intf/syncplay.lua` | [player-integration-engineer.md](./agents/player-integration-engineer.md) |
| UI & Configuration Engineer | Qt GUI, console UI, JSON bridge, macOS/Windows native frontends, CLI/INI config, watched history, i18n | `syncplay/ui/*`, `macos/SyncplayMac/*`, `windows/SyncplayWin/*`, `syncplay/watched.py`, `syncplay/messages*.py` | [ui-and-config-engineer.md](./agents/ui-and-config-engineer.md) |
| Packaging & Release Engineer | Windows/macOS/Linux builds, WinUI 3 portable bundle, installers | `windows/SyncplayWin/*`, `setup.py`, `GNUmakefile` | [packaging-and-release-engineer.md](./agents/packaging-and-release-engineer.md) |
| Code Reviewer | Cross-platform correctness, Qt/Twisted safety, protocol & i18n checks | Python, native clients, tests, and CI | [code-reviewer.md](./agents/code-reviewer.md) |

## Native Mac work

Start with the [Mac client map](PROJECT_CONTEXT.md#native-mac-client) and the [source setup](../README.md#native-macos-client-swift). The SwiftUI app and the Python/Qt client have different views and packaging paths.

- For menus, windows, chat, and preferences, use the UI & Configuration guide.
- For player ownership or shutdown, also check the Player Integration guide. Test the Swift lifecycle and the Python disconnect handler together.
- For Mac releases, follow the [packaging guide](agents/packaging-and-release-engineer.md). Distinguish the local Swift build, the Homebrew source formula and the downloadable cask. Check the release asset and tap before advertising a download.

## Routing Guidance

- Protocol, reconnection, TLS, room permissions, or sync-drift bugs -> **Sync & Protocol Engineer**
- Player launch, seek/pause/speed sync, OSD rendering, or socket/pipe issues -> **Player Integration Engineer**
- Qt dialogs, WinUI 3 / SwiftUI views, JSON bridge events, dark mode, settings persistence, watched tracking, or translations -> **UI & Configuration Engineer**
- Packaging scripts, frozen app resource bundling, or CI build failures -> **Packaging & Release Engineer**
- Pre-merge validation across OSes, Qt bindings, and backward compatibility -> **Code Reviewer**

## Fork & Branding Rules

- User-facing branding uses **InSync** with custom icons in `syncplay/resources/` and `windows/SyncplayWin/src/SyncplayWin/Assets/`.
- Use `InSync.exe` for Windows launches and InSync for shortcuts and the installation folder. Preserve the `SyncplayWin` namespace and the bundled `core/syncplay-core.exe` path.
- Internal Python package (`syncplay/`), Swift/C# target names, and wire protocol remain compatible with upstream Syncplay.
- Never modify or reformat `LICENSE` or vendored third-party license files (e.g. `syncplay/vendor/python_mpv_jsonipc/LICENSE.md`).
- Do not reuse upstream Syncplay release tags (e.g. `v1.7.5`) for fork commits.
