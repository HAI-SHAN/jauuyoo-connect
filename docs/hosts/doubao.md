# 豆包桌面版（手动添加自定义连接器）

豆包目前没有“一条链接自动安装”的入口，只能在「自定义连接器」里手动填。
推荐先用 **HTTP**：不用克隆仓库、不用装脚本，填三栏就能用；如果本机 `18765` 经常被占用，再看文末的 STDIO 备选。

> 自定义连接器只支持**本地电脑版豆包**。网页版、手机版访问不到 `127.0.0.1`，请在安装 JAUUYOO 的同一台电脑上操作。

一句话版：豆包电脑版 →「插件·技能」→「+ 添加」→「新建自定义连接器」，名称 `JAUUYOO`、类型 `HTTP`、URL 填 App 面板里的端点；保存后到设置里打开开关，新开对话即可。

## 一、前置条件

1. JAUUYOO 桌面版正在运行。
2. App 内按 `Ctrl+Shift+M` 打开「MCP 连接」面板，确认显示**服务运行中**。
3. 复制面板上的端点，默认是 `http://127.0.0.1:18765/mcp`。端口被占用时 App 会漂到 `18766–18774`，**以面板显示为准**，不要照抄固定端口。

## 二、添加连接器

1. 打开豆包电脑版的「工作模式」。
2. 左侧进入「插件·技能」。
3. 点右上角「+ 添加」→「新建自定义连接器」。

![在插件·技能里新建自定义连接器](../assets/hosts/doubao/01-custom-connector-entry.png)

4. 按下表填写，然后保存：

| 栏位 | 填什么 |
|---|---|
| 服务器名称 | `JAUUYOO` |
| 传输类型 | `HTTP` |
| 服务器 URL | 第 1 步从 App 面板复制的端点，例如 `http://127.0.0.1:18765/mcp` |
| 自定义 Headers | 留空 |

![填写 JAUUYOO 的 HTTP 连接器](../assets/hosts/doubao/02-fill-http.png)

5. 进入「设置」→「插件·技能·连接器」，在「个人」下找到 `JAUUYOO`，打开右侧开关。

![在设置里打开 JAUUYOO 连接器](../assets/hosts/doubao/03-enable-connector.png)

## 三、验收

新开一个豆包对话，发送：

> 调用 `get_server_info`，告诉我 `running`、`toolCount`、`allowMutating`、`port`。

期望结果：

- `running = true`
- `toolCount = 34`
- `allowMutating = false`（默认只读）
- `port = 18765`（或 App 面板显示的实际端口）

四项都对得上，说明「豆包 → JAUUYOO MCP」已经真正走通，而不只是连接器开关变绿。

## 四、常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| 保存后连不上 | JAUUYOO 没启动，或 URL 少了 `/mcp` | 先开 App，按 `Ctrl+Shift+M` 确认服务运行中，再核对 URL |
| 昨天能用、今天连不上 | 端口被别的程序占用，App 漂到新端口 | 回 App 面板复制当前端点，改连接器 URL |
| 开关是灰的/找不到 JAUUYOO | 没在「个人」分类下，或没保存成功 | 回「插件·技能·连接器」重新进入，确认在「个人」里 |
| 连接器绿了但工具列表没有 | 豆包只在启动/新对话时拉工具 | 完全退出豆包再打开，新开一个对话 |
| 想让 AI 建计划、开训练 | 写权限默认关闭 | 回 App 面板点「切换写权限」，再重试；只读时写工具会返回 `-32600` |

## 五、备选：STDIO（端口漂移时更稳）

HTTP 的缺点是 URL 里写死了端口；如果用户机器上 `18765` 经常被占用，可以改用 STDIO 桥接。

1. 克隆仓库：

```powershell
git clone https://github.com/HAI-SHAN/jauuyoo-connect.git $env:USERPROFILE\jauuyoo-connect
```

2. 在豆包里新建自定义连接器，按下表填写：

| 栏位 | 填什么 |
|---|---|
| 服务器名称 | `JAUUYOO` |
| 传输类型 | `STDIO` |
| 运行命令 | `pwsh` |
| 参数 | `-NoProfile -ExecutionPolicy Bypass -File "C:\Users\<你>\.jauuyoo-connect\mcp\stdio-bridge.ps1"` |

没有 `pwsh` 就把运行命令换成 `powershell`，参数不变。STDIO 桥接会在运行时读取 App 写下的 `connection.json`，所以端口漂了也不用改配置。
