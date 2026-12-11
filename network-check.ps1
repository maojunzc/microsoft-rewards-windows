param(
    [switch]$Apply,
    [switch]$Revert
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$backupFile = Join-Path $root 'network-fix-backup.json'
$regPath = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters'
$targets = @('rewards.bing.com', 'login.live.com')

function Line($msg, $color = 'Gray') { Write-Host $msg -ForegroundColor $color }
function Step($msg) { Write-Host "[net] $msg" -ForegroundColor Cyan }
function Bad($msg) { Write-Host "[net] $msg" -ForegroundColor Red }
function Good($msg) { Write-Host "[net] $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "[net] $msg" -ForegroundColor Yellow }

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-RegValue {
    if (-not (Test-Path $regPath)) { return $null }
    $v = Get-ItemProperty -Path $regPath -Name DisabledComponents -ErrorAction SilentlyContinue
    if ($null -eq $v) { return $null }
    return [int]$v.DisabledComponents
}

function Test-Tcp($address, $port, $timeoutMs = 3000) {
    $ip = $null
    if (-not [System.Net.IPAddress]::TryParse($address, [ref]$ip)) { return $false }
    $client = New-Object System.Net.Sockets.TcpClient($ip.AddressFamily)
    try {
        $task = $client.ConnectAsync($ip, $port)
        if ($task.Wait($timeoutMs) -and $client.Connected) { return $true }
        return $false
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

function Resolve-Addresses($name, $type) {
    try {
        return @(Resolve-DnsName -Name $name -Type $type -ErrorAction Stop |
            Where-Object { $_.IPAddress } | Select-Object -ExpandProperty IPAddress)
    } catch {
        return @()
    }
}

Write-Host ''
Line '============================================================' 'DarkCyan'
Line '  Microsoft Rewards - IPv6 / 网络诊断' 'DarkCyan'
Line '============================================================' 'DarkCyan'
Write-Host ''

# ---------- 回退模式 ----------
if ($Revert) {
    if (-not (Test-Admin)) {
        Step '需要管理员权限才能还原注册表，正在提权 ...'
        Start-Process powershell -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Revert')
        exit 0
    }
    $prev = $null
    if (Test-Path $backupFile) {
        try { $prev = (Get-Content $backupFile -Raw | ConvertFrom-Json).disabledComponents } catch { $prev = $null }
    }
    if ($null -eq $prev) {
        Remove-ItemProperty -Path $regPath -Name DisabledComponents -ErrorAction SilentlyContinue
        Good '已移除 DisabledComponents（恢复 Windows 默认：IPv6 优先）'
    } else {
        New-ItemProperty -Path $regPath -Name DisabledComponents -Value ([int]$prev) -PropertyType DWord -Force | Out-Null
        Good "已恢复为原值 DisabledComponents=$prev"
    }
    Step '需要重启电脑后生效'
    Start-Sleep -Seconds 1
    exit 0
}

# ---------- 1. 本机 IPv6 状态 ----------
Step '检查本机 IPv6 配置 ...'
$globalV6 = @(Get-NetIPAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue |
    Where-Object {
        $_.AddressState -eq 'Preferred' -and
        -not $_.IPAddress.StartsWith('fe80') -and
        $_.IPAddress -ne '::1'
    } | Select-Object -ExpandProperty IPAddress)
$v6Route = @(Get-NetRoute -AddressFamily IPv6 -ErrorAction SilentlyContinue |
    Where-Object { $_.DestinationPrefix -eq '::/0' -and $_.NextHop -ne '::' })
$dc = Get-RegValue

Line ("  全局 IPv6 地址 : " + $(if ($globalV6.Count) { $globalV6 -join ', ' } else { '无' }))
Line ("  IPv6 默认路由  : " + $(if ($v6Route.Count) { "$($v6Route[0].NextHop) via $($v6Route[0].InterfaceAlias)" } else { '无' }))
Line ("  DisabledComponents : " + $(if ($null -eq $dc) { '未设置（Windows 默认：IPv6 优先）' } else { "0x{0:X}" -f $dc }))
Write-Host ''

# ---------- 2. 解析与连通性 ----------
$v6ok = 0; $v6fail = 0; $v4ok = 0
foreach ($name in $targets) {
    $aaaa = Resolve-Addresses $name 'AAAA'
    $a = Resolve-Addresses $name 'A'
    Line ("  $name : AAAA $($aaaa.Count) 条 / A $($a.Count) 条")

    foreach ($ip in ($aaaa | Select-Object -First 2)) {
        if (Test-Tcp $ip 443) { $v6ok++; Good "    [IPv6 通 ] ${ip}:443" }
        else { $v6fail++; Bad  "    [IPv6 失败] ${ip}:443" }
    }
    foreach ($ip in ($a | Select-Object -First 2)) {
        if (Test-Tcp $ip 443) { $v4ok++; Good "    [IPv4 通 ] ${ip}:443" }
        else { Bad "    [IPv4 失败] ${ip}:443" }
    }
}
Write-Host ''

# ---------- 3. 结论 ----------
$hasV6 = ($globalV6.Count -gt 0) -and ($v6Route.Count -gt 0)
$v6Broken = ($v6fail -gt 0) -and ($v6ok -eq 0)

if (-not $hasV6) {
    Good '结论：本机没有可用的 IPv6 出口（无全局地址或无默认路由）。'
    Line '      浏览器会直接回落 IPv4，不存在“连不上”的问题，无需处理。' 'Gray'
    if ($v4ok -eq 0) {
        Warn '      但 IPv4 也连不上微软域名，请检查代理 / 防火墙 / hosts。'
    }
    Write-Host ''
    exit 0
}

if (-not $v6Broken) {
    if ($v6ok -gt 0) {
        Good '结论：IPv6 到微软的 443 端口可用，无需处理。'
    } else {
        Warn '结论：未能完成 IPv6 连通性判断（未解析到 AAAA 或被安全软件拦截）。'
    }
    Write-Host ''
    exit 0
}

if ($v4ok -eq 0) {
    Warn '结论：IPv6 与 IPv4 都无法连接微软域名，属于整体网络问题，不是 IPv6 优先级问题。'
    Line '      请先检查代理、防火墙或 hosts 设置，再重新运行本工具。' 'Gray'
    Write-Host ''
    exit 0
}

Bad '结论：检测到“IPv6 半通”——本机有 IPv6 出口，但到微软的 IPv6 连接全部失败（IPv4 正常）。'
Line '      这就是浏览器打开 rewards.bing.com 卡住/白屏的原因：它会先尝试 IPv6 并等待超时。'
Write-Host ''
Line '  推荐处理：把 Windows 改为“优先 IPv4”（保留 IPv6，可随时还原）。' 'White'
Line '  注册表位置：HKLM\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters\DisabledComponents = 0x20' 'DarkGray'
Write-Host ''

if ($Apply) {
    $answer = 'Y'
} else {
    $answer = Read-Host '  是否立即修改（需要管理员权限，改完需重启生效）？[y/N]'
}
if ($answer -notmatch '^[Yy]') {
    Warn '已取消，未做任何修改。'
    Write-Host ''
    exit 0
}

if (-not (Test-Admin)) {
    Step '正在申请管理员权限 ...'
    Start-Process powershell -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Apply')
    exit 0
}

try {
    $state = @{
        disabledComponents = $dc
        backedUpAt         = (Get-Date).ToString('s')
    } | ConvertTo-Json
    Set-Content -LiteralPath $backupFile -Value $state -Encoding ASCII

    New-ItemProperty -Path $regPath -Name DisabledComponents -Value 0x20 -PropertyType DWord -Force | Out-Null
    Good '已设置为“优先 IPv4”（DisabledComponents = 0x20）。'
    Step '重启电脑后生效；如需还原，运行：网络诊断.bat -Revert'
} catch {
    Bad "修改失败：$($_.Exception.Message)"
    exit 1
}

Write-Host ''
exit 0
