# hippo-pet.ps1 — 小河马桌面宠物
<#
把文件 / 文件夹拖到小河马身上，它会：
  张嘴"啊呜" -> 把文件送进回收站 -> 嘴塞满垃圾"嗯～好好吃" -> 回到待机
待机时会眨眼、轻轻呼吸（缩放）。
左键按住可拖动位置；右键有菜单（置顶切换 / 退出）。

用法：powershell -ExecutionPolicy Bypass -File .\hippo-pet.ps1
依赖：本文件夹下 pet-assets\（idle/blink/open/full.png + nom.wav / yum.wav）
错误会写入同目录 pet-err.log，不会让程序崩溃。
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName Microsoft.VisualBasic

$assetDir = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'pet-assets'
$errLog = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'pet-err.log'

function Write-Log([string]$m) {
    try { "$(Get-Date -Format 'HH:mm:ss') $m" | Out-File $errLog -Append -Encoding UTF8 } catch { }
}

function Load-Bmp([string]$name) {
    $path = Join-Path $assetDir $name
    $bi = New-Object System.Windows.Media.Imaging.BitmapImage
    $bi.BeginInit()
    $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $bi.UriSource = ([System.Uri]$path)
    $bi.EndInit()
    $bi.Freeze()
    return $bi
}

# ---- 资源 ----
$frames = @{}
foreach ($n in @('idle', 'blink', 'open', 'full')) { $frames[$n] = Load-Bmp "$n.png" }

$playerNom = New-Object System.Media.SoundPlayer (Join-Path $assetDir 'nom.wav')
$playerYum = New-Object System.Media.SoundPlayer (Join-Path $assetDir 'yum.wav')

# ---- 窗口 ----
$window = New-Object System.Windows.Window
$window.WindowStyle = [System.Windows.WindowStyle]::None
$window.AllowsTransparency = $true
$window.Background = [System.Windows.Media.Brushes]::Transparent
$window.Topmost = $true
$window.ShowInTaskbar = $false
$window.ResizeMode = [System.Windows.ResizeMode]::NoResize
$window.SizeToContent = [System.Windows.SizeToContent]::WidthAndHeight
$window.AllowDrop = $true

$img = New-Object System.Windows.Controls.Image
$img.Source = $frames['idle']
$img.Width = 200
$img.Height = 200
$img.Stretch = [System.Windows.Media.Stretch]::Uniform
$img.AllowDrop = $true
$window.Content = $img

# 默认放右下角
$work = [System.Windows.SystemParameters]::WorkArea
$window.Left = $work.Right - 240
$window.Top  = $work.Bottom - 240

# 左键拖动
$img.Add_MouseLeftButtonDown({
    try { $window.DragMove() } catch { }
})

# 右键菜单
$menu = New-Object System.Windows.Controls.ContextMenu
$miTop = New-Object System.Windows.Controls.MenuItem
$miTop.Header = '取消置顶'
$miTop.Add_Click({
    try {
        if ($window.Topmost) { $window.Topmost = $false; $miTop.Header = '恢复置顶' }
        else                 { $window.Topmost = $true;  $miTop.Header = '取消置顶' }
    } catch { }
})
$miExit = New-Object System.Windows.Controls.MenuItem
$miExit.Header = '退出小河马'
$miExit.Add_Click({
    try { $window.Close() } catch { }
})
$menu.Items.Add($miTop) | Out-Null
$menu.Items.Add($miExit) | Out-Null
$img.ContextMenu = $menu

# ---- 待机呼吸（轻微缩放动画）----
$scale = New-Object System.Windows.Media.ScaleTransform
$img.RenderTransformOrigin = '0.5,0.5'
$img.RenderTransform = $scale
$breath = New-Object System.Windows.Media.Animation.DoubleAnimation
$breath.From = 1.0
$breath.To = 1.03
$breath.Duration = [TimeSpan]::FromMilliseconds(1600)
$breath.AutoReverse = $true
$breath.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
$scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $breath)
$scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $breath)

