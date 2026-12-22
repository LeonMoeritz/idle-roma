extends Node
## Game state and all the maths, for every city. No rendering in here.
## Numbers come from data/world.json (shared), data/<city>.json (the city on screen) and data/cities.json (the others).

signal upgraded(id: String)
signal stage_reached(id: String)
signal unlocked(id: String)
signal hired(id: String)
signal lined(id: String)      # a waiting line was upgraded
signal paid(id: String, coins: float)
signal built(id: String)
signal transit_built(id: String)
signal festa_started
signal festa_ended
signal claimed(i: int)
signal entered(city: String)
signal tossed(id: String, coins: float)   # a visitor threw a coin into a fountain
signal rose_sold
signal collected(id: String, coins: float)
signal lang_changed

const SAVE := "user://save.json"   # the folder keeps the game's first name (project.godot), or old saves would be lost
const SAVE_NEW := "user://save.new.json"          # written first, so that SAVE is always a whole file
const SAVE_BACKUP := "user://save.backup.json"    # the save before the last one
const SAVE_DAMAGED := "user://save.damaged.json"  # a save that could not be read, kept instead of overwritten
const SHARED := ["gems", "festa", "muted", "seen", "day", "year", "lang"]   # the same in every city; coins stay local
## A sight earns its stars at these levels: none when it opens, five at the top.
const STAR_LEVELS := [10, 25, 50, 100, 200]
## Public interest (city demand) regulates how many tourists visit the city.
## Starts at BASE_INTEREST%; each star in the city adds STAR_INTEREST%. The station and the airport
## add TRANSIT_INTEREST% each when they open and again with each of their stars, and as much to the income.
const BASE_INTEREST := 35.0
const STAR_INTEREST := 3.0
const TRANSIT_INTEREST := 4.0
const TRANSIT_MAX := 6              # open, then five stars
const PARKING_STAR_COSTS := [1500.0, 25000.0, 600000.0, 20000000.0, 900000000.0]   # parking starts open at level 1
const OLD_AIRPORT := [250000.0, 5000000.0, 200000000.0, 8000000000.0, 300000000000.0, 10000000000000.0]   # Bad Gastein once sold an airport nobody could see: its price is paid back
## Fountains: no queue, visitors toss coins in. The coins wait in the water until you collect them,
## or until a keeper is hired who collects them for you. The water holds this many seconds of coins.
const FOUNTAINS := ["trevi"]
## Attractions with no waiting line (visitors walk straight in).
const NO_QUEUE := ["trevi", "steps"]
## A city for testing: Rome (or any other: "city=test of=paris") with everything built, always the busiest hour, RUSH times the cars and RUSH_PEOPLE people.
## Nothing that happens there is saved or counts anywhere else.
const TEST := "test"
const RUSH := 5
const RUSH_PEOPLE := 900
## A stress test from the developer page: so many tourists at once (0 = as many as the city allows), and so many times the cars.
## It is not saved: should a device not cope with it, opening the game again is enough.
var stress := {"people": 0, "cars": 1}
const POT_SECONDS := 600.0
const UNITS := ["", "K", "M", "B", "T", "aa", "ab", "ac", "ad", "ae", "af", "ag", "ah", "ai", "aj", "ak"]

var world: Dictionary              # rules shared by every city
var cities: Dictionary             # a short summary of every city
var data: Dictionary               # the city on screen, with the shared rules mixed in
var de: Dictionary = {}            # German translations from data/de.json
var city := "rome"
var sites: Array[String] = []      # attractions of the city on screen, cheapest first
var w := {}                        # the whole save
var s := {}                        # the city on screen inside the save
var tours := {}                    # how full each attraction is, 0 to 1
var tourism := Tourism.new()
var away := 0.0                    # bank notes earned while away, to show once
var away_for := 0.0
var saving := true
var started := false               # the title screen has been left
var lang: String:
	get: return str(w.get("lang", "en"))

# The city on screen, read and written as before the world map.
var coins: float:
	get: return s.coins
	set(v): s.coins = v
var gems: int:
	get: return int(w.gems)
	set(v): w.gems = v
var day: float:                     # the local time of the city on screen; w.day is that of Rome
	get: return hour() * data.day.hour
	set(v): w.day = fposmod(v - zone() * data.day.hour, data.day.seconds)
