param(
    [switch]$Force,
    [string]$Repo = 'maojunzc/microsoft-rewards-windows'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

function Step($msg) { Write-Host "[update] $msg" -ForegroundColor Cyan }
function Warn($msg) { Write-Host "[update] $msg" -ForegroundColor Yellow }

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $headers = @{ 'User-Agent' = 'microsoft-rewards-windows-updater' }
    $stateFile = Join-Path $root 'update-state.json'

    # 1. 读取远端最新版本：优先最新 Release 的 tag，没有 Release 时回退到 main 最新提交
    $tag = $null
    try {
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $headers -TimeoutSec 30
        $tag = $rel.tag_name
    } catch {
        Warn '未读取到 Release 标签，改用 main 分支最新提交'
    }

    if ($tag) {
        $zipUrl = "https://codeload.github.com/$Repo/zip/refs/tags/$tag"
        $remoteKey = $tag
    } else {
        $commit = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/commits/main" -Headers $headers -TimeoutSec 30
        $zipUrl = "https://codeload.github.com/$Repo/zip/$($commit.sha)"
        $remoteKey = $commit.sha
    }

    # 2. 对比本地记录
    $localKey = $null
    if (Test-Path $stateFile) {
        try { $localKey = (Get-Content $stateFile -Raw | ConvertFrom-Json).key } catch { $localKey = $null }
    }
    if (-not $localKey) {
        $pkgVersion = (Get-Content (Join-Path $root 'package.json') -Raw | ConvertFrom-Json).version
        $localKey = "package-$pkgVersion"
    }

    if ($localKey -eq $remoteKey -and -not $Force) {
        Step "已是最新版本（$remoteKey），无需更新"
        Step '如需强制重新同步，运行：更新.bat -Force'
        exit 0
    }

    Step "本地版本：$localKey"
    Step "远端版本：$remoteKey"

    # 3. 下载源码包（只含代码，约 1-2 MB，不含浏览器与运行时）
    $tmp = Join-Path $env:TEMP ("mw-update-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $zipPath = Join-Path $tmp 'update.zip'

    Step '下载最新代码 ...'
    Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing -TimeoutSec 300
    Expand-Archive -LiteralPath $zipPath -DestinationPath $tmp -Force

    $srcDir = Get-ChildItem -LiteralPath $tmp -Directory | Where-Object { $_.Name -like 'microsoft-rewards-windows-*' } | Select-Object -First 1
    if (-not $srcDir) { throw '压缩包结构异常：找不到源码目录' }

    # 4. 覆盖代码文件；保留 .env / config.json / sessions / node / browsers / node_modules
    $items = @(
        'src', 'scripts', 'docs',
        'package.json', 'package-lock.json', 'tsconfig.json', 'tsconfig.control-api.json',
        'config.example.json', 'env.example',
        'README.md', 'README.upstream.md', 'LICENSE',
        '一键启动.bat', '更新.bat', 'update.ps1',
        '网络诊断.bat', 'network-check.ps1',
        '设置定时任务.bat', '取消定时任务.bat', 'schedule.ps1', 'scheduler.vbs',
        '.prettierrc', '.prettierignore', 'eslint.config.mjs', '.gitignore', '.gitattributes'
    )

    foreach ($item in $items) {
        $from = Join-Path $srcDir.FullName $item
        if (-not (Test-Path -LiteralPath $from)) { continue }
        $to = Join-Path $root $item
        if (Test-Path -LiteralPath $from -PathType Container) {
            robocopy $from $to /E /NFL /NDL /NJH /NJS /NP | Out-Null
            if ($LASTEXITCODE -ge 8) { throw "复制目录失败：$item" }
        } else {
            Copy-Item -LiteralPath $from -Destination $to -Force
        }
        Step "已更新 $item"
    }

    # 5. 解析运行时（便携 Node 优先，其次系统 Node）
    $node = Join-Path $root 'node\node.exe'
    if (-not (Test-Path $node)) { $node = 'node' }
    $npm = Join-Path $root 'node\npm.cmd'
    if (-not (Test-Path $npm)) { $npm = 'npm' }

    Step '同步 npm 依赖 ...'
    & $npm ci --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw 'npm ci 失败，请检查网络或代理设置' }

    # 6. 重新编译
    Step '重新编译 TypeScript ...'
    $distDir = Join-Path $root 'dist'
    if (Test-Path -LiteralPath $distDir) { Remove-Item -LiteralPath $distDir -Recurse -Force }

    & $node (Join-Path $root 'node_modules\typescript\bin\tsc') -p (Join-Path $root 'tsconfig.json')
    if ($LASTEXITCODE -ne 0) { throw 'TypeScript 编译失败' }

    & $node (Join-Path $root 'scripts\main\copyAssets.js')
    if ($LASTEXITCODE -ne 0) { throw '资源文件拷贝失败' }

    # 6.5 版本自检：确保编译产物能解析带注释的 config.json，避免把代码降级成旧版
    $loadJs = Join-Path $root 'dist\config\Load.js'
    if (Test-Path -LiteralPath $loadJs) {
        if (-not (Select-String -Path $loadJs -Pattern 'parseJsonc' -Quiet)) {
            throw '更新源版本过旧（不支持 config.json 注释），已中止更新。请重新下载最新离线包'
        }
    }

    $configSync = Join-Path $root 'dist\config\ConfigSync.js'
    if (Test-Path -LiteralPath $configSync) {
        Step '补齐 config.json 新增字段 ...'
        & $node $configSync sync --patch | Out-Null
    }

    # 7. 记录版本
    $state = @{
        key       = $remoteKey
        updatedAt = (Get-Date).ToString('s')
        source    = $zipUrl
    } | ConvertTo-Json
    Set-Content -LiteralPath $stateFile -Value $state -Encoding ASCII

    try { Remove-Item -LiteralPath $tmp -Recurse -Force } catch { }

    Write-Host ''
    Step "更新完成：$localKey -> $remoteKey"
    Step '双击「一键启动.bat」即可运行新版本（.env 与 config.json 保持不变）'
    exit 0
} catch {
    Write-Host ''
    Write-Host "[update] 更新失败：$($_.Exception.Message)" -ForegroundColor Red
    Write-Host '[update] 请检查网络连接（大陆网络可能需要代理），或稍后重试。' -ForegroundColor Yellow
    Write-Host '[update] 更新不会影响已保存的账号配置与会话，可放心重试。' -ForegroundColor Yellow
    exit 1
}
