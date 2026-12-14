# Microsoft Rewards Windows 一键挂机版（v5）

![Version](https://img.shields.io/github/v/release/maojunzc/microsoft-rewards-windows?label=Release)
![Upstream](https://img.shields.io/badge/upstream-v5.0.0-blue)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-lightgrey)
![License](https://img.shields.io/badge/license-GPL--3.0-blue)

> **本项目是 [TheNetsky/Microsoft-Rewards-Script](https://github.com/TheNetsky/Microsoft-Rewards-Script) v5.0.0 的 Windows 定制分发版**，在原项目基础上补充了中文说明、Windows 一键启动脚本和自带运行环境的离线包。脚本本体、自动化逻辑与配置项均来自上游，版权归原作者所有，遵循 GPL-3.0-or-later。
>
> 仓库定位：**面向 Windows 本地小白的"下载即用"版本**，同时保留完整源码，方便自行修改与后续维护。
>
> 只想最快跑起来：下载 [最新 Release](../../releases/latest) 的离线包 → 解压 → 填 `.env` → 双击 `一键启动.bat`。全程不需要安装 Node、不需要敲命令。

---

## 目录

- [免责声明](#免责声明)
- [这个仓库是什么](#这个仓库是什么)
- [方式一：下载离线包（推荐，零安装）](#方式一下载离线包推荐零安装)
- [方式二：源码运行](#方式二源码运行)
- [首次使用：填写账号](#首次使用填写账号)
- [登录方式：密码 / 验证器 / 手动登录](#登录方式密码--验证器--手动登录)
- [两种运行模式](#两种运行模式)
- [运行日志与积分记录](#运行日志与积分记录)
- [每天定时自动运行](#每天定时自动运行)
- [常用配置](#常用配置)
- [常用命令](#常用命令)
- [更新到最新版本](#更新到最新版本)
- [常见问题](#常见问题)
- [目录结构](#目录结构)
- [维护与升级](#维护与升级)
- [协议与致谢](#协议与致谢)

---

## 免责声明

- 本项目**仅供学习与技术研究**。使用自动化脚本刷 Microsoft Rewards 违反 Microsoft 服务条款，可能导致账号被限制或封禁，**风险自负**。
- 请使用自己的账号或专门的测试账号，**不要用于主账号**，不要使用多账号、代理池等进一步放大风险的用法。
- 作者与贡献者不对因使用本项目产生的任何后果负责。
- 请勿将本项目用于商业用途或二次售卖。

---

## 这个仓库是什么

上游项目本身是 Node.js + Patchright（Playwright 改版）实现的浏览器自动化脚本，原生支持 Windows，但需要自己装 Node、装依赖、装浏览器、编译、建配置，对非开发者不友好。

本仓库在此基础上增加了：

| 内容 | 说明 |
| --- | --- |
| `一键启动.bat` | 双击即跑。自动检查 Node、配置、依赖、浏览器、编译产物，缺什么补什么 |
| `更新.bat` | 一键同步本仓库最新代码并自动重新编译，只下几 MB 源码，不动账号与会话 |
| `网络诊断.bat` | 排查 `rewards.bing.com` 连不上/白屏：检测"IPv6 半通"，可一键改为优先 IPv4（可还原） |
| Release 离线包 | 内置 Node 运行时 + 已编译产物 + patched Chromium，解压填账号即可运行，**不需要安装任何东西** |
| 中文 README | 使用步骤、配置说明、常见问题 |
| `README.upstream.md` `docs/` | 上游英文原版文档与详细说明（完整配置项在 `docs/usage.md`） |

---

## 方式一：下载离线包（推荐，零安装）

1. 打开右侧 [Releases](../../releases)，下载最新的 `microsoft-rewards-windows-portable-*.zip`。
2. 解压到任意目录，例如 `D:\Microsoft-Rewards`。**建议放在英文路径下**，避免个别依赖对中文路径处理不佳。
3. 用记事本打开 `.env`，填入你的账号（见下方[填写账号](#首次使用填写账号)）。
4. 双击 `一键启动.bat`。

首次运行会弹出一个 Chromium 浏览器窗口，日志同时打印在命令行窗口里，并自动保存到 `logs\` 目录。跑完后的行为：

- **全部账号成功**：打印汇总后 3 秒自动关闭命令行窗口，只保留你自己开着的其他程序（脚本不会去碰别人的浏览器窗口）
- **有账号失败 / 被中断**：窗口保持打开，方便你看异常信息，按任意键关闭

> 运行过程中需要联网访问微软站点（Rewards / Bing / 登录页）；若被安全软件拦截，请把整个文件夹加入白名单。
>
> 解压路径建议不要放在 OneDrive 同步目录里，避免同步进程锁定浏览器缓存文件。

离线包内容：

```
Microsoft-Rewards-Script-Portable\
├── 一键启动.bat          ← 双击这个
├── 更新.bat              ← 同步最新代码并重新编译
├── 网络诊断.bat          ← IPv6 / 网络问题排查
├── 设置定时任务.bat      ← 设置每天自动运行（见「每天定时自动运行」）
├── 取消定时任务.bat      ← 取消定时运行
├── update.ps1            ← 更新器实际逻辑
├── network-check.ps1     ← 网络诊断实际逻辑
├── schedule.ps1          ← 计划任务注册逻辑
├── scheduler.vbs         ← 计划任务隐藏窗口入口
├── .env                  ← 你要填的账号信息
├── config.json           ← 行为配置（默认值已可用）
├── node\                 ← 便携 Node 运行时，不依赖系统环境
├── browsers\             ← patched Chromium，脚本专用浏览器
├── node_modules\         ← 已安装好的依赖
├── dist\                 ← 已编译的脚本
├── docs\ src\ scripts\   ← 源码与文档（GPL 要求随二进制提供）
└── README.md README.upstream.md
```

---

## 方式二：源码运行

需要本机已安装 **Node.js ≥ 24**（`node -v` 确认）。

1. 下载或 `git clone` 本仓库。
2. 双击 `一键启动.bat`。

启动器会自动完成以下动作，无需手动敲命令：

- 无 `config.json` → 从 `config.example.json` 复制一份
- 无 `.env` → 从 `env.example` 复制并弹出记事本让你填写
- 无 `node_modules` → 执行 `npm ci`
- 无浏览器 → 执行 `npx patchright install chromium`（下载到本目录 `browsers\`，不污染全局）
- 无 `dist` → 用 `tsc` 编译并拷贝 JSON 资源
- 有 `config.json` 但缺少新增字段 → 自动执行 `ConfigSync sync --patch` 补齐（带备份）

> 想手动执行等价命令也可以：
> `npm ci` → `npm run install:browser` → `npm run build` → `npm start`。
> 注意 `PLAYWRIGHT_BROWSERS_PATH` 若未设置，浏览器会装到 `%LOCALAPPDATA%\ms-playwright`。

---

## 首次使用：填写账号

编辑项目根目录的 `.env`（记事本即可）：

```env
# 必填
ACCOUNT_1_EMAIL=你的邮箱@outlook.com

# 有密码登录就填；纯 Authenticator 无密码账号可留空
ACCOUNT_1_PASSWORD=你的密码

# 开了 2FA（验证器）时填密钥，脚本会自动算 6 位验证码
# ACCOUNT_1_TOTP_SECRET=你的TOTP密钥
```

多账号就复制一段改成 `ACCOUNT_2_*`、`ACCOUNT_3_*`，序号可跳号。

> **重要**：`ACCOUNT_N_PASSWORD` 不是必填项。很多微软账号是"无密码 + 手机验证器"或开了两步验证，这时填密码反而会报 `That password is incorrect`。请先看下一节选择正确的方式。
>
> 填完 `.env` 直接重新双击 `一键启动.bat` 即可生效，**不需要重新编译**（`.env` 与 `config.json` 都是运行时读取的）。

---

## 登录方式：密码 / 验证器 / 手动登录

脚本支持三种登录方式，**按你的账号情况选一种**，不要混着乱填。

| 方式 | 适合的账号 | `.env` 怎么填 | 特点 |
| --- | --- | --- | --- |
| ① 密码登录 | 只有密码、没开 2FA 的账号 | `ACCOUNT_N_PASSWORD=密码` | 最简单，微软改策略或异地登录时容易被挡 |
| ② 验证器（TOTP） | 开了 Authenticator 两步验证；**或"无密码账号"** | 填 `ACCOUNT_N_TOTP_SECRET=密钥`，`PASSWORD` **留空或注释掉** | 全自动，脚本每次现算 6 位验证码，最稳 |
| ③ 手动登录 | 有人机验证、手机弹窗确认、组织策略、拿不到密钥 | 不需要密码，命令行交互 | 只需偶尔手动一次，之后复用登录态 |

### ② 验证器（TOTP）怎么拿密钥

1. 浏览器登录 <https://account.microsoft.com/security> → 「管理登录方式」
2. 点「添加登录方式」→ 选「验证器应用」（Authenticator app）→ 下一步
3. 页面出现二维码时，**点二维码下方的「我想要使用其他身份验证器应用」或「手动输入代码」**
4. 显示的那串大写字母+数字（通常 16~32 位，如 `JBSWY3DPEHPK3PXP`）就是 TOTP 密钥
5. 复制到 `.env`：

```env
ACCOUNT_1_EMAIL=你的邮箱@outlook.com
ACCOUNT_1_TOTP_SECRET=JBSWY3DPEHPK3PXP
# 密码这一行注释掉或删掉，不要填
```

6. 扫二维码用手机确认完成后，手机上的验证器可以保留也可以删掉，脚本已经能自己生成验证码

> 注意：
> - 密钥里**不要加空格、引号、短横线**，原样粘贴即可
> - 如果之前已经绑定过验证器，微软不会再显示密钥，需要先删掉旧的验证器再重新添加；不想折腾就直接用方式 ③
> - **电脑时间必须准确**，否则验证码会一直提示不正确（Windows 设置 → 时间和语言 → 日期和时间 → 立即同步）

### ③ 手动登录（万能兜底，推荐先做一次）

在解压目录打开命令行：

```bat
node\npm.cmd run manual-login -- 你的邮箱@outlook.com --platform both
```

会弹出一个真实浏览器：

1. 自己输入邮箱、密码、验证码，遇到"是否本人"点确认、遇到人机验证自己点
2. 登录成功、进入 Rewards 页面后，窗口会提示保存完成，按提示关闭
3. 之后双击 `一键启动.bat` 会直接复用这个登录态，不再需要密码

说明：

- 登录态保存在 `sessions\` 目录，通常能用几天到几周；过期后报登录失败，**重新执行一次上面的命令即可**
- `--platform both` 表示同时保存电脑端和手机端两个会话；也可以只写 `--platform desktop` / `--platform mobile`
- 手动登录时 `.env` 里只要 `ACCOUNT_N_EMAIL` 填对即可，密码和 TOTP 都可以不填
- 多账号就每个邮箱执行一次

### 登录报错对照表

| 日志里看到 | 含义 | 处理 |
| --- | --- | --- |
| `That password is incorrect for your Microsoft account` | 密码被微软拒绝：密码错 / 账号其实是无密码账号 | 改用 ② 或 ③；先确认你填的不是 QQ 邮箱密码 |
| 停在 `Enter code` / `Verify your identity` | 账号要 2FA 验证码 | 配 `TOTP_SECRET`（方式 ②） |
| 验证码一直提示不正确 | 电脑系统时间偏差超过 30 秒 | 同步 Windows 时间 |
| `Your account has been locked` / 提示异常活动 | 触发风控 | 浏览器手动完成安全验证，再用手动登录（③） |
| 提示需要"应用密码" | 组织/安全策略禁用了常规密码登录 | 在微软安全设置里生成应用密码，填到 `PASSWORD` |

---

## 两种运行模式

v5 新增 `config.json` 中的 `rewardsMode`，两种模式二选一：

| 模式 | 配置 | 特点 |
| --- | --- | --- |
| `browser`（默认） | `"rewardsMode": "browser"` | 真实浏览器逐张点卡片，行为最接近真人，速度较慢，**推荐** |
| `api` | `"rewardsMode": "api"` | 登录后关闭浏览器，用 HTTP 请求完成任务，快很多，但更依赖接口稳定 |

`browser` 模式下 `headless` 建议保持 `false`；`api` 模式一般配 `"headless": true` 不弹窗。

---

## 运行日志与积分记录

每次运行都会自动写入 `logs\` 目录，不需要额外开启：

| 文件 | 内容 |
| --- | --- |
| `logs\run-年月日-时分秒.log` | 完整运行输出，含每个账号的任务进度与全部异常堆栈 |
| `logs\daily-points.csv` | 积分流水，**每个账号每次运行一行**，可用 Excel 直接打开 |
| `logs\last-result.txt` | 最近一次结果（`completed` / `partial` / `failed`），供脚本或计划任务判断 |

`daily-points.csv` 的列：

| 日期 | 时间 | 邮箱 | 状态 | 获得积分 | 原余额 | 现余额 |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-11 | 07:25:30 | a@outlook.com | completed | 92 | 1200 | 1292 |
| 2026-12-11 | 07:25:30 | b@outlook.com | failed | unknown | 0 | 0 |

每次跑完，窗口最后会打印这样一份中文汇总：

```
==============================================================
  本次运行汇总
==============================================================
  结束时间 ：2026-12-11 07:25:30（耗时约 2.8 分钟）
  结果状态 ：partial（部分失败）
  账号数量 ：2
  获得积分 ：92
  总余额   ：1200 → 1292

  各账号情况：
   1. a@outlook.com  状态=completed(全部完成)  获得=92  余额 1200 → 1292  用时 146.3s
   2. b@outlook.com  状态=failed(失败)  获得=unknown  余额 0 → 0  用时 18.1s

  异常记录：共 1 条，前 3 条：
   1) LOGIN Fatal error: Microsoft login error: That password is incorrect ...
==============================================================
```

其他说明：

- 想为旧日志重新生成汇总（不会重跑任务）：`node scripts\win\run.mjs --summarize logs\run-20261211-154108.log`
- `logs\` 可以随时整个删除，下次运行会自动重建
- 脚本只会关闭它自己启动的那个 Chromium；**不会结束你系统里其他 Chrome / Edge 窗口**，也不会自动清理残留进程（避免误杀你正在用的浏览器）
- 如果你手动强杀过脚本，残留的脚本专用 Chromium 可用 `node\npm.cmd run kill-chrome-win` 清理，注意该命令会结束**所有** chrome.exe

---

## 每天定时自动运行

离线包自带 Windows 计划任务脚本，不用守着电脑，到点自动跑。

**三步设置**

1. 先手动双击 `一键启动.bat` 跑通一次（确认账号能登录、任务能完成）
2. 双击 `设置定时任务.bat`，按提示输入时间，例如 `08:30`（直接回车默认 `08:00`）
3. 看到「已创建定时任务」就设置好了

想改时间：再运行一次 `设置定时任务.bat` 覆盖即可。想停掉：双击 `取消定时任务.bat`。

**可选：随机延迟**
减少每天整点固定触发的特征，可带参数运行（0–120 分钟，随机取一个）：

```bat
设置定时任务.bat 08:30 30
```

含义：每天 08:30 触发，实际在 08:30–09:00 之间随机开始。

**它到底做了什么**

- 在 Windows「任务计划程序」里注册名为 `MicrosoftRewards-Daily` 的每日任务
- 到点用隐藏窗口调用 `scheduler.vbs` → `一键启动.bat --unattended`，所以不会弹出 cmd 窗口
- `--unattended` 模式：不弹记事本、结束时不等待按键；账号/依赖没准备好时直接以非 0 退出码结束，不会卡住
- 输出写入 `logs\scheduler.log`（每次运行有开始/结束时间和退出码），脚本自身的详细日志仍在 `logs\run-*.log`

**必须知道的限制**

- **需要你已登录 Windows 并保持登录**：脚本用真实浏览器跑任务，锁屏可以，注销/关机不行
- 到点时电脑若在睡眠，任务会在唤醒后补跑（已开启「如果错过计划开始时间，尽快启动」）
- 单次运行最长 4 小时，超时会被结束（正常单账号远低于此）
- 默认只在**接通电源和电池**时都能运行，不会因为电池模式被跳过
- 想确认是否真的跑了：看 `logs\scheduler.log` 的退出码，或 `logs\daily-points.csv` 当天有没有新行；也可以在「任务计划程序」里看上次运行结果

---

## 常用配置

配置文件 `config.json`，改完重新双击启动即可。完整字段说明见 [`docs/usage.md`](docs/usage.md#settings-reference)。

> **本仓库的 `config.json` 支持 `//` 注释**（JSONC）。随包附带的 `config.example.json` 已逐项写好中文注释，第一次使用直接照抄即可。
> 注意：自动补字段（`ConfigSync --patch`）时会重写文件，注释会丢失，但会先生成 `config.json.bak` 备份；手动改完保存则不受影响。
> 想要纯净 JSON 也没问题——注释会被安全忽略，不影响任何功能。

| 配置项 | 默认 | 说明 |
| --- | --- | --- |
| `rewardsMode` | `"browser"` | `browser` 浏览器模式 / `api` 接口模式 |
| `headless` | `false` | 是否隐藏浏览器窗口。建议保持 `false` |
| `clusters` | `1` | 并发账号数。多账号挂机可调高，但风控风险随之上升 |
| `accountDelay` | `1min`~`3min` | 账号之间的随机间隔 |
| `taskDelay` | `15sec`~`30sec` | 单个奖励任务之间的间隔（v5 新增） |
| `workers.doDesktopSearch` | `true` | 是否做 PC 搜索任务 |
| `workers.doMobileSearch` | `true` | 是否做移动端搜索任务 |
| `workers.doBonusSearches` | `false` | 是否在额度外继续刷额外搜索（收益低、风险高） |
| `workers.doVisualSearch` | `false` | 是否做视觉搜索连续任务 |
| `searchSettings.parallelSearching` | `true` | PC / 移动搜索并行执行 |
| `searchSettings.maxSearchOnBingAttempts` | `3` | 单个 Explore on Bing 任务最大尝试次数 |
| `searchSettings.useAccountLocale` | `true` | 按账号所在国家选择搜索词语言 |
| `debugLogs` | `false` | 排查问题时打开，会输出详细日志 |
| `errorDiagnostics` | `false` | 保存排错诊断文件到 `diagnostics\` |
| `webhook.*` | 关闭 | 支持 Discord / Telegram / ntfy 推送跑分结果 |

也支持用 `.env` 里的 `CONFIG_*` 变量覆盖 JSON，例如：

```env
CONFIG_REWARDS_MODE=browser
CONFIG_HEADLESS=false
CONFIG_CLUSTERS=1
CONFIG_TASK_DELAY_MIN=15sec
CONFIG_TASK_DELAY_MAX=30sec
```

风控建议：`clusters` 保持 `1`，`accountDelay` / `taskDelay` 不要低于默认值，`doBonusSearches` 保持关闭，`headless` 保持 `false`。

---

## 常用命令

在该目录打开命令行。**离线包用户**：命令里的 `npm` 要换成 `node\npm.cmd`（因为包里自带 Node，没装系统 Node），例如：

```bat
node\npm.cmd run manual-login -- 你的邮箱@outlook.com --platform both
node\npm.cmd run clear-sessions -- list
```

| 命令 | 作用 |
| --- | --- |
| `一键启动.bat` | 跑一次完整任务 |
| `npm run api` | 启动 Control API（配合网页仪表盘使用） |
| `npm run manual-login -- 你的邮箱@outlook.com --platform both` | 手动登录并保存会话（`--platform desktop` / `mobile`，`--fresh` 忽略旧 cookie） |
| `npm run open-session -- 你的邮箱@outlook.com` | 打开已保存会话检查状态 |
| `npm run clear-sessions -- list` | 列出已保存会话 |
| `npm run clear-sessions -- email 你的邮箱@outlook.com` | 删除某账号会话 |
| `npm run clear-sessions -- all` | 删除全部会话 |
| `npm run kill-chrome-win` | 关闭残留的脚本专用 Chromium 进程 |

Control API 的接口与鉴权说明见 [`docs/control-api.md`](docs/control-api.md)。

---

## 更新到最新版本

**离线包 / ZIP 解压用户（推荐）**：双击 `更新.bat`。

更新器会：

1. 查询本仓库最新的 Release 标签（无 Release 时回退到 `main` 最新提交）；
2. 与本地 `update-state.json` 记录比对，版本相同则直接退出，不重复下载；
3. 只下载几 MB 的源码包，**自动同步源码包根目录下的全部文件**（脚本、bat、ps1、文档等，只排除下面的用户数据与运行时），所以新增脚本也会一并补齐；`src\`、`scripts\`、`docs\` 整目录同步；
4. 自动执行 `npm ci`、清空重编 `dist\`，并运行 `ConfigSync --patch` 为 `config.json` 补齐新增字段（带 `.bak` 备份）；
5. 写入新的版本记录。

**不会动的文件**：`.env`（账号）、`config.json`（你的配置）、`sessions\`（登录会话）、`node\`、`browsers\`、`node_modules\`。所以更新后不用重新登录、不用重新填账号。

其他用法：

```bat
更新.bat -Force                    :: 强制重新同步一次（版本相同也执行）
powershell -File update.ps1 -Repo 用户名/仓库名   :: 指向自己的 fork
```

**git clone 用户**：

```bash
git pull
npm ci
npm run build
node dist/config/ConfigSync.js sync --patch
```

> 更新需要访问 GitHub；部分网络环境可能需要先开代理，否则会在下载阶段报错退出（不影响现有文件，可稍后重试）。
>
> 更新器只同步代码，不覆盖你自己改过的 `config.json`，只会补上缺失的新字段。

---

## 常见问题

**Q：双击后一闪而过 / 报 `No accounts found in environment`**
`.env` 里没有有效的 `ACCOUNT_N_EMAIL`。启动器检测到没填会自动打开记事本，填好保存后再双击。

**Q：报 `config.json not found` 或配置字段缺失**
启动器会自动从 `config.example.json` 生成，并对旧配置执行 `ConfigSync sync --patch` 补齐新增字段（原文件会备份为 `.bak`）。

**Q：登录卡住 / 需要验证码 / 要求手机验证**

```
npm run manual-login -- 你的邮箱@outlook.com --platform both
```

会打开可见浏览器，你手动完成登录，会话验证通过后自动保存并关闭。之后自动运行会复用该会话。
会话文件在 `sessions\` 目录，登录异常时可整个删掉重来。

**Q：`rewardsMode` 选 `browser` 还是 `api`？**
先试 `browser`（更稳）。`api` 速度快，但如果某天任务没到账，切回 `browser` 通常能解决。

**Q：打开 `rewards.bing.com` 卡住 / 白屏 / 一直超时（IPv6 问题）**
典型症状：DNS 解析正常，浏览器也能起来，但访问 `https://rewards.bing.com/earn` 一直转圈直到 `globalTimeout`。
原因多半是"IPv6 半通"——本机拿到了 IPv6 地址，但到微软的 IPv6 路径被阻断，Chromium 会先尝试 IPv6 并等待超时。

双击 `网络诊断.bat`，它会：
1. 检查本机是否有全局 IPv6 地址与默认路由；
2. 分别测试 `rewards.bing.com` / `login.live.com` 的 IPv6 与 IPv4 的 443 连通性；
3. 判定为"IPv6 半通"时，询问是否把 Windows 改为**优先 IPv4**（注册表 `DisabledComponents = 0x20`，保留 IPv6，需管理员权限并重启）。

还原默认设置：`网络诊断.bat -Revert`（或 `powershell -File network-check.ps1 -Revert`）。

不便改系统的替代方案：在 `.env` 里配 `ACCOUNT_N_PROXY_URL` 走代理（流量全部走 IPv4），比改注册表更彻底。

**Q：Windows 提示"已保护你的电脑"（SmartScreen）**
未签名的批处理脚本常见提示，点「更多信息」→「仍要运行」。

**Q：任务跑到一半退出 / 报登录错误**
多数是会话过期或微软风控。删掉 `sessions\` 后重新 `manual-login`，并适当加大 `accountDelay`。

**Q：想定时每天自动跑**
不用自己建计划任务，直接双击 `设置定时任务.bat` 输入时间即可，详见 [每天定时自动运行](#每天定时自动运行)。需要保持 Windows 登录状态（锁屏可以）。

**Q：修改配置后需要重新编译吗？**
不需要。`config.json`、`.env` 都是运行时读取，改完重新双击启动即可。只有改了 `src\` 下的源码才需要重新 `npm run build`。

**Q：填了密码却提示 `That password is incorrect`？**
先别怀疑密码本身。常见三种原因：① 填的是 QQ/163 邮箱密码，不是微软账号密码；② 账号是"无密码账号"，微软不接受任何密码；③ 账号开了验证器两步验证。处理办法见 [登录方式说明](#登录方式密码--验证器--手动登录)：改用 `TOTP_SECRET`，或用手动登录兜底。

**Q：报错 `Expected property name or '}' in JSON at position 6 (line 2 column 5)`？**
这是 `config.json` 解析失败，绝大多数是**脚本版本比配置旧**：旧版脚本不认识配置文件里的 `//` 注释。处理顺序：
1. 删除解压目录里的 `dist` 文件夹，重新双击 `一键启动.bat`（启动器会自动重编译，新版启动器已能自动识别并处理这种情况）；
2. 仍失败就重新下载最新离线包，解压到**新文件夹**，再把旧的 `.env` 和 `sessions\` 拷过去；
3. 应急办法：把 `config.json` 里的 `//` 注释行删掉也能跑。

**Q：多个账号怎么配？**
`.env` 里复制一段改成 `ACCOUNT_2_EMAIL=...`、`ACCOUNT_3_EMAIL=...`（序号可跳号），每个账号一组。然后 `config.json` 里 `clusters` 是并发数：保持 `1` 表示一个个跑（更安全），调到 `2` 就是两个账号同时跑。

**Q：怎么看跑到哪一步 / 到底赚了多少分？**
命令窗口实时打印全部过程，跑完还会输出中文汇总（每个账号的状态、获得积分、余额变化、异常条数）。事后查看：
- `logs\daily-points.csv`：每天每账号一行的积分流水，Excel 打开即可；
- `logs\run-*.log`：每次运行的完整日志，含异常；
- 想推送到手机就配置 `webhook`（Discord / Telegram / ntfy）。

**Q：怎么中途停止？**
直接关掉命令行窗口或按 `Ctrl+C`。脚本没有后台进程，关了就是停止，本次会记为 `partial`。如果残留了脚本专用的 Chromium 进程，执行 `node\npm.cmd run kill-chrome-win` 清理（会结束所有 chrome.exe，未运行脚本时不要用）。

**Q：命令提示"`npm` 不是内部或外部命令"**
说明你用的是离线包（没装系统 Node），把命令里的 `npm` 换成 `node\npm.cmd` 即可，例如 `node\npm.cmd run manual-login -- 邮箱 --platform both`。

**Q：第一次运行特别慢，是不是卡住了？**
正常。搜索任务之间有 30 秒~1 分钟的随机间隔，一个账号完整跑完通常需要 10~30 分钟。只要日志还在滚动输出就不是卡住；标题/日志长时间不动才需要按上面的 IPv6 排查。

**Q：安全吗？会不会读取我的其他数据？**
脚本使用独立的 Chromium 实例与独立配置目录，只访问 Microsoft Rewards / Bing 相关域名，会话与配置都保存在本目录内。但请注意：**这是第三方脚本，请自行审查源码后再使用**，不要把账号交给任何你不信任的构建产物。

---

## 目录结构

```
Microsoft-Rewards-Windows\
├── 一键启动.bat              # Windows 一键启动入口
├── 更新.bat / update.ps1     # 一键同步最新代码并重编译
├── 网络诊断.bat / network-check.ps1  # IPv6 半通诊断与修复
├── 设置定时任务.bat / 取消定时任务.bat  # 注册、取消每日计划任务
├── schedule.ps1 / scheduler.vbs      # 计划任务注册逻辑、隐藏窗口入口
├── config.example.json       # 配置模板
├── env.example               # 账号模板
├── package.json              # npm 依赖与脚本
├── tsconfig.json
├── docs\
│   ├── usage.md              # 上游使用与配置详解（英文）
│   └── control-api.md        # Control API 文档
├── src\
│   ├── index.ts              # 主流程入口
│   ├── browser\              # 浏览器、登录、指纹
│   ├── rewards\              # 各类积分任务实现
│   ├── config\               # 配置加载、同步、环境变量覆盖
│   ├── control-api\          # 本地 Control API
│   ├── session\              # 会话存储
│   ├── network\ logging\ util\ core\ data\ constants\
│   └── crontab.template
├── scripts\                  # 构建、登录/会话 CLI、Docker/Nix 辅助脚本
├── LICENSE                   # GPL-3.0
└── README.upstream.md        # 上游英文 README
```

运行时才会生成的文件（不用提交、删掉会自动重建）：

| 文件/目录 | 说明 |
| --- | --- |
| `.env` | 你的账号，**删了要重新填** |
| `config.json` | 你的配置，删了会从 `config.example.json` 重建 |
| `config.json.bak` | 自动补字段时生成的备份 |
| `sessions\` | 登录会话数据库，删了需要重新登录 |
| `dist\` | 编译产物，删了启动器会重新编译 |
| `browsers\` | 脚本专用 Chromium（源码方式下载时生成） |
| `diagnostics\` | 开启 `errorDiagnostics` 后保存的排错文件 |
| `logs\` | 运行日志与积分记录，见「运行日志与积分记录」 |
| `update-state.json` | 更新器记录的当前版本号 |

---

## 维护与升级

同步上游新版本的大致流程：

```bash
git remote add upstream https://github.com/TheNetsky/Microsoft-Rewards-Script.git
git fetch upstream
git merge upstream/v5
npm ci
npm run install:browser
npm run build                # 验证能编译
npm start                    # 用测试账号跑通
git tag v5.x.y && git push --tags
```

> **本仓库对上游的分叉点**（每次合并后需确认这些仍然存在，否则会丢功能）：
>
> | 文件 | 改动 |
> | --- | --- |
> | `scripts/lib/jsonc.cjs` `.d.cts` | 新增，JSONC 解析器（config.json 注释支持） |
> | `src/config/Load.ts` | 用 `parseJsonc` 读取 config.json |
> | `src/config/ConfigSync.ts` | `readJson` 改用 `parseJsonc` |
> | `src/control-api/configEditor.js` | 读取配置改用 `parseJsonc` |
> | `scripts/lib/commandUtils.js` | 同上（manual-login / clear-sessions 用到） |
> | `config.example.json` `env.example` | 中文注释版模板 |
> | `README.md` | 本文件，与上游 README 不兼容，保留原名；上游文档在 `README.upstream.md` |
> | `一键启动.bat` `更新.bat` `网络诊断.bat` `设置定时任务.bat` `取消定时任务.bat` `schedule.ps1` `scheduler.vbs` | 本仓库独有，注意不要被上游文件覆盖 |
>
> **发版注意**：`git tag vX.Y.Z` 必须打在**当前 main**上并推送。更新器按 Release 标签下载源码，标签落后于 main 会把用户代码降级（`config.json` 注释解析失败即由此引起）。
>
> 合并冲突时保留本仓库版本，再对照上游确认新增配置项已同步到 `config.example.json`。

然后重新打包离线包（便携 Node + `browsers\` + `node_modules` + `dist`）并上传到对应 Release：

1. 复制本仓库到打包目录，排除 `.git`；
2. 拷入 `node\`（便携 Node 运行时）、`browsers\`（`PLAYWRIGHT_BROWSERS_PATH` 安装结果）、`node_modules\`、`dist\`；
3. 放入 `.env`（空模板）与 `config.json`；
4. 压缩为 `microsoft-rewards-windows-portable-vX.Y.Z.zip` 并上传 Release。

发版前建议自测：清空 `dist\` 与 `sessions\`，用一个测试账号完整跑一遍。

---

## 协议与致谢

- 本项目基于 [TheNetsky/Microsoft-Rewards-Script](https://github.com/TheNetsky/Microsoft-Rewards-Script)（作者 **Netsky**）v5.0.0 修改分发，遵循 **GPL-3.0-or-later**，原始许可证见 [LICENSE](LICENSE)。
- 根据 GPL，本仓库与离线包内均提供完整源码。
- 上游文档：[README.upstream.md](README.upstream.md) 与 [docs/usage.md](docs/usage.md)。
- 本仓库仅新增了 Windows 启动脚本、中文说明与打包方式，核心功能与自动化逻辑的功劳属于上游作者与贡献者。
