# 豆包桌面版

豆包的自定义连接器只支持本机使用，两种传输：HTTP 和 STDIO。**推荐 STDIO**，
因为它不需要端口、不需要令牌，端口漂了也不受影响。

## 一、先拿到桥接脚本

```powershell
git clone https://github.com/HAI-SHAN/jauuyoo-connect.git $env:USERPROFILE\jauuyoo-connect
```

记下这个路径：`C:\Users\<你>\.jauuyoo-connect\mcp\stdio-bridge.ps1`

## 二、填表

豆包 → 设置 → 连接器 → 新建自定义连接器：

| 栏位 | 填什么 |
|---|---|
| 服务器名称 | `JAUUYOO 训练数据` |
| 传输类型 | `STDIO` |
| 运行命令 | `pwsh` |
| 参数 | `-NoProfile -ExecutionPolicy Bypass -File "C:\Users\<你>\.jauuyoo-connect\mcp\stdio-bridge.ps1"` |

没有 `pwsh`？把 `pwsh` 换成 `powershell`，参数不变。

## 三、验证

在豆包里说：

> 用 JAUUYOO 的工具看看我上周练得怎么样

第一次调用会拉起桥接进程；App 没开时它会明确告诉你"本地服务不可用"，不会静默失败。

## 备选：HTTP 方式

传输类型选 `HTTP`，URL 填 `http://127.0.0.1:18765/mcp`。
缺点是端口写死；端口被占用时会连不上，得回 App 面板看真实端口再来改。
