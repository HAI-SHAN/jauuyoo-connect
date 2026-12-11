# 本机验证记录

日期：2026-12-12
机器：Windows / PowerShell 7.6.4
App：`Builds\Windows\CheeryooMcpTest.exe`（服务自报 `CheeryooMCP 0.1.0`，**2 个工具**）

## 已验证

| 项 | 结果 | 说明 |
|---|---|---|
| `-Action doctor` | 通过 | 端点 `http://127.0.0.1:18765/mcp`，握手 `2025-06-18`，读到 `connection.json` |
| `-Action tools` | 通过 | 返回 `get_metric`、`get_server_info` |
| `-Action info` | 通过 | 返回 server/version/protocolVersion/toolCount |
| STDIO 桥：握手 | 通过 | `initialize` 原样转发并回传 result |
| STDIO 桥：通知 | 通过 | `notifications/initialized` 不回包，不污染 stdout |
| STDIO 桥：工具列表 | 通过 | `tools/list` 结果逐行输出，宿主可直接解析 |
| App 停止后的 doctor | 通过 | 明确提示"目标计算机积极拒绝"并指向 `-Action doctor` |
| App 停止后的桥 | 通过 | 返回 `-32000` + 中文可操作提示，不静默挂起 |
| 技能落盘 | 通过 | `~/.workbuddy/skills/jauuyoo-app`、`~/.trae-cn/skills/jauuyoo-app` |
| WorkBuddy MCP 条目 | 通过 | `~/.workbuddy/mcp.json` 中 `mcp-for-app` 已置 `disabled:false`（原文件备份为 `mcp.json.bak-jauuyoo`） |

## 未验证（需补）

1. **34 工具的真实构建**：本机现有 exe 是 9 月的 MCP 样件，只注册了 2 个工具。工具级断言要在新构建上重跑。
2. **豆包 GUI**：自定义连接器（STDIO）表单未实填，需确认"运行命令 + 参数"两栏是否接受带空格路径。
3. **Claude Code**：本机未安装，插件市场一条命令未实跑。
4. **团结 AI**：`C:\Program Files\Tuanjie\Tuanjie AI` 为空目录，入口位置待确认。
5. **宿主重启后是否加载**：WorkBuddy / Trae 均为已运行状态，技能与 MCP 需重开会话才生效。

## 结论

传输层与脚本层已经可用：端口发现、握手、会话、通知、错误提示全部走通；
剩下的都是"宿主侧 UI 能不能填进去"的问题，不影响仓库结构。
