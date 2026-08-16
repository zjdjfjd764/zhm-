# -*- coding: utf-8 -*-
"""
把 Volink 生成的河马底图（纯白背景）处理成透明背景图标：
1. 从边缘做 BFS 泛洪，识别与边框相连的近白色背景（保留牙齿等内部白色）
2. 背景像素 alpha=0，边缘像素做半透明过渡
3. 对 alpha 做 1 像素腐蚀，去掉白色毛边
4. 输出透明 PNG 预览 + 多尺寸 ICO（16/32/48/64/128/256）
"""
import os
import sys
from collections import deque

import numpy as np
from PIL import Image

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(BASE, "raw")
OUT = os.path.join(BASE, "icons")
PREVIEW = os.path.join(BASE, "preview")

WHITE_THRESH = 235      # min(r,g,b) 大于此值视为“近白”
EDGE_THRESH = 200       # 边缘像素的 min 通道高于此值则参与半透明过渡
SOFTEN = 55             # 边缘过渡宽度系数


def flood_white_bg(rgb):
    """从四条边框泛洪，返回 True=背景 的 HxW bool 数组。"""
    h, w = rgb.shape[:2]
    white = rgb.min(axis=2) > WHITE_THRESH
    bg = np.zeros((h, w), dtype=bool)
    q = deque()

    def seed(y, x):
        if white[y, x] and not bg[y, x]:
            bg[y, x] = True
            q.append((y, x))

    for x in range(w):
        seed(0, x)
        seed(h - 1, x)
    for y in range(h):
        seed(y, 0)
        seed(y, w - 1)

    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and white[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    return bg


def build_alpha(rgb, bg):
    """背景透明；紧贴背景的近白像素做半透明过渡；再腐蚀 1px 去白边。"""
    h, w = rgb.shape[:2]
    minc = rgb.min(axis=2).astype(np.int16)
    alpha = np.full((h, w), 255, dtype=np.uint8)
    alpha[bg] = 0

    # 与背景 4 邻接、本身近白的像素 → 按白度给半透明 alpha
    edge = np.zeros((h, w), dtype=bool)
    nb = bg.copy()
    edge[1:, :] |= nb[:-1, :]
    edge[:-1, :] |= nb[1:, :]
    edge[:, 1:] |= nb[:, :-1]
    edge[:, :-1] |= nb[:, 1:]
    edge &= ~bg
    edge &= minc > EDGE_THRESH
    partial = np.clip(255 * (255 - minc) // SOFTEN, 0, 255).astype(np.uint8)
    alpha[edge] = partial[edge]

    # 腐蚀 1px：任何与透明像素相邻的像素也变透明，去掉白色毛边
    solid = alpha > 0
    er = solid.copy()
    er[1:, :] &= solid[:-1, :]
    er[:-1, :] &= solid[1:, :]
    er[:, 1:] &= solid[:, :-1]
    er[:, :-1] &= solid[:, 1:]
    alpha[~er] = 0
    return alpha


def process(name):
    src = os.path.join(RAW, f"{name}.png")
    img = Image.open(src).convert("RGBA")
    arr = np.asarray(img)
    rgb = arr[:, :, :3].astype(np.uint8)

    bg = flood_white_bg(rgb)
    alpha = build_alpha(rgb, bg)

    out = np.dstack([rgb, alpha])
    out_img = Image.fromarray(out, "RGBA")

    # 居中裁剪到内容包围盒并留 4% 边距，避免图标贴边
    ys, xs = np.where(alpha > 8)
    if len(ys):
        pad = int(0.04 * out_img.height)
        box = (max(0, xs.min() - pad), max(0, ys.min() - pad),
               min(out_img.width, xs.max() + pad + 1),
               min(out_img.height, ys.max() + pad + 1))
        out_img = out_img.crop(box)

    # 放到正方形透明画布上（ICO 各档位必须是正方形）
    side = max(out_img.width, out_img.height)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(out_img, ((side - out_img.width) // 2, (side - out_img.height) // 2), out_img)
    out_img = canvas

    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)

    # 透明 PNG（放大到 1024 保持统一尺寸）
    base = out_img.copy()
    base.thumbnail((1024, 1024), Image.LANCZOS)
    png_path = os.path.join(PREVIEW, f"{name}-1024.png")
    base.save(png_path)

    # 预览小尺寸
    for s in (512, 256, 48, 32, 16):
        small = out_img.copy()
        small.thumbnail((s, s), Image.LANCZOS)
        small.save(os.path.join(PREVIEW, f"{name}-{s}.png"))

    # ICO：PIL 会以 256 为基准生成各档位
    ico_path = os.path.join(OUT, f"{name}.ico")
    ico_src = out_img.copy()
    ico_src.thumbnail((256, 256), Image.LANCZOS)
    ico_src.save(ico_path, format="ICO", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

    print(f"[OK] {name}: PNG -> {png_path}")
    print(f"[OK] {name}: ICO -> {ico_path}")
    return png_path


if __name__ == "__main__":
    names = sys.argv[1:] or ["hippo-empty", "hippo-full"]
    for n in names:
        if not os.path.exists(os.path.join(RAW, f"{n}.png")):
            print(f"[SKIP] 缺少 {n}.png")
            continue
        process(n)
