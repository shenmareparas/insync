# Packaging Syncplay

Start with the [source setup](../README.md#running-from-source). Run all commands from the repository root.

## Windows portable bundle

Publish a self-contained unpackaged WinUI 3 folder and bundle a frozen Syncplay core (`syncplay-core.exe`) built with PyInstaller:

```powershell
# Publish self-contained WinUI 3 app
dotnet publish windows/SyncplayWin/src/SyncplayWin/SyncplayWin.csproj -c Release -r win-x64 --self-contained true -p:Platform=x64 -o dist/SyncplayWin-Portable

# Freeze Python backend into core/syncplay-core.exe (copy syncplay/resources to core/_internal/resources for VLC Lua support)
.\.venv\Scripts\pyinstaller.exe --noconfirm --onedir --console --name syncplay-core --distpath dist/SyncplayWin-Portable/core syncplayClient.py
```

## macOS app bundles

- **Python / Qt bundle (`py2app`):**

  ```bash
  uv run --with setuptools --with py2app python buildPy2app.py py2app
  ```

- **Swift development bundle** — After the [Python setup](../README.md#running-from-source), run `bash macos/build-app.sh` from the repository root, then `open build/Syncplay.app`. The script builds for the current architecture, sets the minimum to macOS 26 and signs the app locally. Keep the checkout and its Python environment in place. Rebuild after moving the checkout.

## Homebrew releases

The repository doubles as a [Homebrew tap](../README.md#homebrew). For a new stable build, set the Git revision in `Formula/insync-player.rb` to the full commit SHA already on master and increase the date-based version (YYYY.MM.DD, with an extra numeric component for same-day releases). Commit the formula to master so users can upgrade.

On a Mac with Xcode 27, run the README install commands, then `brew test insync-player`. Launch from outside the checkout and join a room to check that the Swift client starts the Python bridge. Keep the app inside Homebrew's installation directory because the bridge uses a build-time path. To test current master instead of the pinned version on a clean installation, add `--HEAD` to the install command.

### Prebuilt Apple silicon cask

In GitHub Actions, run **Publish InSync for Mac** from master with a new, increasing numeric version such as `1.7.7.2`. The workflow builds on macOS 26, includes a frozen Python backend, verifies the extracted archive and runs the backend help command. A separate job publishes the ZIP and commits the version and SHA-256 to `Casks/insync-mac.rb`. It needs permission to create releases and push to master. If publishing fails after creating the release, check its assets before retrying with a new version.

The signature is ad hoc. Apple notarization requires Developer ID credentials. For a manual check, install via Homebrew on a clean Apple silicon Mac, open InSync, join a room and verify playback with a compatible player. Confirm that the app works without a source checkout.
