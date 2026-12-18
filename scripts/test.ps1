# Smoke-test the release without registering shortcuts or changing the live profile.
$ErrorActionPreference = 'Stop'
$dist = Join-Path (Split-Path -Parent $PSScriptRoot) 'dist'
$box = Join-Path ([IO.Path]::GetTempPath()) ('WinRust test ' + [guid]::NewGuid())
$oldLocal = $env:LOCALAPPDATA
$oldRoaming = $env:APPDATA
try {
    $pkg = Join-Path $box 'extracted'
    $env:LOCALAPPDATA = Join-Path $box 'Local'
    $env:APPDATA = Join-Path $box 'Roaming'
    $zip = Join-Path $dist 'WinRust-Native-Snipping-Tool-windows-x64.zip'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $pkg)
    $binary = Join-Path $pkg 'PrintScreenSnip.exe'
    $data = [IO.File]::ReadAllBytes($binary)
    $pe = [BitConverter]::ToInt32($data,60)
    if ([BitConverter]::ToUInt16($data,0) -ne 0x5a4d -or [BitConverter]::ToUInt32($data,$pe) -ne 0x4550 -or
        [BitConverter]::ToUInt16($data,$pe+4) -ne 0x8664 -or [BitConverter]::ToUInt16($data,$pe+92) -ne 2) { throw 'Not an x64 Windows GUI executable' }
    $admin = Join-Path $pkg 'elevated.ps1'
    & $admin -Sha256 (Get-FileHash -LiteralPath $binary).Hash -WhatIf
    & $admin -Remove -WhatIf
    $rejected = $false
    try { & $admin -Sha256 ('0' * 64) -WhatIf } catch { $rejected = $_.Exception.Message -match 'SHA-256 mismatch' }
    if (!$rejected) { throw 'Elevated mode did not reject an invalid EXE hash' }
    $install = Join-Path $pkg 'install.ps1'
    $uninstall = Join-Path $pkg 'uninstall.ps1'
    $exe = Join-Path $env:LOCALAPPDATA 'WinRust\PrintScreenSnip\PrintScreenSnip.exe'
    $mod = Join-Path $env:APPDATA 'WinRust\mods\printscreen-snip.txt'
    & $install -NoStart -CompanionOnly
    if (!(Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $mod)) { throw 'Companion-only install failed' }
    & $uninstall -CompanionOnly
    & $install -NoStart
    & $install -NoStart
    if ((Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath $binary).Hash) { throw 'EXE changed' }
    $startup = @(Get-Content -LiteralPath $mod | Where-Object { $_ -notmatch '^\s*(#|$)' })
    if ($startup.Count -ne 1 -or $startup[0] -notmatch '^startup [^=]+ = "([^"]+)"$') { throw 'Expected a single startup command' }
    if ([Environment]::ExpandEnvironmentVariables($Matches[1]) -ne $exe) { throw 'Incorrect startup target' }
    $other = Join-Path (Split-Path -Parent $exe) 'user-file.txt'
    [IO.File]::WriteAllText($other, 'keep')
    [IO.File]::WriteAllText($mod, '# customized')
    $blocked = $false
    try { & $install -NoStart } catch { $blocked = $true }
    if (!$blocked -or [IO.File]::ReadAllText($mod) -ne '# customized') { throw 'Overwrote a customized mod' }
    $blocked = $false
    try { & $uninstall } catch { $blocked = $true }
    if (!$blocked -or !(Test-Path -LiteralPath $exe)) { throw 'Unsafe uninstall' }
    Copy-Item -LiteralPath (Join-Path $pkg 'mod\printscreen-snip.txt') -Destination $mod -Force
    & $uninstall
    & $uninstall
    if ((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $mod) -or !(Test-Path -LiteralPath $other)) { throw 'Incorrect cleanup' }
    Write-Host 'PASS: x64 GUI, startup target, install, reinstall, user-file protection and removal.'
} finally {
    $env:LOCALAPPDATA = $oldLocal
    $env:APPDATA = $oldRoaming
    if (Test-Path -LiteralPath $box) { Remove-Item -LiteralPath $box -Recurse -Force }
}