# ---- 待机眨眼：单定时器状态切换（3.2 秒睁眼 -> 180ms 闭眼 -> 循环）----
$script:eating = $false
$script:blinkPhase = 0
$blinkTimer = New-Object System.Windows.Threading.DispatcherTimer
$blinkTimer.Interval = [TimeSpan]::FromSeconds(3.2)
$blinkTimer.Add_Tick({
    try {
        if ($script:eating) { return }
        if ($script:blinkPhase -eq 0) {
            $img.Source = $frames['blink']
            $script:blinkPhase = 1
            $blinkTimer.Interval = [TimeSpan]::FromMilliseconds(180)
        } else {
            $img.Source = $frames['idle']
            $script:blinkPhase = 0
            $blinkTimer.Interval = [TimeSpan]::FromSeconds(3.2)
        }
    } catch { Write-Log "blink err: $($_.Exception.Message)" }
})
$blinkTimer.Start()

# ---- 送回收站 ----
function Send-ToHippoBin([string]$p) {
    $fs = [Microsoft.VisualBasic.FileIO.FileSystem]
    if (Test-Path -LiteralPath $p -PathType Container) {
        $fs::DeleteDirectory($p, 'OnlyErrorDialogs', 'SendToRecycleBin')
    } else {
        $fs::DeleteFile($p, 'OnlyErrorDialogs', 'SendToRecycleBin')
    }
}

# ---- 吃东西动画（帧名, 停留毫秒）----
$script:anim = @()
$script:animIdx = 0
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Add_Tick({
    try {
        if ($script:animIdx -lt $script:anim.Count) {
            $step = $script:anim[$script:animIdx]
            $img.Source = $frames[$step[0]]
            # 进入最后一个“吃饱”帧时放满足音效
            if ($script:animIdx -eq ($script:anim.Count - 1) -and $step[0] -eq 'full') {
                try { $playerYum.Play() } catch { Write-Log "yum err: $($_.Exception.Message)" }
            }
            $timer.Interval = [TimeSpan]::FromMilliseconds([int]$step[1])
            $script:animIdx++
        } else {
            $timer.Stop()
            $script:eating = $false
            $img.Source = $frames['idle']
        }
    } catch {
        Write-Log "eat err: $($_.Exception.Message)"
        $timer.Stop()
        $script:eating = $false
        $img.Source = $frames['idle']
    }
})

function Start-EatAnimation {
    $script:eating = $true
    $script:anim = @(
        , @('open', 350)   # 张嘴等投喂
        , @('open', 120)   # 咕咚一口
        , @('full', 150)   # 嚼（满嘴）
        , @('open', 150)
        , @('full', 1100)  # 吃饱，满足
    )
    $script:animIdx = 0
    $timer.Interval = [TimeSpan]::FromMilliseconds(50)
    $timer.Start()
    try { $playerNom.Play() } catch { Write-Log "nom err: $($_.Exception.Message)" }
}

# ---- 拖放事件 ----
$window.Add_DragOver({
    try {
        if ($e.Data.GetDataPresent([System.Windows.DataFormats]::FileDrop)) {
            $e.Effect = [System.Windows.DragDropEffects]::Copy
            $e.Handled = $true
        }
    } catch { }
})
$window.Add_Drop({
    try {
        if ($e.Data.GetDataPresent([System.Windows.DataFormats]::FileDrop)) {
            $files = [string[]]$e.Data.GetData([System.Windows.DataFormats]::FileDrop)
            Write-Log "drop $($files.Count) item(s)"
            foreach ($f in $files) {
                try { Send-ToHippoBin $f; Write-Log "recycled: $f" }
                catch { Write-Log "recycle err: $($_.Exception.Message)" }
            }
            Start-EatAnimation
        }
    } catch { Write-Log "drop err: $($_.Exception.Message)" }
})

$window.Add_Closed({
    try {
        $timer.Stop()
        $blinkTimer.Stop()
    } catch { }
})

try {
    Write-Log "pet started"
    $window.ShowDialog() | Out-Null
    Write-Log "pet exited (user closed it)"
} catch {
    Write-Log "FATAL: $($_.Exception.Message)"
    Write-Log "STACK: $($_.ScriptStackTrace)"
    throw
}


