# apply-hippo-recycle-bin.ps1
<#
把桌面回收站图标换成小河马：
  · 空桶  -> hippo-empty.ico  （张嘴等投喂的饥饿河马）
  · 满桶  -> hippo-full.ico   （嘴里塞满垃圾、腮帮子鼓鼓的满足河马）

原理：写入
  HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\CLSID\{645FF040-5081-101B-9F08-00AA002F954E}\DefaultIcon
  的 (默认) / empty / full 三个值（值数据带 ,0 后缀）。
  这是 Windows 官方的“每用户资源管理器图标覆盖”位置，无需管理员权限。

用法：右键本文件 -> “使用 PowerShell 运行”。
#>
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$emptyIco  = Join-Path $scriptDir 'icons\hippo-empty.ico'
$fullIco   = Join-Path $scriptDir 'icons\hippo-full.ico'
if (-not (Test-Path $emptyIco) -or -not (Test-Path $fullIco)) {
    Write-Host '找不到 icons\hippo-*.ico，请确认脚本与 icons 目录在同一个文件夹里。' -ForegroundColor Red
    exit 1
}

# 1) 把图标复制到稳定的用户目录（注册表存绝对路径，放这里不会被误删）
$iconDir = Join-Path $env:LOCALAPPDATA 'HippoRecycleBin'
New-Item -ItemType Directory -Force -Path $iconDir | Out-Null
Copy-Item -Force $emptyIco (Join-Path $iconDir 'hippo-empty.ico')
Copy-Item -Force $fullIco  (Join-Path $iconDir 'hippo-full.ico')

# 2) 写注册表（Explorer 的每用户 CLSID 图标覆盖）
$clsid = '{645FF040-5081-101B-9F08-00AA002F954E}'
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CLSID\$clsid\DefaultIcon"
New-Item -Path $key -Force | Out-Null
$emptyVal = (Join-Path $iconDir 'hippo-empty.ico') + ',0'
$fullVal  = (Join-Path $iconDir 'hippo-full.ico') + ',0'
Set-ItemProperty -Path $key -Name '(default)' -Value $emptyVal
Set-ItemProperty -Path $key -Name 'empty'      -Value $emptyVal
Set-ItemProperty -Path $key -Name 'full'       -Value $fullVal

# 3) 清理旧版本可能写错的 Software\Classes 键
$oldKey = "HKCU:\Software\Classes\CLSID\$clsid"
if (Test-Path $oldKey) { Remove-Item -Path (Join-Path $oldKey 'DefaultIcon') -Recurse -Force -ErrorAction SilentlyContinue }

# 4) 清图标缓存并重启资源管理器，刷新桌面
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 1200
Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem "$env:LOCALAPPDATA\IconCache.db" -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue
Start-Process explorer.exe
Start-Sleep -Milliseconds 1500
ie4uinit.exe -show

Write-Host ''
Write-Host '小河马回收站已安装！' -ForegroundColor Green
Write-Host '  空桶  = 张嘴等投喂的饥饿河马'
Write-Host '  满桶  = 嘴里塞满垃圾的满足河马'
Write-Host '如果桌面图标没变，注销再登录一次即可。'

