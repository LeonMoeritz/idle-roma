"""The pictures of the items (data/items.json): icons/item_<id>.svg, drawn from "icon": [shape, colour, colour], or for people
["face", skin, hair, what is on the head, its colour, what is in the face]. A new shape is a line in SHAPES (48 x 48, a the first colour, b the second).
   python tools/item_icons.py [picture.html]     afterwards: godot --headless --path . --import"""
import json, math, os, sys

def dark(c, k=0.72): return '#%02x%02x%02x' % tuple(int(int(c[i:i + 2], 16) * k) for i in (1, 3, 5))
def pale(c, k=0.45): return '#%02x%02x%02x' % tuple(int(v + (255 - v) * k) for v in (int(c[i:i + 2], 16) for i in (1, 3, 5)))
def p(d, c, more=''): return f'<path d="{d}" fill="{c}"{more}/>'
def l(d, c, w=2.5): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def o(x, y, r, c, ry=None): return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{ry or r}" fill="{c}"/>'
def r(x, y, w, h, c, q=0): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{q}" fill="{c}"/>'
def turn(a, s): return f'<g transform="rotate({a} 24 24)">{s}</g>'
def star(x, y, q, c, n=5, k=0.45): return p('M' + 'L'.join(f'{x + math.sin(i * math.pi / n) * q * (k if i % 2 else 1):.1f} {y - math.cos(i * math.pi / n) * q * (k if i % 2 else 1):.1f}' for i in range(2 * n)) + 'z', c)
W, K = '#ffffff', '#33383f'

