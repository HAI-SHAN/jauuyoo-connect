#requires -Version 5.1
<#
  JAUUYOO STDIO -> HTTP 桥
  给只支持 STDIO 的宿主（如豆包「自定义连接器」）用：
    命令: pwsh
    参数: -NoProfile -ExecutionPolicy Bypass -File "<本文件>" -Uri http://127.0.0.1:18765/mcp
  省略 -Uri 时自动读取 App 写下的 connection.json（端口漂移也能用）。
  stdout 只输出 JSON-RPC 报文，日志一律走 stderr。
#>
[CmdletBinding()]
param(
  [string]$Uri,
  [string]$LogFile
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)

$script:Endpoint = $Uri
$script:SessionId = $null
$script:Headers = @{}

function Write-Log {
  param([string]$Message)
  $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Message
  if ($LogFile) { Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8 }
}

function Resolve-Endpoint {
  if ($script:Endpoint) { return $true }
  $primary = Join-Path $env:USERPROFILE 'AppData\LocalLow\JAUUYOO\JAUUYOO\mcp\connection.json'
  $cands = @()
  if (Test-Path -LiteralPath $primary) { $cands += Get-Item -LiteralPath $primary }
  $root = Join-Path $env:USERPROFILE 'AppData\LocalLow'
  if (Test-Path -LiteralPath $root) {
    $cands += Get-ChildItem -LiteralPath $root -Recurse -Depth 4 -Filter 'connection.json' -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -match '\\mcp\\connection\.json$' }
  }
  if (-not $cands -or $cands.Count -eq 0) { return $false }
  $file = ($cands | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName

  $conn = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
  $server = $null
  if ($conn.mcpServers) { $server = $conn.mcpServers.PSObject.Properties.Value | Select-Object -First 1 }
  if (-not $server -or -not $server.url) { return $false }
  $script:Endpoint = [string]$server.url
  if ($server.headers) {
    $server.headers.PSObject.Properties | ForEach-Object { $script:Headers[$_.Name] = [string]$_.Value }
  }
  Write-Log "resolved endpoint $($script:Endpoint)"
  return $true
}

function Send-Body {
  param([string]$Body)

  if (-not (Resolve-Endpoint)) {
    throw "找不到 JAUUYOO 的 connection.json，或 App 未启动"
  }

  $h = @{
    'Content-Type' = 'application/json'
    'Accept'       = 'application/json, text/event-stream'
  }
  foreach ($k in $script:Headers.Keys) { $h[$k] = $script:Headers[$k] }
  if ($script:SessionId) { $h['Mcp-Session-Id'] = $script:SessionId }

  $resp = Invoke-WebRequest -Uri $script:Endpoint -Method Post -Headers $h `
    -Body ([Text.Encoding]::UTF8.GetBytes($Body)) -UseBasicParsing -TimeoutSec 120

  $sid = $resp.Headers['Mcp-Session-Id']
  if ($sid) { $script:SessionId = [string]$sid }

  $text = $resp.Content
  if ($text -is [byte[]]) { $text = [Text.Encoding]::UTF8.GetString($text) }
  if ([string]::IsNullOrWhiteSpace($text)) { return @() }

  $ct = [string]$resp.Headers['Content-Type']
  if ($ct -match 'event-stream') {
    $out = @()
    foreach ($line in ($text -split "`r?`n")) {
      if ($line -match '^data:\s*(.+)$') { $out += $Matches[1] }
    }
    return $out
  }
  return @($text.Trim())
}

function Write-Out {
  param([string]$Json)
  [Console]::Out.WriteLine($Json)
  [Console]::Out.Flush()
}

Write-Log "bridge started"
if (-not (Resolve-Endpoint)) { Write-Log "WARN: endpoint not resolved yet (App not running?)" }

while ($true) {
  $line = [Console]::In.ReadLine()
  if ($null -eq $line) { break }
  if ([string]::IsNullOrWhiteSpace($line)) { continue }
  Write-Log ">>> $line"

  $id = $null
  try {
    $msg = $line | ConvertFrom-Json
    if ($msg -is [System.Array]) {
      # 批量请求：逐条转发
      foreach ($m in $msg) {
        $sub = $m | ConvertTo-Json -Depth 20 -Compress
        foreach ($o in (Send-Body -Body $sub)) { Write-Out $o }
      }
      continue
    }
    if ($msg.PSObject.Properties.Name -contains 'id') { $id = $msg.id }
    $isNotification = ($null -eq $id)

    $payloads = Send-Body -Body $line
    if ($isNotification) {
      Write-Log "<<< (ack, no body)"
    }
    else {
      foreach ($p in $payloads) { Write-Out $p }
      Write-Log "<<< sent $($payloads.Count) payload(s)"
    }
  }
  catch {
    $msgText = $_.Exception.Message
    Write-Log "ERR $msgText"
    if ($null -ne $id) {
      $err = @{
        jsonrpc = '2.0'
        id      = $id
        error   = @{
          code    = -32000
          message = "JAUUYOO 本地服务不可用：$msgText。请确认 JAUUYOO 桌面版已启动且「MCP 连接」面板显示服务运行中。"
        }
      } | ConvertTo-Json -Depth 6 -Compress
      Write-Out $err
    }
  }
}
Write-Log "bridge exit"
