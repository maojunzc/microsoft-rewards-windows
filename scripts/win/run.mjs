#!/usr/bin/env node
// 启动包装器：转发脚本输出、保存运行日志、生成汇总（任务状态 / 异常 / 每日积分）
// 用法：
//   node scripts/win/run.mjs                # 正常运行（等价于 node dist/index.js）
//   node scripts/win/run.mjs --summarize logs/run-xxxx.log   # 只为历史日志重新生成汇总
import { spawn } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const logsDir = path.join(root, 'logs')
const csvPath = path.join(logsDir, 'daily-points.csv')
const statePath = path.join(logsDir, 'last-result.txt')

const STATUS_TEXT = {
    completed: '全部完成',
    partial: '部分失败',
    failed: '失败',
    skipped: '已跳过',
    cancelled: '已取消',
    interrupted: '被中断',
    unknown: '未能识别'
}

function pad(value) {
    return String(value).padStart(2, '0')
}

function nowParts(date = new Date()) {
    return {
        date: `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`,
        time: `${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`,
        compact: `${date.getFullYear()}${pad(date.getMonth() + 1)}${pad(date.getDate())}-${pad(date.getHours())}${pad(date.getMinutes())}${pad(date.getSeconds())}`
    }
}

function parseLog(text) {
    const accounts = []
    const accountRe =
        /Finished account:?\s*(\S+)\s*\|\s*pointsGained=(\S+)\s*\|\s*previousBalance=(\S+)\s*\|\s*currentBalance=(\S+)\s*\|\s*durationSeconds=([\d.]+)\s*\|\s*status=(\w+)/
    for (const line of text.split(/\r?\n/)) {
        const match = accountRe.exec(line)
        if (!match) continue
        accounts.push({
            email: match[1],
            gained: match[2],
            previous: match[3],
            current: match[4],
            duration: Number(match[5]),
            status: match[6]
        })
    }

    const runRe =
        /\[RUN-END\][^\n]*accountsProcessed=(\d+)[^\n]*?pointsGained=(\S+)[^\n]*?previousBalance=(\S+)[^\n]*?currentBalance=(\S+)[^\n]*?runtimeMinutes=([\d.]+)[^\n]*?status=(\w+)/
    const runMatch = runRe.exec(text)
    const run = runMatch
        ? {
              processed: Number(runMatch[1]),
              gained: runMatch[2],
              previous: runMatch[3],
              current: runMatch[4],
              minutes: Number(runMatch[5]),
              status: runMatch[6]
          }
        : null

    const errors = []
    for (const line of text.split(/\r?\n/)) {
        if (!line.includes('[ERROR]')) continue
        if (line.includes('[ACCOUNT-END]')) continue
        let cleaned = line.trim()
        while (/^\[[^\]]*\]/.test(cleaned)) cleaned = cleaned.replace(/^\[[^\]]*\]\s*/, '').trim()
        if (cleaned) errors.push(cleaned.slice(0, 300))
    }

    let status = run?.status
    if (!status) {
        if (accounts.length) status = accounts.every(account => account.status === 'completed') ? 'completed' : 'partial'
        else status = 'unknown'
    }

    return { accounts, run, errors, status }
}

function appendCsv(rows) {
    fs.mkdirSync(logsDir, { recursive: true })
    const fresh = !fs.existsSync(csvPath)
    const lines = []
    if (fresh) lines.push('日期,时间,邮箱,状态,获得积分,原余额,现余额')
    for (const row of rows) {
        lines.push([row.date, row.time, row.email, row.status, row.gained, row.previous, row.current].join(','))
    }
    if (!lines.length) return
    const payload = (fresh ? '\ufeff' : '') + lines.join('\r\n') + '\r\n'
    fs.appendFileSync(csvPath, payload, 'utf8')
}

function writeState(status) {
    fs.mkdirSync(logsDir, { recursive: true })
    fs.writeFileSync(statePath, status + '\r\n', 'utf8')
}

