# 🦛 小河马回收站 + 桌面宠物

一套两件套，让"扔垃圾"这件事变得可爱：

| 回收站图标（空桶张嘴 → 满桶吃撑） | 桌面宠物（眨眼呼吸，拖文件喂它） |
|---|---|
| ![图标预览](preview.gif) | ![宠物预览](pet.gif) |

## 🚀 一键安装（分享给任何人）

在 **PowerShell** 里运行下面任一行，回收站立刻变成小河马
（无需管理员权限、不碰系统文件、随时可还原）：

**国内用户（jsDelivr CDN，已验证可用）：**

```powershell
iwr -useb https://cdn.jsdelivr.net/gh/zjdjfjd764/zhm-@main/install.ps1 | iex
```

**国际用户（GitHub 官方 raw）：**

```powershell
iwr -useb https://raw.githubusercontent.com/zjdjfjd764/zhm-/main/install.ps1 | iex
```

安装脚本会：下载图标（自动在 raw / CDN 间回退）→ 写入每用户注册表覆盖 → 清缓存并重启资源管理器 →
询问是否顺便安装桌面宠物（`y` 即装）。

还原默认图标（同样两种通道）：

```powershell
iwr -useb https://cdn.jsdelivr.net/gh/zjdjfjd764/zhm-@main/restore.ps1 | iex
```

> 仓库需保持**公开**，别人才能直接下载。
> 实现原理与 [recycle-bin-themes](https://github.com/technoluc/recycle-bin-themes) 一致。

## 1️⃣ 桌面宠物小河马（会张嘴吃文件）

一只 200×200 的小河马坐在桌面右下角（可拖动）：

- **拖文件 / 文件夹到它身上** → 它张嘴"啊呜"一声，把文件**送进回收站**（回收站里真的能翻到），然后嘴塞满垃圾"嗯～好好吃"，最后回到闭嘴待机
- 待机时会**眨眼**、**轻轻呼吸**（缩放动画）
- 左键按住可拖动位置，右键菜单可**切换置顶 / 退出**
- 动画帧：待机 → 张嘴 → 嚼（满嘴）→ 满足 → 待机，配"啊呜""嗯～好好吃"音效

### 启动宠物

```
powershell -ExecutionPolicy Bypass -File .\hippo-pet.ps1
```

或右键 `hippo-pet.ps1` → “使用 PowerShell 运行”。

**想开机自启？** 把 `hippo-pet.ps1` 的快捷方式放进 `Win+R` → `shell:startup` 即可。

## 2️⃣ 回收站图标小河马（空桶张嘴 / 满桶吃撑）

| 回收站状态 | 图标 | 含义 |
|---|---|---|
| 空桶 | `icons/hippo-empty.ico` | 张大嘴巴、眼神饥饿，等着你投喂垃圾 |
| 满桶 | `icons/hippo-full.ico` | 嘴里塞满纸团、易拉罐、香蕉皮，腮帮子鼓鼓一脸满足 |

### 安装图标

1. 右键 `apply-hippo-recycle-bin.ps1` → **“使用 PowerShell 运行”**；
   - 或 `powershell -ExecutionPolicy Bypass -File .\apply-hippo-recycle-bin.ps1`
2. 资源管理器会重启一下（桌面闪一下正常），图标随即刷新；
3. 若还没变，注销再登录一次。

### 还原图标

右键 `restore-hippo-recycle-bin.ps1` → “使用 PowerShell 运行”，恢复系统默认。

## 文件结构

```
hippo-recycle-bin/
├── hippo-pet.ps1                   # 桌面宠物程序（主程序）
├── apply-hippo-recycle-bin.ps1     # 一键安装回收站图标
├── restore-hippo-recycle-bin.ps1   # 一键还原回收站图标
├── preview.html                    # 浏览器预览页（双击打开）
├── pet-assets/                     # 宠物素材：idle/open/full.png + 音效
├── icons/                          # 回收站图标（16~256 多尺寸 .ico）
├── preview/                        # 透明 PNG 预览（各尺寸）
├── raw/                            # AI 生成的原始底图
└── tools/process_icons.py          # 抠图/转 ICO 的处理脚本
```

## 原理（无需管理员权限）

Windows 回收站的类 ID（CLSID）是 `{645FF040-5081-101B-9F08-00AA002F954E}`。
图标覆盖写在 **Explorer 的每用户 CLSID 覆盖位置**：

```
HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\CLSID\{645FF040-…}\DefaultIcon
```

三个值：

| 值名 | 含义 | 值数据 |
|---|---|---|
| `(默认)` | 空桶 | `…\hippo-empty.ico,0` |
| `empty` | 空桶（显式） | `…\hippo-empty.ico,0` |
| `full` | 满桶 | `…\hippo-full.ico,0` |

> ⚠️ 注意：别写 `HKCU\Software\Classes\CLSID\…` 那个位置——Win11 桌面回收站不认它（本项目早期版本踩过这个坑）。
> 值数据结尾的 `,0` 是图标索引，必须有。

图标文件会被复制到 `%LOCALAPPDATA%\HippoRecycleBin\`（注册表存绝对路径，放用户目录不会被误删）。

## 自己动手改

换底图：把两张方图（建议 1024×1024、纯白或透明背景）命名为 `hippo-empty.png` / `hippo-full.png` 放进 `raw\`，运行 `python tools\process_icons.py` 重新生成，再重跑安装脚本。宠物帧同理（`hippo-idle.png`）。
