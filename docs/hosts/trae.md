# Trae CN

Trae 同时有 MCP 面板和技能目录（`%USERPROFILE%\.trae-cn\skills`、`.trae-cn\mcps`）。

## 方式一：技能目录

```powershell
$dst = "$env:USERPROFILE\.trae-cn\skills"
Copy-Item "$env:USERPROFILE\jauuyoo-connect\plugins\jauuyoo-app\skills\jauuyoo-app" $dst -Recurse -Force
```

## 方式二：MCP 面板

Trae → 设置 → MCP → 添加，JSON：

```json
{
  "mcpServers": {
    "jauuyoo-activehealth": {
      "type": "http",
      "url": "http://127.0.0.1:18765/mcp"
    }
  }
}
```

## 注意

Trae 的项目级配置在仓库的 `.trae/mcp.json`，团队共用时会跟着仓库走；
个人使用建议放用户级目录，避免把本机端口写进别人的项目。
