#!/usr/bin/env python3
"""Export pack size checker for tourist-tycoon.

Computes exact raw asset totals and runs Godot's `--export-pack "Web"` in a
scratch directory (no 1 GB export templates required), splits the exported .pck
using the exact rules of tools/stamp.py (including hero icon filtering when
present), compresses each split pack with LZMA2 (.xz) using stamp.py's settings,
and verifies required/excluded files.

Usage:
  python3 tools/check_export_size.py [--no-xz] [--strict] [--scratch-dir DIR]
"""
import argparse
import concurrent.futures
import fnmatch
import hashlib
import json
import lzma
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CITIES = ['rome', 'paris', 'kyoto', 'cairo', 'gastein', 'berlin', 'shanghai']
DEFAULT_GODOT = '/tmp/godot-4.8-stable/godot'
FORBIDDEN_PATTERNS = [
    'tests/*',
    'models/*/pockets.res',
    'models/gastein/edge.res',
    'models/*/*_site.res',
    'models/shanghai/cloud*.res',
    'models/*/around_house*.res',
    'models/gastein/around_far*.res',
    'models/*/alley_dot.res',
    'models/shanghai/rope_cabin.res',
    'icons/sound.svg',
    'icons/sound_s.svg',
    'icons/cash_s.svg',
    '*.tmp',
]


def load_export_filters():
    cfg = open(os.path.join(HOME, 'export_presets.cfg'), encoding='utf-8').read()
    m_exc = re.search(r'^exclude_filter="([^"]*)"', cfg, re.M)
    m_inc = re.search(r'^include_filter="([^"]*)"', cfg, re.M)
    exc = [p.strip() for p in (m_exc.group(1) if m_exc else '').split(',') if p.strip()]
    inc = [p.strip() for p in (m_inc.group(1) if m_inc else '').split(',') if p.strip()]
    return exc, inc


def hero_icon_paths():
    cities = json.load(open(os.path.join(HOME, 'data/cities.json'), encoding='utf-8'))
    return {f'icons/{c}_{meta["hero"]}_5.png' for c, meta in cities.items()}


def has_stamp_hero_filter():
    src = open(os.path.join(HOME, 'tools/stamp.py'), encoding='utf-8').read()
    return 'cities.json' in src and 'hero' in src


def matches_any(path, patterns):
    low = path.lower()
    for p in patterns:
        if fnmatch.fnmatchcase(low, p.lower()):
            return True
    return False


def compute_raw_totals(exc_patterns, apply_hero_filter):
    heroes = hero_icon_paths()
    resource_exts = {'.gd', '.tscn', '.tres', '.res', '.scn', '.gdshader', '.gdshaderinc', '.png', '.svg', '.webp', '.ttf', '.otf', '.json', '.bin', '.tmp'}
    skip_dirs = {'.git', '.godot', '.agents', '.claude', '.github', 'tools', 'viewer'}
    packs = {c: [0, 0] for c in ['game'] + CITIES}
    for root, dirs, files in os.walk(HOME):
        dirs[:] = [d for d in dirs if d not in skip_dirs]
        rel_root = os.path.relpath(root, HOME).replace(os.sep, '/')
        if rel_root == '.':
            rel_root = ''
        for f in files:
            if f.endswith(('.uid', '.import', '.txt', '.md', '.cfg', '.godot', '.sh', '.py', '.js', '.html', '.yml', '.yaml')):
                if not f.endswith('.tmp'):
                    continue
            ext = os.path.splitext(f)[1].lower()
            if ext not in resource_exts:
                continue
            rel = f'{rel_root}/{f}' if rel_root else f
            if matches_any(rel, exc_patterns):
                continue
            if apply_hero_filter and rel.startswith('icons/') and rel.endswith('.png') and rel not in heroes:
                continue
            size = os.path.getsize(os.path.join(root, f))
            owner = 'game'
            for c in CITIES:
                if rel.startswith((f'models/{c}/', f'data/{c}.', f'data/{c}_', f'textures/{c}_')):
                    owner = c
                    break
            packs[owner][0] += 1
            packs[owner][1] += size
    return packs


