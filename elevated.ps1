# Optional offline-only installation. No downloads, no self-elevation, no password.
[CmdletBinding(SupportsShouldProcess=$true, DefaultParameterSetName='Install')]
param(
    [Parameter(Mandatory=$true,ParameterSetName='Install')]
    [ValidatePattern('^[a-fA-F0-9]{64}$')][string]$Sha256,
    [Parameter(Mandatory=$true,ParameterSetName='Remove')][switch]$Remove
)
$ErrorActionPreference = 'Stop'
$app = 'PrintScreenSnip'
$user = [Security.Principal.WindowsIdentity]::GetCurrent()
$sid = $user.User.Value
$dir = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) "WinRust-$app-$sid"
$exe = Join-Path $dir "$app.exe"
$logon = "WinRust-$app-$sid"
$plan = [ordered]@{}
$plan["WinRust-PrintScreenSnip-Open-$sid"] = '--snip'
$plan[$logon] = ''
if (!$Remove) {
    $bytes = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "$app.exe"))
    $hash = [Security.Cryptography.SHA256]::Create()
    try { $actual = [BitConverter]::ToString($hash.ComputeHash($bytes)).Replace('-','') }
    finally { $hash.Dispose() }
    if ($actual -ne $Sha256) { throw 'EXE SHA-256 mismatch. Nothing was installed.' }
}
if (![Environment]::Is64BitProcess) { throw 'Use 64-bit Windows PowerShell.' }
$operation = if ($Remove) { 'Remove' } else { 'Install' }
if (!$PSCmdlet.ShouldProcess($exe, "$operation the optional scheduled task(s): $($plan.Keys -join ', ')")) { return }
if (!([Security.Principal.WindowsPrincipal]$user).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Open Windows PowerShell as administrator with the same account. Do not use a different user.'
}
$service = New-Object -ComObject Schedule.Service
$service.Connect()
$folder = $service.GetFolder('\')
if ($Remove) {
    if ((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected link' }
    # Validate all actions before removing anything. Do not touch unrelated tasks/files.
    foreach ($name in $plan.Keys) {
        $d = $folder.GetTask($name).Definition
        if ($d.Actions.Count -ne 1 -or $d.Actions.Item(1).Path -ne $exe -or
            [string]$d.Actions.Item(1).Arguments -ne $plan[$name] -or $d.Principal.RunLevel -ne [int]($name -eq $logon)) {
            throw "Different task found: $name"
        }
    }
    foreach ($name in @($plan.Keys | Sort-Object { $_ -ne $logon })) {
        $task = $folder.GetTask($name)
        $task.Enabled = $false
        if ($task.State -eq 4) { $task.Stop(0) }
        $folder.DeleteTask($name,0)
    }
    Start-Sleep -Milliseconds 500
    Remove-Item -LiteralPath $exe
    if (![IO.Directory]::GetFileSystemEntries($dir).Length) { [IO.Directory]::Delete($dir) }
    return
}
if ((Test-Path -LiteralPath "$env:APPDATA\WinRust\mods\printscreen-snip.txt") -or
    (Get-Process -Name $app -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq [Diagnostics.Process]::GetCurrentProcess().SessionId })) {
    throw 'Uninstall the ordinary startup mod and close its helper before switching modes.'
}
if (Test-Path -LiteralPath $dir) { throw 'Destination already exists. Remove the previous elevated installation first.' }
if (@($folder.GetTasks(1) | Where-Object { $plan.Contains($_.Name) }).Count) { throw 'A task of this name already exists.' }
$acl = New-Object Security.AccessControl.DirectorySecurity
$acl.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;0x1200a9;;;BU)')
$taskAcl = "O:BAG:BAD:P(A;;GA;;;SY)(A;;GA;;;BA)(A;;GRGX;;;$sid)"
$registered = @()
$copied = $false
$null = [IO.Directory]::CreateDirectory($dir, $acl)
try {
    if (((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint) -or !(Get-Acl -LiteralPath $dir).AreAccessRulesProtected) {
        throw 'Expected a protected, non-linked installation directory.'
    }
    $file = [IO.File]::Open($exe, 'CreateNew', 'Write', 'None')
    $copied = $true
    try { $file.Write($bytes,0,$bytes.Length) } finally { $file.Dispose() }
    if ((Get-FileHash -LiteralPath $exe).Hash -ne $Sha256) { throw 'Installed EXE hash mismatch' }
    foreach ($name in $plan.Keys) {
        $high = $name -eq $logon
        $def = $service.NewTask(0)
        $def.RegistrationInfo.Description = if ($high) { "WinRust: $app elevated hotkey listener at sign-in" } else { 'Open the Windows snipping toolbar with normal user privileges on demand' }
        $def.Principal.UserId = $sid
        $def.Principal.LogonType = 3 # interactive token
        $def.Principal.RunLevel = [int]$high
        $def.Settings.MultipleInstances = 2
        $def.Settings.DisallowStartIfOnBatteries = $false
        $def.Settings.StopIfGoingOnBatteries = $false
        $def.Settings.AllowDemandStart = $true
        $def.Settings.Priority = 4
        $def.Settings.ExecutionTimeLimit = if ($high) { 'PT0S' } else { 'PT1M' }
        if ($high) {
            $trigger = $def.Triggers.Create(9)
            $trigger.UserId = $sid
            $trigger.Enabled = $true
        }
        $action = $def.Actions.Create(0)
        $action.Path = $exe
        $action.WorkingDirectory = $dir
        if (!$high) { $action.Arguments = $plan[$name] }
        # Create only; keep the explicit task ACL. No action executes user-controlled paths.
        $registered += $folder.RegisterTaskDefinition($name,$def,18,$sid,$null,3,$taskAcl)
    }
    $null = $folder.GetTask($logon).Run($null)
    Start-Sleep -Seconds 2
    if ($folder.GetTask($logon).State -ne 4) { throw 'Helper did not stay running. Check hotkey conflicts.' }
    Write-Host "Installed for this account: $exe"
} catch {
    $problem = $_
    foreach ($task in $registered) {
        if ($task.State -eq 4) { $task.Stop(0) }
        $folder.DeleteTask($task.Name,0)
    }
    if ($copied) { Remove-Item -LiteralPath $exe -ErrorAction SilentlyContinue }
    if (![IO.Directory]::GetFileSystemEntries($dir).Length) { [IO.Directory]::Delete($dir) }
    throw $problem
}
