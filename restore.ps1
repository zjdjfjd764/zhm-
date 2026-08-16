# restore.ps1 - Restore the default Windows Recycle Bin icon
#
# Usage (PowerShell):
#   International:  iwr -useb https://raw.githubusercontent.com/zjdjfjd764/zhm-/main/restore.ps1 | iex
#   China / CDN:    iwr -useb https://cdn.jsdelivr.net/gh/zjdjfjd764/zhm-@main/restore.ps1 | iex
$ErrorActionPreference = 'Stop'

$clsid = '{645FF040-5081-101B-9F08-00AA002F954E}'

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

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 1200
Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue
Start-Process explorer.exe
Start-Sleep -Milliseconds 1500
ie4uinit.exe -show

Write-Host 'Default Recycle Bin icon restored.' -ForegroundColor Green