SHAPES = {
 'coin': lambda a, b: o(24, 24, 18, b) + o(24, 23, 17, a) + o(24, 23, 13, pale(a, .3)) + p('M20 32c0-5 1-6 0-9-1-4 2-8 6-7 3 1 4 4 5 7l-2 1c0 3-1 4-4 4l1 4z', b),
 'squarecoin': lambda a, b: o(24, 25, 18, b) + o(24, 23, 18, a) + l('M24 9a14 14 0 1 1-.1 0z', pale(a), 1.6) + r(18, 17, 12, 12, b) + r(20, 19, 8, 8, '#fff7e4') + ''.join(o(x, y, 1.8, b) for x, y in ((24, 12), (24, 34), (13, 23), (35, 23))),
 'lamp': lambda a, b: p('M6 25q8-1 10-5h17q3 6 11 5-3 12-16 13h-9Q8 37 6 25z', a) + o(24, 20, 8, b, 2.6) + l('M33 22c9-6 11 4 3 8', b, 3) + r(17, 37, 14, 4, b, 2) + p('M6 24c-5-5 1-8 1-13 6 4 7 10 2 13z', '#ffb02c') + p('M7 24c-2-3 0-4 0-6 3 2 3 5 1 6z', '#fff2a8'),
 'dice': lambda a, b: turn(-14, r(5, 17, 23, 23, a, 5) + r(5, 36, 23, 4, dark(a, .85), 2) + ''.join(o(x, y, 2.1, b) for x in (12, 21) for y in (23, 28.500, 34))) + turn(12, r(24, 6, 18, 18, pale(a), 4) + r(24, 21, 18, 3, dark(a, .85), 1.5) + ''.join(o(x, y, 1.7, b) for x in (29, 37) for y in (10, 15, 20))),
 'sandal': lambda a, b: p('M17 5c8-2 14 4 14 14 0 7-2 10 0 17 2 8-14 11-16 2-1-6 1-9-1-15C12 14 11 7 17 5z', b) + p('M18 7c6-1 11 3 11 12 0 7-2 10 0 17 1 6-10 7-12 1-1-6 1-9-1-15-2-8-2-14 2-15z', pale(b, .3)) + l('M13 18q9-6 17 3M14 24l16-6M16 33q7-5 13 1M22 8v11', a, 3.4),
 'mosaic': lambda a, b: r(5, 5, 38, 38, a, 3) + ''.join(r(8 + i * 6.6, 8 + j * 6.6, 5.6, 5.6, '#efe6d6' if q == '0' else b if q == '1' else K if q == '2' else '#c8372f', 1) for j, row in enumerate(('00000', '10010', '11110', '12120', '11300')) for i, q in enumerate(row)),
 'amphora': lambda a, b: l('M17 9c-9 2-9 12-2 13M31 9c9 2 9 12 2 13', dark(a), 3.2) + p('M18 5h12v8c0 4 8 7 8 15 0 9-10 12-14 17-4-5-14-8-14-17 0-8 8-11 8-15z', a) + r(16, 3, 16, 5, dark(a), 2) + p('M10 27h28c0 3-1 5-3 7H13c-2-2-3-4-3-7z', b) + l('M14 30.500l3-2 3 2 3-2 3 2 3-2 3 2 2-1', a, 1.6),
 'tool': lambda a, b: turn(40, r(20, 3, 8, 6, dark(b), 2) + p('M20 8h8l-1 16h-6z', b) + p('M20 24h8l2 19-6 3-6-3z', a) + p('M24 24h4l2 19-6 3z', dark(a, .85))),
 'hand': lambda a, b: p('M17 45V32l-7-8c-2-3 2-6 5-3l5 5V9c0-4 6-4 6 0l1 13V7c0-4 6-4 6 0v16l1-9c1-4 6-3 5 1l-2 17c0 5-3 6-3 9v4z', a) + p('M17 45v-4h17v4z', b) + l('M22 27v-6M28 27v-6M20 33q6 3 11 0', b, 1.5),
 'helmet': lambda a, b: p('M8 29Q7 9 24 9t16 20v12H29V29H19v12H8z', a) + p('M28 9.500Q41 12 40 29v12h-6V28q0-13-6-18.500z', dark(a, .8)) + p('M14 7Q24-1 34 7l-2 8q-8-7-16 0z', b) + r(8, 27, 32, 4, dark(a, .65)),
 'kabuto': lambda a, b: p('M9 26C9 10 39 10 39 26l5 12-9 2H13l-9-2z', a) + l('M6 34h36M8 30h32', pale(a, .3), 1.6) + p('M13 27h22l-3 12H16z', '#f0d0b8') + p('M16 33h16l-3 7H19z', dark(a, .7)) + p('M9 5c3 12 27 12 30 0 3 10-3 19-15 19S6 15 9 5z', b) + o(24, 19, 3.6, '#c8372f'),
 'spiked': lambda a, b: p('M23 1h2l3 12h-8z', b) + p('M8 31C7 9 41 9 40 31z', a) + p('M33 16c5 4 7 9 7 15h-6c0-6 0-11-1-15z', dark(a, .6)) + p('M4 31h40l-3 6q-17-5-34 0z', pale(a, .2)) + p('M24 18l3 4 5-1-2 5 2 5H16l2-5-2-5 5 1z', b),
 'wheel': lambda a, b: o(24, 24, 20, b) + o(24, 24, 15.500, '#fff2d8') + ''.join(turn(i * 45, r(22.3, 8, 3.4, 32, a)) for i in range(4)) + l('M24 5.800a18.200 18.200 0 1 1-.1 0z', a, 2) + o(24, 24, 5, b) + o(24, 24, 2.4, a),
 'goose': lambda a, b: p('M10 36c-4-10 5-16 14-14 2-6-1-9 2-14 3-4 10-3 10 3 0 7-3 10-1 17 2 8-5 13-13 13-6 0-10-2-12-5z', a) + p('M13 33c4 4 12 3 16-6-3 0-13-1-16 6z', dark(a, .85)) + p('M35 8l9 3-9 3z', b) + o(32.500, 9.500, 1.5, K) + l('M20 41v5h-4M27 41v5h-4', b, 2.4),
 'bird': lambda a, b: p('M24 15C20 6 10 8 2 5c1 5 3 7 6 8-2 0-3 0-4-1 1 5 4 7 7 8h-4c2 5 7 6 11 6l-3 12 9-4 9 4-3-12c4 0 9-1 11-6h-4c3-1 6-3 7-8-1 1-2 1-4 1 3-1 5-3 6-8-8 3-18 1-22 10z', a) + p('M24 15l3 12-3 8-3-8z', dark(a, .85)) + o(24, 11, 4.6, a) + p('M27 10l6 2-6 2z', b) + o(25, 10, 1.1, K) + r(12, 39, 24, 6, b, 1.5) + r(16, 41, 16, 1.8, a),
 'map': lambda a, b: p('M4 10l13-5 14 5 13-5v33l-13 5-14-5-13 5z', '#fbf1d6') + p('M17 5l14 5v33l-14-5z', '#ecdcb0') + p('M4 24l13-6 14 9 13-5v8l-13 5-14-9-13 6z', a) + l('M9 15l6 4M22 13l4 9M37 13l-4 5', '#b8a878', 1.8) + p('M31 23c-6-7-5-14 1-14s7 7-1 14z', b) + o(31.800, 14.500, 2, W),
 'beret': lambda a, b: p('M24 9c14 0 22 8 20 17-2 8-12 10-22 9S3 30 4 23C5 14 14 9 24 9z', a) + p('M8 30q12 9 31 3l-1 6q-14 5-27-2z', dark(a, .6)) + l('M24 10l1-5', a, 3) + p('M12 18q8-6 18-5', 'none') + l('M12 19q6-5 14-5', pale(a, .25), 2.4) + o(35, 34, 2.6, b),
 'bottle': lambda a, b: r(20, 3, 8, 8, b, 2) + r(21, 10, 6, 6, dark(a)) + p('M14 21q0-6 7-6h6q7 0 7 6v20q0 4-4 4H18q-4 0-4-4z', a) + p('M14 28h20v13q0 4-4 4H18q-4 0-4-4z', dark(a, .82)) + r(17, 25, 14, 12, '#fff7e4', 2) + star(24, 31, 4.6, b) + l('M17.500 20v3', W, 2),
 'croissant': lambda a, b: p('M4 33C4 14 18 6 27 8c12 2 18 13 17 25-1 4-6 4-7 0-1-7-6-11-13-11S13 27 12 33c-1 4-7 4-8 0z', a) + p('M14 13l6 10-7 5-7-7zM34 13l-6 10 7 5 7-8z', b) + p('M21 8.500h7L27 22h-5z', dark(a, .9)) + l('M8 32v-3M18 13q5-3 9-2', pale(a), 1.8),
 'palette': lambda a, b: p('M24 7c13 0 21 8 20 17-1 7-7 6-11 6-5 0-4 4-3 7 1 4-3 6-7 6C11 43 4 34 4 25 4 14 13 7 24 7z', a) + ''.join(o(x, y, 3.3, c) for x, y, c in ((13, 20, b), (21, 14, '#ffc629'), (31, 15, '#3fa85a'), (37, 22, '#3d8bea'), (12, 29, '#8a5fa8'))) + o(21, 34, 3.6, '#fff7e4') + l('M30 45L45 28', '#8a4a2c', 2.6),
 'gargoyle': lambda a, b: p('M16 22L2 13c0 9 3 16 12 18zM32 22l14-9c0 9-3 16-12 18z', b) + p('M14 20l-4-12 9 6q5-2 10 0l9-6-4 12c0 6-3 10-3 13l4 8H13l4-8c0-3-3-7-3-13z', a) + o(19.500, 20, 2, '#ffd23a') + o(28.500, 20, 2, '#ffd23a') + p('M17 26q7 3 14 0-1 6-7 6t-7-6z', K) + p('M19 26.800l1.500 3 1.500-2.500zM26 27.300l1.500 2.500 1.500-3z', W) + r(9, 40, 30, 5, dark(a), 1.5),
 'poster': lambda a, b: turn(-6, r(9, 4, 30, 40, '#fff7e4', 1.5) + r(11.500, 6.500, 25, 35, a) + o(24, 20, 9, b) + p('M16 33q8-15 16 0z', '#fff7e4') + o(24, 18, 4.6, '#fff7e4') + r(14, 35.500, 20, 3, b)) + o(24, 5, 2, '#d8372f'),
 'blade': lambda a, b: r(9, 3, 5, 38, b) + r(34, 3, 5, 38, b) + r(7, 2, 34, 5, dark(b), 1) + p('M14 11h20v5L14 24z', a) + l('M14 24l20-8', W, 1.4) + p('M14 34l20-5v10H14z', '#ffd23a') + ''.join(o(x, y, q, '#d8982a') for x, y, q in ((20, 36, 1.7), (28, 33, 2), (26, 37, 1.2))) + r(4, 39, 40, 5, dark(b), 1),
 'mask': lambda a, b: o(24, 24, 20, b) + p('M12 12c7-6 21-5 25 2 3 7-1 11-3 13-3 2-6 0-8 4s1 8-4 9c-7 0-11-16-10-28z', a) + p('M16 19q5-4 8 0-4 4-8 0zM28 19q4-4 7 0-4 4-7 0z', K) + l('M37 14l6-3', a, 1.6) + l('M16 32q2 3 4 3', dark(a, .85), 1.4),
 'crown': lambda a, b: p('M6 38L3 14l11 9L24 7l10 16 11-9-3 24z', a) + p('M24 7l10 16 11-9-3 24H24z', dark(a, .88)) + r(6, 36, 36, 6, dark(a, .75), 2) + ''.join(o(x, y, 2.7, c) for x, y, c in ((3.500, 13, b), (24, 6, b), (44.500, 13, b))) + ''.join(o(x, 39, 1.9, c) for x, c in ((13, W), (24, b), (35, W))) + o(24, 27, 4, b, 5),
 'scarab': lambda a, b: l('M12 17l-7-5M11 25H4M13 34l-7 6M36 17l7-5M37 25h7M35 34l7 6', dark(a, .6), 2.8) + o(24, 27, 13, a, 16) + p('M13 18q11-7 22 0-2 6-11 6t-11-6z', dark(a, .75)) + p('M18 12c0-7 12-7 12 0z', dark(a, .6)) + l('M24 24v18', b, 2) + l('M17 27q3 4 2 11M31 27q-3 4-2 11', pale(a, .3), 1.8) + o(24, 6, 4, b),
 'pot': lambda a, b: p('M15 5h18l-3 7c9 4 12 11 10 19-2 7-6 11-9 13H17c-3-2-7-6-9-13-2-8 1-15 10-19z', a) + r(13, 3, 22, 4.500, b, 2) + p('M7.500 24h33c0 4 0 6-1 8h-31c-1-2-1-4-1-8z', b) + l('M11 28l3-2 4 3 4-3 4 3 4-3 4 3 3-2', a, 1.7) + l('M15 15q-3 2-4 5', pale(a), 2),
 'scroll': lambda a, b: r(10, 8, 28, 32, a) + r(6, 4, 36, 7, dark(a, .85), 3.5) + r(6, 37, 36, 7, dark(a, .85), 3.5) + o(9, 7.500, 1.8, dark(a, .55)) + o(9, 40.500, 1.8, dark(a, .55)) + l('M15 18q3-4 6 0-3 3-6 0zM27 16v6h5M15 27h4l2-3M26 26q3 3 6 0M16 33h6M28 31v3', b, 1.9),
 'fan': lambda a, b: ''.join(f'<path d="M24 34Q{24 + math.sin(t) * 13 - 5 * math.cos(t):.1f} {34 - math.cos(t) * 13 - 5 * math.sin(t):.1f} {24 + math.sin(t) * 28:.1f} {34 - math.cos(t) * 28:.1f}Q{24 + math.sin(t) * 13 + 5 * math.cos(t):.1f} {34 - math.cos(t) * 13 + 5 * math.sin(t):.1f} 24 34z" fill="{a if i % 2 else dark(a, .8)}"/>' for i, t in enumerate(-1.2 + k * .4 for k in range(7))) + r(22, 32, 4, 14, b, 2) + o(24, 33, 3.6, b),
 'camel': lambda a, b: p('M7 44V31c-2-10 6-15 11-10 2-9 11-8 12 1 3 2 5 0 5-4V11c0-5 9-6 10 0l1 3-6 1v9c0 5-2 8-5 9v11h-4V34H12v10z', a) + p('M17 21q7-10 14 2l-2 8H18z', b) + o(39, 11.500, 1.2, K) + l('M35 21h5', b, 2.4) + o(38, 25, 2.8, '#ffc629'),
 'astrolabe': lambda a, b: l('M24 7V3', b, 3) + o(24, 26, 19, b) + o(24, 26, 16.500, a) + l('M24 14.500a11.500 11.500 0 1 1-.1 0z', b, 1.6) + l('M28 19a7 7 0 1 1-.1 0z', b, 1.4) + ''.join(f'<g transform="rotate({i * 30} 24 26)">{r(23.4, 10, 1.2, 3.4, b)}</g>' for i in range(12)) + turn(35, r(8, 24.500, 32, 3, dark(b), 1.5)) + o(24, 26, 2.6, pale(a)),
 'cat': lambda a, b: l('M34 40c8 0 9-6 6-11', a, 3.6) + p('M17 5l3 5h6l3-5c4 7 2 12-1 15 6 6 8 15 7 23H13c-1-9 0-17 5-23-3-3-4-9-1-15z', a) + p('M25 20c6 6 8 15 7 23h-7z', dark(a, .85)) + p('M17 20q6 4 11 0l1 4q-6 4-13 0z', b) + o(20.500, 14, 1.4, '#ffe27a') + o(25.500, 14, 1.4, '#ffe27a') + r(9, 42, 28, 4, dark(a, .6), 1.5),
 'boat': lambda a, b: o(24, 14, 8.500, '#ffd23a') + ''.join(f'<g transform="rotate({i * 45} 24 14)">{r(23, 1, 2, 3, "#ffb02c", 1)}</g>' for i in range(-2, 3)) + p('M2 18c4 1 5 11 10 13h24c5-2 6-12 10-13 0 12-4 21-11 21H13C6 39 2 30 2 18z', a) + p('M8 33q16 4 32 0-2 6-5 6H13q-4 0-5-6z', dark(a, .75)) + l('M3 43q5-4 10 0t11 0 11 0 10 0', b, 2.6),
 'pharaoh': lambda a, b: p('M24 3C11 3 7 15 5 42l10 3h18l10-3C41 15 37 3 24 3z', b) + l('M8 24l7 1M7 30l8 1M6 36l9 1M40 24l-7 1M41 30l-8 1M42 36l-9 1M12 14l24 0', a, 2.6) + p('M15 17h18c1 12-3 20-9 20s-10-8-9-20z', a) + p('M14 12h20v6H14z', pale(a, .3)) + l('M18 23h4M26 23h4', K, 2) + l('M21 31q3 2 6 0', dark(a, .6), 1.6) + p('M22 37h4l-1 8h-2z', b) + p('M22 12c-3-7 6-10 5-3l-1 3z', '#d8503a'),
 'cup': lambda a, b: p('M6 16h36c0 14-7 22-13 23H19C13 38 6 30 6 16z', a) + o(24, 16, 18, b, 5) + o(24, 17, 14.500, '#8fae4a', 3.4) + r(18, 38, 12, 5, b, 1.5) + l('M30 23l-3 6 4 4', '#ffd23a', 1.8) + l('M18 9q-3-3 0-6M25 9q-3-3 0-6M32 9q-3-3 0-6', '#c9d2d8', 1.8),
 'fox': lambda a, b: p('M36 43c10-2 10-16 3-22-1 6-5 8-6 12z', a) + p('M13 43c0-11 2-14 5-17L13 7l8 5h6l8-5-4 19c3 3 5 6 5 17z', a) + p('M14 11l3 8-1-1zM34 11l-3 8 1-1z', b) + l('M19 19q1.500-2 3 0M26 19q1.500-2 3 0', K, 1.6) + o(24, 24, 1.6, K) + p('M16 28q8 5 16 0l2 7q-3-1-5 1-5-3-10 0-2-2-5-1z', b) + r(9, 42, 30, 4, '#9a9a94', 1.5),
 'comb': lambda a, b: p('M5 24C5 4 43 4 43 24v3H5z', a) + ''.join(r(6 + i * 4.1, 25, 2.5, 18, dark(a, .85), 1.2) for i in range(9)) + ''.join(o(x, y, 2.6, b) for x, y in ((24, 13), (20.500, 16), (27.500, 16), (22, 20), (26, 20))) + o(24, 17, 1.8, W) + l('M11 22q2-6 6-8M37 22q-2-6-6-8', b, 1.6),
 'umbrella': lambda a, b: r(23, 8, 2.4, 36, '#8a5a3a', 1) + p('M3 26C5 3 43 3 45 26q-5-3-10.500 0-5.500-3-10.500 0-5-3-10.500 0Q8 23 3 26z', a) + p('M13.500 26C13 13 20 8 24 8s11 5 10.500 18q-5.500-3-10.500 0-5-3-10.500 0z', b) + l('M24 9v16', a, 1.5) + r(22.500, 4, 3.4, 5, '#8a5a3a', 1.5),
 'teapot': lambda a, b: l('M14 14C15 1 33 1 34 14', dark(b), 3) + p('M36 27c5-1 5-8 9-9l1 4c-3 2-3 9-9 11z', a) + o(23, 27, 15.500, a, 13) + p('M9 23q14 5 28 0-3-9-14-9T9 23z', dark(a, .8)) + o(23, 14, 3, b) + l('M14 26q-1 5 2 8', pale(a, .35), 2.2) + r(13, 38, 20, 4, dark(a, .7), 2) + o(19, 26, 1.4, b) + o(27, 26, 1.4, b),
 'brush': lambda a, b: turn(38, r(22, 1, 5, 24, a, 2) + r(21, 23, 7, 5, '#c8a24a') + p('M21 28h7c3 6 0 11-3.500 17C21 39 18 34 21 28z', b)) + l('M5 43q6-5 12-1t12-1', b, 3.4),
 'hanging': lambda a, b: r(8, 4, 32, 4, '#6b4a38', 2) + r(11, 7, 26, 33, '#c9a26a') + r(14, 11, 20, 25, a) + p('M14 30l6-9 4 5 4-8 6 9v9H14z', b) + p('M14 32q5-3 10 0t10-1v5H14z', pale(b, .6)) + o(29.500, 15, 2.6, '#d8503a') + r(8, 39, 32, 4, '#6b4a38', 2) + l('M18 4l6-3 6 3', '#c8433a', 1.6),
 'sword': lambda a, b: turn(45, p('M22 1q4 1 4 6v24h-4z', a) + p('M24.500 2q1.500 2 1.500 5v24h-1.500z', W) + r(17, 30, 14, 3.4, '#e8b83a', 1.7) + r(21.500, 33, 5, 14, b, 2) + l('M22 36l4 3M22 40l4 3', '#fff2d8', 1.4)) + p('M7 8l2 4 4 1-4 2-2 4-1-4-4-2 4-1z', '#ffd23a') + l('M38 12v8M42 10v8M38 12l4-2', '#8a5fa8', 1.8) + o(36.600, 20, 1.9, '#8a5fa8') + o(40.600, 18, 1.9, '#8a5fa8'),
 'bonsai': lambda a, b: l('M22 37c-3-7 7-9 3-15M25 26l9-6M23 30l-9-5', b, 4) + o(24, 13, 11, a, 7.500) + o(12, 22, 8, dark(a, .85), 5.500) + o(36, 18, 8, a, 5.500) + o(21, 10, 6, pale(a, .3), 3.4) + p('M10 37h28l-3 7H13z', '#3a6a8a') + r(8, 35, 32, 4, '#4f86a8', 1.5),
 'phoenix': lambda a, b: p('M22 28c-6 5-5 12-12 17 8 0 11-4 13-8-1 5 0 7-2 10 6-2 7-7 6-12 3 4 5 5 10 6-6-4-6-9-9-14z', b) + p('M23 24C16 21 12 12 3 9c0 11 6 20 18 21zM27 24c6-3 9-12 18-16 1 12-6 20-16 22z', a) + p('M20 31c-2-8 2-10 2-15 0-6 8-7 9-1l4 2-4 1c0 5 3 8 0 14-3 4-9 4-11-1z', '#ffd23a') + o(27.500, 14, 1.3, K) + l('M24 9l-3-5M27 9V3M29 10l3-5', b, 2),
 'mug': lambda a, b: l('M34 19c12-3 12 17 0 15', dark(a), 4) + r(9, 11, 26, 33, a, 3) + r(9, 21, 26, 14, b) + r(9, 40, 26, 4, dark(a), 2) + p('M17 25l5 6 5-6 1.500 3-6.500 6-6.500-6z', a) + p('M7 13c0-6 6-6 7-6 3-5 9-4 11-1 5-2 11 2 11 7-2 4-6 2-7 1-3 3-6 2-8 0-2 4-6 3-7 0-3 2-7 2-7-1z', W),
 'ski': lambda a, b: turn(18, p('M14 4q3-4 6 0v40h-6z', a) + r(13, 22, 8, 8, '#8a8f98', 1.5) + r(14, 34, 6, 2, W)) + turn(-18, p('M28 4q3-4 6 0v40h-6z', dark(a, .85)) + r(27, 22, 8, 8, '#8a8f98', 1.5) + r(28, 34, 6, 2, W)) + l('M13 26h5M31 26h5', b, 2),
 'cowbell': lambda a, b: p('M12 4h24v8h-6V9H18v3h-6z', b) + p('M15 12h18l7 25H8z', a) + p('M26 12h7l7 25H28z', dark(a, .85)) + o(24, 39, 4.500, dark(a, .6)) + r(6, 35, 36, 4, dark(a, .75), 2) + star(23, 25, 6, '#fff2d8', 5, .4),
 'flower': lambda a, b: l('M24 28q-2 9 1 17', '#5f9a48', 2.8) + p('M25 40q8-8 13-5-3 8-13 5z', '#6fae5a') + ''.join(f'<g transform="rotate({i * 45} 24 20)">{o(24, 9, 4.3, a if i % 2 else dark(a, .93), 8.500)}</g>' for i in range(8)) + ''.join(o(x, y, 2.6, b) for x, y in ((24, 20), (20.500, 18), (27.500, 18), (22, 23), (26, 23))),
 'dress': lambda a, b: p('M17 4l3 5h8l3-5 4 4-4 12 9 23H8l9-23-4-12z', a) + p('M20 9h8l-2 11h-4z', '#fff7ee') + p('M20 22l-6 21h20l-6-21z', b) + r(16, 19, 16, 4, dark(a, .7), 1) + l('M9 40h30', pale(a), 1.6),
 'crystal': lambda a, b: p('M24 3l7 10v28H17V13z', a) + p('M24 3l7 10v28h-7z', dark(a, .85)) + p('M12 19l5 7v15H7V26z', b) + p('M12 19l5 7v15h-5z', dark(b, .85)) + p('M36 22l5 6v13H31V28z', pale(a, .3)) + p('M4 40h40l-4 6H8z', '#8f8a84') + l('M20 15v18', W, 1.8),
 'minerhat': lambda a, b: p('M7 31C6 10 42 10 41 31z', a) + p('M20 12.500q4-1 8 0V31h-8z', dark(a, .85)) + p('M3 31h42q0 6-6 6-15-4-30 0-6 0-6-6z', dark(a, .75)) + r(17, 19, 14, 10, b, 2) + o(24, 21, 6.500, '#d8dde4') + o(24, 21, 4.500, '#fff2a8') + l('M24 9V4M14 11l-3-4M34 11l3-4', '#ffd23a', 2.4),
 'alphorn': lambda a, b: l('M42 5L14 32', a, 5) + l('M42 5L14 32', pale(a, .3), 1.6) + p('M17 27l5 5c-3 4-4 11-11 12C4 45 2 37 5 33c3-3 8-2 12-6z', a) + o(9, 38, 5, dark(b, .7), 4) + l('M29 14l4 4M22 21l4 4', b, 3) + l('M3 24q-1-5 2-8M9 23q0-3 2-5', '#6fb0d8', 2.2),
 'foot': lambda a, b: o(24, 26, 21, '#eef6fa', 20) + p('M17 41c-5-6 2-10 0-17-1-6 14-8 15-1 1 6-2 9-1 15 0 6-10 8-14 3z', a) + ''.join(o(x, y, q, a, q * 1.25) for x, y, q in ((13, 17, 3.4), (18.500, 12.500, 3), (24.500, 11, 2.8), (30, 12, 2.6), (35, 15.500, 2.4))) + l('M13 11.500l-1-3M18.500 8l0-3M25 6.500V3.500M31 8l1-3M36.500 12l2-2', b, 1.8),
 'nugget': lambda a, b: p('M8 30L6 19l9-10 12-4 11 6 5 13-6 12-13 6-11-3z', a) + p('M27 5l11 6 5 13-6 12-13 6 5-17z', b) + p('M15 9l12-4 2 20-14-4z', pale(a, .35)) + star(12, 9, 5, W, 4, .25) + star(39, 38, 4, W, 4, .25),
 'sausage': lambda a, b: p('M4 28h40l-5 13H9z', b) + p('M4 28h40l-1 3H5z', dark(b, .85)) + ''.join(o(x, y, 5, a, 4) for x, y in ((12, 24), (21, 22), (30, 24), (37, 23), (16, 18), (26, 17), (33, 18))) + p('M9 20c4-5 6 2 10-3s7 3 11-1 7 1 8 3c-4 4-6 0-9 3s-6-2-10 1-7 1-10-3z', '#d8372f') + ''.join(o(x, y, .9, '#ffc629') for x, y in ((14, 18), (22, 17), (31, 18), (26, 20))) + l('M38 16l6-12', '#d9b87a', 2),
 'lightman': lambda a, b: r(5, 3, 38, 42, b, 8) + o(24, 24, 17, '#1f2a26') + p('M15 13.500h16l1-2H22c0-4 8-4 8 0l2 2zM19 14.500h10c0 6-9 6-10 0z', a) + p('M19 21h10l7 5-2 3-6-3 1 5 6 5-2 3-9-6-6 6-3-2 5-7v-5l-5 3-2-3z', a),
 'cassette': lambda a, b: r(3, 10, 42, 29, a, 4) + r(8, 14, 32, 14, '#fff7e4', 2) + r(13, 20, 22, 8, K, 4) + o(18, 24, 2.800, W) + o(30, 24, 2.800, W) + p('M13 39l3-7h16l3 7z', dark(a, .75)) + p('M24 19c-2-3-6-1-4 1l4 0z', 'none') + p('M36 14.500c-1-2-4-1-3 1l3 3 3-3c1-2-2-3-3-1z', '#e84a5f') + l('M11 17h12', b, 2),
 'ticket': lambda a, b: turn(-14, p('M4 13h40v7a4 4 0 0 0 0 8v7H4v-7a4 4 0 0 0 0-8z', a) + l('M33 15v19', '#fff7e4', 1.8) + r(9, 17, 18, 3, b, 1) + r(9, 23, 13, 2.4, b, 1) + r(9, 28, 16, 2.4, b, 1) + l('M36 20l4 8M40 20l-4 8', b, 2)),
 'hammer': lambda a, b: turn(-38, r(21.500, 14, 5.500, 32, '#b8803f', 2) + r(21.500, 34, 5.500, 12, b, 2) + p('M10 5h22q8 0 9 8-6-3-9 1H10z', a) + r(8, 4, 7, 11, dark(a, .75), 1.5)) + ''.join(p(d, c) for d, c in (('M34 34l6-2 2 5-5 3z', '#d8503a'), ('M29 41l4-1 1 4-4 1z', '#c9c4b8'), ('M41 41l3 0 0 3-3 0z', '#4fb8e8'))),
 'disco': lambda a, b: l('M24 8V1', '#8a8f98', 2) + o(24, 26, 18, a) + ''.join(r(9.500 + i * 6, 13 + j * 5.600, 5, 4.600, (b, W, '#9fd0ff', '#ffe27a', pale(b))[(i * 2 + j * 3) % 5], .8) for i in range(5) for j in range(5) if (i - 2) ** 2 + (j - 2) ** 2 < 7) + star(8, 9, 6, '#ffd23a', 4, .22) + star(42, 14, 4.600, b, 4, .22) + star(41, 42, 5, '#19c8e8', 4, .22),
 'car': lambda a, b: p('M11 22l5-10h16l5 10z', '#4a6572') + p('M14 12.500h20l1-2H15zM23 12h2.500v10H23z', b) + p('M4 24q1-3 6-3h28q6 0 6 6v9H4z', a) + r(4, 29, 40, 3, b) + o(13, 37, 5, K) + o(35, 37, 5, K) + o(13, 37, 2, '#c8ccd4') + o(35, 37, 2, '#c8ccd4') + o(41, 26, 2.300, '#fff2a8') + r(3, 33, 8, 2, '#c8ccd4', 1),
 'chopsticks': lambda a, b: turn(20, p('M18 2h4l-1 43h-2z', a) + r(18, 2, 4, 8, b)) + turn(34, p('M25 2h4l-1 43h-2z', dark(a, .8)) + r(25, 2, 4, 8, b)) + p('M25 33q9-9 18-3-1 10-9 10T25 33z', '#fff2dc') + l('M30 31q2 3 1 6M34 29q1 4 0 8M38 29.500q0 3-1 6', '#d8c4a0', 1.500),
 'abacus': lambda a, b: r(4, 7, 40, 34, a, 3) + r(8, 11, 32, 26, '#fff2dc') + ''.join(r(11.500 + i * 6, 11, 1.500, 26, dark(a)) for i in range(5)) + r(8, 18.500, 32, 2.500, a) + ''.join(o(12.250 + i * 6, y, 2.700, b if (i + k) % 3 else '#c8433a', 2) for i, up in enumerate((0, 2, 1, 0, 2)) for k, y in enumerate((14 if i % 2 else 16.300, 24 + up, 28.200 + up, 34.700))),
 'kite': lambda a, b: l('M24 40q-7 1-4 5M24 40V30', '#8a8f98', 1.600) + p('M24 2l15 17-15 21L9 19z', a) + p('M24 2l15 17H24z', b) + p('M9 19h15v21z', dark(a, .85)) + o(19, 16, 2.500, W) + o(29, 16, 2.500, W) + o(19, 16.500, 1.200, K) + o(29, 16.500, 1.200, K) + p('M18 23q6 4 12 0-1 6-6 6t-6-6z', K) + l('M20 44l-4-2M20 44l4-1', a, 3),
 'jade': lambda a, b: l('M24 13V3', '#c8372f', 2.200) + o(24, 28, 17, b) + o(24, 27, 16.500, a) + o(24, 27, 6, '#fff7e4') + l('M13 24c2-7 8-10 14-8M35 30c-2 7-8 9-14 7M32 19q4 3 3 8M16 35q-4-3-4-8', pale(a, .5), 2.200) + r(20.500, 9, 7, 5, '#c8372f', 2),
 'robot': lambda a, b: l('M24 9V4', K, 2) + o(24, 4, 2.400, '#e84a5f') + r(12, 9, 24, 16, a, 6) + r(15, 12, 18, 9, K, 4) + o(20, 16.500, 2, b) + o(28, 16.500, 2, b) + p('M14 27h20l2 17H12z', a) + p('M20 28l4 2.500 4-2.500v5l-4-2.500-4 2.500z', '#c8372f') + l('M36 31l7-7', a, 3.600) + o(42, 22, 5, '#d9dde4', 1.500) + p('M39 21c0-5 6-5 6 0z', '#ffc629') + l('M12 30l-6 6', a, 3.600),
 'dragonhead': lambda a, b: p('M6 22C4 8 14 3 24 3s20 5 18 19c4 12-6 23-18 23S2 34 6 22z', b) + p('M9 22C8 11 16 7 24 7s16 4 15 15c2 9-5 14-15 14S7 31 9 22z', a) + o(17, 19, 5, W) + o(31, 19, 5, W) + o(18, 20, 2.500, K) + o(30, 20, 2.500, K) + l('M11 13q5-4 10 0M27 13q5-4 10 0', '#ffd23a', 3) + o(24, 25, 3.600, '#ffd23a') + p('M12 30q12 5 24 0-1 11-12 11T12 30z', '#5a1a1a') + r(16, 31.500, 3.600, 3.600, W, 1) + r(28.500, 31.500, 3.600, 3.600, W, 1) + o(24, 38, 5, '#ff7ab8', 2.500) + o(24, 6, 3, '#3fa85a'),
 'ingot': lambda a, b: p('M2 20q6 3 9-3c5-6 21-6 26 0 3 6 6 5 9 3-1 14-8 21-22 21S3 34 2 20z', a) + p('M46 20c-1 14-8 21-22 21v-5c10 0 17-6 18-15z', b) + o(24, 18, 13, pale(a, .4), 6) + o(24, 17, 9, a, 4) + star(10, 9, 5, '#ffd23a', 4, .25) + star(39, 8, 4, '#ffd23a', 4, .25),
}

