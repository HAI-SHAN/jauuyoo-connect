# Claude Code

插件里同时带了技能（默认发现），不需要你手写 MCP 配置。

## 装

```bash
/plugin marketplace add HAI-SHAN/jauuyoo-connect
/plugin install jauuyoo-app@jauuyoo
```

装完 `/reload-plugins`（或重开一个会话）。

## 验证

直接问：

> 我上周练得怎么样？

模型应当先跑 `scripts/jauuyoo.ps1 -Action doctor`，握手成功且工具数大于 0 再取数
（正式版 34 个，数量偏少说明 App 版本旧）。

## 卸载

```bash
/plugin uninstall jauuyoo-app@jauuyoo
```

## 备注

- Claude Code 的 Bash 工具在 Windows 上是 git-bash，`pwsh -NoProfile -File ...` 照样能跑。
- 想固定版本：`/plugin marketplace add HAI-SHAN/jauuyoo-connect#v0.1.0`。
- 如果你只想用 MCP 工具、不要技能，用 [`generic-http.md`](generic-http.md) 的配置。
