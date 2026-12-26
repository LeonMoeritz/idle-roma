#!/usr/bin/env bash
# From the plan of a city (tools/web/js/<city>.js) to the city in the game: every step in its order, about five minutes.
#   THREE=<three.min.js 0.160> bash tools/make_city.sh <city> [first step]
#   1 export  2 ground  3 queues  4 plots  5 outskirts  6 models  7 streets  8 life  9 gaps, mountain, floor, tiles  10 park, hotel, town hall, checks
# Needs godot, node with playwright, python3 with numpy, scipy, shapely and pillow. Check afterwards: tools/flicker.*, tools/clash.*, tools/check_cities.sh.
set -euo pipefail
cd "$(dirname "$0")/.."; c=$1; n=${2:-1}; raw=tools/raw/$c; T="$(mktemp -d)"; made=()
trap 'rm -rf "$T"; for f in "${made[@]}"; do rm -f "models/$f.gd" "models/$f.gd.uid"; done' EXIT
G() { cp "tools/$1.gd" "models/$2.gd"; made+=("$2"); local f=$2; shift 2; godot --headless --path . --script "res://models/$f.gd" "$@" > "$T/log" 2>&1 || true; { grep -v "^Godot\|^$" "$T/log" || true; } | tail -6; if grep -A3 "SCRIPT ERROR" "$T/log" | grep -q "Parse Error\|models/$f.gd"; then echo "FAILED: $f"; exit 1; fi; }
godot --headless --path . --import > "$T/import" 2>&1 || true      # so that Godot knows all scripts
step() { if [ "$1" -lt "$n" ]; then return 1; fi; echo "== $1 $2"; }
if step 1 export; then rm -rf "${raw:?}" "data/${c}_streets.json"; node tools/browser.js city "$c"; if [ "$c" = gastein ]; then python3 tools/plots.py apart "$c"; fi; fi
if step 2 ground; then rm -rf "${raw:?}/verge.old"; python3 tools/town_ground.py "$c"; elif [ "$n" -le 5 ]; then python3 tools/verge.py restore "$c"; fi
if step 3 queues; then python3 tools/queues.py "$c"; G routes _r -- "$c"; python3 tools/queues.py join "$c"; fi
if step 4 plots; then
  python3 tools/plots.py "$c"; python3 tools/stations.py "$c"; node tools/browser.js plots "$c"; rm -f "$raw/plots.flat"
  if [ -f "data/${c}_hills.bin" ]; then python3 tools/heights.py settle "$c" plots; fi
  python3 tools/plots.py room "$c"
