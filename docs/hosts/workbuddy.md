# WorkBuddy / CodeBuddy

两种装法，选一种。

## 方式一：插件目录（推荐）

```powershell
# 克隆到本地任意位置
git clone https://github.com/HAI-SHAN/jauuyoo-connect.git $env:USERPROFILE\jauuyoo-connect

# 指向插件目录启动（临时会话）
codebuddy --plugin-dir "$env:USERPROFILE\jauuyoo-connect\plugins\jauuyoo-app"
```

插件根目录同时放了 `.codebuddy-plugin/plugin.json` 与 `skills/`，
WorkBuddy / CodeBuddy 会按自己的规则发现技能。

## 方式二：只装技能（最省事）

```powershell
$dst = "$env:USERPROFILE\.codebuddy\skills"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item "$env:USERPROFILE\jauuyoo-connect\plugins\jauuyoo-app\skills\jauuyoo-app" $dst -Recurse -Force
```

## 想用原生 MCP 工具（可选）

写 `%USERPROFILE%\.workbuddy\mcp.json` 或 `%USERPROFILE%\.codebuddy\.mcp.json`：

```json
{
  "mcpServers": {
    "jauuyoo-activehealth": {
      "type": "http",
      "url": "http://127.0.0.1:18765/mcp",
      "headers": {}
    }
  }
}
```

注意：这条写死了端口。端口被占用时它会失效，而技能不会。

## 验证

新开一个会话（改配置对已开会话不生效），问"我上周练得怎么样"。
