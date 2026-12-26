#!/usr/bin/env bash
# Runs every city without the models that export_presets.cfg leaves out of the game, new and fully built, and fails if one is asked for.
cd "$(dirname "$0")/.." || exit 1
hold=$(mktemp -d)
trap 'cp -r "$hold"/. . && rm -r "$hold"' EXIT
python3 - "$hold" <<'P'
import glob, os, re, shutil, sys
for p in re.search(r'exclude_filter="([^"]*)"', open('export_presets.cfg').read()).group(1).split(', '):
    if not p.startswith(('models/', 'icons/')): continue
    for f in filter(os.path.isfile, glob.glob(p)):
        os.makedirs(os.path.join(sys.argv[1], os.path.dirname(f)), exist_ok=True)
        shutil.move(f, os.path.join(sys.argv[1], f))
P
bad=0
for c in rome paris cairo kyoto berlin gastein shanghai; do for full in "" full=1; do
	missing=$(godot --headless --path . -- shot=none run=3 city=$c $full 2>&1 | grep -a "^ERROR: Cannot open")
	if [ -n "$missing" ]; then echo "$c $full"; echo "$missing"; bad=1; fi
done; done
exit $bad
