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

---

## 2026-12-12 04:32 · 构建 `20261212_041532`（提示词镜像 + 自清理修复）

| 项 | 结果 |
|---|---|
| 构建 | `Build Finished, Result: Success`，0 个 `error CS`，产物 `TestBuild_JAUUYOO_20261212_041532.exe` + `GameAssembly.dll` 86 MB |
| 只读 e2e | **23/23 PASS**（exit 0） |
| 写链路 e2e | **29/29 PASS**（exit 0，`-Mutating`） |
| 资源 | `resources/list` = 6；新增 `jauuyoo://prompt/weekly_review｜analyze_last_workout｜plan_next_workout`（`text/markdown`），`weekly_review` 读取 118 字 |
| 自清理 | `历史 E2E 残留已清空 清理 0 条，剩余 0 条`；create → list → 缺 confirm 拦截 → confirm 删除 → 列表已清理 |
| 安装器 | `install.ps1` 识别已有等价条目 `mcp-for-app`，跳过写入，未新增备份文件；`connection.json` 增加 TCP 探活 |
| 一条链接 | `bootstrap.ps1` 经 jsDelivr 实测跑通（下载 → 展开 → install → skill 落地）；GitHub raw 因 CDN 缓存约 5 分钟后生效 |
| WorkBuddy 加载 | 重启后 `mcp-tool-list.json` 出现 34 工具条目（`get_server_info`/`list_plans`/`get_weekly_summary`/`delete_plan` 均在），证明配置已生效 |

修复说明：

1. **`__E2E_GATE__` 残留根因**：旧脚本把 `create_plan('__E2E_GATE__')` 当只读闸门探针，写权限开着时会真的建计划且无收尾。
   现改为 `delete_plan(id='__e2e_probe__', confirm=true)`（两种权限都不落数据），写链路加 `try/finally`，开头清扫 `__E2E_*`。
2. **`bootstrap.ps1` 参数名坑**：`-Args` 撞 PowerShell 保留变量（`iex` 场景直接抛 "Cannot overwrite variable Args"），改名 `-InstallerArgs`。
