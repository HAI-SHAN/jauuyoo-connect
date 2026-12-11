#requires -Version 5.1
<#
  JAUUYOO Connect · 一键接入

  作用：把本仓库里的 skill 与 MCP 配置写进本机已装的 AI 宿主，让宿主能调用 JAUUYOO App 暴露的本地 MCP。
  前提：App 已在运行（它会写下 connection.json，内含真实端口）。

  用法：
    pwsh -File .\install.ps1                     # 自动探测并安装到所有已识别的宿主
    pwsh -File .\install.ps1 -Hosts workbuddy    # 只装指定宿主（可多个：workbuddy,claude,trae）
    pwsh -File .\install.ps1 -DryRun             # 只打印将要做什么，不落盘
    pwsh -File .\install.ps1 -Uninstall          # 移除本仓库写入的配置与 skill 副本

  设计约束：
    * 只写「本仓库自己的条目」（MCP 名固定 jauuyoo-app，skill 目录固定 jauuyoo-app），不动宿主里其他配置。
    * 每次覆盖前备份为 <文件>.bak-jauuyoo-<时间戳>，可回滚。
    * 端点按 connection.json 运行时读取，端口漂移（18765-18774）不需要改配置。
    * 仓库不含任何令牌；回环地址免鉴权。

  退出码：0 成功；1 有宿主失败；2 未找到 App 端点（App 没启动）。
#>
[CmdletBinding()]
param(
    [string[]]$Hosts = @('auto'),
    [switch]$DryRun,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$script:ServerName = 'jauuyoo-app'
$script:SkillName  = 'jauuyoo-app'
$script:SkillSrc   = Join-Path $PSScriptRoot 'plugins\jauuyoo-app\skills\jauuyoo-app'
$script:Failed     = 0

function Write-Step([string]$msg, [string]$color = 'Gray') { Write-Host ("  " + $msg) -ForegroundColor $color }
function Write-Head([string]$msg) { Write-Host ""; Write-Host $msg -ForegroundColor Cyan }

# ---------- 端点发现 ----------
function Test-EndpointAlive([string]$url) {
    try {
        $u = [Uri]$url
        $c = New-Object System.Net.Sockets.TcpClient
        try {
            $iar = $c.BeginConnect($u.Host, $u.Port, $null, $null)
            return ($iar.AsyncWaitHandle.WaitOne(200) -and $c.Connected)
        } finally { $c.Close() }
    } catch { return $false }
}

function Get-AppEndpoint {
    $cands = @()
    $root = Join-Path $env:USERPROFILE 'AppData\LocalLow\JAUUYOO'
    if (Test-Path -LiteralPath $root) {
        $cands += Get-ChildItem -LiteralPath $root -Recurse -Depth 4 -Filter 'connection.json' -ErrorAction SilentlyContinue |
                  Where-Object { $_.FullName -match '\\mcp\\connection\.json$' }
    }
    foreach ($f in ($cands | Sort-Object LastWriteTime -Descending)) {
        try {
            $j = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            $u = $j.endpoint
            if (-not $u -and $j.mcpServers) {
                $u = ($j.mcpServers.PSObject.Properties | Select-Object -First 1).Value.url
            }
            # connection.json 是退出实例留下的也会存在，必须探活，否则会把死端口写进宿主配置。
            if ($u -and (Test-EndpointAlive $u)) {
                return [pscustomobject]@{ Url = $u; Source = $f.FullName }
            }
        } catch { }
    }
    foreach ($p in 18765..18774) {
        $c = New-Object System.Net.Sockets.TcpClient
        try {
            $iar = $c.BeginConnect('127.0.0.1', $p, $null, $null)
            if ($iar.AsyncWaitHandle.WaitOne(150) -and $c.Connected) {
                return [pscustomobject]@{ Url = "http://127.0.0.1:$p/mcp"; Source = 'port-scan' }
            }
        } catch { } finally { $c.Close() }
    }
    return $null
}

# ---------- 宿主探测 ----------
function Get-DetectedHosts {
    $found = @()
    if (Test-Path (Join-Path $env:USERPROFILE '.workbuddy')) { $found += 'workbuddy' }
    if (Test-Path (Join-Path $env:USERPROFILE '.claude')) { $found += 'claude' }
    if (Test-Path (Join-Path $env:USERPROFILE '.trae-cn')) { $found += 'trae' }
    if (Test-Path (Join-Path $env:USERPROFILE '.codebuddy')) { $found += 'workbuddy' }
    return ($found | Select-Object -Unique)
}

# ---------- 配置写入 ----------
function Backup-File([string]$path) {
    if (Test-Path -LiteralPath $path) {
        $bak = $path + '.bak-jauuyoo-' + (Get-Date -Format 'yyyyMMddHHmmss')
        Copy-Item -LiteralPath $path -Destination $bak -Force
        return $bak
    }
    return $null
}

function Set-McpServer([string]$path, [string]$url, [string]$type = 'http') {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

    $root = $null
    if (Test-Path -LiteralPath $path) {
        $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8
        if ($raw.Trim()) { $root = $raw | ConvertFrom-Json }
    }
    if (-not $root) { $root = New-Object psobject }
    if (-not $root.PSObject.Properties['mcpServers']) {
        $root | Add-Member -NotePropertyName mcpServers -NotePropertyValue (New-Object psobject)
    }
    $servers = $root.mcpServers
    $entry = [pscustomobject]@{ type = $type; url = $url; disabled = $false }
    if ($servers.PSObject.Properties[$script:ServerName]) {
        $servers.$script:ServerName = $entry
    } else {
        $servers | Add-Member -NotePropertyName $script:ServerName -NotePropertyValue $entry
    }

    $out = $root | ConvertTo-Json -Depth 12
    $old = if (Test-Path -LiteralPath $path) { Get-Content -LiteralPath $path -Raw -Encoding UTF8 } else { '' }
    if ($old.Trim() -eq $out.Trim()) { return 'unchanged' }
    if ($DryRun) { return 'dry-run' }
    Backup-File $path | Out-Null
    Set-Content -LiteralPath $path -Value $out -Encoding UTF8
    return 'written'
}

function Remove-McpServer([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return 'absent' }
    $root = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $root.PSObject.Properties['mcpServers']) { return 'absent' }
    if (-not $root.mcpServers.PSObject.Properties[$script:ServerName]) { return 'absent' }
    $root.mcpServers.PSObject.Properties.Remove($script:ServerName)
    if ($DryRun) { return 'dry-run' }
    Backup-File $path | Out-Null
    ($root | ConvertTo-Json -Depth 12) | Set-Content -LiteralPath $path -Encoding UTF8
    return 'removed'
}