def face(skin, hair, hat, hc, extra):
    """Somebody from the front, 48 x 48. Without hair colour nobody sees the hair."""
    h = hair or skin; back = front = top = ''; c = hc or K
    shirt = c if hat not in ('none', 'bun', 'chef', 'veil', 'topknot', 'tiara', 'crown', 'pharaoh') else {'chef': W, 'veil': K, 'topknot': '#5f8a78', 'tiara': '#b8323c', 'crown': '#8a5fa8', 'pharaoh': '#f3ecdf', 'bun': '#8a5fa8'}.get(hat, '#4f86a8')
    if hat in ('tiara', 'pony', 'crown', 'pharaoh', 'goggles', 'scarf', 'hood') or hat == 'headphones' and extra == 'shades': back = p('M10 22C8 6 40 6 38 22l2 18H8z', h)
    if hat == 'veil': back = p('M9 22C7 4 41 4 39 22l4 24H5z', K)
    if hat == 'hood': back = p('M8 24C4 2 44 2 40 24l5 22H3z', c)
    if hat == 'net': back = p('M8 14h32l3 24H5z', '#ffffff" opacity=".55')
    if extra == 'shock': back = ''.join(o(24 + math.cos(t) * 13, 19 - math.sin(t) * 11, 6.500, h) for t in (-.3, .2, .7, 1.2, 1.95, 2.45, 2.95, 3.45))
    if hat == 'pony': back += o(8, 20, 5, h, 8) + o(40, 20, 5, h, 8)
    body = p('M5 48c0-9 8-12 19-12s19 3 19 12z', shirt) + p('M18 34h12v3q-6 5-12 0z', dark(skin, .85))
    head = o(12.500, 24, 3, dark(skin, .9)) + o(35.500, 24, 3, dark(skin, .9)) + p('M12.500 20C12 6 36 6 35.500 20c1 12-5 18-11.500 18s-12.500-6-11.500-18z', skin)
    eyes = o(19, 23, 1.700, K, 2.200) + o(29, 23, 1.700, K, 2.200) + l('M16.500 18.500q2.500-1.500 5 0M26.500 18.500q2.500-1.500 5 0', dark(h, .8) if hair and hair != skin else dark(skin, .6), 1.500)
    nose = o(24, 27, 1.900, dark(skin, .88)); mouth = l('M20.500 31.500q3.500 2.500 7 0', '#a8433a', 1.700); cheeks = o(16, 28, 2.200, '#e88a7a" opacity=".45') + o(32, 28, 2.200, '#e88a7a" opacity=".45')
    fringe = p('M12 21C10 5 38 5 36 21c-2-5-4-7-7-8-5 2-11 2-14 1-2 2-3 4-3 7z', h) if hair else ''
    if extra == 'smile': mouth = p('M18.500 30q5.500 1.500 11 0-1 5-5.500 5t-5.500-5z', '#8a2f2a') + p('M19.200 30.200q4.800 1.200 9.600 0l-.5 1.700h-8.600z', W)
    if extra == 'glasses': eyes += ''.join(f'<circle cx="{x}" cy="23" r="4.200" fill="#ffffff" fill-opacity=".35" stroke="{K}" stroke-width="1.500"/>' for x in (19, 29)) + l('M23 23h2', K, 1.500)
    if extra == 'shades': eyes = p('M13.500 20h21v3c0 5-8 5-9.500 1h-2c-1.500 4-9.500 4-9.500-1z', K) + l('M17 22l2 2M27.500 22l2 2', '#8fa0b0', 1.200)
    if extra == 'moustache': mouth = p('M24 29c3-2 6 0 9 2-2 3-7 3-9 .5C22 34 17 34 15 31c3-2 6-4 9-2z', h if hair and hair != skin else K)
    if extra == 'beard': front = p('M12.500 24c1 4 3 5 5 5q6.500-3 13 0c2 0 4-1 5-5 2 11-3 18-11.500 18S10.500 35 12.500 24z', h); mouth = p('M20.500 32q3.500-1.500 7 0-1 2.500-3.500 2.500t-3.500-2.500z', '#8a2f2a')
    if extra == 'patch': eyes += p('M25 19.500h8.500v4c0 4-8.500 4-8.500 0z', K) + l('M34 20l2-3M25 20L13 14', K, 1.200); mouth = p('M18.500 30q5.500 1.500 11 0-1 5-5.500 5t-5.500-5z', '#8a2f2a') + r(21, 30.500, 2.300, 2, '#ffc629')
    if extra == 'pipe': front = l('M27 32l8 3', '#6b3a1f', 2) + r(34, 31, 5.500, 6, '#6b3a1f', 1.500) + l('M37 28q-2-3 1-5', '#c9d2d8', 1.800)
    if extra == 'monocle': eyes += f'<circle cx="29" cy="23" r="4.500" fill="#fff" fill-opacity=".35" stroke="#e8b83a" stroke-width="1.700"/>' + l('M33 25q2 6-1 11', '#e8b83a', 1.200); front = p('M24 29c3-2 6 0 9 2-2 3-7 3-9 .5C22 34 17 34 15 31c3-2 6-4 9-2z', h); mouth = ''
    if hat == 'none': top = o(24, 9, 0.1, h) + (p('M12 21C9 3 39 3 36 21c-1-4-3-6-5-7-6 1-12 0-15-1-2 2-4 4-4 8z', h) if extra != 'shock' else '')
    if hat == 'bun': top = o(24, 5, 6, h) + p('M12 21C10 5 38 5 36 21c-2-6-6-9-12-9s-10 3-12 9z', h)
    if hat == 'topknot': top = o(24, 4, 3.500, h, 4.500) + p('M12 20C11 6 37 6 36 20c-2-5-6-7-12-7s-10 2-12 7z', h)
    if hat == 'pony': top = fringe + r(6, 13, 5, 3, c, 1.500) + r(37, 13, 5, 3, c, 1.500)
    if hat == 'cap': top = p('M11 18C9 2 39 2 37 18z', c) + p('M10 16h28q4 1 5 5-19-5-38 0 1-4 5-5z', dark(c, .75)) + o(24, 9.500, 3.500, W)
    if hat == 'scarf': top = fringe + p('M10 36q14 7 28 0l1 6q-15 6-30 0z', c) + p('M33 40l5 8h-7z', dark(c, .8)) + p('M35 9q-3-6 2-7 3-2 5 1l4 0-4 2q0 5-7 4z', '#b8bcc6') + o(41, 4, .8, K)
    if hat == 'straw': top = p('M14 14C14 2 34 2 34 14z', c) + r(14, 11, 20, 4, '#c8433a') + o(24, 16, 20, pale(c, .25), 4) + p('M13 15.500q11-4 22 0-11 2-22 0z', dark(c, .85))
    if hat == 'beret': top = fringe + p('M9 14C8 5 22 1 32 3s10 9 7 12q-15-5-30-1z', c) + l('M25 3l1-3', c, 2.500)
    if hat == 'headphones': top = fringe + l('M10 24C6 1 42 1 38 24', c, 3.400) + r(6, 19, 7, 11, c, 3) + r(35, 19, 7, 11, c, 3)
    if hat == 'net': top = r(3, 12, 42, 3.500, c, 1.700) + p('M14 13C14 2 34 2 34 13z', pale(c, .3)) + l('M8 16v19M40 16v19M16 16v3M32 16v3', '#c9b87a', .9)
    if hat == 'veil': top = p('M11 22C10 5 38 5 37 22c-3-6-7-8-13-8s-10 2-13 8z', W)
    if hat == 'band': top = fringe + p('M11.500 14q12.500-5 25 0v4q-12.500-5-25 0z', c)
    if hat == 'chef': top = p('M13 16h22V9c6-1 5-9-2-8-3-3-15-3-18 0-7-1-8 7-2 8z', W) + r(13, 12, 22, 5, '#e4e8ee', 1)
    if hat == 'top': top = r(13, -2, 22, 16, c, 1.500) + r(13, 8, 22, 4, '#c8433a' if c == K else '#e8b83a') + r(7, 13, 34, 4, dark(c, .8), 2)
    if hat == 'deer': top = p('M12 17C11 2 37 2 36 17z', c) + p('M8 17q3-4 16-4t16 4q-16-1-32 0z', dark(c, .75)) + l('M18 6v9M24 4v10M30 6v9M14 11h20', dark(c, .85), 1) + o(24, 3.500, 1.800, dark(c, .7))
    if hat == 'turban': top = p('M9 18C5 2 43 2 39 18q-7-4-15-4T9 18z', c) + l('M11 15Q24 3 36 6M12 8q12-2 25 7M20 3q10 3 17 10', dark(c, .8), 1.700) + o(24, 10, 2.800, '#ffd23a') + p('M24 8q-3-6 1-9 4 4-1 9z', W)
    if hat == 'tiara': top = fringe + p('M13 13l2-7 4 4 5-8 5 8 4-4 2 7q-11-4-22 0z', c) + o(24, 8, 1.900, '#e84a5f')
    if hat == 'crown': top = fringe + p('M12 13L10 1l7 6 7-8 7 8 7-6-2 12q-12-4-24 0z', c) + ''.join(o(x, y, 1.600, '#e84a5f') for x, y in ((17, 9), (24, 8), (31, 9)))
    if hat == 'pirate': top = p('M4 15C8 0 18 4 24 0c6 4 16 0 20 15q-20-6-40 0z', c) + o(24, 7.500, 3, W) + l('M19 11l10-3M19 8l10 3', W, 1.500)
    if hat == 'night': top = fringe + p('M12 15C14 1 32-3 43 13l-4 3C34 10 36 15 36 16q-12-5-24-1z', c) + o(42, 16, 3.200, W) + p('M11 13q13-4 26 1v4q-13-5-26-1z', W); eyes = l('M16.500 23q2.500 2 5 0M26.500 23q2.500 2 5 0', K, 1.700)
    if hat == 'helmet': top = p('M10 21C7 1 41 1 38 21q-14-6-28 0z', c) + p('M21.500 5h5v11q-2.500-.3-5 0z', W) + l('M12 21l2 12M36 21l-2 12', K, 1.300)
    if hat == 'hood': top = p('M11 24C9 7 39 7 37 24c-3-8-7-11-13-11s-10 3-13 11z', dark(c, .75)) + o(24, 9, 3, '#ffd23a') + o(24, 9, 1.400, '#19c8e8'); eyes += o(24, 17, 1.500, '#19c8e8')
    if hat == 'pharaoh': top = p('M11 23C9 5 39 5 37 23c-1-5-3-8-5-8H16c-2 0-4 3-5 8z', h) + r(11, 12.500, 26, 3, c, 1) + o(24, 6, 4.500, c) + l('M17 5q-2-5 1-7M31 5q2-5-1-7', c, 1.800); eyes += l('M14.500 23l-2 1M33.500 23l2 1', K, 1.500)
    if hat == 'ninja': head += p('M12 19C11 4 37 4 36 19z', c) + p('M12 27h24c0 7-5 11.500-12 11.500S12 34 12 27z', c); nose = mouth = cheeks = ''; top = r(11.500, 15, 25, 3.500, '#c8372f', 1) + p('M36 15l8-3-2 5 3 3-9-2z', '#c8372f')
    if hat == 'feather': top = p('M13 14l3-10q8-4 16 0l3 10z', c) + r(8, 12.500, 32, 4, dark(c, .8), 2) + p('M31 11q-1-9 6-12 3 7-4 12z', '#c8433a')
    if hat == 'goggles': top = fringe + p('M12 13C13 0 35 0 36 13z', c) + o(24, 1.500, 3, W) + r(12, 12, 24, 7, K, 3.500) + r(14, 13.300, 20, 4.400, '#ff9f3a', 2.200)
    return back + body + head + cheeks + eyes + nose + mouth + front + top

