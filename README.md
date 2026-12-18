# Native Snipping Tool · WinRust

[Русский](README.ru.md) · [Download printscreen-snip.txt](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/printscreen-snip.txt) · [Issues](https://github.com/mirsup/WinRust-Native-Snipping-Tool/issues)

Open the original Windows screen capture toolbar with **Print Screen**. Text Actions / text extraction (OCR) depend on your version of Snipping Tool.

**Required:** WinRust → Bar settings → Windows and notifications → turn **Intercept Win+Shift+S / PrtSc** **off**. This is not the region-capture toggle. Check that Win + R → `ms-screenclip:` opens the toolbar. No other app should own Print Screen.

## Install one file

1. Save **[printscreen-snip.txt](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/printscreen-snip.txt)** to `%APPDATA%\WinRust\mods\`. Keep the `.txt` extension. No ZIP, terminal commands or manual hash entry.
2. Sign out and back in. WinRust runs the startup line when `rs-launcher` starts, not when you copy a file. Installing through the store would run it immediately.
3. Review the download prompt. Choose **Yes** and approve Windows UAC for `PrintScreenSnipSetup.exe` using your own account. The unsigned **Print Screen listener runs as administrator** so it can also work with elevated windows such as WinRust Start. Declining cancels installation.

Windows 11 x64 with WinRust 0.8.4: native hotkey behavior tested. Windows 10 **needs testing**. Requires Windows PowerShell 5.1, .NET Framework 4.x and an administrator account with UAC enabled. No guarantee while a remote client captures input or on the UAC secure desktop.

## What gets installed

The [mod command](store/bootstrap.ps1) downloads one version-specific [installer](src/HotkeySetup.cs) from GitHub Releases and checks its pinned SHA-256 **before** requesting elevation. It contains the helper, not a second download. Only the current account is configured. The installer stores the executable under a protected Program Files directory and creates visible, on-demand Task Scheduler entries. No SYSTEM account, saved password, hidden login trigger or changes to WinRust binaries.

WinRust requests the task on each login. The mod checks the installed helper against its second pinned digest first. A valid installation needs no more downloads or UAC prompts. A mismatched file is not replaced or started. Trust the mod source as well as the hash: this is third-party code, not an official WinRust component.

The listener registers only PrtSc through `RegisterHotKey`. A second, standard-user task opens `ms-screenclip:` on demand. The helper does not capture screenshots, handle OCR or read the clipboard.

## Remove or upgrade

Delete the `.txt` to prevent future starts. To stop the helper and remove its tasks and program files, right-click **[PrintScreenSnipSetup.exe](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/PrintScreenSnipSetup.exe)** from your installed release, choose **Run as administrator** and confirm removal. Remove previous versions before upgrading. For the old v1.1.0 elevated installation, use that ZIP’s `./elevated.ps1 -Remove` first. Do not mix startup methods.

<details><summary>Offline package and build instructions</summary>

The [ZIP](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest) remains available for a standard-user installation without downloads or elevation. Use `./install.ps1` and `./uninstall.ps1` from the extracted ZIP as a normal user. This method may not work over elevated windows. It uses `mod/printscreen-snip.txt`, not the online release asset.

Build the listener with `./build.ps1`. In Windows PowerShell run `./scripts/package.ps1`, `./scripts/test.ps1`, `./scripts/store-mod.ps1` and `./scripts/test-store.ps1`. [Actions](https://github.com/mirsup/WinRust-Native-Snipping-Tool/actions) generates the final `.txt` and hashes from each tagged build. `store/printscreen-snip.txt` on main mirrors the published release. CI simulates user interaction and task launch; it does not automate UAC approval.

</details>

[MIT](LICENSE) · [Native Clipboard](https://github.com/mirsup/WinRust-Native-Clipboard) · [PWA Icons](https://github.com/mirsup/WinRust-PWA-Icons)
