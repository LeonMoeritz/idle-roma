# Porting the whole web game to Godot

The models are made by the web version in tools/web (js/, css/, index.html). Change the city there, never by adding meshes in Godot:
tools/export.js runs in that page and sends exact meshes, streets, walking maps and numbers here.

## How a city gets here
1. Serve the web version (port 8377) and the receiver `python tools/receive.py` (port 8378).
2. In the page: load tools/export.js, then `await exportCity('rome')` (and paris, kyoto, cairo; then `await exportShared()`).
3. `python tools/queues.py <city>` (waiting lines), `godot --headless --path . --script res://models/_r.gd -- <city>` (a copy of tools/routes.gd: every walking way), `python tools/queues.py join <city>`; then tools/plots.py and tools/outskirts.py. All of them once per export, in this order; cities can run side by side.
4. `godot --headless --path . --script res://models/_b.gd` (a copy of tools/build_models.gd, with tools/clean_models.gd copied to models/_c.gd beside it) turns tools/raw into models/.
   Rome only: then `res://models/_q.gd` (a copy of tools/river_bed.gd) digs the channel of the walled river on behind the avenue, into the haze. Its quays and the bridges of the avenue are made by `Quays` in tools/outskirts.py.
5. `godot --headless --path . --script res://models/_t.gd` (a copy of tools/tile_models.gd) cuts each city's still meshes into 32 m tiles: models/<city>/town.scn. Without it the game falls back to the static*.res files, which are drawn whole.

