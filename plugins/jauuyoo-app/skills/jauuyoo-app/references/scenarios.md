# 典型编排

## 周复盘

```
get_weekly_summary(days=7) → get_personal_bests() → get_goal_progress()
```

按「场次 / 总时长 / 负荷（SS、IF）/ 类型分布」讲，再点出和上周比的变化。
不要只报数字，给一句结论（练够了 / 强度偏高 / 缺恢复）。

## 单场分析

```
list_train_records(limit=5) → 选一条 → get_train_record(recordId) → get_metric(...)
```

先确认是哪一场（时间、类型、时长），再谈分段与指标。

## 排下周训练

```
get_weekly_summary(days=14) → get_personal_bests() → recommend_next_workout() → list_plans(onlyUnfinished=true)
```

拿到建议后**先给方案文字**，用户确认再 `create_plan`。计划里的 id 一律用返回值。

## 控训练

```
get_current_view() → start_workout() → pause_workout()/resume_workout() → stop_workout()
```

开始前先问：练什么、目标区间多少。停止后要告知"已保存"再提数据。

## 数据迁移

```
export_data() → 得到 zip 路径
import_data(zipPath=...)   # add-only，重复导入按 Id + 起始时间去重
```

导入前提醒用户这是合并，不会覆盖已有记录。
