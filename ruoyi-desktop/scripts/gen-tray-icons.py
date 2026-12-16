# -*- coding: utf-8 -*-
"""
生成托盘图标（electron/assets）
  tray-normal-{16,20,24,32}.png   无角标
  tray-badge-1..9 / 9plus-{size}  右上/右下红点角标（有未读时）
用 Pillow 从 build/icon-256.png 缩放，保证托盘里清晰不糊。
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'build', 'icon-256.png')
OUT = os.path.join(ROOT, 'electron', 'assets')
SIZES = [16, 20, 24, 32]
FONT = 'C:/Windows/Fonts/segoeuib.ttf'

os.makedirs(OUT, exist_ok=True)
base = Image.open(SRC).convert('RGBA')


def scaled(size, fill=1.0, anchor='mm'):
    """缩放到 size*fill 后按 anchor 贴到 size 画布上"""
    inner = max(1, int(round(size * fill)))
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    art = base.resize((inner, inner), Image.LANCZOS)
    x = (size - inner) // 2
    y = (size - inner) // 2 if anchor == 'mm' else 0
    im.alpha_composite(art, (x, y))
    return im


def badge_icon(size, label=None):
    """右下角红点角标；label 有值时在红点里写数字（整枚角标保证在画布内）"""
    im = scaled(size, 0.93 if size >= 20 else 0.96)
    d = ImageDraw.Draw(im)
    r = max(3.0, size * (0.255 if size >= 20 else 0.26))
    ring = max(1.0, size * 0.055)
    # 让"红点 + 白圈"完整落在画布内
    cx = size - r - ring - 0.5
    cy = size - r - ring - 0.5
    d.ellipse([cx - r - ring, cy - r - ring, cx + r + ring, cy + r + ring],
              fill=(255, 255, 255, 255))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(244, 63, 54, 255))
    if label and size >= 20:
        fs = int(r * (1.55 if len(label) == 1 else 1.15))
        try:
            f = ImageFont.truetype(FONT, fs)
        except Exception:
            f = ImageFont.load_default()
        bbox = d.textbbox((0, 0), label, font=f)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        d.text((cx - tw / 2 - bbox[0], cy - th / 2 - bbox[1]), label,
               font=f, fill=(255, 255, 255, 255))
    return im


for s in SIZES:
    scaled(s).save(os.path.join(OUT, f'tray-normal-{s}.png'))
    for n in range(1, 10):
        badge_icon(s, str(n)).save(os.path.join(OUT, f'tray-badge-{n}-{s}.png'))
    badge_icon(s, '9+').save(os.path.join(OUT, f'tray-badge-9plus-{s}.png'))

print('generated', len(os.listdir(OUT)), 'files ->', OUT)
for f in sorted(os.listdir(OUT))[:6]:
    print(' ', f)
