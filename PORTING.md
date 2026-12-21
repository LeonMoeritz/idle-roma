# Porting the whole web game to Godot

The models are made by the web version in tools/web (js/, css/, index.html). Change the city there, never by adding meshes in Godot:
tools/export.js runs in that page and sends exact meshes, streets, walking maps and numbers here.

## How a city gets here
1. Serve the web version (port 8377) and the receiver `python tools/receive.py` (port 8378).
2. In the page: load tools/export.js, then `await exportCity('rome')` (and paris, kyoto, cairo; then `await exportShared()`).
3. `godot --headless --path . --script res://models/_b.gd` (a copy of tools/build_models.gd) turns tools/raw into models/.

Files per city: data/<city>.json, data/<city>_walk.bin, models/<city>/*.res, icons/<city>_<site>_<stage>.png.
Shared: data/world.json (balance, globe, icons), models/shared/*.res (people, cars, trucks, globe).

## Phases
- [ ] A. Exporter for every city: all attractions at all stages, projects, stations, trucks, extras, globe
- [ ] B. Game rules: world save v2, stars and fame, projects, services, festa, VIP, goals, offline per city
- [ ] C. City runtime: city switching, project things on the map, service incidents and trucks, VIP, extras
- [ ] D. Menus: Sights, Build (projects + services tabs), World (globe), Festa, Goals, station panel, toasts
- [ ] E. Side-by-side check against the web version in every city, day and night; phone build

## Look rules learnt so far (do not lose)
- Vertex colours are stored sRGB; the shader decodes. Web builds (OpenGL mode) show linear results unencoded:
  the shader encodes itself there and the sun counts x0.25 (measured). Halos/beams add in screen colours there.
- MultiMeshes that use custom data must also use colours (white), or the OpenGL mode draws them black.
- Directional shadows do not show in web builds (tried size, filter, MSAA, 16-bit): accepted for the test build.
- Touch: everything measured on the ground plane (main.gd ground()), never in screen pixels.

## Godot-only rules
- Stars: a sight has 0 stars when it opens and earns one at levels 10, 25, 50, 100 and 200 (game.gd STAR_LEVELS). Looks still change at the web's stage levels.
- Fountains (game.gd FOUNTAINS, export.js OPEN_SITES): exported without fence or gates, no queue. Coins pile up in the water (up to POT_SECONDS of income) until tapped, or a hired keeper collects them.
- Station and airport (tools/web/js/transit.js, scripts/transit.gd): 0 = empty site, 1 = open, 6 = five stars. Each step adds TRANSIT_INTEREST to public interest and to income. Costs are in transit.js.

## Rome's layout
- tools/web/js/rome.js romePlan(): the real map, much simplified. North is up. S-shaped Tiber, Vatican and Castel Sant'Angelo west, Piazza Venezia in the middle, Forum beside the Colosseum, Circus Maximus south, Termini east, airport south-west.
- Houses come only from tools/web/js/blocks.js: wall to wall along the streets, with courtyards behind. No houses away from a street, no loose arches or aqueducts.
