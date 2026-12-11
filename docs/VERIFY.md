# 本机验证记录

## 2026-12-12 · 新构建（34 工具）

**产物**：`BuildIL2CppBuild\20261212_013604\TestBuild_JAUUYOO_20261212_013604.exe`（2.3 GB，IL2CPP，ProductName `JAUUYOO(Test)`）

| 项 | 结果 |
|---|---|
| `-Action doctor` | 通过：握手 `2025-06-18`，工具数 **34** |
| `-Action tools` | 34 个工具全部列出 |
| 只读验收 `e2e-verify.ps1` | **21 / 21 通过**（exit 0） |
| 含写验收 `-Mutating` | **26 / 26 通过**（exit 0）：`create_plan` 建、`delete_plan` 缺 confirm 被拦、补 confirm 删除、计划已清理 |
| STDIO 桥 | 握手、通知、`tools/list` 均正常，stdout 只出 JSON-RPC |

**构建本身被标记失败**：`Sentry Native BuildPostProcess failed`，原因是
`Custom-Package\package-release\Plugins\Windows\Sentry~` 目录不存在（该目录下没有任何文件）。
玩家产物完整可用，但每次 Windows 构建都会在最后一步报错。

## 发现并修复

1. **连接文件选错**：测试包的 `connection.json` 落在 `LocalLow\JAUUYOO\JAUUYOO(Test)\mcp\`，
   正式包在 `JAUUYOO\JAUUYOO\mcp\`。旧脚本固定读正式目录，会拿到已退出实例的过期端点。
   已改为扫描全部 `*\mcp\connection.json` 取**最近写入**的一份（`jauuyoo.ps1` 与 `stdio-bridge.ps1` 同步修）。
2. **空数组误判**：`list_train_records` 返回 `records: []` 时，PowerShell `ConvertFrom-Json`
   把 `[]` 变成 `$null`，验收脚本误报失败。已把断言改为判断字段是否存在。

## 未验证

- 豆包自定义连接器（STDIO 表单实填）
- Claude Code 插件市场一条命令
- 团结 AI（`C:\Program Files\Tuanjie\Tuanjie AI` 为空目录）
- WorkBuddy / Trae 重启后是否真正加载技能与新 MCP 条目