function printSummary({ parsed, logPath, startedAt }) {
    const parts = nowParts()
    const totalMinutes = ((Date.now() - startedAt) / 60000).toFixed(1)
    const line = '='.repeat(62)

    console.log('')
    console.log(line)
    console.log('  本次运行汇总')
    console.log(line)
    console.log(`  结束时间 ：${parts.date} ${parts.time}（耗时约 ${totalMinutes} 分钟）`)

    if (parsed.run) {
        console.log(`  结果状态 ：${parsed.status}（${STATUS_TEXT[parsed.status] ?? parsed.status}）`)
        console.log(`  账号数量 ：${parsed.run.processed}`)
        console.log(`  获得积分 ：${parsed.run.gained}`)
        console.log(`  总余额   ：${parsed.run.previous} → ${parsed.run.current}`)
    } else {
        console.log(`  结果状态 ：${parsed.status}（${STATUS_TEXT[parsed.status] ?? parsed.status}）`)
        console.log('  运行记录 ：未找到 RUN-END 汇总行，脚本可能被中断或提前退出')
    }

    if (parsed.accounts.length) {
        console.log('')
        console.log('  各账号情况：')
        parsed.accounts.forEach((account, index) => {
            const label = STATUS_TEXT[account.status] ?? account.status
            console.log(
                `   ${index + 1}. ${account.email}  状态=${account.status}(${label})  获得=${account.gained}  ` +
                    `余额 ${account.previous} → ${account.current}  用时 ${account.duration}s`
            )
        })
    }

    if (parsed.errors.length) {
        console.log('')
        console.log(`  异常记录：共 ${parsed.errors.length} 条，前 3 条：`)
        parsed.errors.slice(0, 3).forEach((error, index) => {
            console.log(`   ${index + 1}) ${error}`)
        })
        console.log('  完整内容见上方日志或 logs 目录下的运行日志文件')
    }

    const jsonIssue = parsed.errors.some(error => /Expected property name|Unexpected token|JSON at position/.test(error))
    if (jsonIssue) {
        console.log('')
        console.log('  诊断    ：读取 config.json 失败，通常是 JSON 语法错误，或 dist 版本过旧不识别 // 注释')
        console.log('  处理    ：先删除本目录下的 dist 文件夹再重新双击启动（会自动重编译）；')
        console.log('             若仍失败，请重新下载最新离线包，或把 config.json 里的 // 注释删掉')
    }

    console.log('')
    const shownLog = path.relative(root, logPath)
    console.log(`  本次日志：${shownLog.startsWith('..') ? logPath : shownLog}`)
    console.log(`  积分汇总：${path.relative(root, csvPath)}（每个账号每次运行一行）`)
    if (parsed.status === 'completed') console.log('  提示    ：全部账号已完成，3 秒后自动关闭本窗口')
    else console.log('  提示    ：本次未全部完成，窗口会保留，请检查上面的异常记录')
    console.log(line)
}

function finishFromLog(logPath, startedAt) {
    const text = fs.readFileSync(logPath, 'utf8')
    const parsed = parseLog(text)
    const parts = nowParts()
    appendCsv(
        parsed.accounts.map(account => ({
            date: parts.date,
            time: parts.time,
            email: account.email,
            status: account.status,
            gained: account.gained,
            previous: account.previous,
            current: account.current
        }))
    )
    writeState(parsed.status)
    printSummary({ parsed, logPath, startedAt })
    return parsed.status
}

function runScript(args) {
    const entry = path.join(root, 'dist', 'index.js')
    if (!fs.existsSync(entry)) {
        console.error(`[error] 未找到 ${path.relative(root, entry)}，请先运行一次「一键启动.bat」由它编译`)
        return Promise.resolve(1)
    }

    const logPath = path.join(logsDir, `run-${nowParts().compact}.log`)
    fs.mkdirSync(logsDir, { recursive: true })
    if (!process.env.PLAYWRIGHT_BROWSERS_PATH) {
        const localBrowsers = path.join(root, 'browsers')
        if (fs.existsSync(localBrowsers)) process.env.PLAYWRIGHT_BROWSERS_PATH = localBrowsers
    }
    const out = fs.createWriteStream(logPath, { flags: 'w', encoding: 'utf8' })
    const startedAt = Date.now()

    return new Promise(resolve => {
        const child = spawn(process.execPath, [entry, ...args], { cwd: root, env: process.env, stdio: ['inherit', 'pipe', 'pipe'] })

        const forward = (source, target) => {
            let buffer = ''
            source.setEncoding('utf8')
            source.on('data', chunk => {
                buffer += chunk
                const lines = buffer.split(/\r?\n/)
                buffer = lines.pop() ?? ''
                for (const line of lines) {
                    target.write(line + '\n')
                    out.write(line + '\n')
                }
            })
            source.on('end', () => {
                if (!buffer) return
                target.write(buffer + '\n')
                out.write(buffer + '\n')
                buffer = ''
            })
        }

        forward(child.stdout, process.stdout)
        forward(child.stderr, process.stderr)

        process.on('SIGINT', () => {
            child.kill('SIGINT')
        })

        child.on('close', code => {
            out.end(() => {
                let status = 'unknown'
                try {
                    status = finishFromLog(logPath, startedAt)
                } catch (error) {
                    console.error(`[warn] 汇总生成失败：${error instanceof Error ? error.message : String(error)}`)
                }
                if (status === 'completed') resolve(0)
                else resolve(code === 0 ? 1 : (code ?? 1))
            })
        })
    })
}

const args = process.argv.slice(2)
if (args[0] === '--summarize') {
    const target = path.resolve(root, args[1] ?? '')
    if (!args[1] || !fs.existsSync(target)) {
        console.error('用法：node scripts/win/run.mjs --summarize <日志文件路径>')
        process.exit(2)
    }
    const status = finishFromLog(target, Date.now())
    process.exit(status === 'completed' ? 0 : 1)
} else {
    runScript(args).then(code => process.exit(code))
}