## Not items: the portraits of the specialists and the town hall.
MORE = {
 'spec_rome': ['face', '#e8c0a0', '#6b3a1f', 'deer', '#c8a878', 'smile'], 'spec_paris': ['face', '#f0d0b8', '#33281f', 'beret', '#8a2f4a', 'monocle'], 'spec_cairo': ['face', '#a8683f', '#1f1a18', 'turban', '#2f7fa8', 'beard'],
 'spec_kyoto': ['face', '#f0d0b8', '#33281f', 'band', '#c8433a', 'smile'], 'spec_gastein': ['face', '#f0c8a0', '#b8763a', 'feather', '#5a4a3a', 'beard'], 'spec_berlin': ['face', '#c88a5a', '#ff5f8f', 'cap', '#33383f', 'glasses'],
 'spec_shanghai': ['face', '#e8c8a8', '#1f1a18', 'straw', '#d9b87a', 'pipe'],
}
def hall(): return p('M24 1v8', K) + r(23, 1, 2, 10, '#8a5a3a') + p('M25 1.500l8 2.500-8 2.500z', '#d8372f') + p('M16 17l8-8 8 8z', '#c8643c') + r(17, 16, 14, 14, '#fbf1dc') + o(24, 22, 4.600, '#e8b83a') + o(24, 22, 3.400, W) + l('M24 20v2l1.500 1', K, 1) + p('M3 26l4-5h10v5zM31 21h10l4 5H31z', '#c8643c') + r(4, 26, 40, 17, '#f3dcb0') + r(4, 26, 40, 2, '#fff2d8') + ''.join(r(x, 30, 4, 7, '#6fa0c0', 2) for x in (8, 14, 30, 36)) + p('M20 43v-8q0-4 4-4t4 4v8z', '#8a4a2c') + r(2, 42, 44, 4, '#c9b48c', 1)