fi
if step 5 outskirts; then python3 tools/outskirts.py "$c"; python3 tools/apart.py "$c"; if [ "$c" = shanghai ]; then python3 tools/towers.py "$c"; fi; python3 tools/plots.py room "$c"; python3 tools/verge.py "$c"; fi      # no &&: a step that fails has to stop it all
if step 6 models; then cp tools/clean_models.gd models/_c.gd; made+=(_c); G build_models _b -- "$c"; if [ "$c" != gastein ]; then node tools/browser.js outer "$c"; G build_models _b -- outer "$c"; fi; G build_models _b -- service; G river_bed _q -- "$c"; fi
if step 7 streets; then
  python3 tools/queues.py extra "$c"; for f in models/$c/*_desk.res models/$c/*_fast.res; do [ -f "$raw/$(basename "$f" .res).bin" ] || rm -f "$f"; done      # those of the last plan
  cp tools/clean_models.gd models/_c.gd; made+=(_c); G build_models _b -- lines
  python3 tools/crossings.py "$c" "$T/crossings.png"; python3 tools/posts.py "$c"; python3 tools/alley.py "$c"; python3 tools/parked.py "$c"; G routes _r -- "streets:$c"; python3 tools/two_lanes.py "$c"; python3 tools/hatch.py "$c"; python3 tools/islands.py "$c"; G build_models _b -- lines
fi
if step 8 life; then
  export SOLID="$T/solid.bin" ROOF="$T/roof.bin"; OUT="$SOLID" G solid _t -- "$c"; python3 tools/life.py "$c"; python3 tools/clear_life.py "$c"
  cp "data/$c.json" "$raw/before.json"; cp "data/${c}_streets.json" "$raw/before_streets.json"      # so step 9 can run again on its own
fi
if step 9 finish; then
  cp "$raw/before.json" "data/$c.json"; cp "$raw/before_streets.json" "data/${c}_streets.json"; python3 tools/clear_trees.py "$c"
  cp tools/clean_models.gd models/_c.gd; made+=(_c); OUT="$T/clash" G clash _x -- "$c"; python3 tools/pockets.py "$c" "$T/clash" "$T/gaps.png"
  G build_models _b -- lines; if [ "$c" = gastein ]; then bash tools/relief.sh "$c"; fi
  OUT="$T/clash" G clash _x -- "$c"; python3 tools/outer.py "$c" "$T/clash" || echo "^ something still stands in a house"
  python3 tools/floor.py "$c"; G tile_models _t -- "$c"; G far_models _f -- "$c"; G crowns _k -- "$c"
fi
if [ "$n" -le 10 ]; then      # the park and the door of the hotel, after everything around them stands
  at=$(python3 tools/parks.py where "$c"); if [ -n "$at" ]; then OUT="$T/near.bin" G park_near _n -- "$c" $at; NEAR="$T/near.bin" python3 tools/parks.py "$c"; fi      # not every city has a park
  cp tools/clean_models.gd models/_c.gd; made+=(_c); python3 tools/halls.py "$c"; G build_models _b -- halls      # the town hall and the house of the specialist
  if [ "$c" != gastein ]; then python3 tools/hotels.py "$c"; G build_models _b -- hotel; fi      # the hotel on its plot; Haus Hirt is made with the sights
  G hotels _p -- "$c"      # and the old houses off these plots
  if [ "$c" = rome ]; then python3 tools/rooftop.py; fi      # the ways to its rooftop bar
fi
if [ "$n" -le 10 ]; then G beams _j -- "$c" | tee -a /dev/stderr | python3 tools/beams.py "$c"; fi      # no beam of light without its lamp
if [ "$n" -le 10 ]; then OUT="$T/lights" G lights _l -- "$c"; python3 tools/lights.py "$c" "$T/lights"; fi      # every light has a source
G torn _y -- "$c"      # is only half of something left standing?
if [ "$n" -le 10 ]; then G wide_lamps _w -- "$c"; python3 tools/bars.py "$c"; python3 tools/stripes.py "$c" || echo "^ a crossing is in the wrong place"; python3 tools/deck_clear.py "$c" || echo "^ something sticks through a road on pillars"; python3 tools/lanes_on_road.py "$c" || echo "^ cars drive where there is no road"; python3 tools/one_line.py "$c" || echo "^ streets that lie in each other, or road without a street"; fi      # the stripes of the crossings, no further than the kerb
OUT="$T/roam.bin" G roam_ground _o -- "$c"; python3 tools/roam.py "$c" "$T/roam.bin"      # squares, courts and lanes people may walk over, on the finished city
OUT="$T/solid.bin" G solid _t -- "$c"; python3 tools/bend.py "$c" "$T/solid.bin"; TOP=5 python3 tools/walk_through.py "$c" "$T/solid.bin"      # nobody walks through posts and stalls
TOP=5 python3 tools/on_lanes.py "$c" "$T/solid.bin"      # nothing stands where cars drive
if [ "$c" != rome ]; then      # where the statue and the clocks may stand
  godot --headless --path . -- shot=none check="$T/town.tri" city="$c" look=5 transit=6 service=3 desks=1 lines=5 run=1 > /dev/null 2>&1; python3 tools/decor.py "$c" "$T/town.tri"
fi
G small_parts _q -- "$c"      # last of all: small parts of the tiles can be left out from afar
echo "== $c is built"
