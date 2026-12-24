#!/usr/bin/env bash
# From the plan of a city (tools/web/js/<city>.js) to the city in the game: every step in its order, about five minutes.
#   THREE=<three.min.js 0.160> bash tools/make_city.sh <city> [first step]
#   1 export  2 ground  3 queues  4 plots  5 outskirts  6 models  7 streets  8 life  9 gaps, mountain, floor, tiles
# Needs godot, node with playwright, python3 with numpy, scipy, shapely and pillow. Check afterwards: tools/flicker.*, tools/clash.*, tools/check_cities.sh.
set -euo pipefail
cd "$(dirname "$0")/.."; c=$1; n=${2:-1}; raw=tools/raw/$c; T="$(mktemp -d)"; made=()
trap 'rm -rf "$T"; for f in "${made[@]}"; do rm -f "models/$f.gd" "models/$f.gd.uid"; done' EXIT
G() { cp "tools/$1.gd" "models/$2.gd"; made+=("$2"); local f=$2; shift 2; godot --headless --path . --script "res://models/$f.gd" "$@" 2>&1 | { grep -v "^Godot\|^$" || true; } | tail -6; }
step() { if [ "$1" -lt "$n" ]; then return 1; fi; echo "== $1 $2"; }
if step 1 export; then rm -f "$raw"/*.homes "$raw"/ground.old "$raw"/*.flat "data/${c}_streets.json"; node tools/browser.js city "$c"; fi
if step 2 ground; then python3 tools/town_ground.py "$c"; fi
if step 3 queues; then python3 tools/queues.py "$c"; G routes _r -- "$c"; python3 tools/queues.py join "$c"; fi
if step 4 plots; then
  python3 tools/plots.py "$c"; python3 tools/stations.py "$c"; node tools/browser.js plots "$c"; rm -f "$raw/plots.flat"
  if [ -f "data/${c}_hills.bin" ]; then python3 tools/heights.py settle "$c" plots; fi
  python3 tools/plots.py room "$c"
fi
if step 5 outskirts; then python3 tools/outskirts.py "$c" && python3 tools/plots.py room "$c"; fi
if step 6 models; then cp tools/clean_models.gd models/_c.gd; made+=(_c); G build_models _b -- "$c"; G build_models _b -- service; G river_bed _q -- "$c"; fi
if step 7 streets; then
  python3 tools/queues.py extra "$c"; cp tools/clean_models.gd models/_c.gd; made+=(_c); G build_models _b -- lines
  python3 tools/crossings.py "$c" "$T/crossings.png"; python3 tools/alley.py "$c"; G routes _r -- "streets:$c"
fi
if step 8 life; then
  export SOLID="$T/solid.bin" ROOF="$T/roof.bin"; OUT="$SOLID" G solid _t -- "$c"; python3 tools/life.py "$c"; python3 tools/clear_life.py "$c"
  cp "data/$c.json" "$raw/before.json"; cp "data/${c}_streets.json" "$raw/before_streets.json"      # so step 9 can run again on its own
fi
if step 9 finish; then
  cp "$raw/before.json" "data/$c.json"; cp "$raw/before_streets.json" "data/${c}_streets.json"
  cp tools/clean_models.gd models/_c.gd; made+=(_c); OUT="$T/clash" G clash _x -- "$c"; python3 tools/pockets.py "$c" "$T/clash" "$T/gaps.png"
  G build_models _b -- lines; if [ "$c" = gastein ]; then bash tools/relief.sh "$c"; fi
  python3 tools/floor.py "$c"; G tile_models _t -- "$c"
fi
echo "== $c is built"
