# Native Snipping Tool · WinRust

[Русский](README.ru.md) · [Latest release](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest) · [Issues](https://github.com/mirsup/WinRust-Native-Snipping-Tool/issues)

Press **Print Screen** (PrtSc) to open the original Windows capture toolbar directly, without starting Explorer. Use Snipping Tool's **Text Actions / text extraction (OCR)** where available. This utility launches the toolbar; it does not take pictures or run OCR itself.

**Tested:** Windows 11 x64 with WinRust 0.8.4. **Windows 10 needs testing.** Snip & Sketch, toolbar features and OCR availability differ by OS and app version. Requires .NET Framework 4.x and a working `ms-screenclip:` handler.

### Before you start

1. In WinRust **Bar settings → Windows and notifications**, turn **Intercept Win+Shift+S / PrtSc** off. This is not the region-capture toggle. The setting affects both keys; this helper binds only PrtSc.
2. Press Win + R, enter `ms-screenclip:` and press Enter. If the toolbar does not appear, repair or update the Windows capture app first.
3. If another utility already owns Print Screen, release its binding. The tested Windows configuration had its own Print Screen snipping switch off.

### What runs

A C# helper registers one non-repeating global hotkey with `RegisterHotKey`. On keypress it invokes `ms-screenclip:` using the Windows shell. It has no keyboard hook, does not read the clipboard and does not change Windows settings. If registration fails, the app exits (Windows error 1409 usually means the key is taken).

## Install — choose one method

### Single-file mod (online, optional)

Save [printscreen-snip.txt](https://raw.githubusercontent.com/mirsup/WinRust-Native-Snipping-Tool/main/store/printscreen-snip.txt) in `%APPDATA%\WinRust\mods\`, then sign out and back in. Do not overwrite an existing mod. This is a proposed catalog entry, not an official WinRust endorsement.

The [PowerShell command](store/bootstrap.ps1) asks before downloading the unsigned **PrintScreenSnip.exe v1.0.0** from GitHub Releases. No is the default. It checks a pinned SHA-256 before installing and before each launch. A matching cached EXE runs offline; an unexpected file is neither run nor replaced. No automatic upgrades. To remove it, delete the mod, close PrintScreenSnip in Task Manager and remove `%LOCALAPPDATA%\WinRust\PrintScreenSnip\PrintScreenSnip.exe` if installed this way. Pinning protects against changed assets, not a malicious mod or publisher.

### Offline mod bundled in the ZIP

1. Download **`WinRust-Native-Snipping-Tool-windows-x64.zip`** and `SHA256SUMS.txt` from [Releases](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest). Compare `Get-FileHash .\WinRust-Native-Snipping-Tool-windows-x64.zip` with the SHA-256 listed for that ZIP. Do not use GitHub's *Source code* archive for installation.
2. Extract the ZIP, review the scripts, and run `./install.ps1` from PowerShell in the extracted folder as your normal Windows user. No administrator access or online installer is required. The EXE is not code-signed.
3. The script copies `PrintScreenSnip.exe` to `%LOCALAPPDATA%\WinRust\PrintScreenSnip\`, installs the [startup mod](mod/printscreen-snip.txt) at `%APPDATA%\WinRust\mods\printscreen-snip.txt` and starts the helper. WinRust's `rs-launcher` starts it on future logins.

**Manual installation:** copy the EXE and mod to those two locations, then run the EXE once. Create the directories if needed. The `.txt` file by itself does not contain, download or compile the executable. `-CompanionOnly` installs only the EXE if you manage the mod separately. `-NoStart` skips the first launch.

**Remove or upgrade:** run `./uninstall.ps1` from the same extracted ZIP before installing another version. Use `-CompanionOnly` again if appropriate. Removing just the mod stops future autostart, not a running helper. The scripts refuse to replace or delete different files. WinRust itself is not patched.

### Optional: Print Screen over elevated windows (offline ZIP, v1.1.0+)

If Print Screen works in ordinary apps but not over an elevated app or WinRust Start, try this separate mode. It does not bypass remote-client input capture or the UAC secure desktop.

1. Remove the previous startup mod and close PrintScreenSnip. Do **not** combine the modes. Verify the release ZIP and review `elevated.ps1`. The unsigned hotkey receiver will run as administrator.
2. In the extracted folder, open **64-bit Windows PowerShell 5.1 as administrator**, using your own account with UAC enabled. Run `./elevated.ps1 -Sha256 EXE_HASH`, replacing `EXE_HASH` with the 64 hex characters for **PrintScreenSnip.exe**, not the ZIP, from that release's `SHA256SUMS.txt`. Add `-WhatIf` to preview.
3. The installer copies verified bytes to a protected per-account folder in Program Files and creates two visible tasks. The receiver runs immediately and at sign-in with highest user privileges (not SYSTEM). Only the second, on-demand task invokes `ms-screenclip:` with **standard rights**. No downloads or stored passwords.
4. To remove both tasks and this copy, run `./elevated.ps1 -Remove` from the same elevated shell. Then reinstall the regular mod if desired. The online mod is a separate standard-user option pinned to v1.0.0.

## Build and verify

On Windows x64 with .NET Framework 4.x, run `./build.ps1` in Windows PowerShell. The result is `build/PrintScreenSnip.exe`. On Windows run `./scripts/package.ps1` then `./scripts/test.ps1` to test the ZIP in a temporary profile without launching the helper. [Actions](https://github.com/mirsup/WinRust-Native-Snipping-Tool/actions) builds on pushes to `main` and on PRs. A `v*` tag publishes the ZIP, EXE and SHA-256 checksums. CI does not test an interactive WinRust session.

Independent companion for [WinRust](https://github.com/Lemxy/WinRust), not an official component. [MIT](LICENSE). Other companions: [Native Clipboard](https://github.com/mirsup/WinRust-Native-Clipboard) · [PWA Icons](https://github.com/mirsup/WinRust-PWA-Icons).
