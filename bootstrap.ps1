#requires -Version 5.1
<#
  JAUUYOO Connect · 引导脚本（给"一条链接"用）

  作用：把仓库下载到临时目录，再把参数原样交给 install.ps1。
  用法（最短形式，宿主有 shell 时）：
    irm https://raw.githubusercontent.com/HAI-SHAN/jauuyoo-connect/main/bootstrap.ps1 | iex
    # 国内更快：
    irm https://cdn.jsdelivr.net/gh/HAI-SHAN/jauuyoo-connect@main/bootstrap.ps1 | iex

  带参数（不能直接给 iex 传参，改用 -InstallerArgs）：
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/HAI-SHAN/jauuyoo-connect/main/bootstrap.ps1))) -InstallerArgs '-DryRun'

  设计：只做"下载 + 展开 + 调用 install.ps1"，不含任何配置逻辑，便于审计。
#>
[CmdletBinding()]
param(
    [string]$Ref = 'main',
    [string]$Dest = (Join-Path $env:TEMP 'jauuyoo-connect'),
    [string]$InstallerArgs = '' 
)

$ErrorActionPreference = 'Stop'
$repo = 'HAI-SHAN/jauuyoo-connect'
$zip  = Join-Path $env:TEMP 'jauuyoo-connect.zip'

Write-Host ""
Write-Host "=== JAUUYOO Connect 引导 ===" -ForegroundColor Cyan
Write-Host ("ref={0}  dest={1}" -f $Ref, $Dest)

$sources = @(
    "https://codeload.github.com/$repo/zip/refs/heads/$Ref",
    "https://github.com/$repo/archive/refs/heads/$Ref.zip",
    "https://ghproxy.net/https://github.com/$repo/archive/refs/heads/$Ref.zip"
)

$ok = $false
foreach ($u in $sources) {
    try {
        Write-Host ("下载: " + $u)
        Invoke-WebRequest -Uri $u -OutFile $zip -UseBasicParsing -TimeoutSec 60
        if ((Get-Item $zip).Length -gt 10kb) { $ok = $true; break }
    } catch {
        Write-Host ("  失败: " + $_.Exception.Message) -ForegroundColor DarkYellow
    }
}
if (-not $ok) {
    Write-Host "三个下载源都失败：请检查网络，或手工 git clone 后运行 install.ps1。" -ForegroundColor Red
    exit 1
}

if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest -Recurse -Force }
New-Item -ItemType Directory -Path $Dest -Force | Out-Null
Expand-Archive -LiteralPath $zip -DestinationPath $Dest -Force

$root = Get-ChildItem -LiteralPath $Dest -Directory | Where-Object { $_.Name -like 'jauuyoo-connect-*' } | Select-Object -First 1
if (-not $root) { $root = Get-ChildItem -LiteralPath $Dest -Directory | Select-Object -First 1 }
$installer = Join-Path $root.FullName 'install.ps1'
if (-not (Test-Path -LiteralPath $installer)) { Write-Host "压缩包里没有 install.ps1" -ForegroundColor Red; exit 1 }

Write-Host ("仓库已展开: " + $root.FullName) -ForegroundColor Green
if ($InstallerArgs) {
    $argv = @($InstallerArgs -split '\s+' | Where-Object { $_ })
    & $installer @argv
} else {
    & $installer
}
exit $LASTEXITCODE
