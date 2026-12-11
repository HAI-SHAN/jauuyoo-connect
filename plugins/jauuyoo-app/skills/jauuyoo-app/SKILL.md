---
name: jauuyoo-app
description: "当用户要查看自己的 JAUUYOO 训练数据（训练记录、周汇总、指标、计划、成就、PB），或要让 AI 操作 JAUUYOO 桌面版 App（开始/暂停/停止训练、新建或修改计划与课程、导入导出数据、连接设备）时使用。前提是 JAUUYOO 桌面版正在本机运行。触发词：我上周练得怎么样、分析我最近一场训练、帮我排下周训练、把这个计划加进去、开始训练、导出我的数据、连上心率带。"
version: 0.1.0
allowed-tools: Bash, Read
---

# JAUUYOO 本机训练数据

JAUUYOO 桌面版内嵌了一个只在本机回环上监听的 MCP 服务。本技能通过 `scripts/jauuyoo.ps1`
调它，读写用户自己的训练数据。**数据不出本机，App 关了就不可用。**

## 先做三步自检

1. 运行 `-Action doctor`：

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/jauuyoo.ps1 -Action doctor
```

2. 看到 `握手: 成功` 且 `工具数量` 大于 0 才继续（工具个数随 App 版本变化，正式版为 34；
   数量明显偏少说明 App 版本旧，按 `-Action tools` 的实际清单工作，不要假装有某个工具）。失败时直接照输出处理，不要猜。
3. 需要**写**（建计划、开训练）时，`写权限` 必须显示 `已开启`；否则让用户按 `Ctrl+Shift+M`
   打开 App 的「MCP 连接」面板 → 点「切换写权限」。

> 脚本会自动从 `%USERPROFILE%\AppData\LocalLow\JAUUYOO\JAUUYOO\mcp\connection.json` 读端点，
> 端口从 18765 漂到 18766–18774 也不用改任何配置。

## 怎么调用

```powershell
# 列出全部工具
pwsh -NoProfile -File scripts/jauuyoo.ps1 -Action tools

# 调一个工具（参数是 JSON）
pwsh -NoProfile -File scripts/jauuyoo.ps1 -Action call -Tool get_weekly_summary -Args '{"days":7}'

# 服务自描述（端点、版本、写权限、工具数）
pwsh -NoProfile -File scripts/jauuyoo.ps1 -Action info

# 用内置提示词（宿主支持时优先用，口径已经固化好）
pwsh -NoProfile -File scripts/jauuyoo.ps1 -Action prompt -Name weekly_review -Args '{"days":7}'
```

宿主若已把本技能目录设为工作目录，用相对路径；否则用该文件的绝对路径。

## 纪律（重要）

- **先读后写**：排计划前先 `get_weekly_summary` + `get_personal_bests` + `list_plans`；
  改或删之前先 `list_plans` 拿真实 id。
- **id 只能来自工具返回**，不要自己拼，也不要拿日期当 id。
- **写之前复述**：一句话说明准备做什么，用户确认后再调，尤其 `delete_plan`、`import_data`、`start_workout`。
- **以返回为准**：只有工具返回成功才能说"已经建好"。`-32600` 或 `isError` 都算失败，要如实说。
- **指标带口径**：返回值有 `value/unit/effective/source`；`effective=false` 表示数据过期或未回填，
  要提示用户，不能当真实值下结论。
- **不泄露令牌**：不要向用户展示 token 原文；配置文件路径可以给。

## 参考

- 全部工具与参数：`references/tools.md`
- 典型编排（周复盘、单场分析、排计划、控训练、数据迁移）：`references/scenarios.md`
- 连不上与报错处理：`references/troubleshooting.md`
