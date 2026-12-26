#!/usr/bin/env python3
"""What the neon signs of Shanghai say: real words in the simplified characters used there, fit for shops, restaurants and hotels. Writes them as the last tile of textures/detail.png,
from where shaders/panes.gdshaderinc reads them (kind 18): 8 x 8 cells in red, then 64 in green, then 64 in blue, then the 64 of NAMES in the alpha channel (which never falls below 0.1), each the distance to the edge of one character (0.5 = on it).
A sign with room for n characters takes one of the words of that length; START and COUNT in the shader say where they begin and how many there are.
python3 tools/signs.py <NotoSansCJK-Bold.ttc, from the Debian package fonts-noto-cjk>"""
import sys
import numpy as np
from scipy.ndimage import distance_transform_edt as edt
from PIL import Image, ImageDraw, ImageFont

WORDS = [
    '当 茶 药 面 饭 酒 金 福 冰 书 发 粥',                                              # pawnshop, tea, medicine, noodles, rice, wine, gold, fortune, ice, books, hair, congee
    '药房 酒楼 当铺 茶楼 面馆 咖啡 餐厅 夜市 海鲜 生煎 小笼 金店 钟表 眼镜 书店 影楼 宾馆 发廊 酒店 花店 饼店 糖水 电器 银行 玩具 粥面',
    '茶餐厅 夜总会 大酒楼 小笼包 葱油面 生煎包 珠宝行 理发店 棋牌室 电影院 便利店 臭豆腐 旗袍店 点心店',
    '海鲜酒家 手工奶茶 中西药房 钟表珠宝 蟹粉小笼 电子产品 足底按摩 日夜营业 上海点心 时装公司 国际酒店 电器公司',
    '南京大酒楼 外滩理发厅 上海本帮菜 城隍庙小吃',
    '和平饭店餐厅 上海海鲜酒家 二十四小时店']
# names of places: the stops of the metro, the gates over the streets for people, the ferry. tools/web/js/shanghai.js (NAMES) has the same text
NAMES = '陆家嘴豫园静安寺虹桥外滩浦东南路天文馆度假区浦东大道南京路步行街田子坊新天地老街美食街多伦路衡山路武康路石库门轮渡站码头'
N, CELL, FINE, SOFT = 512, 64, 4, 9.0          # SOFT = so many pixels of the tile from 0 to 0.5
words = [w.split() for w in WORDS]; text = ''.join(''.join(w) for w in words); assert len(text) == 192 and all(len(q) == i + 1 for i, w in enumerate(words) for q in w), len(text)
text += NAMES.ljust(64, '沪'); assert len(text) == 256, len(NAMES)
start = 0
for i, w in enumerate(words): print('length %d: starts at %d, %d words' % (i + 1, start, len(w))); start += (i + 1) * len(w)
B = CELL * FINE; font = ImageFont.truetype(sys.argv[1], int(B * 0.86), index=2); out = np.zeros((N, N, 4)); out[..., 3] = 0.1
assert 'SC' in font.getname()[0], font.getname()
for i, c in enumerate(text):
    im = Image.new('L', (B, B), 0); ImageDraw.Draw(im).text((B / 2, B / 2), c, font=font, fill=255, anchor='mm'); a = np.asarray(im) > 127
    box = Image.fromarray((a * 255).astype(np.uint8)).getbbox(); assert box and min(box) > 6 and max(box) < B - 6, (c, box)
    d = (edt(a) - edt(~a)) / FINE; d = d.reshape(CELL, FINE, CELL, FINE).mean((1, 3)); y, x = i % 64 // 8 * CELL, i % 8 * CELL; v = np.clip(0.5 + d / (2 * SOFT), 0, 1); out[y:y + CELL, x:x + CELL, i // 64] = v if i < 192 else 0.1 + 0.9 * v
old = np.asarray(Image.open('textures/detail.png').convert('RGBA')); tiles = 9 * N
Image.fromarray(np.concatenate([old[:tiles], (out * 255 + 0.5).astype(np.uint8)])).save('textures/detail.png')
