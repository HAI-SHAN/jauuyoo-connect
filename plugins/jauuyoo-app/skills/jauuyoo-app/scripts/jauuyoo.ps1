#requires -Version 5.1
<#
  JAUUYOO 本地 MCP 客户端（技能底层）
  用法：
    jauuyoo.ps1 -Action doctor
    jauuyoo.ps1 -Action tools
    jauuyoo.ps1 -Action call -Tool get_weekly_summary -Args '{"days":7}'
    jauuyoo.ps1 -Action info
    jauuyoo.ps1 -Action prompt -Name weekly_review -Args '{"days":7}'
    jauuyoo.ps1 -Action resource -Name 'jauuyoo://train/recent'
  说明：端点运行时从 App 写下的 connection.json 读取，端口漂移无需改配置。
#>
[CmdletBinding()]
param(
  [ValidateSet('doctor', 'tools', 'call', 'info', 'prompt', 'resource')]
  [string]$Action = 'doctor',
  [string]$Tool,
  [string]$Args = '{}',
  [string]$Name,
  [string]$Uri
)

$ErrorActionPreference = 'Stop'
$script:SessionId = $null
$script:Endpoint = $null
$script:Headers = @{}
$script:ConnFile = $null
$script:Conn = $null

function Find-ConnectionFile {
  # 同一台机器可能同时存在正式包与测试包（LocalLow\JAUUYOO\JAUUYOO 与 JAUUYOO(Test)），
  # 取最近写入的那份，避免读到已退出实例留下的过期端点。
  $cands = @()
  $primary = Join-Path $env:USERPROFILE 'AppData\LocalLow\JAUUYOO\JAUUYOO\mcp\connection.json'
  if (Test-Path -LiteralPath $primary) { $cands += Get-Item -LiteralPath $primary }
  $root = Join-Path $env:USERPROFILE 'AppData\LocalLow'
  if (Test-Path -LiteralPath $root) {
    $cands += Get-ChildItem -LiteralPath $root -Recurse -Depth 4 -Filter 'connection.json' -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -match '\\mcp\\connection\.json$' }
  }
  if (-not $cands -or $cands.Count -eq 0) { return $null }
  return ($cands | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}

function Resolve-Endpoint {
  param([string]$Override)
  if ($Override) { $script:Endpoint = $Override; return }
  if ($env:JAUUYOO_MCP_URL) { $script:Endpoint = $env:JAUUYOO_MCP_URL; return }

  $script:ConnFile = Find-ConnectionFile
  if (-not $script:ConnFile) {
    throw "找不到 connection.json。`n请先启动 JAUUYOO 桌面版，按 Ctrl+Shift+M 打开「MCP 连接」面板，确认服务运行中。"
  }
  $script:Conn = Get-Content -LiteralPath $script:ConnFile -Raw -Encoding UTF8 | ConvertFrom-Json
  $server = $null
  if ($script:Conn.mcpServers) { $server = $script:Conn.mcpServers.PSObject.Properties.Value | Select-Object -First 1 }
  if (-not $server -or -not $server.url) { throw "connection.json 里没有 url：$($script:ConnFile)" }
  $script:Endpoint = [string]$server.url
  if ($server.headers) {
    $server.headers.PSObject.Properties | ForEach-Object { $script:Headers[$_.Name] = [string]$_.Value }
  }
}

function Send-Rpc {
  param([hashtable]$Payload, [switch]$Notify)

  $body = $Payload | ConvertTo-Json -Depth 12 -Compress
  $h = @{
    'Content-Type' = 'application/json'
    'Accept'       = 'application/json, text/event-stream'
  }
  foreach ($k in $script:Headers.Keys) { $h[$k] = $script:Headers[$k] }
  if ($script:SessionId) { $h['Mcp-Session-Id'] = $script:SessionId }

  try {
    $resp = Invoke-WebRequest -Uri $script:Endpoint -Method Post -Headers $h `
      -Body ([Text.Encoding]::UTF8.GetBytes($body)) -UseBasicParsing -TimeoutSec 60
  }
  catch {
    $detail = $_.Exception.Message
    try {
      $r = $_.Exception.Response
      if ($r) {
        $sr = New-Object System.IO.StreamReader($r.GetResponseStream())
        $detail = $sr.ReadToEnd()
      }
    } catch { }
    throw "MCP 调用失败：$detail`n端点：$($script:Endpoint)`n→ 先跑 -Action doctor 确认 App 在运行、端口没变。"
  }

  $sid = $resp.Headers['Mcp-Session-Id']
  if ($sid) { $script:SessionId = [string]$sid }
  if ($Notify) { return $null }

  $text = $resp.Content
  if ($text -is [byte[]]) { $text = [Text.Encoding]::UTF8.GetString($text) }
  $ct = [string]$resp.Headers['Content-Type']

  if ($ct -match 'event-stream') {
    $events = @()
    foreach ($line in ($text -split "`r?`n")) {
      if ($line -match '^data:\s*(.+)$') { $events += $Matches[1] }
    }
    if ($events.Count -eq 0) { throw "服务端返回了空事件流" }
    return ($events[-1] | ConvertFrom-Json)
  }
  if ([string]::IsNullOrWhiteSpace($text)) { return $null }
  return ($text | ConvertFrom-Json)
}

function Connect-Mcp {
  $init = @{
    jsonrpc = '2.0'; id = 1; method = 'initialize'
    params  = @{
      protocolVersion = '2025-06-18'
      capabilities    = @{}
      clientInfo      = @{ name = 'jauuyoo-skill'; version = '0.1.0' }
    }
  }
  $r = Send-Rpc -Payload $init
  Send-Rpc -Payload @{ jsonrpc = '2.0'; method = 'notifications/initialized' } -Notify | Out-Null
  return $r
}

function Get-ResultPayload {
  param($Rpc)
  if ($null -eq $Rpc) { throw "服务端没有返回内容" }
  if ($Rpc.error) {
    $code = $Rpc.error.code
    $msg = $Rpc.error.message
    $hint = switch ($code) {
      -32600 { "写操作未启用：在 App「MCP 连接」面板点『切换写权限』后重试。" }
      -32602 { "工具名不对：先 -Action tools 核对名称。" }
      default { "" }
    }
    throw "工具返回错误 [$code] $msg`n$hint"
  }
  $res = $Rpc.result
  if ($res -and $res.isError) {
    $t = ($res.content | ForEach-Object { $_.text }) -join "`n"
    throw "工具执行失败：$t"
  }
  return $res
}