Files per city: data/<city>.json, data/<city>_walk.bin, models/<city>/*.res, icons/<city>_<site>_<stage>.png.
Shared: data/world.json (balance, globe, icons), models/shared/*.res (people, cars, trucks, globe).

## Phases
- [ ] A. Exporter for every city: all attractions at all stages, projects, stations, trucks, extras, globe
- [ ] B. Game rules: world save v2, stars and fame, projects, services, festa, VIP, goals, offline per city
- [ ] C. City runtime: city switching, project things on the map, service incidents and trucks, VIP, extras
- [ ] D. Menus: Sights, Build (projects + services tabs), World (globe), Festa, Goals, station panel, toasts
- [ ] E. Side-by-side check against the web version in every city, day and night; phone build

## Look rules learnt so far (do not lose)
- Vertex colours are stored sRGB; the shader decodes. In web builds (OpenGL mode) the shader is unshaded and does all the
  light itself, with the sums Godot used to do in two passes: the sun counts x0.25 (measured). Halos/beams add in screen colours there.
- MultiMeshes that use custom data must also use colours (white), or the OpenGL mode draws them black.
- Shadows in web builds come from `scripts/sunlight.gd`, not from the DirectionalLight3D (it is hidden there): one picture from
  the sun of what stands still, taken again only when the view or a building changes, and one per frame of what moves. New
  things that move and throw a shadow need `Sunlight.moves(node)` before they are added; new cameras must leave out its two layers.
- Touch: everything measured on the ground plane (camera_rig.gd `ground()`), never in screen pixels.

## Godot-only rules
- Stars: a sight has 0 stars when it opens and earns one at levels 10, 25, 50, 100 and 200 (economy.gd STAR_LEVELS). Looks still change at the web's stage levels.
- Fountains (economy.gd FOUNTAINS, export.js OPEN_SITES): exported without fence, no queue. Coins pile up in the water (up to POT_SECONDS of income) until collected with the button in the panel (or a tap on the fountain while the panel is open), or a hired keeper collects them.
- Station and airport (tools/web/js/transit.js, scripts/transit.gd): 0 = empty site, 1 = open, 6 = five stars. Each step adds TRANSIT_INTEREST to public interest and to income. Costs are in transit.js.

- Every city has a station and an airport of its own except Bad Gastein, which has no airport (what older saves paid for one is given back in `enter()`). `TR_LOOK` in transit.js holds what differs: colours, trains, planes and the middle of the station's front. `hubPair()` puts them in place: the station at the eastern edge, the airport in the south west, both beside a street node called `termini` / `airport`. No `gateSW` there: its road would cross the runway. `places_of()` in tools/outskirts.py lets the border of the town run around them.

## Tourists, tickets and waiting lines
- Nobody cuts through a line: people come in at its open end, move up and give up only along `slots` (`_up_line()` in people.gd). The simulation counts breaches as `through a line` (`where=1` says who); it must stay 0.
- There are no gates. Every sight with tickets has one waiting line in a style of its own (belts, ropes, chains, barriers, a plain row at the hotel), made by tools/queues.py as `models/<city>/<sight>_line0..5.res`. The number is the level of the line: it gets longer and sells faster (`TICKET_TIME`, `LINE_FASTER`, `LINE_MAX` in tourism.gd, `LINE_COSTS` in economy.gd), but keeps its style.
- A ticket is sold when the first in line gets in: only then is money earned. The pie over their head (shaders/ticket.gdshader) shows how far the sale is. A full sight sells nothing and its line stands still.
- Every tourist is one object from arriving (car, train, plane, on foot) over a list of sights to leaving the same day. Tourists wear hats, packs and cameras, locals plain clothes and shopping bags (parts of `models/person.res`, `exportPerson()` in export.js). A tap on somebody tells who it is.
- Nobody appears or vanishes in the street: `scripts/doors.gd` has the last steps through the doors of the station, airport and car park (measures from transit.js, parking.js and gastein.js; keep them equal when a building changes). `tools/routes.gd` starts their ways in front of the door, never across the road. At a bus (`Buses._steps`) people get on in front and off in the middle, and it waits until the doors are free (`ready`, at most `HOLD` seconds).
- The pace of the game is set in tourism.gd: `TICKET` (what a ticket costs; everything earned follows from it) and `city_cap()` (a new city holds 12 tourists; sights, stars and transport make room for more).
- Tourists come one by one and without a beat (`_arrivals()`): random gaps, quieter and busier spells (`_tide()`), fewer the fuller the town is (`ROOM`), and an empty town takes at least `FILL` seconds to fill up. A new city begins with four of them.
- Pictures: `open=1` opens all sights, `lines=N` the level of the lines, `transit=N` the stations.
- Goals: `data.city.goals` first, then `MORE_GOALS` in goals.gd, which are the same in every city and are saved under `EXTRA + i`.
- The settings have two pages, Game and Developer. The developer page is there in Godot and on the web page, not in the app of a store (`_dev()` in ui/panels/settings_panel.gd).

## Speed on the web (OpenGL mode)
- What moves says "from here to there in so many milliseconds" about ten times a second (scripts/glide.gd); the shader or `Glide.pose()` fills in the frames between. Anything new that rides or walks should do the same.
- While the camera stands still, houses and streets are one picture with depth (scripts/plate.gd). Whatever stands still in a city needs `Plate.still(node)`, and `sunlight.stale = true` when it changes. Swaying or rippling triangles (UV.x not 0) are cut out for it by tools/live_parts.gd; the deployment runs that, and without it the game does it by itself, only slower.

## Ground, outer houses
- Downtown is paved from wall to wall (`paved` in world.js) except in Bad Gastein; trees stand in small round lawns, the park has a lawn of its own. Loose grass between the streets looked like a mistake.
- Paris is built from connected blocks as well (`PARIS_BLOCKS` in paris.js, the zinc roofs are in blocks.js).
- Lamps keep 3 m from traffic lights and never stand in the river. The quays go on from the edge of town to the avenue (tools/outskirts.py), otherwise the rough banks of the open country show.
- The edge of town (tools/outskirts.py): the ring avenue is a boulevard with lamps, trees on its outer walk and crossings where the streets out of town meet it. Streets up to it have the widths and colours of the town (`ROAD`, `tar`, `edge` in `STYLE`; keep them equal to tools/web/js). Houses close to it take the roof colours of the town (`near`). The haze starts 8 to 16 m behind the border, not at it, otherwise the colours jump from one side of the avenue to the other.
- Rome's river (`Quays` in tools/outskirts.py): from the last bridges of the town on, walls, walks and the roads along the water follow the banks themselves and end exactly where the avenue begins. Never lay them in steps of whole metres: that left gaps and loose blocks. Streets of Rome's outer quarters end at another street or run into the avenue, never in the open or in the water.
- No lines in the paving: the user took them for shadows. Only the squares around the sights stay.
- Bad Gastein: `infill()` in tools/plots.py fills open meadow in the town with houses and cafes (`MORE`), streets and railway first; flower beds and bushes make room as a whole (`static*.gone`). Outside, the river and the pavements must match those in town (colours, glow, number of rocks).
- Racing cyclists (scripts/racers.gd): one vehicle for the traffic, so they keep to every rule; three riders on the lane behind each other. By daylight only.
- The globe shows cities as dots at their real place, drawn by ui/world_menu.gd; no models.

## Rome's layout
- tools/web/js/rome.js romePlan(): the real map, much simplified. North is up. S-shaped Tiber, Vatican and Castel Sant'Angelo west, Piazza Venezia in the middle, Forum beside the Colosseum, Circus Maximus south, Termini east, airport south-west.
- Houses come only from tools/web/js/blocks.js: wall to wall along the streets, with courtyards behind. No houses away from a street, no loose arches or aqueducts.

- Underground car park (tools/web/js/parking.js, scripts/parking.gd): in every city, same steps and stars as the station. `placeParking()` finds the plot nearest to the middle of town, `cutHoles()` cuts the plot and the driveway (`parkGrid()`) out of the ground mesh, so no two surfaces share a height and flicker. Its cars are ordinary traffic with `errand` set: up the ramp, a round through town, down again. `FLEET` = cars by level.

## Junctions, bus service and traffic lights
- Name: the game is called Idle World. `project.godot` keeps the save folder of the first name (Idle Roma) on purpose; changing it loses everybody's progress.
- Junctions have no discs. The street ribbons run into each other, and `corners()` in `world.js` closes the gap where two streets meet at a wide angle.
- `tools/web/js/stops.js` places bus stops (one per sight, station and airport) and light posts before the houses, so they keep clear of exits, garages and crossings. On bridges posts stand on the parapet: on the pavement they would cut the walking map in two.
- `export.js` writes `bus` (shortest round through all stops) and `signals` (which streets are green together) into `data/<city>.json`.
- `scripts/buses.gd` knows the stops and passengers, `scripts/signals.gd` the phases; `traffic.gd` and `people.gd` ask them. Both are ordinary city projects (`bus`, `signals`) without levels.
- Checks: `buy=signals,bus` pays for projects, `bus=1` looks at a bus, `off=bus,signals` leaves them out with `look=5`, `where=1` prints every touch between car and person.

### Rules of the road (scripts/traffic.gd)
They follow the German road traffic regulations (StVO); please add no rules of our own.
- Keep right, keep your distance. Junctions without lights: right before left (§ 8). Turning left: oncoming traffic first (§ 9). `_find_right_of_way()` works out once which turn gives way to which, `_right_of_way()` finds the car to wait for.
- Roundabout: whoever is in it goes first (§ 8.1a). It is never filled beyond `circles[].cars`, so its exits stay reachable (not in the test city, where drivers look for room themselves).
- Lights (§ 37): nobody passes a red one. Who had to wait for oncoming traffic clears the junction at yellow. Two junctions with a street shorter than a bus between them share one control (`Signals.couple`), or a bus would never get two greens.
- Main roads (scripts/roads.gd, so far only in the test city): `data/roads.json` lists them as chains of junctions, the most important first. Signs 306 / 205 / 215 and the markings are built from that, `Way.signed` holds who gives way to whom, `Way.pace` makes main roads faster, so cars prefer them. Lights overrule signs. A junction no main road runs through stays right before left. `Roads.missing`: approaches where no sign fits.
- Lights for people (`Signals.add_walkers`, test city only as well) show what `cars_first` says. Cars that turn wait for people who have green (§ 9.3); only after 30 seconds do people leave a gap (`let_go`). The test city starts with signs; its settings switch the lights on and off.
- Only in the test city (`Traffic.smart`, `Signals.smart`), the button "i" at the edge lists it all (`test_city_panel.gd`, keep it up to date):
  - Crossings are planned by `tools/crossings.py` (needs numpy and scipy; `python3 tools/crossings.py rome map.png` draws a plan) the way R-FGÜ and RASt do it: at junctions, `APART` metres from each other, none where a car would have no room to stop. Where the street is long enough they lie `BACK` metres off the corner, so that one car fits in between: at the corner itself, whoever drove out to a city gate stood across the junction for people, and nobody got in meanwhile (136 → 173 cars through the gates in 130 s, together with `_spread`). With lights the stop line is then in front of the crossing (`Way.halt`). Then `godot --headless --path . --script res://models/_r.gd -- test:rome` (a copy of tools/routes.gd) works out all ways of people anew. Both write `data/rome_test.json`. `Roads.strip()` takes the old stripes off the ground while the city is built, `scripts/roads.gd` paints the new ones, all lines and signs; `Signals.poles()` puts up the lights.
  - Cars: `tools/car_parts.gd` marks front wheels, tail lights and indicators in the models (UV2.y), run it whenever the car models were built anew. `Traffic._signs` packs indicators, brake lights and steering into INSTANCE_CUSTOM.a, the shader does the rest (`TINTED` in lowpoly.gdshaderinc), so moving wheels cost the processor nothing. Buses and Vespas have indicators as small nodes of their own. `Way.says`: what to indicate for a turn (§ 9.1; § 8.1a: not into a roundabout, only out of it).
  - People (scripts/crowd.gd): each end of a crossing has numbered waiting places (`End`), nobody stands anywhere else. On the way they keep right (`wob`), go round each other and push apart if they are too close (`step`), but only those the camera sees (`CARE`). INSTANCE_CUSTOM.x = 1 while they wait: the shader plays one of six little animations. "people inside each other" of a simulation counts pairs less than 42 cm apart.
  - Crowds: every `Crowd.LOOK` seconds whoever walks looks `Crowd.FAR` metres along their way (`go_round`). If people stand there, all who are close to one another count as one crowd, and the way is bent round it once, over pavement only; where there is no room, `step` still squeezes past. At bus stops people wait in the shelter (`Buses.INSIDE`, off the walking map), not on the pavement. A simulation prints how many went round, and how many touch at bus stops.
  - Breaks (scripts/life.gd): `tools/life.py` plans chairs, benches, photo spots and lines at the ice cream carts into `"life"` of `data/<city>_test.json` (first `tools/solid.gd`, which writes what stands between knee and head; run both after tools/crossings.py or tools/routes.gd). Whoever has walked for a while (`Person.fresh`) and passes a free place within `REACH` takes it: state `to_break` over the pavement, `break` beside it, then back to the way they had. For tourism.gd they walk all the time; coffee and ice cream are paid with `Tourism.treat`. Poses (sitting, taking a photo) are values of INSTANCE_CUSTOM.x, ice cream and cup are bits of what they wear, made of the shopping bag in the shader: no extra triangles. Sitting down, getting up, lifting the camera and taking the cup are movements the graphics card works out: `Life._act` sends one message (`Person.act` = its seconds) with a pose from 5 on (list at PERSON in lowpoly.gdshaderinc). Pictures: `city=test run=20 dist=8 find=cafe` (or bench, photo, ice, pose); a film of a movement: `find=bench act=5 film=10 gap=0.1`.
  - Groups: `Tourism.Group` (couple, family, tour) makes every decision once for all of its tourists (`picks`, `fits`) and books places in the line together. scripts/bands.gd keeps those who belong together side by side in the streets (also locals): the others match their speed to the first one, who slows down and stops for them. At the way out of a sight they wait for each other at the `"meet"` places from tools/life.py. Whoever comes out of a door comes one after the other (`Bands.file_out`). Pictures: `find=couple`, `family` or `tour`.
  - The course of the day (scripts/daily.gd): one curve an hour for cars, tourists, locals, full cafe chairs, people on their way to work and home, strolling couples and delivery vans. By day the city is as full as before; `Game.w.rush` (panel of the test city) keeps it full at night too. At mealtimes `Life._invite` calls guests to a free table from the `"calls"` ways of tools/life.py. A whole day in numbers: `city=test run=740 step=0.08 hour=3.5 clock=1` prints a line an hour.
  - Small scenes (scripts/scenes.gd): musicians (`"stages"`, their listeners have seats of kind `Life.LISTEN`), market stalls (`"stalls"`, a `Life.Cart` with a seller), dogs that follow some of the locals, and flocks of pigeons (`"flocks"`). The places come from tools/life.py. Dogs and pigeons are two MultiMeshes with Glide messages; `PET` in lowpoly.gdshaderinc moves their legs, tails and wings, so they cost nothing between two messages. Pictures: `scene=music`, `clap=1`, `scene=tip`, `scene=market`, `scene=dog does=3`, `scene=pigeons fly=1`; `n=2` takes another one of them.
  - Rain (scripts/weather.gd): showers with clouds, wet ground (`g_wet`), puddles (puddle.gdshader) and drops (rain.gdshader). night.gd mixes the grey light in with `Weather.gloom`, everybody else only asks `Weather.wet()`. Umbrellas are one more MultiMesh that gets the same Glide messages as the people under them (`People._put`); how far they are open is in the custom data. Those without one use seats of kind `Life.SHELTER`, found by tools/solid.gd (`ROOF=`) and tools/life.py. Pictures: `rain=1` in the middle of a shower, `begins=20` after so many seconds; without them pictures and simulations stay dry.
  - A street shorter than a car, as behind some roundabouts: a car may wait in it for the next junction if its tail is in nobody's way (`Way.stand`, worked out by `Traffic._measure_exits`). Longer ones wait in front of the junction until the next one is free too.
  - Flow: `may_enter` looks ahead instead of waiting for an empty junction. `_will_be_past`: the other car will be gone by the time this one gets there (not if people or a slow car are in front of it). `_drains`: the full street behind the junction empties in time, because all cars at its front move and find room themselves. `_before`: whoever has right of way has to wait for somebody else anyway. Two cars turning into the same street line up by what is left of their way (`gap_ahead`). Whoever changes this checks "car hits car" (0) over 200 seconds with `look=0` and `look=5`.
  - Cars must not drive through each other in a junction: `flow=1` counts "outlines of cars overlap" (the simulation's "car hits car" sees only cars behind each other). `Way.clash` comes from the plan with 1.4 m between two paths, but cars are up to 1.7 m wide, so `_past` measures again with 1.6 m; paths with more room than that are `beside` each other and only a bus waits there. `_clears` guesses when the other car is gone, `_watch` brakes for it inside the junction if it takes longer, `_fork` keeps the distance to somebody who turns off in front.
  - `flow=1` in a simulation (`shot=none city=test run=50 look=0 flow=1`, with `where=1` for the places) runs `FlowMeter`: who stands in front of a junction although nothing is in the way, metres in front of a crossing, seconds until cars go on, how long the first one in line and people at a red light wait, the start of a queue at green, yellow and red, gas and brake in turns. Average speed is the steadiest number to compare two versions with (within 3 %, two runs each); the number of arrivals is not.
  - Crossings: `_asked` lets a car use the time in which another one is driving over the crossing anyway (for 2.5 seconds at most, then people come first). `_free_in` tells an approaching car when its lane will be free, so that it rolls instead of stopping (`roll` in `_drive`). A gap that people leave to the cars ends when no car needs it (`_needed`). Nobody drives onto a crossing who does not fit in behind it (§ 26, 2): `_fits_behind` counts the whole queue there, not only the car in front.
  - A place in a junction (`holds`) goes back when its car has to stand in front of the line, for people or at a bus stop (`_give_back`); otherwise those who have right of way would wait for it. Cars slow down for a junction before they reach it, and brake softer behind a car than in front of a line (`ease`).
  - Roundabouts: a car always drives out, up to the crossing or line behind the exit, even if its tail stays in the way for a moment. Into it: as soon as there is a gap and room for the car; only at `circles[].cars` + 3 is it full there. A lower limit kept cars waiting at a free roundabout, without any it filled up and nobody could move for half a minute. In it, everybody moves up to whoever is in front, on the way round and out of it, also when there is no room for the whole car behind the exit. Whoever wants to get in lets all pass who are in it and would be there first, no matter if they drive or stand (`_in_the_ring`, § 8.1a); `flow=1` counts who does not ("roundabouts").
  - A street with room for one car only (3 m between a roundabout and a junction): nobody drives into the junction before it unless the car in there is sure to leave it (`_gone_soon`). When several followed each other, both junctions blocked each other for good.
  - Short streets between two junctions (`Traffic.CLOSE`): a car enters the junction before one only when it fits behind the last car there, not because that queue is still rolling (§ 11). `_fits` counts like the drivers will stand: nobody stops on a crossing, so a street with a crossing in it holds fewer cars than its length says. The first chain in `data/roads.json` makes the exit of the Colosseum roundabout a priority road.
  - Such a street may be shorter than the car (1.1 m south>aSW, 1.7 m vT>teatro). A junction is given back as soon as the tail of the car has left it, also if its front is in the next junction already. Before, it was only given back in a street behind it with room for the whole car, so others waited for somebody who was long gone.
  - `CYCLE` 28 and `LEAST` 5 instead of 36 and 6: six runs each at full load, 90 % of the first in line waited 15.8 instead of 17.6 s.
  - Lights follow RiLSA (`Signals._decide`), with times half as long as real ones because everything here moves about twice as fast: one cycle (`CYCLE`) for all junctions, the main road's green at a fixed time in it, side streets only when a car (`Traffic.queue`) or a button (`people_wait`) asks, the rest goes back to the main road. Any green ends after a gap (`COMING`, `GAP`) once somebody else asks (`ASK`: shortly before they get to the line), whatever time it is in the cycle; before that, single cars stood up to 55 s at an empty junction. `AMBER`, `CLEAR`, `READY`: yellow, red for all, red with yellow; long enough for somebody who has just set foot on the crossing. People have green from red-yellow on for as long as the cars of that street have red, minus the change (`cars_first`); it used to end early for cars that turn, and then both had red for up to 14 seconds. `_plan_waves` finds the start of each cycle so that as much green as possible runs on along the main roads; a simulation prints how much. Junctions close together (`pair`) are a quarter of a cycle apart. A short street that is so full that the junction before it is stuck gets green first (`Traffic.spills`), but not if another phase has waited for half a cycle. Among those who ask, the phase that had green longest ago comes next (`since`). Who has found the street behind the junction full for 20 seconds (`Car.kept_out`) gets the next place in it even while they have red: the cars of the other phase leave it free. Before that, single cars stood up to 190 s. A late green for left turners was tried and did not make anybody faster at full load.
  - Drivers (`_drive`, after the intelligent driver model): about a second behind each other, gentle brakes, less pull at speed, and each needs a moment to set off (`Car.calm`). `Way.clash` says from where on a turning car is out of the way of a clashing turn (`past` in the data, tools/crossings.py).
  - When a kerb is full (`Crowd.claim` finds no place) people wait a few steps back, never on ground that turning cars pass (`Crowd.swept`).
  - Cars wait for people in their lane or about to be there (`_in_way`), and those who turn do so right in front of the crossing (`_can_wait`), not at the stop line.
  - Whoever was pushed aside while they waited goes back to the crossing before they set off (`Crowd._rejoin`): the straight way to their next corner may lead over the road beside it, where drivers do not look for people.
  - `Traffic._spread()` bends turns that only pass each other side by side (right out of a street, left into it) apart until two cars fit, once at the start. As planned they came as close as 1.3 m, and one waited for the other.
  - `_fits_behind`: nobody gets a place in the junction while somebody in front of them still waits for one, or they stop on the crossing behind that car.
  - Nobody drives onto a crossing people wait at if a jam might stop the car on it (§ 26, 2), and a car that already stands in front of it lets them go too. Without these two rules people at the entrance of a car park waited for minutes. "waiting > 40 s" of a simulation counts such people (longer than a cycle of the lights).
  - `tools/check_cities.sh` prints how many cars of a queue get through with one green ("lights: ..."). Before 1.9 of 4, now 2.9.
- Traffic jam (§ 11): a junction is entered only if there is a place behind it. If everybody waits for somebody else they come to an agreement: `_untie()` finds streets that wait for each other in a ring and lets all of them move up, and at a crawl one car is let in.
- Two streets into a full one take turns like a zip (§ 7.4, `fed_by`).
- Crossings (§ 26): people first; if the stream of people does not end they leave a gap after a while (`let_go`). Level crossing (§ 19): never stop on the rails.
- `may_enter()` notes why a car has to wait (`why`) and for whom (`by`).
- Way finding (`_cost`): full streets feel longer. A car in front of a full street looks for another way after `PATIENCE` seconds (`_detour`); one that finds no gap does so later.
- Streets that wait for each other in a ring would never move again: `_untie()` finds such rings once a second and lets all of them go at once.
- At most `FULL` of all lanes are covered with cars, the others wait outside the city. With more, fewer arrive (tried: 0.4, 0.32, 0.25).
- Nobody vanishes from a jam any more; `LOST` (5 minutes without moving) is only a safety net and counted in `gave_up`.
- Check in the test city, as a copy of every city in turn: `city=test of=paris run=400` prints how many arrived, gave up and waited how long. "gave up" has to be 0.

### Test city
- A pin on the globe, `Game.TEST`: Rome's models and data with everything built, always the busiest hour, `RUSH` times the cars and up to `RUSH_PEOPLE` people. Top left it shows cars, arrivals, stuck cars and people.
- It is not in the save, and gems and parties earned there are taken back on leaving (`kept`). To take it out of the game, remove `_add_test_city()`.
- `Game.files()` is the city whose files are used: `res://models/<files>/`, `data/<files>.json`. Pictures of it: `city=test run=60`. New rules for traffic and people are tried out here first.

## Start, loading screen and tutorial
- Order: web page (`web/shell.html`, shows the download) > `scripts/loading.gd` > `scripts/title.gd` > offline earnings > `scripts/tutorial.gd`.
- The page and `loading.gd` look the same on purpose: change colours and places in both. The page fills the bar to 70 % (`DOWNLOAD` in both files), the game fills the rest and then calls `idleWorldReady()`. `tools/stamp.py` puts the font and the picture beside the page.
- `main.gd _ready()` builds the city in pieces with `await _built(share)` between them, so the bar can move. Nothing runs before `_open()`: `_process` and input are off until then. A new slow step gets its own `_built()`. With `shot=` there is no loading screen and nothing waits.
- On the web every city is a download of its own. `tools/stamp.py` (`split()`) cuts the exported pack into the game and one file per city, named after its content, so an update only downloads what has changed. The page reads the last city from the save and fetches that one with the engine; the others come when somebody travels there (`Game.ask_city`, `Loading.fetch`). Without a connection the player stays where they are. In the editor and in apps nothing is split.
- A new city must be added to `CITIES` in `tools/stamp.py` (it stops if one is missing). Only files in `models/<city>/`, `data/<city>.json`, `data/<city>_*` and `textures/<city>_*` go with the city. Never load those of a city that is not on screen without `Loading.fetch()` first; `icons/` is always there.
- `Loading` belongs to the autoload `Game`, so it stays up while the scene is rebuilt (travelling, starting over).
- A new game stands still behind the title screen; `Game.started` says that it has been left (once per start of the app).
- `Game.w.tutorial`: the step, -1 when finished or skipped. Saves from before the tutorial get -1. Steps are the list `STEPS`, their words in `words()`. Only what is lit up can be touched.
- Pictures: `title=1`, `tutorial=3` (any step), with `lang=de` and `--resolution 390x780` for a phone.

## Drawing less (performance)
- The still city is drawn from `models/<city>/town.scn`: one mesh per 32 m tile and shadow setting, so Godot leaves out what the camera and the sun cannot see. Trees and the houses around the centre are MultiMeshes per 64 m square for the same reason (main.gd `_tiled`).
- The camera's far plane ends where the haze is complete (`cam.dist + 360`): past it everything has the haze's colour anyway.
- Pools (people, confetti, water drops, flames) set `visible_instance_count` to the part in use. An empty place scaled to zero still costs as much as a full one: 330 people were drawn twice (picture and shadow) when 6 were walking.
- Cars and people are only sent to the graphics card while they are in the picture (`in_view` in main.gd).
- Cars out of the picture are moved 20 times a second at most (`LATE` in traffic.gd), those in it in every frame. Check with
  `run=200 step=0.0166`, which counts accidents at the pace of a fast device (without `step` it runs at 20 frames per second).
- People out of the picture are moved at the same pace (`LATE` in people.gd), and so are the sights (who comes, who goes in). Whoever
  stands still only breathes (`calm`). Cars that stand and wait look around ten times a second (`WAITS`). `People.kerb` holds those
  near a crossing, so traffic.gd need not ask everybody. Same FPS on "auto" and "low" means the scripts are the limit, not the picture.
- The ground around the city is cut into squares of 64 m with the rest (`tools/tile_models.gd`). Squares of 16 m instead of 32 m for the
  town were tried: a third fewer triangles, but more draw calls and no gain that could be measured. The uncut `static*.res`, `plots.res`
  and `around_ground.res` are only the source for the squares and are left out of the export.
- `scripts/quality.gd` gives up detail on slow devices: smooth edges, then the soft edges of the shadows (`g_lite`), then sharpness.
  Without a graphics card (`lame`) the shaders are built anew with `LITE`: there a branch that is not taken costs as well, so that
  way through `fragment()` has none. Such a browser can be had with Chromium's `--use-angle=swiftshader`. Measure both ways.
- `tools/weld_models.gd` runs in the deployment only: corners are shared, and each face keeps its direction in its last corner. So the
  shader works out the light once per face (`READY` in lowpoly.gdshaderinc). In the editor the models are as they are in the repository.
- A shader is built when it is first drawn, and that stops the game for up to a second. So all of them are drawn once while loading:
  those of the resting picture by `_warm_up` in plate.gd, all others by `Quality.warm_up()`. A new `.gdshader` belongs in `CITY` or `LATER` there.
- The shadow picture of the still city (scripts/sunlight.gd) is taken in quarters, one per frame, before the camera gets to its edge.
- Settings > Developer > Speed test (scripts/perf_test.gd) shows on the very device what costs how much. In the browser it waits for
  the graphics card (`readPixels`, see `head_include` in export_presets.cfg). Judge changes by that: software rendering says little
  about a phone.
- 60 pictures a second at most, unless switched off in the settings (`Game.w.uncapped`, `Quality.limit()`): on the web the page counts
  them (`head_include` in export_presets.cfg), elsewhere `Engine.max_fps`.
- The river is `scripts/river.gd`: a net of triangles whose corners the graphics card moves (WATER in lowpoly.gdshaderinc), with one
  colour and one light per triangle. It takes `extras.river` from data/<city>.json: `ends` (where it stops), `water` (its two
  colours) and `wide` (only if it is wider than `half`). The flat river in the models is left out by the shader. Ponds and fountains only look like that (`water_face()`).
- Stress test on the developer page: `Game.stress`, not saved. In test pictures: `crowd=2000 load=5`.
- Never change `scaling_3d_scale` when the camera starts or stops: Godot then makes its buffers anew, and the first picture after that
  has a black city. It is only changed together with the step, and that one picture is drawn unseen (`_skip` in quality.gd).
- Measure with `godot --path . -- shot=out.png ...`: the line it prints has the real frame time and, below `drawn:`, triangles and draw calls for picture and shadows. Software rendering (no GPU) is limited by pixels, so judge culling by triangles and draw calls, not by its frame time.
- `check=<file>` writes every placed thing of the scene as triangles; `python3 tools/scene_check.py <file>` lists things that stand inside houses, float or sink.