def read_pack(path):
    d = open(path, 'rb').read()
    magic, kind, _, _, _, flags, base, at = struct.unpack_from('<4s5I2Q', d)
    assert (magic, kind, flags) == (b'GDPC', 4, 2), f'Unexpected GDPC header: {magic} {kind} {flags}'
    files = {}
    count, = struct.unpack_from('<I', d, at)
    at += 4
    for _ in range(count):
        n, = struct.unpack_from('<I', d, at)
        at += 4
        name = d[at:at + n].rstrip(b'\0').decode()
        at += n
        start, size, md5, flag = struct.unpack_from('<2Q16sI', d, at)
        at += 36
        chunk = d[base + start:base + start + size]
        assert flag == 0 and hashlib.md5(chunk).digest() == md5, name
        files[name] = chunk
    return d[:24], files


def pack_of(head, files):
    body, index = bytearray(), bytearray(struct.pack('<I', len(files)))
    for name in sorted(files):
        data, n = files[name], name.encode()
        n += b'\0' * (-len(n) % 4)
        index += struct.pack('<I', len(n)) + n + struct.pack('<2Q16sI', len(body), len(data), hashlib.md5(data).digest(), 0)
        body += data + b'\0' * (-len(data) % 16)
    return head + struct.pack('<2Q', 112, 112 + len(body)) + b'\0' * 72 + body + index


def remap_targets(name, files):
    if not name.endswith(('.import', '.remap')):
        return set()
    try:
        text = files[name].decode('utf-8', errors='ignore')
    except Exception:
        return set()
    return {q for q in re.findall(r'"res://([^"]+)"', text) if q in files}


def split_and_filter(pck_path, apply_hero_filter):
    head, files = read_pack(pck_path)
    dropped_icons = 0
    dropped_ctex = 0
    if apply_hero_filter:
        # Use tools/stamp.py's exact filter_unused_icons() when present.
        stamp_dir = os.path.join(HOME, 'tools')
        if stamp_dir not in sys.path:
            sys.path.insert(0, stamp_dir)
        import stamp
        files, dropped_icons, dropped_ctex = stamp.filter_unused_icons(files, HOME)
    made = {}
    for c in CITIES:
        mine = {n for n in files if n.startswith((f'models/{c}/', f'data/{c}.', f'data/{c}_', f'textures/{c}_'))}
        for n in list(mine):
            mine |= remap_targets(n, files)
        assert f'data/{c}.json' in mine and f'models/{c}/town.scn' in mine, f'Missing core files for {c}'
        made[c] = {n: files.pop(n) for n in mine}
    made['game'] = files
    return head, made, dropped_icons, dropped_ctex


def xz_size(data):
    return len(lzma.compress(
        data,
        format=lzma.FORMAT_XZ,
        check=lzma.CHECK_CRC32,
        filters=[{'id': lzma.FILTER_LZMA2, 'preset': 9 | lzma.PRESET_EXTREME, 'dict_size': 1 << 24}],
    ))


