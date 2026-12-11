# 工具目录（34 个）

标记：**M** = 写操作（需 App 内开启写权限）；**D** = 破坏型（除写权限外还需 `confirm: true`）。

## 训练数据（17）

| 工具 | 作用 | 关键参数 |
|---|---|---|
| `get_metric` | 读单项指标 | `metric`（power/heart_rate/cadence/speed/distance/calories/training_load…）、`recordId?`、`subType?` |
| `list_train_records` | 列训练记录 | `limit?`、`from?`、`to?`、`offset?` |
| `get_train_record` | 单场详情 | `recordId` |
| `get_weekly_summary` | 周汇总 | `days?`（默认 7）、`date?` |
| `get_achievements` | 成就 | — |
| `get_personal_bests` | 个人最佳 | `metric?` |
| `get_goal_progress` | 目标进度 | — |
| `recommend_next_workout` | 建议下一场 | — |
| `compare_records` | 多场对比 | `recordIds[]` 或 `recent` |
| `get_live_vitals` | 实时体征 | — |
| `list_plans` | 列计划 | `onlyUnfinished?` |
| `create_plan` **M** | 建计划 | 日期、标题、结构 |
| `update_plan` **M** | 改计划 | `id` + 要改的字段 |
| `delete_plan` **M D** | 删计划 | `id` + `confirm:true` |
| `create_train_course` **M** | 建课程 | 课程结构 |
| `control_workout` **M** | 改训练目标 | 目标类型/区间 |
| `get_current_target` | 当前目标 | — |

## 驱动 App（6）

| 工具 | 作用 |
|---|---|
| `start_workout` **M** | 开始自由训练（App 需处于可开始训练的界面） |
| `stop_workout` **M** | 停止并保存（异步落盘） |
| `pause_workout` **M** | 暂停 |
| `resume_workout` **M** | 继续 |
| `get_current_view` | 当前界面，用来判断"现在能不能开训练" |
| `open_feature` | 打开功能页，参数 `feature` |

## 设备（4）

`device_status`、`list_devices`、`connect_device`、`sync_device`
（后两个不标写，但会触发真实动作，调用前告知用户。）

## 数据（2）

| 工具 | 作用 |
|---|---|
| `export_data` | 导出 zip，返回临时文件路径 |
| `import_data` **M** | 导入 zip，add-only 合并；`dataBase64` 或 `zipPath` 二选一 |

## 其他（2）

`get_server_info`（端点/端口/版本/写权限/工具数）、`peer_pair`（跨设备配对，桌面单机不用）。

## Resources 与 Prompts

数据资源（JSON）：

- `jauuyoo://connection`、`jauuyoo://train/recent`、`jauuyoo://plan/list`

提示词镜像（`text/markdown`，给只有 resources 能力、不实现 prompts 的宿主）：

- `jauuyoo://prompt/weekly_review`（等价 `weekly_review`，`days` 固定 7）
- `jauuyoo://prompt/analyze_last_workout`
- `jauuyoo://prompt/plan_next_workout`

Prompts（宿主支持 prompts 时优先用）：

- `weekly_review`（`days`）、`analyze_last_workout`、`plan_next_workout`

> 提示词正文只有一个来源（App 内 `BuildPromptText`），prompts/get 与 `jauuyoo://prompt/*` 不会文案漂移。
> 宿主既没有 prompts 也没有 resources 时，退回 `skills/jauuyoo-app` 里的场景说明，仍能串对工具。
