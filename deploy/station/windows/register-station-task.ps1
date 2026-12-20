[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Status')]
    [string]$Action = 'Install',
    [string]$StationHome = (Join-Path $env:LOCALAPPDATA 'Reeve'),
    [string]$BackendPath = (Join-Path $env:LOCALAPPDATA 'Programs\Reeve\bin\reeve.exe'),
    [string]$NodeTokenFile = '',
    [string]$ListenHost = '127.0.0.1',
    [ValidateRange(1, 65535)]
    [int]$Port = 23010,
    [string]$TaskName = 'Reeve Station'
)

$ErrorActionPreference = 'Stop'

function Get-TaskPrincipalName {
    $identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    if ($identity -and $identity.User) {
        return $identity.User.Value
    }
    return $env:USERNAME
}

function Get-StationActionArguments {
    $args = @('serve', '--headless', '--home', "`"$StationHome`"", '--listen', $ListenHost, '--port', $Port)
    if ($NodeTokenFile.Trim()) {
        $args += @('--node-token-file', "`"$NodeTokenFile`"")
    }
    return ($args -join ' ')
}

function Get-StationTask {
    return Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
}

if ($Action -eq 'Status') {
    $task = Get-StationTask
    if (-not $task) {
        [pscustomobject]@{ Installed = $false; TaskName = $TaskName; State = 'NotFound' } | ConvertTo-Json -Compress
        exit 0
    }
    $info = Get-ScheduledTaskInfo -TaskName $TaskName
    [pscustomobject]@{
        Installed = $true
        TaskName = $TaskName
        State = [string]$task.State
        LastRunTime = $info.LastRunTime
        LastTaskResult = $info.LastTaskResult
        Execute = $task.Actions.Execute
        Arguments = $task.Actions.Arguments
    } | ConvertTo-Json -Compress
    exit 0
}

if ($Action -eq 'Uninstall') {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Output "Removed scheduled task '$TaskName'."
    exit 0
}

if (-not (Test-Path -LiteralPath $BackendPath -PathType Leaf)) {
    throw "找不到 Station 后台程序: $BackendPath"
}
if (-not [System.IO.Path]::IsPathRooted($StationHome)) {
    throw "StationHome 必须是绝对路径: $StationHome"
}
New-Item -ItemType Directory -Path $StationHome -Force | Out-Null

$taskAction = New-ScheduledTaskAction `
    -Execute $BackendPath `
    -Argument (Get-StationActionArguments) `
    -WorkingDirectory ([System.IO.Path]::GetDirectoryName($BackendPath))
$taskTrigger = New-ScheduledTaskTrigger -AtStartup -RandomDelay (New-TimeSpan -Seconds 15)
$taskPrincipal = New-ScheduledTaskPrincipal -UserId (Get-TaskPrincipalName) -LogonType S4U -RunLevel Limited
$taskSettings = New-ScheduledTaskSettingsSet `
    -StartWhenAvailable `
    -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $taskAction `
    -Trigger $taskTrigger `
    -Principal $taskPrincipal `
    -Settings $taskSettings `
    -Description 'Reeve Station headless backend. Data and identity remain in the Station Home.' `
    -Force | Out-Null

Write-Output "Installed scheduled task '$TaskName'."
Write-Output "Station Home: $StationHome"
Write-Output "Backend: $BackendPath"
