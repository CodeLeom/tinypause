# Building a macOS installer

From the repository root on a Mac with current Xcode tools, run `bash Package.command`. This builds a universal app and writes an unsigned test installer and SHA-256 checksum to dist/. It does not install or launch the app. For a cloud test build, manually run **Build test installer** in GitHub Actions and download the artifact. The workflow never publishes a release.

## Public release

Use a Mac with Developer ID Application and Developer ID Installer identities in Keychain and a saved notarytool profile. Keep keys and credentials outside the repository. Set all three values in the same shell, substituting your identities and profile.

```bash
export APP_SIGN_ID="Developer ID Application: Your Name (TEAMID)"
export INSTALLER_SIGN_ID="Developer ID Installer: Your Name (TEAMID)"
export NOTARY_PROFILE="TinyPause"
bash Package.command
```

This mode signs the app and package, submits the installer to Apple for notarization, staples the ticket and verifies it. Only share the signed package after checking the result on a clean Mac. Test permissions, 15-second timeout, both unlock methods, sleep recovery, full-screen playback and uninstall. Attach the .pkg and matching .sha256 file to the release. Keep unsigned builds for development.

[Apple distribution guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)

## App icon

Both installers copy Assets/TinyPause.icns before signing. After replacing the square 1024 px PNG, run `bash Assets/Rebuild.command` on macOS and commit both icon files.
