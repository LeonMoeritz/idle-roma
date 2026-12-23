#!/usr/bin/env bash
# Lays the finished flat city onto its mountain: after every other step, before tools/tile_models.gd. See tools/relief.py
#   bash tools/relief.sh gastein
set -euo pipefail
cd "$(dirname "$0")/.."; T="$(mktemp -d)"; trap 'rm -rf "$T"; rm -f models/_u.gd models/_u.gd.uid' EXIT; cp tools/raise_models.gd models/_u.gd
python3 tools/relief.py field "$1"
godot --headless --path . --script res://models/_u.gd -- out "$1" "$T"
python3 tools/relief.py raise "$1" "$T"
godot --headless --path . --script res://models/_u.gd -- in "$1" "$T"
