# Run from the same extracted ZIP used to install this version.
[CmdletBinding()]
param([switch]$CompanionOnly)
$ErrorActionPreference = 'Stop'
$app = 'PrintScreenSnip'
$modName = 'printscreen-snip.txt'
$target = Join-Path $env:LOCALAPPDATA "WinRust\$app"
$exe = Join-Path $target "$app.exe"
$mod = Join-Path $env:APPDATA "WinRust\mods\$modName"
$files = @(@{ Source = Join-Path $PSScriptRoot "$app.exe"; Destination = $exe })
if (!$CompanionOnly) { $files += @{ Source = Join-Path $PSScriptRoot "mod\$modName"; Destination = $mod } }
foreach ($file in $files) {
    if (Test-Path -LiteralPath $file.Destination) {
        if (!(Test-Path -LiteralPath $file.Source -PathType Leaf) -or
            (Get-FileHash -LiteralPath $file.Source).Hash -ne (Get-FileHash -LiteralPath $file.Destination).Hash) {
            throw "Refusing to remove a different or edited file: $($file.Destination). Use the original ZIP or remove it manually."
        }
    }
}
$session = (Get-Process -Id $PID).SessionId
$running = @(Get-Process -Name $app -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe -and $_.SessionId -eq $session })
if ($running.Count) {
    # Only the exact installed path in this session, not every process of that name.
    $running | Stop-Process -ErrorAction Stop
    foreach ($p in $running) {
        if (!$p.WaitForExit(4000)) { throw 'The helper did not stop. Close it and retry.' }
    }
}
if (!$CompanionOnly -and (Test-Path -LiteralPath $mod)) { Remove-Item -LiteralPath $mod }
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe }
if ((Test-Path -LiteralPath $target -PathType Container) -and ![IO.Directory]::GetFileSystemEntries($target).Length) {
    [IO.Directory]::Delete($target, $false)
}
Write-Host "Removed $app from this user profile."
