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
- Follow the [Windows build steps](../../docs/packaging.md#windows-portable-bundle) in clean directories for each architecture. Preserve the existing ZIP names when refreshing 1.7.7 so README links still work.
- Extract each archive and check the architecture and version of `InSync.exe`. Verify `core/syncplay-core.exe --version` and the VLC script under both resource paths. Launch the extracted app on available hardware and report which architectures ran.
- When refreshing an existing release in `shenmareparas/insync`, verify the release ID and tag. Update the matching source ZIP, SHA-256 manifest and changelog. Check the published digests and distinguish the attached source from GitHub's automatic tag archives.