def draw(icon): return face(*icon[1:]) if icon[0] == 'face' else SHAPES[icon[0]](*icon[1:])

if __name__ == '__main__':
    items = json.load(open('data/items.json', encoding='utf-8'))['items']; made = set(); show = []
    for q in items:
        s = f'<svg xmlns="http://www.w3.org/2000/svg" width="162" height="162" viewBox="-3 -3 54 54">{draw(q["icon"])}</svg>'; f = f'item_{q["id"]}.svg'; made.add(f)
        open('icons/' + f, 'w', newline='').write(s + '\n'); show.append(f'<div style="background:{["#d9d2c4", "#bfe0b0", "#b0d0f0", "#d8bdf0", "#ffe08a"][q["rare"]]}">{s}<b>{q["name"][0]}</b></div>')
    svg = lambda s: f'<svg xmlns="http://www.w3.org/2000/svg" width="162" height="162" viewBox="-3 -3 54 54">{s}</svg>'
    for n, s in [(k, draw(v)) for k, v in MORE.items()] + [('townhall', hall())]: open(f'icons/{n}.svg', 'w', newline='').write(svg(s) + '\n'); show.append(f'<div>{svg(s)}<b>{n}</b></div>')
    for f in os.listdir('icons'):
        if f.startswith('item_') and f.replace('.import', '') not in made: os.remove('icons/' + f)
    if len(sys.argv) > 1: open(sys.argv[1], 'w').write('<style>body{display:flex;flex-wrap:wrap;gap:6px;width:1560px;font:10px sans-serif;margin:6px}div{width:104px;text-align:center;border-radius:12px;padding:4px 0}svg{width:92px;height:92px;display:block;margin:auto}</style>' + ''.join(show))
    print(len(made), 'pictures')