var levels: Dictionary:
	get: return s.levels
	set(v): s.levels = v
var guides: Dictionary:
	get: return s.guides
	set(v): s.guides = v

func _ready() -> void:
	world = _json("res://data/world.json")
	cities = _json("res://data/cities.json")
	if FileAccess.file_exists("res://data/de.json"): de = _json("res://data/de.json")
	_add_test_city()
	_load()

func _add_test_city(of := "rome") -> void:
	cities[TEST] = cities[of].duplicate(true)
	cities[TEST].merge({"id": TEST, "of": of, "stars": 999, "lat": 17.0, "lon": 4.0, "pin": [17.0, 4.0], "name": "Test city", "tagline": "Everybody at once",
		"text": "Rome at full load: five times the cars, crowds everywhere, everything built. Nothing here counts."}, true)
	if de.get("cities", {}).has(of):
		var q: Dictionary = de.cities[of].duplicate(true)
		q.merge({"name": "Teststadt", "tagline": "Alle auf einmal", "text": "Rom unter Volllast: fünfmal so viele Autos, überall Gedränge, alles gebaut. Nichts davon zählt."}, true)
		de.cities[TEST] = q

func testing() -> bool: return city == TEST
## The city whose models, pictures and data are used.
func files(c := city) -> String: return cities[c].get("of", c)

func _json(path: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(path))
func now() -> float: return Time.get_unix_time_from_system()
func site(id: String) -> Dictionary: return data.sites[id]
## A model of the city on screen.
func res(name: String) -> Resource: return load("res://models/%s/%s.res" % [files(), name])
func has_res(name: String) -> bool: return ResourceLoader.exists("res://models/%s/%s.res" % [files(), name])
func meta(c := city) -> Dictionary: return cities[c]

# ---- the files of a city: on the web each city is a download of its own (tools/stamp.py cuts them out, web/shell.html fetches them) ----
const PACK := "/cities/%s.pck"     # where the page puts the one it has fetched before the start
var page: JavaScriptObject = JavaScriptBridge.get_interface("idleWorldCities") if OS.has_feature("web") else null

## Are the files of this city there? A download that has arrived is opened.
func has_city(c: String) -> bool:
	var has := "res://data/%s.json" % files(c)
	if FileAccess.file_exists(has): return true
	var at := PACK % files(c)
	if not FileAccess.file_exists(at):
		if not page or page.state(files(c)) != 1: return false
		DirAccess.make_dir_recursive_absolute(at.get_base_dir())
		var f := FileAccess.open(at, FileAccess.WRITE)
		if not f: return false
		f.store_buffer(JavaScriptBridge.js_buffer_to_packed_byte_array(page.take(files(c))))
		f.close()
	return ProjectSettings.load_resource_pack(at, false) and FileAccess.file_exists(has)

## Begin to download a city, if that is still to be done.
func ask_city(c: String) -> void: if page and not has_city(c): page.ask(files(c))
## How much of it has arrived, 0 to 1, or -1 if it cannot be had.
func city_part(c: String) -> float: return float(page.state(files(c))) if page else -1.0

# ---- saving ----
func fresh_world() -> Dictionary: return {"v": 2, "city": "rome", "gems": 15, "festa": 0.0, "muted": false, "seen": false, "openAll": false, "day": 9.0 * world.day.hour, "year": this_season(), "lang": "de" if OS.get_locale_language() == "de" else "en", "tutorial": 0, "cities": {}}
func fresh_city(c: String) -> Dictionary: return {"coins": 20.0, "total": 0.0, "levels": {meta(c).order[0]: 1}, "guides": {}, "lines": {}, "projects": {}, "transit": {"parking": 1}, "stats": {}, "quests": {}, "vips": 0, "pots": {}, "last": now()}

