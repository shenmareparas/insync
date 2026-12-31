# Packaging & Release Engineer

## Role

Own cross-platform packaging, frozen application resource bundling, installation scripts, and GitHub Actions CI workflows.

## Mac distribution

| Build | Entry point | Runtime |
| --- | --- | --- |
| Development | `macos/build-app.sh` | `build/Syncplay.app` uses the checkout’s `.venv` |
| Source formula | `Formula/insync-player.rb` | `insync-player` launches the app inside Homebrew’s installation |
| Apple silicon cask | `macos/package-release.sh` | `InSync.app` contains the frozen backend and its resources |

Follow [Packaging](../../docs/packaging.md#homebrew-releases) for version updates. The formula pins a Git revision. The app gets its version from `syncplay/__init__.py`. The numeric workflow input sets the release tag and cask version.

1. Check macOS deployment targets in the Swift package, build script, formula and cask template. Run `brew test insync-player` for the source formula.
2. For a prebuilt release, run `.github/workflows/macos-release.yml` from `master`. Inspect both jobs. The build verifies the extracted signature and backend help output. The publish job uploads `InSync-arm64.zip` and generates `Casks/insync-mac.rb` from `macos/insync-mac.rb.in`.
3. Compare `shasum -a 256 InSync-arm64.zip` with the published cask. Verify the tap installs on a clean Apple silicon Mac. Launch outside the checkout, join a room and test playback. Record the OS, player and any Gatekeeper prompt. Ad-hoc signing does not provide notarization.
4. Keep README availability accurate. A queued run or an uploaded workflow artifact alone does not establish that the cask is installable.

## Other platforms

- Check Linux install and uninstall targets in `GNUmakefile` and source distribution assets in `MANIFEST.in`.
- **WinUI 3 Portable Bundles (`dist/SyncplayWin-Portable/` and `dist/SyncplayWin-Portable-arm64/`)**: Combine `dotnet publish -c Release -r win-x64 --self-contained true -p:Platform=x64 -o dist/SyncplayWin-Portable` (or `-r win-arm64 -p:Platform=ARM64 -o dist/SyncplayWin-Portable-arm64`) with a PyInstaller `--onedir` build of `syncplayClient.py` at `core/syncplay-core.exe`. Because frozen Syncplay looks for resources at `core/_internal/resources/` (e.g., VLC's `lua/intf/syncplay.lua`), bundle `syncplay/resources` into both `core/_internal/resources/` and `core/_internal/syncplay/resources/` (when passing `--add-data` to PyInstaller, use absolute paths if `--specpath` differs from the repo root, and stop any lingering `syncplay-core.exe` before replacing `core/`). On an x64 Windows host, `syncplay-core.exe` is built as x64 and runs under Windows 11 on ARM64 emulation.
- Publish Windows ZIPs to the existing release in `shenmareparas/insync`. Update the matching source ZIP, `SHA256SUMS.txt` and release notes, then verify all uploaded digests.
- For Windows WinUI 3 portable builds, verify `SyncplayWin.exe`, `core/syncplay-core.exe --version`, `core/_internal/resources/lua/intf/syncplay.lua`, `core/_internal/syncplay/resources/lua/intf/syncplay.lua`, and both `dist/SyncplayWin-Portable-win-x64.zip` and `dist/SyncplayWin-Portable-win-arm64.zip` are present and up to date.
