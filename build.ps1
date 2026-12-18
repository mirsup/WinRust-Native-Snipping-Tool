$ErrorActionPreference = 'Stop'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (!(Test-Path -LiteralPath $compiler)) { throw 'The x64 .NET Framework C# compiler is required.' }
$null = [IO.Directory]::CreateDirectory((Join-Path $PSScriptRoot 'build'))
Push-Location $PSScriptRoot
try {
    & $compiler /nologo /optimize+ /warnaserror+ /target:winexe /platform:x64 /r:System.Windows.Forms.dll /r:Microsoft.CSharp.dll /out:build\PrintScreenSnip.exe src\PrintScreenSnip.cs
    if ($LASTEXITCODE -ne 0) { throw "csc exited with $LASTEXITCODE" }
} finally { Pop-Location }
