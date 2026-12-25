#!/usr/bin/env python3
"""Counts the textures of every shader. Phones and many laptops have 16 places, and Godot (drivers/gles3) binds its own into the last of them whether a
shader already uses them or not: globals, sky, shadows, then what is on the screen. A shader that needs more than MOST gets a wrong picture there,
and nothing says so: a dark, washed out or striped city. On a PC with 32 places everything looks right. Needs `cpp`."""
import glob
import re
import subprocess
import sys

MOST = 12


def whole(path):
    return re.sub(r'#include "res://([^"]+)"', lambda m: whole(m[1]), open(path, encoding='utf-8').read())


bad = 0
for path in sorted(glob.glob('shaders/*.gdshader')):
    for lite in ([], ['-DLITE']):
        text = subprocess.run(['cpp', '-P', '-undef', '-w', '-DCURRENT_RENDERER=1', '-DRENDERER_COMPATIBILITY=1', *lite], input=whole(path), capture_output=True, text=True, check=True).stdout
        names = re.findall(r'\buniform\s+(?:\w+\s+)*?sampler\w+\s+(\w+)', text)
        if len(names) > MOST:
            bad += 1
            print(f'FAILED  {path}{" LITE" if lite else ""} has {len(names)} textures, {MOST} at most: {" ".join(names)}')
if not bad: print(f'ok      textures: no shader has more than {MOST}')
sys.exit(bad > 0)
