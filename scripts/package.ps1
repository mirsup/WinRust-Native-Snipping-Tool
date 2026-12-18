$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = 'PrintScreenSnip.exe'
$archive = 'WinRust-Native-Snipping-Tool-windows-x64.zip'
$dist = Join-Path $root 'dist'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('wr-pack-' + [guid]::NewGuid())
$null = [IO.Directory]::CreateDirectory($dist)
$null = [IO.Directory]::CreateDirectory((Join-Path $stage 'mod'))
try {
    Copy-Item -LiteralPath (Join-Path $root "build\$exe") -Destination $stage
    Copy-Item -LiteralPath (Join-Path $root "mod\printscreen-snip.txt") -Destination (Join-Path $stage 'mod')
    foreach ($file in 'install.ps1','uninstall.ps1','LICENSE','README.md','README.ru.md','CHANGELOG.md') {
        Copy-Item -LiteralPath (Join-Path $root $file) -Destination $stage
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $dest = Join-Path $dist $archive
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest }
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $dest)
    Copy-Item -LiteralPath (Join-Path $stage $exe) -Destination $dist -Force
    # store-mod.ps1 hashes the ZIP together with the helper, setup and one-file mod.
} finally { Remove-Item -LiteralPath $stage -Recurse -Force }