func _load() -> void:
	w = fresh_world()
	var d = _read_save()
	if d is Dictionary and d.get("v") == 1:   # the first Godot version held Rome only
		d = {"v": 2, "city": "rome", "gems": d.get("gems", 15), "day": d.get("day", w.day), "seen": true, "cities": {"rome": {"coins": d.get("coins", 20.0), "levels": d.get("levels", {}), "guides": d.get("guides", {}), "last": d.get("last", now())}}}
	if d is Dictionary and d.get("v") == 2: w.merge(d, true)
	if d is Dictionary and not d.has("tutorial") and w.seen: w.tutorial = -1   # who has played before knows the basics
	w.tutorial = int(w.tutorial)
	if w.get("lang", "en") not in ["en", "de"]: w.lang = "en"
	if not cities.has(w.city) or w.city == TEST: w.city = "rome"
	if has_city(w.city): enter(w.city)
	else: city = w.city     # the page fetched another one: main.gd gets this one first

## The saved game, or the backup if the save is missing or damaged; null if there is neither.
func _read_save() -> Variant:
	var saved = _read_save_file(SAVE)
	if saved != null: return saved
	if FileAccess.file_exists(SAVE):
		push_warning("The save cannot be read. It is kept as " + SAVE_DAMAGED)
		DirAccess.rename_absolute(SAVE, SAVE_DAMAGED)
	return _read_save_file(SAVE_BACKUP)