function Install-Skill([string]$destRoot) {
    $dest = Join-Path $destRoot $script:SkillName
    if (-not (Test-Path -LiteralPath $script:SkillSrc)) { throw "skill 源缺失：$script:SkillSrc" }
    if ($DryRun) { Write-Step ("[dry-run] 复制 skill → " + $dest); return }
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Copy-Item -Path (Join-Path $script:SkillSrc '*') -Destination $dest -Recurse -Force
    Write-Step ("skill → " + $dest + "  OK") 'Green'
}

function Remove-Skill([string]$destRoot) {
    $dest = Join-Path $destRoot $script:SkillName
    if (-not (Test-Path -LiteralPath $dest)) { return }
    if ($DryRun) { Write-Step ("[dry-run] 删除 " + $dest); return }
    Remove-Item -LiteralPath $dest -Recurse -Force
    Write-Step ("已删除 " + $dest) 'DarkGray'
}

# ---------- 各宿主 ----------
function Find-EquivalentServer([string]$path, [string]$url) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $root = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if (-not $root.mcpServers) { return $null }
        foreach ($p in $root.mcpServers.PSObject.Properties) {
            if ($p.Value -and $p.Value.url -eq $url) { return $p.Name }
        }
    } catch { }
    return $null
}

function Install-WorkBuddy([string]$url) {
    Write-Head "WorkBuddy"
    $base = Join-Path $env:USERPROFILE '.workbuddy'
    if ($Uninstall) {
        Write-Step ((Remove-McpServer (Join-Path $base 'mcp.json'))) 'DarkGray'
        Remove-Skill (Join-Path $base 'skills')
        return
    }
    $cfg = Join-Path $base 'mcp.json'
    $eq = Find-EquivalentServer $cfg $url
    if ($eq -and $eq -ne $script:ServerName) {
        Write-Step ("已存在指向同一端点的配置 [" + $eq + "]，跳过写入，避免重复注册") 'Yellow'
    } else {
        $r = Set-McpServer $cfg $url
        Write-Step ("mcp.json [" + $script:ServerName + "] " + $r) 'Green'
    }
    Install-Skill (Join-Path $base 'skills')
    Write-Step "提示：WorkBuddy 需完全退出再打开，才会重新拉取工具清单。" 'Yellow'
}

