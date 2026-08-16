# install.ps1 - One-click install: Hippo Recycle Bin icon (+ optional desktop pet)
#
# Usage (PowerShell):
#   iwr -useb https://raw.githubusercontent.com/YOUR_GITHUB_USERNAME/hippo-recycle-bin/main/install.ps1 | iex
# or:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#
# What it does:
#   1. Downloads hippo-empty.ico / hippo-full.ico into %LOCALAPPDATA%\HippoRecycleBin
#   2. Writes the per-user Explorer CLSID icon override (no admin required)
#   3. Clears the icon cache and restarts Explorer
#   4. Optionally downloads and starts the desktop pet
$ErrorActionPreference = 'Stop'

$Base = 'https://raw.githubusercontent.com/YOUR_GITHUB_USERNAME/hippo-recycle-bin/main'
$clsid = '{645FF040-5081-101B-9F08-00AA002F954E}'

$iconDir = Join-Path $env:LOCALAPPDATA 'HippoRecycleBin'
New-Item -ItemType Directory -Force -Path $iconDir | Out-Null

Write-Host 'Downloading hippo icons...'
Invoke-WebRequest -UseBasicParsing "$Base/icons/hippo-empty.ico" -OutFile (Join-Path $iconDir 'hippo-empty.ico')
Invoke-WebRequest -UseBasicParsing "$Base/icons/hippo-full.ico"  -OutFile (Join-Path $iconDir 'hippo-full.ico')

Write-Host 'Writing registry override...'
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CLSID\$clsid\DefaultIcon"
New-Item -Path $key -Force | Out-Null
$emptyVal = (Join-Path $iconDir 'hippo-empty.ico') + ',0'
$fullVal  = (Join-Path $iconDir 'hippo-full.ico') + ',0'
Set-ItemProperty -Path $key -Name '(default)' -Value $emptyVal
Set-ItemProperty -Path $key -Name 'empty'      -Value $emptyVal
Set-ItemProperty -Path $key -Name 'full'       -Value $fullVal

# Remove the wrong Software\Classes key written by some older guides
$oldKey = "HKCU:\Software\Classes\CLSID\$clsid"
if (Test-Path $oldKey) { Remove-Item -Path (Join-Path $oldKey 'DefaultIcon') -Recurse -Force -ErrorAction SilentlyContinue }

Write-Host 'Refreshing desktop icons (Explorer will restart briefly)...'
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
Write-Host 'DONE! Your Recycle Bin is now a hungry hippo.' -ForegroundColor Green
Write-Host '  Empty bin = hippo with open mouth, waiting to be fed'
Write-Host '  Full bin  = hippo with cheeks stuffed with trash'
Write-Host 'If the icon does not refresh, sign out and back in once.'
Write-Host ('To restore the default icon later: iwr -useb ' + $Base + '/restore.ps1 | iex')

$answer = Read-Host 'Also install the desktop pet (a hippo that eats files you drag onto it)? [y/N]'
if ($answer -match '^[yY]') {
    Write-Host 'Downloading desktop pet...'
    $petDir = Join-Path $iconDir 'pet-assets'
    New-Item -ItemType Directory -Force -Path $petDir | Out-Null
    Invoke-WebRequest -UseBasicParsing "$Base/hippo-pet.ps1" -OutFile (Join-Path $iconDir 'hippo-pet.ps1')
    foreach ($a in @('idle.png', 'blink.png', 'open.png', 'full.png', 'nom.wav', 'yum.wav')) {
        Invoke-WebRequest -UseBasicParsing "$Base/pet-assets/$a" -OutFile (Join-Path $petDir $a)
    }
    Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $iconDir 'hippo-pet.ps1')
    Write-Host 'Pet started. Drag files onto the hippo to feed it!' -ForegroundColor Green
}