## A whole save of a version this game knows, else null.
func _read_save_file(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK: return null
	if json.data is Dictionary and json.data.get("v") in [1.0, 2.0]: return json.data
	return null

func save() -> void:
	if not saving: return
	s.last = now()
	_write_save(JSON.stringify(w.merged(kept, true) if testing() else w))

## Writes a new file and only then lets it take the place of the old one: a crash halfway never costs the progress.
func _write_save(text: String) -> void:
	var file := FileAccess.open(SAVE_NEW, FileAccess.WRITE)
	if not file: return
	var written := file.store_string(text)
	file.close()
	if not written: return
	if FileAccess.file_exists(SAVE): DirAccess.rename_absolute(SAVE, SAVE_BACKUP)
	DirAccess.rename_absolute(SAVE_NEW, SAVE)

## The waterfall is open from the start, without a star. It used to be a sight with tickets: its levels go to the
## first sight now, its stars stay.
func _free_falls() -> void:
	var l := int(s.levels.get("falls", 0))
	if l:
		s.levels[sites[0]] = maxi(l, int(s.levels.get(sites[0], 0)))
		s.levels.erase("falls")
		if s.guides.has("falls"): s.guides[sites[0]] = 1
		s.guides.erase("falls")
	if int(s.transit.get("falls", 0)) < 1: s.transit.falls = 1 + (stars_of(l) if l else 0)

func reset() -> void:
	kept = {}
	started = false
	var keep := {}
	for k in ["lang", "muted", "quality", "uncapped"]: if w.has(k): keep[k] = w[k]   # how the device is set up is not progress
	w = fresh_world().merged(keep, true)
	enter("rome")
	save()

## Make a city the one on screen. It is created on the first visit; after that it pays out for the time away.
func enter(c: String, travelling := false) -> void:
	if not s.is_empty(): s.last = now()
	if testing(): w.merge(kept, true)   # gems and parties are as they were before
	city = c
	data = world.duplicate()
	data.merge(_json("res://data/%s.json" % files(c)), true)
	var other := "res://data/%s_test.json" % files(c)      # streets of its own (tools/routes.gd)
	if c == TEST and FileAccess.file_exists(other): data.merge(_json(other), true)
	sites.assign(meta(c).order)
	var fresh := fresh_city(c)
	if c == TEST:
		kept = {"gems": w.gems, "festa": w.festa}
		_fill(fresh)
		for k in data.traffic.counts: if k != "vespa": data.traffic.counts[k] *= RUSH
	else:
		w.city = c
		fresh.merge(w.cities.get(c, {}), true)
		w.cities[c] = fresh
	if stress.cars > 1: for k in data.traffic.counts: if k != "vespa": data.traffic.counts[k] *= stress.cars
	s = fresh
	for k in ["levels", "guides", "lines", "transit"]:
		for id in s[k]: s[k][id] = int(s[k][id])
	if int(s.transit.get("parking", 0)) < 1: s.transit.parking = 1
	if data.get("transit", []).any(func(t): return t.id == "falls"):
		_free_falls()
		for i in int(s.transit.get("airport", 0)): s.coins += OLD_AIRPORT[mini(i, 5)]
		s.transit.erase("airport")
	tours = {}
	s.stats = Tourism.fresh_stats().merged(s.stats, true)
	tourism.begin()
	away = 0
	_welcome_back(travelling)
	entered.emit(c)

## Everything built, for the test city.
var kept := {}                     # what the test city must not change
func _fill(q: Dictionary) -> void:
	for id in sites:
		q.levels[id] = 100
		q.guides[id] = 1
		if has_queue(id): q.lines[id] = Tourism.LINE_MAX
	for p in data.city.projects: if p.id != "signals": q.projects[p.id] = 1   # signs rule until the lights are switched on in the settings
	for t in data.get("transit", []): q.transit[t.id] = TRANSIT_MAX
	for i in data.city.goals.size(): q.quests[str(i)] = 1
	for i in MORE_GOALS.size(): q.quests[str(EXTRA + i)] = 1

func travel(c: String) -> void:
	if c == city or not is_open_city(c): return
	enter(c, true)
	save()

## Time away from a city, or with the app closed, pays out at a reduced rate.
func _welcome_back(travelling: bool) -> void:
	var gap := maxf(0, now() - float(s.last))
	s.last = now()
	if not travelling: w.day = fmod(w.day + gap, data.day.seconds); w.year = fmod(year + gap / data.day.seconds, 4.0)
	if gap < (1.0 if travelling else float(data.offline.min)) or not w.seen: return
	if not travelling: w.festa = maxf(0, w.festa - gap)   # the party clock already ran in the other city
	var c: float = income_in(city) * efficiency() * minf(gap, data.offline.hours * 3600) * data.offline.rate
	if c > 0:
		earn(c)
		away = c
		away_for = gap

# ---- the world: each stage an attraction reaches is a star; stars open cities and raise income in the others ----
func _saved(c: String) -> Dictionary: return s if c == city else w.cities.get(c, {})
func stars_in(c: String) -> int:
	var q := _saved(c)
	if q.is_empty(): return 0
	var n := 0
	for id in meta(c).order: n += stars_of(int(q.levels.get(id, 0)))
	return n
func stars() -> int:
	var n := 0
	for c in cities: if c != TEST: n += stars_in(c)
	return n
func is_open_city(c: String) -> bool: return w.openAll or c == TEST or w.cities.has(c) or stars() >= meta(c).stars
func fame(c := city) -> float: return 1 + world.starBonus * (stars() - (0 if c == TEST else stars_in(c)))
func transport_interest(c := city) -> float:
	var q := _saved(c)
	if q.is_empty(): return 0.0
	var tr: Dictionary = q.get("transit", {})
	var n := 0
	for id in tr:
		var l := int(tr[id])
		n += maxi(0, l - 1) if id in ["parking", "falls"] else l
	var bus := 6.0 if q.get("projects", {}).has("bus") else 0.0
	return n * TRANSIT_INTEREST + bus
func transit_mult(_c := city) -> float: return 1.0   # transport brings real tourist streams now (tourism.gd)
func interest_parts(c := city) -> Dictionary:
	var st := stars_in(c)
	var from_stars := st * STAR_INTEREST
	var from_transport := transport_interest(c)
	var total := BASE_INTEREST + from_stars + from_transport
	return {"base": BASE_INTEREST, "stars_count": st, "stars": from_stars, "transport": from_transport, "total": total}
func interest(c := city) -> float: return interest_parts(c).total
## Scales the overall number of tourists across sights and queues from public interest.
func demand_scale(c := city) -> float: return 1.5 if c == TEST else clampf(interest(c) / 100.0, 0.35, 1.5)
func income_in(c: String) -> float:
	var q := _saved(c)
	if q.is_empty(): return 0
	var m := fame(c) * transit_mult(c)
	for p in meta(c).projects:
		if q.get("projects", {}).has(p.id): m *= p.mult
	var t := 0.0
	for id in meta(c).order:
		var l := int(q.levels.get(id, 0))
		var x: Dictionary = meta(c).sites[id]
		if l: t += x.income * l * level_mult(l) * m * day_share(x) / (x.time / (2.0 if q.get("guides", {}).has(id) and not is_fountain(id) and not sells(id) else 1.0))
	return t
func efficiency(c := city) -> float:
	return float(_saved(c).get("stats", {}).get("eff", 0.75))
func income_now() -> float: return tourism.rate_now
func waiting_in(c: String) -> float:
	if not w.cities.has(c) or c == city: return 0
	return income_in(c) * efficiency(c) * minf(now() - float(w.cities[c].last), data.offline.hours * 3600) * data.offline.rate

# ---- time of day ----
## One clock for the whole world, in the time of Rome (w.day). Every city shows its own local time.
const ZONES := {"kyoto": 8, "cairo": 1}   # hours ahead of Rome in winter; the other cities have the time of Rome
var summer_time := is_summer_time(Time.get_datetime_dict_from_system(true))
## Is it summer time in Europe? From the last Sunday in March to the last one in October, 1:00 UTC.
static func is_summer_time(d: Dictionary) -> bool:
	if d.month != 3 and d.month != 10: return d.month > 3 and d.month < 10
	var sunday: int = d.day - d.weekday   # the latest one, today included
	var over: bool = sunday + 7 > 31 and (d.weekday > 0 or d.hour >= 1)
	return over == (d.month == 3)
## Hours ahead of Rome. Japan has no summer time; Egypt has one much like Europe's.
func zone(c := city) -> int:
	var z := int(ZONES.get(files(c), 0))
	return z - 1 if summer_time and files(c) == "kyoto" else z
func hour() -> float: return fposmod(w.day / data.day.hour + zone(), 24.0)
## The season is the same in every city and always in the header, but so far only Bad Gastein changes with it (has_seasons).
## Each lasts one day of the game (12 minutes). year = 0 to 4: spring, summer, autumn, winter.
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
var year: float:
	get: return w.get("year", 0.0)
	set(v): w.year = v
static func this_season() -> float:                      # the first one is that of the calendar
	return float([3, 3, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3][Time.get_datetime_dict_from_system().month - 1]) + 0.12
func has_seasons() -> bool: return data.get("valley", false)
func busy(h := hour()) -> float:
	if testing(): return 1.5
	var i := int(h); var a: float = data.busy[i % 24]; var b: float = data.busy[(i + 1) % 24]
	return snappedf(a + (b - a) * (h - i), 0.05)
func open_at(x: Dictionary, h: float) -> bool: return not x.has("hours") or (h >= x.hours[0] and h < x.hours[1])
func is_open(id: String, h := hour()) -> bool: return testing() or open_at(site(id), h)
## Income over a whole day, opening hours included, compared with an average hour.
func day_share(x: Dictionary) -> float:
	var t := 0.0
	for i in 24:
		if open_at(x, i + 0.5): t += busy(i + 0.5)
	return t / 24.0

# ---- levels and money ----
func lv(id: String) -> int: return int(s.levels.get(id, 0))
func stage_of(level: int) -> int: return world.stageLevels.bsearch(level, false)   # how many of them are reached
func stage(id: String) -> int: return stage_of(lv(id))
func stars_of(level: int) -> int: return STAR_LEVELS.bsearch(level, false)
func site_stars(id: String) -> int: return stars_of(lv(id))
func next_star(level: int) -> int:
	for v in STAR_LEVELS:
		if v > level: return v
	return 0
func next_look(level: int) -> int:
	for v in data.stageLevels:
		if v > level: return int(v)
	return (int(level / data.lateStep) + 1) * int(data.lateStep)
func level_mult(level: int) -> float:
	var m := 1.0
	for i in world.stageLevels.size():
		if level >= world.stageLevels[i]: m *= world.stageMult[i]
	return m * pow(2, maxi(0, floori((level - 100) / world.lateStep)))
func city_mult() -> float:
	var m := fame() * transit_mult()
	for p in data.city.projects:
		if s.projects.has(p.id): m *= p.mult
	return m * (data.festa.mult if w.festa > 0 else 1.0)
func payout(id: String, level := -1) -> float:
	var l := lv(id) if level < 0 else level
	return site(id).income * l * level_mult(l) * city_mult() * busy()
func tour_time(id: String) -> float: return site(id).time / (2.0 if s.guides.has(id) and not is_fountain(id) and not sells(id) else 1.0)
func rate(id: String) -> float: return payout(id) / tour_time(id) if lv(id) and is_open(id) else 0.0
func per_sec() -> float:      # the sum of all rates; what they have in common is worked out only once
	var t := 0.0
	for id in sites:
		var l := lv(id)
		if l and is_open(id): t += site(id).income * l * level_mult(l) / tour_time(id)
	return t * city_mult() * busy()
func cost(id: String, n := 1) -> float:
	var g: float = site(id).growth
	return site(id).cost * pow(g, lv(id) - 1) * (pow(g, n) - 1) / (g - 1)
func can_buy(id: String) -> int:
	var g: float = site(id).growth; var c: float = site(id).cost * pow(g, lv(id) - 1)
	return maxi(0, floori(log(s.coins * (g - 1) / c + 1) / log(g) + 1e-9))
func amount(id: String, mode: String) -> int:
	return maxi(1, can_buy(id)) if mode == "max" else int(mode)
func spend(c: float) -> bool:
	if s.coins < c * (1 - 1e-9): return false
	s.coins = maxf(0.0, s.coins - c); return true
func earn(c: float) -> void:
	s.coins += c
	s.total += c
func upgrade(id: String, mode: String) -> bool:
	var n := amount(id, mode); var before := stage(id)
	if not lv(id) or not spend(cost(id, n)): return false
	s.levels[id] = lv(id) + n; upgraded.emit(id)
	if stage(id) > before: stage_reached.emit(id)
	return true
func unlock(id: String) -> bool:
	if lv(id) or not spend(site(id).unlock): return false
	s.levels[id] = 1; unlocked.emit(id); return true
func hire(id: String) -> bool:
	if s.guides.has(id) or not lv(id) or not spend(site(id).guide): return false
	s.guides[id] = 1; hired.emit(id); return true

## What the next level of a waiting line costs, compared with the first upgrades of its sight.
const LINE_COSTS := [12.0, 90.0, 900.0, 12000.0, 200000.0]
func line_cost(id: String) -> float: return site(id).cost * LINE_COSTS[mini(tourism.line_level(id), LINE_COSTS.size() - 1)]
func upgrade_line(id: String) -> bool:
	var l := tourism.line_level(id)
	if not lv(id) or not has_queue(id) or l >= Tourism.LINE_MAX or not spend(line_cost(id)): return false
	s.lines[id] = l + 1
	lined.emit(id)
	return true

## A tourist pays for a visit.
func take(id: String, c: float) -> void:
	if is_fountain(id):
		tossed.emit(id, c)
		if not s.guides.has(id):
			s.pots[id] = minf(pot_cap(id), pot(id) + c)
			return
	earn(c); paid.emit(id, c)

# ---- fountains ----
func is_fountain(id: String) -> bool: return id in FOUNTAINS
## Here the one you hire is no guide: he sells roses to the visitors, one gem each.
const SELLERS := ["steps"]
func sells(id: String) -> bool: return id in SELLERS
func sell_rose() -> void:
	w.gems += 1
	rose_sold.emit()
func has_queue(id: String) -> bool: return id not in NO_QUEUE
func pot(id: String) -> float: return float(s.get("pots", {}).get(id, 0.0))
func pot_cap(id: String) -> float: return payout(id) / tour_time(id) * POT_SECONDS
func collect(id: String) -> float:
	var c := pot(id)
	if c <= 0: return 0.0
	s.pots[id] = 0.0
	earn(c)
	collected.emit(id, c)
	return c

# ---- city projects ----
func project(id: String) -> Dictionary:
	for p in data.city.projects:
		if p.id == id: return p
	return {}
func has_project(id: String) -> bool: return s.projects.has(id)
func build(id: String) -> bool:
	if s.projects.has(id) or not spend(project(id).cost): return false
	s.projects[id] = 1; built.emit(id); return true

# ---- parking garage, station and airport ----
func transit_list() -> Array:
	var out: Array = data.get("transit", []).duplicate()
	var rank := {"falls": -1, "parking": 0, "train": 1, "plane": 2}
	out.sort_custom(func(a, b): return int(rank.get(a.kind, 9)) < int(rank.get(b.kind, 9)))
	return out
func transit_info(id: String) -> Dictionary:
	for t in transit_list():
		if t.id == id: return t
	return {}
## 0 = not built, 1 = open without a star, 6 = five stars.
func transit_level(id: String) -> int: return int(s.transit.get(id, 0))
func transit_cost(id: String) -> float:
	var l := transit_level(id)
	if id == "parking":
		return 0.0 if l < 1 else PARKING_STAR_COSTS[clampi(l - 1, 0, PARKING_STAR_COSTS.size() - 1)]
	return transit_info(id).costs[mini(l, TRANSIT_MAX - 1)]
func build_transit(id: String) -> bool:
	if transit_level(id) >= TRANSIT_MAX or not spend(transit_cost(id)): return false
	s.transit[id] = transit_level(id) + 1
	transit_built.emit(id)
	return true

# ---- festa, VIPs and goals ----
func start_festa() -> bool:
	if gems < data.festa.gems or w.festa + data.festa.seconds > data.festa.max + 1: return false
	w.gems -= data.festa.gems
	w.festa += data.festa.seconds
	festa_started.emit()
	return true
func vip_reward() -> float:
	var c := maxf(15, income_in(city) * efficiency() * 50)   # so many seconds of what the city really earns
	earn(c)
	w.gems += 3
	s.vips += 1
	return c
func goal_count(q: Dictionary) -> Array:
	var have := 0
	match q.kind:
		"level": have = lv(q.id)
		"open": have = 1 if lv(q.id) else 0
		"best": have = sites.filter(func(id): return lv(id) >= q.level).size()
		"projects": have = s.projects.size()
		"project": have = 1 if s.projects.has(q.id) else 0
		"guides": have = s.guides.size()
		"vips": have = int(s.vips)
		"stars": have = maxi(0, transit_level(q.id) - 1)
		"city_stars": have = stars_in(city)
		"visits": have = int(s.stats.total_visits)
		"crowd": have = int(s.stats.peak)
		"transport": for id in s.transit: have += int(s.transit[id]) - (1 if id in ["parking", "falls"] else 0)
		"lines": for id in s.lines: have += int(s.lines[id])
		"line": for id in s.lines: have = maxi(have, int(s.lines[id]))
		"all": have = 1 if sites.all(func(id): return lv(id) >= q.level) else 0
	return [have, int(q.want)]
## Goals every city has besides its own. They are counted from EXTRA on in the save, so new ones go to the end.
const EXTRA := 1000
const MORE_GOALS := [
	{"text": "Upgrade a waiting line", "kind": "lines", "want": 1, "gems": 5}, {"text": "Welcome 200 visitors", "kind": "visits", "want": 200, "gems": 5},
	{"text": "Earn 5 stars in this city", "kind": "city_stars", "want": 5, "gems": 8}, {"text": "Improve transport 5 times", "kind": "transport", "want": 5, "gems": 8},
	{"text": "Have 80 tourists in town at once", "kind": "crowd", "want": 80, "gems": 8}, {"text": "Welcome 1,500 visitors", "kind": "visits", "want": 1500, "gems": 10},
	{"text": "Upgrade waiting lines 8 times", "kind": "lines", "want": 8, "gems": 10}, {"text": "Bring one waiting line to its top level", "kind": "line", "want": 5, "gems": 12},
	{"text": "Earn 12 stars in this city", "kind": "city_stars", "want": 12, "gems": 15}, {"text": "Have 150 tourists in town at once", "kind": "crowd", "want": 150, "gems": 15},
	{"text": "Welcome 6,000 visitors", "kind": "visits", "want": 6000, "gems": 20}, {"text": "Improve transport 12 times", "kind": "transport", "want": 12, "gems": 20},
	{"text": "Finish every city project", "kind": "projects", "want": 7, "gems": 25}, {"text": "Earn 18 stars in this city", "kind": "city_stars", "want": 18, "gems": 30},
	{"text": "Welcome 25,000 visitors", "kind": "visits", "want": 25000, "gems": 40}, {"text": "Raise every attraction to level 100", "kind": "all", "level": 100, "want": 1, "gems": 50},
	{"text": "Raise every attraction to level 150", "kind": "all", "level": 150, "want": 1, "gems": 80}, {"text": "Welcome 100,000 visitors", "kind": "visits", "want": 100000, "gems": 100}]
func goal(i: int) -> Dictionary: return MORE_GOALS[i - EXTRA] if i >= EXTRA else data.city.goals[i]
func goals_total() -> int: return data.city.goals.size() + MORE_GOALS.size()
## The next three goals of the city not yet claimed, and one of those every city has (more once the others are done).
func open_goals() -> Array:
	var out := []
	var all: Array = range(data.city.goals.size()) + range(EXTRA, EXTRA + MORE_GOALS.size())
	for i in all:
		if out.size() >= (4 if i >= EXTRA else 3): continue
		if s.quests.has(str(i)): continue
		var c := goal_count(goal(i))
		out.append({"i": i, "q": goal(i), "have": mini(c[0], c[1]), "want": c[1], "done": c[0] >= c[1]})
	return out
func claim(i: int) -> int:
	var q := goal(i)
	var c := goal_count(q)
	if s.quests.has(str(i)) or c[0] < c[1]: return 0
	s.quests[str(i)] = 1
	w.gems += int(q.gems)
	claimed.emit(i)
	return int(q.gems)

func tick(dt: float) -> void:
	w.day = fmod(w.day + dt, data.day.seconds)
	w.year = fmod(year + dt / data.day.seconds, 4.0)
	w.seen = true
	tourism.tick(dt)
	if w.festa > 0:
		w.festa = maxf(0, w.festa - dt)
		if w.festa == 0: festa_ended.emit()

# ---- words ----
func set_lang(code: String) -> void:
	if code not in ["en", "de"] or lang == code: return
	w.lang = code
	save()
	lang_changed.emit()

func t(key: String) -> String:
	return str(de.get("ui", {}).get(key, key)) if lang == "de" else key

func _t_city(c := city) -> Dictionary:
	return de.get("cities", {}).get(c, {}) if lang == "de" else {}

func city_name(c := city) -> String: return str(_t_city(c).get("name", meta(c).name))
func city_tagline(c := city) -> String: return str(_t_city(c).get("tagline", meta(c).tagline))
func city_text(c := city) -> String: return str(_t_city(c).get("text", meta(c).text))

func stage_name(i: int, c := city) -> String:
	var list: Array = _t_city(c).get("stages", [])
	return str(list[i]) if i < list.size() else str(meta(c).stages[i])

func site_name(id: String) -> String:
	return str(_t_city().get("sites", {}).get(id, {}).get("name", site(id).name))

func site_fact(id: String) -> String:
	return str(_t_city().get("sites", {}).get(id, {}).get("fact", site(id).fact))

func project_name(p: Dictionary) -> String:
	return str(_t_city().get("projects", {}).get(p.id, {}).get("name", p.name))

func project_text(p: Dictionary) -> String:
	return str(_t_city().get("projects", {}).get(p.id, {}).get("text", p.text))

func transit_name(t: Dictionary) -> String: return str(_t_city().get("transit", {}).get(t.id, {}).get("name", t.name))
func transit_text(t: Dictionary) -> String: return str(_t_city().get("transit", {}).get(t.id, {}).get("text", t.text))

func goal_text(txt: String) -> String:
	return str(_t_city().get("goals", {}).get(txt, t(txt)))

func vip_name(cap := false) -> String:
	var k := "cap" if cap else "name"
	return str(_t_city().get("vip", {}).get(k, data.vip[k]))

func bubble_lines(kind: String) -> Array:
	if kind == "roses": return [t("Una rosa, signora?"), t("Fresh roses! Bellissime!"), t("A rose for amore?"), t("Ciao bella, a rose?")]
	if lang == "de":
		if kind == "queue": return de.get("world", {}).get("queue", data.queue)
		return _t_city().get(kind, data.city[kind])
	return data.queue if kind == "queue" else data.city[kind]

func fmt(n: float) -> String:
	if n < 1000: return "%.1f" % n if n < 10 and fmod(n, 1) > 0.05 else str(floori(n))
	var u := mini(UNITS.size() - 1, floori(log(n) / log(1000) + 1e-9)); var v := n / pow(1000, u)
	return (str(floori(v)) if v >= 100 else str(floorf(v * 10) / 10) if v >= 10 else str(floorf(v * 100) / 100)).trim_suffix(".0") + UNITS[u]
func fmt_time(sec: float) -> String:
	var s_int := ceili(sec); var h := s_int / 3600; var m := (s_int / 60) % 60
	return t("%dh %dm") % [h, m] if h else t("%dm %02ds") % [m, s_int % 60] if m else t("%ds") % s_int
func clock_text(h: float) -> String: return "%d:00" % (int(h) % 24)
