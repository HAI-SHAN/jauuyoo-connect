# 任意 MCP 宿主（通用）

## 有 shell 的宿主 → 用技能

把 `plugins/jauuyoo-app/skills/jauuyoo-app` 整个目录放进宿主的技能目录
（常见：`~/.agents/skills/`、`~/.claude/skills/`、`~/.codebuddy/skills/`、`~/.kimi-code/skills/`）。

技能靠 `scripts/jauuyoo.ps1` 直接调 HTTP，**不依赖任何 MCP 注册**。

## 只能配 MCP 的宿主 → 二选一

### HTTP（最省事，但端口写死）

```json
{
  "mcpServers": {
    "jauuyoo-activehealth": {
      "type": "http",
      "url": "http://127.0.0.1:18765/mcp",
      "transport": "streamable-http",
      "timeout": 60000
    }
  }
}
```

### STDIO（抗端口漂移，推荐）

```json
{
  "mcpServers": {
    "jauuyoo-activehealth": {
      "command": "pwsh",
      "args": [
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-File", "C:\\Users\\<你>\\.jauuyoo-connect\\mcp\\stdio-bridge.ps1"
      ]
    }
  }
}
```

## 鉴权

回环默认免鉴权。只有用户在 App 里开了 LAN 模式才需要
`"headers": { "Authorization": "Bearer <token>" }`，令牌在
`%USERPROFILE%\AppData\LocalLow\JAUUYOO\JAUUYOO\mcp\mcp_access_token.txt`。

**不要把令牌提交进任何仓库。**
