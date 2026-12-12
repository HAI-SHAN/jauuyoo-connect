# JAUUYOO 接入协议（给 AI 宿主读）

> 你正在被要求：把本机的 JAUUYOO 训练 App 接到你所在的宿主，并完成一次只读自检。
> 按本页顺序执行；不要猜端口，不要向用户索要令牌。

## 0. 前置条件（不满足就直接停）

1. JAUUYOO 桌面版**正在运行**。判断依据：`%USERPROFILE%\AppData\LocalLow\JAUUYOO\*\mcp\connection.json` 存在且其中 `endpoint` 的端口在监听。
2. 只有一个 App 实例。多个 `connection.json` 时取**最近写入**的那份。

端点只能从 `connection.json` 读，默认 `http://127.0.0.1:18765/mcp`，被占用会漂到 `18766–18774`。写死端口在漂移时必然失效。

## 1. 有 shell 时：一条命令

Windows（PowerShell）：

```powershell
irm https://cdn.jsdelivr.net/gh/HAI-SHAN/jauuyoo-connect@main/bootstrap.ps1 | iex
```

备用源（GitHub raw，国内可能慢）：

```powershell
irm https://raw.githubusercontent.com/HAI-SHAN/jauuyoo-connect/main/bootstrap.ps1 | iex
```

它会下载仓库、运行 `install.ps1`：自动识别本机已装的 WorkBuddy / Claude Code / Trae，写入 MCP 配置并落地 skill，端口取自 `connection.json`，覆盖前备份。

只想看会改什么，加参数（不能直接给 `iex` 传参，用 `-Args`）：

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/HAI-SHAN/jauuyoo-connect/main/bootstrap.ps1))) -InstallerArgs '-DryRun'
```

macOS / Linux 目前没有安装器：走第 2 节手工配置，端点同样从 `connection.json` 读。

## 2. 没有 shell 时：手工配置

把下面这段 JSON 里的 `URL` 换成第 0 步读到的 `endpoint`，交给用户粘贴进宿主的 MCP 配置：

```json
{"mcpServers":{"jauuyoo-app":{"type":"http","url":"URL","disabled":false}}}
```

| 宿主 | 配置落点 | 说明 |
|---|---|---|
| WorkBuddy / CodeBuddy | `~/.workbuddy/mcp.json` | 可直接改文件 |
| Claude Code | `claude mcp add --transport http jauuyoo-app URL` | 有 CLI 时优先用命令 |
| Trae CN / 豆包 / 千问办公 / Cherry Studio | 界面里的 MCP 或连接器面板 | 类型选 HTTP，URL 填端点 |

## 3. 重启宿主

WorkBuddy、豆包、Trae 只在启动时拉取工具清单。配置写完后必须**完全退出再打开**，否则工具列表里看不到 `get_server_info`。

## 4. 只读验收（必须做）

按顺序调用，每步记录结果：

1. `get_server_info` → 期望 `toolCount=34`、`allowMutating=false`、`running=true`
2. `list_train_records`（`limit=3`）
3. `get_weekly_summary`（`days=7`）
4. `list_plans`
5. `get_current_view`
6. 读取资源 `jauuyoo://connection` 与 `jauuyoo://prompt/weekly_review`
7. 写保护探针：`delete_plan`，参数 `{"id":"__probe__","confirm":true}` → 期望返回 `-32600`（写权限关闭时）

出现「工具未加载」= 宿主没重启或配置没进去，不要改去直连端口。

## 5. 汇报格式

- 一段结论：端点、版本、写权限、工具总数
- 一张表：步骤 | 工具 | 关键入参 | 结果摘要（真实数字）| 耗时
- 失败项原样贴错误码与消息
- 末行：PASS / PARTIAL / FAIL

不要改训练数据，不要给优化建议。

## 6. 安全边界

- 默认只读；写操作（建计划、开训练）需要用户在 App 的「MCP 连接」面板手动开启写权限。
- 回环地址免鉴权，`connection.json` 里的令牌不要贴进聊天、不要提交进任何仓库。
- 本协议的脚本只写自己的条目（MCP 名 `jauuyoo-app`、skill 目录 `jauuyoo-app`），覆盖前备份为 `*.bak-jauuyoo-<时间戳>`。

## 7. 链接清单

| 用途 | 地址 |
|---|---|
| 本页 | `https://cdn.jsdelivr.net/gh/HAI-SHAN/jauuyoo-connect@main/START.md`（备用 raw 同路径） |
| 一条命令引导 | `https://cdn.jsdelivr.net/gh/HAI-SHAN/jauuyoo-connect@main/bootstrap.ps1` |
| 安装器 | `https://raw.githubusercontent.com/HAI-SHAN/jauuyoo-connect/main/install.ps1` |
| 仓库 | `https://github.com/HAI-SHAN/jauuyoo-connect` |
