# restore-hippo-recycle-bin.ps1
<#
还原系统默认回收站图标：删除安装脚本写入的每用户覆盖键，并刷新桌面。
用法：右键本文件 -> “使用 PowerShell 运行”。
#>
$ErrorActionPreference = 'Stop'

$clsid = '{645FF040-5081-101B-9F08-00AA002F954E}'

# 清理正确的 Explorer 覆盖键 + 旧版本可能写错的 Software\Classes 键
foreach ($root in @(
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CLSID",
    "HKCU:\Software\Classes\CLSID"
)) {
    $di = Join-Path $root "$clsid\DefaultIcon"
    if (Test-Path $di) { Remove-Item -Path $di -Recurse -Force }
    $k = Join-Path $root $clsid
    if ((Test-Path $k) -and ((Get-ChildItem $k -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0)) {
        Remove-Item -Path $k -Recurse -Force
    }
}

# 清缓存并重启资源管理器
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 1200
Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue
Start-Process explorer.exe
Start-Sleep -Milliseconds 1500
ie4uinit.exe -show

Write-Host '已恢复系统默认回收站图标。' -ForegroundColor Green