function Install-Claude([string]$url) {
    Write-Head "Claude Code"
    $base = Join-Path $env:USERPROFILE '.claude'
    if ($Uninstall) {
        $cli = Get-Command claude -ErrorAction SilentlyContinue
        if ($cli -and -not $DryRun) { & $cli.Source mcp remove $script:ServerName --scope user 2>&1 | Out-Null }
        Remove-Skill (Join-Path $base 'skills')
        return
    }
    $cli = Get-Command claude -ErrorAction SilentlyContinue
    if ($cli) {
        if ($DryRun) {
            Write-Step ("[dry-run] claude mcp add --transport http " + $script:ServerName + " " + $url)
        } else {
            & $cli.Source mcp remove $script:ServerName --scope user 2>&1 | Out-Null
            & $cli.Source mcp add --transport http $script:ServerName $url --scope user 2>&1 | ForEach-Object { Write-Step $_ }
        }
    } else {
        Write-Step "未找到 claude 命令：已跳过 MCP 注册，仅装 skill。装好 CLI 后重跑本脚本即可。" 'Yellow'
    }
    Install-Skill (Join-Path $base 'skills')
}

function Install-Trae([string]$url) {
    Write-Head "Trae CN"
    $base = Join-Path $env:USERPROFILE '.trae-cn'
    if ($Uninstall) { Remove-Skill (Join-Path $base 'skills'); return }
    Install-Skill (Join-Path $base 'skills')
    Write-Step ("MCP 需在 Trae 界面手动添加：类型 HTTP，地址 " + $url) 'Yellow'
}

function Show-Generic([string]$url) {
    Write-Head "通用（手工粘贴）"
    Write-Step '{"mcpServers":{"jauuyoo-app":{"type":"http","url":"' + $url + '","disabled":false}}}' 'White'
    Write-Step "豆包电脑版：设置 → 连接器 → 新建自定义连接器 → 传输类型 HTTP，URL 填上面地址。" 'Yellow'
}

# ---------- 主流程 ----------
Write-Host ""
Write-Host "=== JAUUYOO Connect 安装器 ===" -ForegroundColor Cyan
if ($DryRun) { Write-Host "模式：dry-run（不落盘）" -ForegroundColor Yellow }

$ep = Get-AppEndpoint
if (-not $ep) {
    Write-Host "未发现正在运行的 JAUUYOO App：先启动 App 再运行本脚本。" -ForegroundColor Red
    exit 2
}
Write-Host ("端点: {0}  （来源: {1}）" -f $ep.Url, $ep.Source)

$targets = @()
if ($Hosts -contains 'auto') {
    $targets = @(Get-DetectedHosts)
    if ($targets.Count -eq 0) {
        Write-Host "未识别到已安装宿主，输出通用配置：" -ForegroundColor Yellow
        Show-Generic $ep.Url
        exit 0
    }
} else {
    $targets = $Hosts
}
Write-Host ("目标宿主: {0}" -f ($targets -join ', '))

foreach ($h in $targets) {
    try {
        switch ($h.ToLower()) {
            'workbuddy' { Install-WorkBuddy $ep.Url }
            'claude'    { Install-Claude    $ep.Url }
            'trae'      { Install-Trae      $ep.Url }
            'generic'   { Show-Generic      $ep.Url }
            default     { Write-Step ("未知宿主：" + $h) 'Yellow' }
        }
    } catch {
        $script:Failed++
        Write-Step ("失败：" + $_.Exception.Message) 'Red'
    }
}

Write-Host ""
if ($script:Failed -gt 0) { Write-Host ("完成，但有 {0} 个宿主失败。" -f $script:Failed) -ForegroundColor Red; exit 1 }
Write-Host "完成。" -ForegroundColor Green
exit 0
