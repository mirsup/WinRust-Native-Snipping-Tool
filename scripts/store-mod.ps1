# Build the installer with an embedded copy of this exact helper. Emit one .txt
# file with both hashes pinned, so it can be reviewed without trusting latest.
[CmdletBinding()]
param([string]$Version = $(if ($env:GITHUB_REF_TYPE -eq 'tag') { $env:GITHUB_REF_NAME } else { 'v1.2.0' }))
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') { throw 'Expected a vX.Y.Z release tag' }
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$helper = Join-Path $dist 'PrintScreenSnip.exe'
$setup = Join-Path $dist 'PrintScreenSnipSetup.exe'
$entry = Join-Path $dist 'printscreen-snip.txt'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
Push-Location $root
try {
    & $compiler /nologo /optimize+ /warnaserror+ /target:winexe /platform:x64 /r:System.Windows.Forms.dll /r:Microsoft.CSharp.dll /resource:dist\PrintScreenSnip.exe,helper.exe /out:dist\PrintScreenSnipSetup.exe src\HotkeySetup.cs
    if ($LASTEXITCODE) { throw 'Installer build failed' }
} finally { Pop-Location }
$setupHash = (Get-FileHash -LiteralPath $setup).Hash.ToLowerInvariant()
$exeHash = (Get-FileHash -LiteralPath $helper).Hash.ToLowerInvariant()
$lines = Get-Content -LiteralPath (Join-Path $root 'store\bootstrap.ps1') -Encoding UTF8
$code = ($lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -and !$_.StartsWith('#') }) -join ' '
$code = $code.Replace('__VERSION__', $Version).Replace('__SETUP_SHA256__', $setupHash).Replace('__EXE_SHA256__', $exeHash)
if ($code -match '["%\r\n]' -or $code.Length -gt 7500) { throw 'Unexpected quoting, environment expansion or command length' }
$null = [scriptblock]::Create($code)
$text = @(
    '# WinRust Native Snipping Tool. Save this one file under APPDATA\WinRust\mods.'
    '# IMPORTANT: In WinRust bar settings > Windows and notifications, turn OFF Intercept Win+Shift+S / PrtSc.'
    '# ВАЖНО: WinRust → Настройки панели → Окна и уведомления → выключите «Перехватывать Win+Shift+S / PrtSc».'
    '# First launch asks before downloading the GitHub installer. The Print Screen listener needs administrator rights.'
    '# Removing this mod stops future launches. To uninstall, run PrintScreenSnipSetup.exe as administrator.'
    '# Review: https://github.com/mirsup/WinRust-Native-Snipping-Tool/tree/' + $Version
    ('startup PrintScreenSnip = "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command "' + $code + '"')
) -join "`n"
[IO.File]::WriteAllText($entry, $text + "`n", [Text.UTF8Encoding]::new($false))
$checks = foreach ($item in Get-ChildItem -LiteralPath $dist -File | Where-Object { $_.Name -in 'WinRust-Native-Snipping-Tool-windows-x64.zip','PrintScreenSnip.exe','PrintScreenSnipSetup.exe','printscreen-snip.txt' } | Sort-Object Name) {
    (Get-FileHash -LiteralPath $item.FullName).Hash.ToLowerInvariant() + '  ' + $item.Name
}
if ($checks.Count -ne 4) { throw 'Missing release files' }
[IO.File]::WriteAllText((Join-Path $dist 'SHA256SUMS.txt'), ($checks -join "`n") + "`n", [Text.Encoding]::ASCII)
