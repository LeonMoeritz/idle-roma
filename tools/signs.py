#!/usr/bin/env python3
"""What the neon signs of Hong Kong say: real words in the characters used there, fit for shops, restaurants and hotels. Writes them as the last tile of textures/detail.png,
from where shaders/panes.gdshaderinc reads them (kind 18): 8 x 8 cells in red, then 64 in green, then 64 in blue, each the distance to the edge of one character (0.5 = on it).
A sign with room for n characters takes one of the words of that length; START and COUNT in the shader say where they begin and how many there are.
python3 tools/signs.py <NotoSansCJK-Bold.ttc, from the Debian package fonts-noto-cjk>"""
import sys
import numpy as np
from scipy.ndimage import distance_transform_edt as edt
from PIL import Image, ImageDraw, ImageFont

WORDS = [
    '押 茶 藥 麵 飯 酒 金 福 冰 書 髮 粥',                                              # pawnshop, tea, medicine, noodles, rice, wine, gold, fortune, ice, books, hair, congee
    '藥房 酒樓 大押 茶樓 麵家 冰室 餐廳 夜市 海鮮 燒臘 涼茶 金行 鐘錶 眼鏡 書店 影樓 賓館 髮廊 酒店 花店 餅店 糖水 電器 銀行 玩具 粥麵',
    '茶餐廳 夜總會 大酒樓 海鮮館 雲吞麵 車仔麵 珠寶行 跌打館 麻雀館 電影院 便利店 魚蛋粉 洋服店 點心店',
    '海鮮酒家 港式奶茶 中西藥房 鐘錶珠寶 燒臘飯店 電子產品 足底按摩 日夜營業 港式點心 時裝公司 國際酒店 電器公司',
    '九龍大酒樓 上海理髮廳 香港茶餐廳 廟街大排檔',
    '維多利亞酒店 香港海鮮酒家 廿四小時營業']
N, CELL, FINE, SOFT = 512, 64, 4, 9.0          # SOFT = so many pixels of the tile from 0 to 0.5
words = [w.split() for w in WORDS]; text = ''.join(''.join(w) for w in words); assert len(text) == 192 and all(len(q) == i + 1 for i, w in enumerate(words) for q in w), len(text)
start = 0
for i, w in enumerate(words): print('length %d: starts at %d, %d words' % (i + 1, start, len(w))); start += (i + 1) * len(w)
B = CELL * FINE; font = ImageFont.truetype(sys.argv[1], int(B * 0.86), index=4); out = np.zeros((N, N, 4)); out[..., 3] = 1
assert 'HK' in font.getname()[0], font.getname()
for i, c in enumerate(text):
    im = Image.new('L', (B, B), 0); ImageDraw.Draw(im).text((B / 2, B / 2), c, font=font, fill=255, anchor='mm'); a = np.asarray(im) > 127
    box = Image.fromarray((a * 255).astype(np.uint8)).getbbox(); assert box and min(box) > 6 and max(box) < B - 6, (c, box)
    d = (edt(a) - edt(~a)) / FINE; d = d.reshape(CELL, FINE, CELL, FINE).mean((1, 3)); y, x = i % 64 // 8 * CELL, i % 8 * CELL; out[y:y + CELL, x:x + CELL, i // 64] = np.clip(0.5 + d / (2 * SOFT), 0, 1)
old = np.asarray(Image.open('textures/detail.png').convert('RGBA')); tiles = 9 * N
Image.fromarray(np.concatenate([old[:tiles], (out * 255 + 0.5).astype(np.uint8)])).save('textures/detail.png')
