# Test the generated UTF-8 startup line, without ever requesting UAC or touching real tasks.
[CmdletBinding()]
param([switch]$LiveDownload)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$dir = if ($LiveDownload) { Join-Path $root 'store' } else { $dist }
$lines = @(Get-Content -LiteralPath (Join-Path $dir 'printscreen-snip.txt') -Encoding UTF8 | Where-Object { $_ -and !$_.StartsWith('#') })
if ($lines.Count -ne 1 -or $lines[0] -notmatch '^startup PrintScreenSnip = "([^"]+)" -NoLogo -NoProfile -NonInteractive -Command "([^"%]+)"$') { throw 'Bad startup line' }
$code = $Matches[2]
$null = [scriptblock]::Create($code)
$box = Join-Path ([IO.Path]::GetTempPath()) ('WinRust bootstrap test ' + [guid]::NewGuid())
$null = [IO.Directory]::CreateDirectory($box)
function ReplaceOnce($text,$pattern,$replacement) {
    $rx = [regex]$pattern
    if ($rx.Matches($text).Count -ne 1) { throw "Expected exactly one: $pattern" }
    return $rx.Replace($text,[System.Text.RegularExpressions.MatchEvaluator]{param($m) $replacement})
}
function Check($case,$command,$expect,$reject) {
    $script = [scriptblock]::Create($command)
    $trace = [Collections.Generic.List[string]]::new()
    $failed = $false
    try { & $script } catch { if (!$reject -or ($_.Exception.Message -notmatch 'SHA-256 mismatch' -and $_.Exception.NativeErrorCode -ne 1223)) { throw }; $failed = $true }
    if ($failed -ne $reject -or ($trace -join ',') -ne $expect) { throw "Unexpected result: $case ($trace)" }
    if (Get-ChildItem -LiteralPath $box -Filter '*Setup.exe') { throw 'Temporary file not deleted' }
    Write-Host "PASS: $case"
}
try {
    $setup = Join-Path $dist 'PrintScreenSnipSetup.exe'
    $helper = Join-Path $dist 'PrintScreenSnip.exe'
    $hash = (Get-FileHash -LiteralPath $helper).Hash.ToLowerInvariant()
    $setupHash = (Get-FileHash -LiteralPath $setup).Hash.ToLowerInvariant()
    $probe = [Diagnostics.Process]::Start($setup, "--check $hash")
    if (!$probe.WaitForExit(7000) -or $probe.ExitCode -ne 0) { throw 'Embedded helper differs from the release helper' }
    if (!$LiveDownload -and (!$code.Contains($hash) -or !$code.Contains($setupHash))) { throw 'Wrong release pins' }
    if ($code -notmatch 'https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/download/v[0-9.]+/PrintScreenSnipSetup.exe' -or !$code.Contains('-Verb RunAs') -or !$code.Contains('UAC')) { throw 'Missing user consent or repository pin' }
    $code = ReplaceOnce $code 'function Ask \{ .*? \}; function Report' 'function Ask { $trace.Add(''ask''); return $true }; function Report'
    $code = ReplaceOnce $code 'function Report\(\$reason\) \{ .*? \}; function Install' 'function Report($reason) { throw $reason }; function Install'
    $code = ReplaceOnce $code 'function StartListener \{ .*? \}; try \{ if \(!\[IO.File\]' 'function StartListener { $trace.Add(''start'') }; try { if (![IO.File]'
    $code = ReplaceOnce $code 'Start-Process -FilePath \$tmp -Verb RunAs [^;]+;' 'SimulateUac;'
    $code = ReplaceOnce $code '\$exe = Join-Path [^;]+;' '$exe = $target;'
    $code = $code.Replace('[IO.Path]::GetTempPath()', '$box')
    if ($code -match 'Start-Process|Schedule.Service|MessageBox|exit [02]') {throw 'Unsafe test substitution'}
    $code = $code.Replace('exit 1','throw')
    $target = Join-Path $box 'test.bin'
    if ($LiveDownload) {
        $code = $code.Replace('Invoke-WebRequest ', '$trace.Add(''fetch''); Invoke-WebRequest ')
    } else {
        $code = ReplaceOnce $code 'Invoke-WebRequest [^;]+;' '$trace.Add(''fetch''); [IO.File]::Copy($setup,$tmp);'
    }
    function SimulateUac {
        $trace.Add('uac')
        if ($allow) { [IO.File]::Copy($helper,$target) }
        return [pscustomobject]@{ExitCode=[int](!$allow)}
    }
    $allow = $false
    Check 'decline: no network' ($code.Replace('return $true','return $false')) 'ask' $false
    if ($LiveDownload) {
        Check 'real GitHub download and pinned installer digest; no execution' $code 'ask,fetch,uac' $false
    } else {
        Check 'corrupted installer blocked before UAC' ($code.Replace($setupHash,('0'*64))) 'ask,fetch' $true
        Check 'setup cancelled' $code 'ask,fetch,uac' $false
        Check 'UAC denied' ($code.Replace('SimulateUac;', 'throw [ComponentModel.Win32Exception]::new(1223);')) 'ask,fetch' $true
        $allow = $true
        Check 'first install' $code 'ask,fetch,uac,start' $false
        Check 'next login: no download or UAC' $code 'start' $false
        [IO.File]::WriteAllText($target, 'changed')
        Check 'modified helper blocked' $code '' $true
    }
} finally { Remove-Item -LiteralPath $box -Recurse -Force }
