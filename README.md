# JAUUYOO Connect

把**本机的 AI 助手**接到**本机的 JAUUYOO 训练 App**。

读完你的训练记录、周汇总、PB、计划；也能让 AI 建课程、排计划、开始/暂停/停止一场训练。

- 全部走 `127.0.0.1` 回环，数据不出本机，不经过任何云端。
- 不需要服务器、不需要账号、不需要 API Key。
- App 关闭即不可用（这是设计，不是故障）。

## 三条接入路径

| 你的宿主 | 走哪条 | 用户操作 |
|---|---|---|
| Claude Code（CLI / Desktop / VS Code） | 插件市场，一条命令 | 2 行命令 |
| WorkBuddy / CodeBuddy | 插件或技能目录 | 1 次安装 |
| 豆包、千问办公、Trae、Cherry Studio 等 | MCP 连接器（STDIO 或 HTTP） | 填 2～3 栏 |

每种宿主的图文步骤见 [`docs/hosts/`](docs/hosts/)。

## 前置检查

1. JAUUYOO 桌面版正在运行。
2. App 内按 `Ctrl+Shift+M` 打开「MCP 连接」面板，确认显示**服务运行中**。
3. 只需要读数据就可以直接用；要让 AI **写**（建计划、开训练），在面板里点「切换写权限」。

端点默认 `http://127.0.0.1:18765/mcp`，被占用时会漂到 `18766–18774`。
本仓库所有脚本都**运行时读取** App 写下的 `connection.json`，所以端口变了也不用改配置。

## 一条命令装好（推荐）

```powershell
pwsh -File .\install.ps1
```

它会自动识别本机已装的 WorkBuddy / Claude Code / Trae：写入 MCP 配置、落地 skill 副本，端口取自 `connection.json`。
只动本仓库自己的条目（`jauuyoo-app`），覆盖前备份为 `*.bak-jauuyoo-<时间戳>`。

- 只装某一家：`-Hosts workbuddy`（可逗号分隔多个）
- 只看会改什么：`-DryRun`
- 卸载：`-Uninstall`
- App 没启动时脚本直接退出（退出码 2），不会写半套配置

豆包电脑版没有可写的本地配置，需要在「自定义连接器」里手动填三栏；图文步骤见 [docs/hosts/doubao.md](docs/hosts/doubao.md)。

## 让 AI 自己接入（一条链接）

不想背命令时，把这个链接和一句话丢给宿主里的 AI 即可：

> 读 https://cdn.jsdelivr.net/gh/HAI-SHAN/jauuyoo-connect@main/START.md ，按里面的步骤把 JAUUYOO 接进来，做完按它要求的格式汇报。

`START.md` 是写给模型看的接入协议：怎么读端点、有 shell 跑哪条命令、没 shell 给什么 JSON、重启谁、验收调哪几个工具、失败怎么报。
仓库根目录的 `bootstrap.ps1` 只做「下载 + 展开 + 调用 `install.ps1`」，便于审计。

## 快速自检

```powershell
pwsh -File .\plugins\jauuyoo-app\skills\jauuyoo-app\scripts\jauuyoo.ps1 -Action doctor
```

输出会告诉你：端点、App 是否在跑、工具数量、写权限状态。再跑 `-Action tools` 列出全部工具。

## 目录结构

```
.claude-plugin/marketplace.json      Claude Code 市场清单
plugins/jauuyoo-app/                 一个插件，两家宿主的清单
  ├─ .claude-plugin/plugin.json      Claude Code
  ├─ .codebuddy-plugin/plugin.json   WorkBuddy / CodeBuddy
  └─ skills/jauuyoo-app/             技能本体（SKILL.md + 脚本 + 参考）
mcp/stdio-bridge.ps1                 把 STDIO 转成 HTTP（给只支持 STDIO 的宿主）
docs/hosts/                          各宿主接入步骤
```

## 安全边界

- 令牌只存在本机 `%USERPROFILE%\AppData\LocalLow\JAUUYOO\JAUUYOO\mcp\`，本仓库不含任何凭据。
- 脚本不联网、不上报、不写系统目录。
- 写操作默认关闭；破坏型操作（删计划）还需要额外的 `confirm: true`。

## 许可

MIT，见 [LICENSE](LICENSE)。
