# Microsoft Rewards Windows 一键挂机版

> **本项目是 [TheNetsky/Microsoft-Rewards-Script](https://github.com/TheNetsky/Microsoft-Rewards-Script) v4.3.2 的 Windows 定制分发版**，在原项目基础上补充了中文说明、Windows 一键启动脚本和自带运行环境的离线包。脚本本体、自动化逻辑与配置项均来自上游，版权归原作者所有，遵循 GPL-3.0-or-later。
>
> 仓库定位：**面向 Windows 本地小白的"下载即用"版本**，同时保留完整源码，方便自行修改与后续维护。

---

## 目录

- [免责声明](#免责声明)
- [这个仓库是什么](#这个仓库是什么)
- [方式一：下载离线包（推荐，零安装）](#方式一下载离线包推荐零安装)
- [方式二：源码运行](#方式二源码运行)
- [首次使用：填写账号](#首次使用填写账号)
- [常用配置](#常用配置)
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
| `更新.bat` | 一键同步上游/本仓库最新代码并自动重新编译，只下 1–2 MB 源码，不动账号与会话 |
| Release 离线包 | 内置 Node 运行时 + 已编译产物 + patched Chromium，解压填账号即可运行，**不需要安装任何东西** |
| 中文 README | 使用步骤、配置说明、常见问题 |
| `README.upstream.md` | 上游英文原版文档（完整配置项表格在那边） |

---

## 方式一：下载离线包（推荐，零安装）

1. 打开右侧 [Releases](../../releases)，下载最新的 `microsoft-rewards-windows-portable-*.zip`（约 400 MB）。
2. 解压到任意目录，例如 `D:\Microsoft-Rewards`。**建议放在英文路径下**，避免个别依赖对中文路径处理不佳。
3. 用记事本打开 `.env`，填入你的账号（见下方[填写账号](#首次使用填写账号)）。
4. 双击 `一键启动.bat`。

首次运行会弹出一个 Chromium 浏览器窗口，日志同时打印在命令行窗口里。跑完所有任务后窗口会停在 `[done] exit code 0`，按任意键关闭。

离线包内容：

```
Microsoft-Rewards-Script-Portable\
├── 一键启动.bat          ← 双击这个
├── 更新.bat              ← 同步最新代码并重新编译
├── update.ps1            ← 更新器实际逻辑
├── .env                  ← 你要填的账号信息
├── config.json           ← 行为配置（默认值已可用）
├── node\                 ← 便携 Node 运行时，不依赖系统环境
├── browsers\             ← patched Chromium，脚本专用浏览器
├── node_modules\         ← 已安装好的依赖
├── dist\                 ← 已编译的脚本
└── src\ scripts\ ...     ← 源码（GPL 要求随二进制提供）
```

---

## 方式二：源码运行

需要本机已安装 **Node.js ≥ 24**（`node -v` 确认）。

1. 下载或 `git clone` 本仓库。
2. 双击 `一键启动.bat`。

启动器会自动完成以下动作，无需手动敲命令：

- 无 `config.json` → 从 `config.example.json` 复制一份
- 无 `.env` → 从 `env.example` 复制并弹出记事本让你填写
- 无 `node_modules` → 执行 `npm install`
- 无浏览器 → 执行 `npx patchright install chromium`（下载到本目录 `browsers\`，不污染全局）
- 无 `dist` → 用 `tsc` 编译并拷贝 JSON 资源

> 想手动执行等价命令也可以：
> `npm install` → `npx patchright install chromium` → `npm run build` → `npm run start`。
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

TOTP 密钥获取方式：微软账号安全设置 →「管理登录方式」→ 添加验证器应用 → 二维码页选「手动输入代码」，那串字符就是。

> 填完 `.env` 直接重新双击 `一键启动.bat` 即可生效，**不需要重新编译**（`.env` 与 `config.json` 都是运行时读取的）。

---

## 常用配置

配置文件 `config.json`，改完重新双击启动即可。完整字段说明见 [`README.upstream.md`](README.upstream.md#configuration-options)。

| 配置项 | 默认 | 说明 |
| --- | --- | --- |
| `headless` | `false` | 是否隐藏浏览器窗口。`false` 更接近真人，建议保持 `false` |
| `clusters` | `1` | 并发账号数。多账号挂机可调高，但风控风险也随之上升 |
| `accountDelay.min/max` | `1min` / `3min` | 账号之间的随机间隔 |
| `workers.doDesktopSearch` | `true` | 是否做 PC 搜索任务 |
| `workers.doMobileSearch` | `true` | 是否做移动端搜索任务 |
| `workers.doBonusSearches` | `false` | 是否在额度外继续刷额外搜索（收益低、风险高） |
| `workers.doVisualSearch` | `false` | 是否做视觉搜索连续任务 |
| `searchSettings.parallelSearching` | `true` | PC / 移动搜索并行执行 |
| `searchSettings.searchDelay` | `30sec`~`1min` | 搜索之间的随机延迟，别调太低 |
| `debugLogs` | `false` | 排查问题时打开，会输出详细日志 |
| `webhook.*` | 关闭 | 支持 Discord / Telegram / ntfy 推送跑分结果 |

风控建议：`clusters` 保持 `1`，`accountDelay` 不要低于默认值，`doBonusSearches` 保持关闭，`headless` 保持 `false`。

---

## 更新到最新版本

**离线包 / ZIP 解压用户（推荐）**：双击 `更新.bat`。

更新器会：

1. 查询本仓库最新的 Release 标签（无 Release 时回退到 `main` 最新提交）；
2. 与本地 `update-state.json` 记录的版本比对，相同则直接退出，不重复下载；
3. 只下载 **1–2 MB 的源码包**，覆盖 `src\`、`scripts\`、`package.json` 等代码文件；
4. 自动补装新增依赖（`npm install`）、清空并重新编译 `dist\`；
5. 写入新的版本记录。

**不会动的文件**：`.env`（账号）、`config.json`（你的配置）、`sessions\`（登录会话）、`node\`、`browsers\`、`node_modules\`。所以更新后不用重新登录、不用重新填账号。

其他用法：

```bat
更新.bat -Force          :: 强制重新同步一次（版本相同也执行）
update.ps1 -Repo 用户名/仓库名   :: 指向你自己的 fork
```

**git clone 用户**：

```bash
git pull
npm install      # 依赖有变化时
npm run build
```

> 更新需要访问 GitHub；大陆网络环境可能需要先开代理，否则会在下载阶段报错退出（不影响现有文件，可稍后重试）。
>
> 更新器只同步代码，不覆盖你自己改过的 `config.json`。如果上游新增了配置项，脚本启动时会打印缺失项提示，按提示补进 `config.json` 即可。

---

## 常见问题

**Q：双击后一闪而过 / 报 `No accounts found in environment`**
`.env` 里没有有效的 `ACCOUNT_N_EMAIL`。启动器检测到没填会自动打开记事本，填好保存后再双击。

**Q：报 `config.json not found`**
删掉了配置文件。重新双击启动器会自动从 `config.example.json` 生成。

**Q：登录卡住 / 需要验证码 / 要求手机验证**
先手动登录一次并保存会话：

```
npm run manual-login -- --email 你的邮箱@outlook.com
```

会打开可见浏览器，你手动完成登录，停留在 `rewards.bing.com` 五秒后自动保存会话并退出。之后自动运行会复用该会话。
会话文件在 `sessions\` 目录，登录异常时可整个删掉重来。

**Q：Windows 提示"已保护你的电脑"（SmartScreen）**
未签名的批处理脚本常见提示，点「更多信息」→「仍要运行」。

**Q：任务跑到一半退出 / 报登录错误**
多数是会话过期或微软风控。删掉 `sessions\` 后用 `manual-login` 重新登录，并适当加大 `accountDelay`。

**Q：想定时每天自动跑**
用 Windows「任务计划程序」新建基本任务，操作选「启动程序」，程序填 `一键启动.bat` 的完整路径，起始位置填该 bat 所在目录。

**Q：修改配置后需要重新编译吗？**
不需要。`config.json`、`.env` 都是运行时读取，改完重新双击启动即可。只有改了 `src\` 下的源码才需要重新 `npm run build`。

**Q：安全吗？会不会读取我的其他数据？**
脚本使用独立的 Chromium 实例与独立配置目录，只访问 Microsoft Rewards / Bing 相关域名，会话与配置都保存在本目录内。但请注意：**这是第三方脚本，请自行审查源码后再使用**，不要把账号交给任何你不信任的构建产物。

---

## 目录结构

```
Microsoft-Rewards-Windows\
├── 一键启动.bat              # Windows 一键启动入口
├── 更新.bat                  # 一键更新（调用 update.ps1）
├── update.ps1                # 更新器：拉最新源码 -> npm install -> 重新编译
├── config.example.json       # 配置模板
├── env.example               # 账号模板
├── package.json              # npm 依赖与脚本
├── tsconfig.json
├── src\                      # TypeScript 源码
│   ├── index.ts              # 主流程入口
│   ├── browser\              # 浏览器、登录、指纹
│   ├── functions\activities\ # 各类积分任务实现
│   ├── logging\              # 日志与 webhook 推送
│   └── util\                 # 配置加载、会话、代理等
├── scripts\                  # 构建、API、Docker 辅助脚本
├── LICENSE                   # GPL-3.0
└── README.upstream.md        # 上游英文文档（完整配置表格）
```

---

## 维护与升级

同步上游新版本的大致流程：

```bash
git remote add upstream https://github.com/TheNetsky/Microsoft-Rewards-Script.git
git fetch upstream
git merge upstream/v4        # 解决冲突（主要是 README 与启动脚本）
npm install
npm run build                # 验证能编译
git tag v4.x.y && git push --tags
```

然后重新打包离线包（便携 Node + `browsers\` + `node_modules` + `dist`）并上传到对应 Release 即可。

**发版即生效**：用户端的 `更新.bat` 读取的是 `releases/latest` 的 tag，所以你只要发布新 Release，用户双击 `更新.bat` 就能拉到该 tag 的源码并自动重新编译——不需要重新下载 400 MB 离线包。因此更新 Release 时：

1. 打 tag（如 `v4.4.0`）并发布 Release；
2. 顺带上传新的离线包 asset（新用户首次下载用）；
3. 用户端：老用户 `更新.bat` 增量更新，新用户下离线包。

发版前建议自测：清空 `dist\` 与 `sessions\`，用一个测试账号完整跑一遍；再在旧版本目录里跑一次 `更新.bat`，确认能正常升到新 tag。

---

## 协议与致谢

- 本项目基于 [TheNetsky/Microsoft-Rewards-Script](https://github.com/TheNetsky/Microsoft-Rewards-Script)（作者 **Netsky**）修改分发，遵循 **GPL-3.0-or-later**，原始许可证见 [LICENSE](LICENSE)。
- 根据 GPL，本仓库与离线包内均提供完整源码。
- 上游文档：[README.upstream.md](README.upstream.md)；上游 Discord 社区见上游仓库。
- 本仓库仅新增了 Windows 启动脚本、中文说明与打包方式，核心功能与自动化逻辑的功劳属于上游作者与贡献者。