def audit_packs(made):
    heroes = hero_icon_paths()
    all_names = set()
    for pack_files in made.values():
        all_names |= set(pack_files.keys())
    game_files = made['game']

    hero_ok = []
    hero_missing = []
    for hp in sorted(heroes):
        imp = hp + '.import'
        if imp in game_files:
            targets = remap_targets(imp, game_files)
            ctex = [t for t in targets if t.endswith('.ctex')]
            if ctex:
                hero_ok.append((hp, ctex[0]))
            else:
                hero_missing.append(f'{hp} (no .ctex target)')
        else:
            hero_missing.append(f'{hp} (missing .import)')

    non_hero_pngs = []
    for n in sorted(game_files):
        if n.startswith('icons/') and n.endswith('.png.import'):
            src = n[:-7]
            if src not in heroes:
                non_hero_pngs.append(n)
        elif n.startswith('icons/') and n.endswith('.png') and n not in heroes:
            non_hero_pngs.append(n)

    forbidden_found = []
    for n in sorted(all_names):
        base_n = n[:-7] if n.endswith('.import') else (n[:-6] if n.endswith('.remap') else n)
        if matches_any(n, FORBIDDEN_PATTERNS) or matches_any(base_n, FORBIDDEN_PATTERNS):
            forbidden_found.append(n)

    return hero_ok, hero_missing, non_hero_pngs, forbidden_found


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--godot', default=os.environ.get('GODOT', DEFAULT_GODOT))
    ap.add_argument('--no-xz', action='store_true')
    ap.add_argument('--strict', action='store_true')
    ap.add_argument('--scratch-dir', default='')
    args = ap.parse_args()

    exc, inc = load_export_filters()
    apply_hero = has_stamp_hero_filter()
    print(f'exclude_filter ({len(exc)}): {", ".join(exc)}')
    print(f'include_filter ({len(inc)}): {", ".join(inc)}')
    print(f'stamp_hero_filter: {apply_hero}')
    print('note: zstandard not installed in VM; .xz sizes are computed directly from Godot-exported .pck bytes without stamp.py loose() unzstd pass.')

    raw = compute_raw_totals(exc, apply_hero)
    scratch = args.scratch_dir or tempfile.mkdtemp(prefix='export_size_')
    owns_scratch = not args.scratch_dir
    try:
        os.makedirs(scratch, exist_ok=True)
        pck_out = os.path.join(scratch, 'index.pck')
        cmd = [args.godot, '--headless', '--path', HOME, '--export-pack', 'Web', pck_out]
        proc = subprocess.run(cmd, capture_output=True, text=True)
        if proc.returncode != 0 or not os.path.exists(pck_out):
            print(proc.stdout)
            print(proc.stderr, file=sys.stderr)
            raise SystemExit(f'godot --export-pack failed (rc={proc.returncode})')

        head, made, drop_icons, drop_ctex = split_and_filter(pck_out, apply_hero)
        packed = {name: pack_of(head, files) for name, files in made.items()}
        xz_bytes = {}
        if not args.no_xz:
            with concurrent.futures.ThreadPoolExecutor() as pool:
                order = ['game'] + CITIES
                for name, sz in zip(order, pool.map(lambda k: xz_size(packed[k]), order)):
                    xz_bytes[name] = sz

        print(f'dropped_non_hero_icons={drop_icons} dropped_ctex={drop_ctex}')
        print(f'{"Pack":<10} {"RawFiles":>8} {"RawMB":>8} {"PckFiles":>8} {"PckB":>11} {"PckMB":>8} {"XzB":>11} {"XzMB":>8}')
        tot_rf = tot_rb = tot_pf = tot_pb = tot_xb = 0
        for name in ['game'] + CITIES:
            rf, rb = raw[name]
            pf = len(made[name])
            pb = len(packed[name])
            xb = xz_bytes.get(name, 0)
            tot_rf += rf; tot_rb += rb; tot_pf += pf; tot_pb += pb; tot_xb += xb
            xb_s = f'{xb:>11}' if not args.no_xz else f'{"N/A":>11}'
            xm_s = f'{xb/1e6:>8.3f}' if not args.no_xz else f'{"N/A":>8}'
            print(f'{name:<10} {rf:>8} {rb/1e6:>8.3f} {pf:>8} {pb:>11} {pb/1e6:>8.3f} {xb_s} {xm_s}')
        tot_xbs = f'{tot_xb:>11}' if not args.no_xz else f'{"N/A":>11}'
        tot_xms = f'{tot_xb/1e6:>8.3f}' if not args.no_xz else f'{"N/A":>8}'
        print(f'{"TOTAL":<10} {tot_rf:>8} {tot_rb/1e6:>8.3f} {tot_pf:>8} {tot_pb:>11} {tot_pb/1e6:>8.3f} {tot_xbs} {tot_xms}')

        hero_ok, hero_missing, non_hero_pngs, forbidden_found = audit_packs(made)
        print(f'HERO_OK={len(hero_ok)}/7 HERO_MISSING={len(hero_missing)} NON_HERO_PNGS={len(non_hero_pngs)} FORBIDDEN_FOUND={len(forbidden_found)}')
        for hp, ctex in hero_ok:
            print(f'  HERO_KEEP {hp} -> {ctex}')
        if hero_missing:
            print('  HERO_MISSING:', hero_missing)
        if non_hero_pngs:
            print(f'  NON_HERO_SAMPLE ({len(non_hero_pngs)}):', non_hero_pngs[:8])
        if forbidden_found:
            print(f'  FORBIDDEN_SAMPLE ({len(forbidden_found)}):', forbidden_found[:12])

        if args.strict and (hero_missing or non_hero_pngs or forbidden_found or len(hero_ok) != 7):
            raise SystemExit(1)
    finally:
        if owns_scratch:
            shutil.rmtree(scratch, ignore_errors=True)


if __name__ == '__main__':
    main()