try {
  Resolve-Endpoint -Override $Uri
}
catch {
  Write-Error $_.Exception.Message
  exit 2
}

switch ($Action) {

  'doctor' {
    Write-Host "端点      : $($script:Endpoint)"
    Write-Host "配置文件  : $($script:ConnFile)"
    if ($script:Conn) {
      Write-Host "服务版本  : $($script:Conn.serverInfo.name) $($script:Conn.serverInfo.version)"
      Write-Host "写权限    : $(if ($script:Conn.allowMutating) { '已开启' } else { '未开启（只读）' })"
    }
    try {
      $init = Connect-Mcp
      Write-Host "握手      : 成功（协议 $($init.result.protocolVersion)）"
      $tools = Get-ResultPayload (Send-Rpc -Payload @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{} })
      $n = @($tools.tools).Count
      Write-Host "工具数量  : $n"
      if ($n -eq 0) { Write-Host "警告      : 没有拿到任何工具。" -ForegroundColor Yellow }
    }
    catch {
      Write-Host "握手      : 失败" -ForegroundColor Red
      Write-Host $_.Exception.Message -ForegroundColor Red
      exit 1
    }
  }

  'tools' {
    $init = Connect-Mcp
    $tools = Get-ResultPayload (Send-Rpc -Payload @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{} })
    $out = foreach ($t in $tools.tools) {
      [pscustomobject]@{
        name        = $t.name
        description = ($t.description -split "`n")[0]
      }
    }
    $out | Format-Table -AutoSize
  }

  'info' {
    $init = Connect-Mcp
    $res = Get-ResultPayload (Send-Rpc -Payload @{
        jsonrpc = '2.0'; id = 2; method = 'tools/call'
        params  = @{ name = 'get_server_info'; arguments = @{} }
      })
    $res.content | ForEach-Object { $_.text }
  }

  'call' {
    if (-not $Tool) { throw "缺少 -Tool" }
    $argObj = $null
    if ([string]::IsNullOrWhiteSpace($Args)) { $Args = '{}' }
    try { $argObj = $Args | ConvertFrom-Json } catch { throw "-Args 不是合法 JSON：$Args" }
    if ($null -eq $argObj) { $argObj = @{} }

    $init = Connect-Mcp
    $res = Get-ResultPayload (Send-Rpc -Payload @{
        jsonrpc = '2.0'; id = 2; method = 'tools/call'
        params  = @{ name = $Tool; arguments = $argObj }
      })
    if ($res.content) {
      $res.content | ForEach-Object { $_.text }
    }
    else {
      $res | ConvertTo-Json -Depth 12
    }
  }

  'prompt' {
    if (-not $Name) { throw "缺少 -Name" }
    $argObj = @{}
    if (-not [string]::IsNullOrWhiteSpace($Args)) {
      $argObj = $Args | ConvertFrom-Json
    }
    $init = Connect-Mcp
    $res = Get-ResultPayload (Send-Rpc -Payload @{
        jsonrpc = '2.0'; id = 2; method = 'prompts/get'
        params  = @{ name = $Name; arguments = $argObj }
      })
    $res.messages | ForEach-Object { $_.content.text }
  }

  'resource' {
    if (-not $Name) { throw "缺少 -Name（例如 jauuyoo://connection）" }
    $init = Connect-Mcp
    $res = Get-ResultPayload (Send-Rpc -Payload @{
        jsonrpc = '2.0'; id = 2; method = 'resources/read'
        params  = @{ uri = $Name }
      })
    $res.contents | ForEach-Object { $_.text }
  }
}
