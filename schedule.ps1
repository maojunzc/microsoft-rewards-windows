param(
    [string]$Time,
    [int]$JitterMinutes = 0,
    [switch]$Remove,
    [switch]$Status
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$taskName = 'MicrosoftRewards-Daily'
$vbs = Join-Path $root 'scheduler.vbs'

function Show-Task {
    $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-Host '当前状态：尚未创建定时任务' -ForegroundColor Yellow
        return
    }
    $info = $task | Get-ScheduledTaskInfo
    Write-Host '当前定时任务：' -ForegroundColor Cyan
    Write-Host ("  任务名称  ：" + $taskName)
    Write-Host ("  下次运行  ：" + $info.NextRunTime)
    Write-Host ("  上次运行  ：" + $info.LastRunTime + "（结果码 " + $info.LastTaskResult + "）")
}

if ($Remove) {
    $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-Host '没有找到定时任务，无需删除。'
        exit 0
    }
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    Write-Host '已删除定时任务，不会再自动运行。' -ForegroundColor Green
    exit 0
}

Show-Task

if ($Status) { exit 0 }

if (-not $Time) {
    $answer = Read-Host '请输入每天运行时间（24 小时制，如 08:30，直接回车默认 08:00）'
    if ([string]::IsNullOrWhiteSpace($answer)) { $answer = '08:00' }
    $Time = $answer.Trim()
}

if ($Time -notmatch '^([01]?\d|2[0-3]):[0-5]\d$') {
    Write-Host ('时间格式不对：' + $Time + '，请用 HH:mm，例如 08:30') -ForegroundColor Red
    exit 1
}
$Time = ([datetime]::ParseExact($Time, 'H:mm', [System.Globalization.CultureInfo]::InvariantCulture)).ToString('HH:mm')

if (-not (Test-Path -LiteralPath $vbs)) {
    Write-Host '找不到 scheduler.vbs，请在解压目录内运行本脚本。' -ForegroundColor Red
    exit 1
}

if ($JitterMinutes -lt 0 -or $JitterMinutes -gt 120) {
    Write-Host '随机延迟请填 0 到 120 分钟之间。' -ForegroundColor Red
    exit 1
}

$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('//B //Nologo "' + $vbs + '" ' + $JitterMinutes) -WorkingDirectory $root
$trigger = New-ScheduledTaskTrigger -Daily -At $Time
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 4) -MultipleInstances IgnoreNew
$principal = New-ScheduledTaskPrincipal -UserId ($env:USERDOMAIN + '\' + $env:USERNAME) -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description 'Microsoft Rewards daily run (requires the user to be logged on)' -Force | Out-Null

Write-Host ''
if ($JitterMinutes -gt 0) {
    Write-Host ('已创建定时任务：每天 ' + $Time + ' 自动运行，随机延迟 0-' + $JitterMinutes + ' 分钟') -ForegroundColor Green
} else {
    Write-Host ('已创建定时任务：每天 ' + $Time + ' 自动运行') -ForegroundColor Green
}
Write-Host '注意：任务只在当前用户登录 Windows 后执行（浏览器需要桌面环境）。'
Write-Host '运行记录：logs\scheduler.log；脚本日志：logs\run-*.log；积分流水：logs\daily-points.csv'
Write-Host '如需取消，双击 取消定时任务.bat；想改时间，重新运行 设置定时任务.bat 即可覆盖。'
