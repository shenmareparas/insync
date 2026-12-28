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
