extends Node
## The state of the game: which city is on screen, what is saved, what time it is. No rendering in here.
## The rules around it are in scripts/game/: economy.gd (levels, prices, income), goals.gd, texts.gd (names, numbers in words)
## and save_file.gd (the file on the device). They tell the rest of the game what happened through the signals below.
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
signal hearts_left(n: int)          # somebody went home happy
signal policy_changed(id: String)
signal service_built               # the city service has opened or got better, see game/city_service.gd
signal service_called              # something has happened, or it is over
signal service_done(site: String, choice: String)
signal lang_changed

const SHARED := ["gems", "festa", "muted", "seen", "day", "year", "lang"]   # the same in every city; coins stay local
const OLD_AIRPORT := [250000.0, 5000000.0, 200000000.0, 8000000000.0, 300000000000.0, 10000000000000.0]   # Bad Gastein once sold an airport nobody could see: its price is paid back
## A city for testing: Rome (or any other: "city=test of=paris") with everything built, always the busiest hour, RUSH times the cars and RUSH_PEOPLE people.
## Nothing that happens there is saved or counts anywhere else.
const TEST := "test"
const RUSH := 5
const RUSH_PEOPLE := 900
## A stress test from the developer page: so many tourists at once (0 = as many as the city allows), and so many times the cars.
## It is not saved: should a device not cope with it, opening the game again is enough.
var stress := {"people": 0, "cars": 1}

var world: Dictionary              # rules shared by every city
var cities: Dictionary             # a short summary of every city
var data: Dictionary               # the city on screen, with the shared rules mixed in
var de: Dictionary = {}            # German translations from data/de.json
var city := "rome"
var sites: Array[String] = []      # attractions of the city on screen, cheapest first
var w := {}                        # the whole save: gems, time, settings and every city
var s := {}                        # the city on screen inside the save: coins, levels, guides, projects ...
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
	world = read_json("res://data/world.json")
	cities = read_json("res://data/cities.json")
	if FileAccess.file_exists("res://data/de.json"): de = read_json("res://data/de.json")
	add_test_city()
	_load()

func add_test_city(of := "rome") -> void:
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

func read_json(path: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(path))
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
func fresh_city(c: String) -> Dictionary: return {"coins": 20.0, "total": 0.0, "levels": {meta(c).order[0]: 1}, "guides": {}, "lines": {}, "projects": {}, "transit": {"parking": 1}, "stats": {}, "mood": Happiness.START, "hearts": 0, "service": 0, "helped": 0, "policies": {}, "active": [], "desks": {}, "fast": {}, "quests": {}, "vips": 0, "pots": {}, "last": now()}

func _load() -> void:
	w = fresh_world()
	var d = SaveFile.read()
	if d is Dictionary and d.get("v") == 1:   # the first Godot version held Rome only
		d = {"v": 2, "city": "rome", "gems": d.get("gems", 15), "day": d.get("day", w.day), "seen": true, "cities": {"rome": {"coins": d.get("coins", 20.0), "levels": d.get("levels", {}), "guides": d.get("guides", {}), "last": d.get("last", now())}}}
	if d is Dictionary and d.get("v") == 2: w.merge(d, true)
	if d is Dictionary and not d.has("tutorial") and w.seen: w.tutorial = -1   # who has played before knows the basics
	w.tutorial = int(w.tutorial)
	if w.get("lang", "en") not in ["en", "de"]: w.lang = "en"
	if not cities.has(w.city) or w.city == TEST: w.city = "rome"
	if has_city(w.city): enter(w.city)
	else: city = w.city     # the page fetched another one: main.gd gets this one first

func save() -> void:
	if not saving: return
	s.last = now()
	SaveFile.write(JSON.stringify(w.merged(kept, true) if testing() else w))

## The waterfall is open from the start, without a star. It used to be a sight with tickets: its levels go to the
## first sight now, its stars stay.
func _free_falls() -> void:
	var l := int(s.levels.get("falls", 0))
	if l:
		s.levels[sites[0]] = maxi(l, int(s.levels.get(sites[0], 0)))
		s.levels.erase("falls")
		if s.guides.has("falls"): s.guides[sites[0]] = 1
		s.guides.erase("falls")
	if int(s.transit.get("falls", 0)) < 1: s.transit.falls = 1 + (Economy.stars_of(l) if l else 0)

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
	data.merge(read_json("res://data/%s.json" % files(c)), true)
	var other := "res://data/%s_test.json" % files(c)      # streets of its own (tools/routes.gd)
	if c == TEST and FileAccess.file_exists(other): data.merge(read_json(other), true)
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
	for k in ["levels", "guides", "lines", "transit", "policies"]:
		for id in s[k]: s[k][id] = int(s[k][id])
	if int(s.transit.get("parking", 0)) < 1: s.transit.parking = 1
	if data.get("transit", []).any(func(t): return t.id == "falls"):
		_free_falls()
		for i in int(s.transit.get("airport", 0)): s.coins += OLD_AIRPORT[mini(i, 5)]
		s.transit.erase("airport")
	tours = {}
	s.stats = Tourism.fresh_stats().merged(s.stats, true)
	tourism.begin()
	CityService.begin()
	away = 0
	_welcome_back(travelling)
	entered.emit(c)

## Everything built, for the test city.
var kept := {}                     # what the test city must not change
func _fill(q: Dictionary) -> void:
	for id in sites:
		q.levels[id] = 100
		q.guides[id] = 1
		if Economy.has_queue(id):
			q.lines[id] = Tourism.LINE_MAX
			q.desks[id] = 1
			if Economy.can_fast(id): q.fast[id] = 1
	for p in data.city.projects: if p.id != "signals": q.projects[p.id] = 1   # signs rule until the lights are switched on in the settings
	for t in data.get("transit", []): q.transit[t.id] = Economy.TRANSIT_MAX
	for i in data.city.goals.size(): q.quests[str(i)] = 1
	for i in Goals.MORE_GOALS.size(): q.quests[str(Goals.EXTRA + i)] = 1

func travel(c: String) -> void:
	if c == city or not Economy.is_open_city(c): return
	enter(c, true)
	save()

## Time away from a city, or with the app closed, pays out at a reduced rate.
func _welcome_back(travelling: bool) -> void:
	var gap := maxf(0, now() - float(s.last))
	s.last = now()
	if not travelling: w.day = fmod(w.day + gap, data.day.seconds); w.year = fmod(year + gap / data.day.seconds, 4.0)
	if gap < (1.0 if travelling else float(data.offline.min)) or not w.seen: return
	if not travelling: w.festa = maxf(0, w.festa - gap)   # the party clock already ran in the other city
	var c: float = Economy.income_in(city) * Economy.efficiency() * minf(gap, data.offline.hours * 3600) * data.offline.rate
	if c > 0:
		Economy.earn(c)
		away = c
		away_for = gap

## A city inside the save, {} if nobody has been there yet.
func saved(c: String) -> Dictionary: return s if c == city else w.cities.get(c, {})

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

## The time goes on: clock, season, tourists and party.
func tick(dt: float) -> void:
	w.day = fmod(w.day + dt, data.day.seconds)
	w.year = fmod(year + dt / data.day.seconds, 4.0)
	w.seen = true
	tourism.tick(dt)
	CityService.tick(dt)
	if w.festa > 0:
		w.festa = maxf(0, w.festa - dt)
		if w.festa == 0: festa_ended.emit()

# ---- language ----
func set_lang(code: String) -> void:
	if code not in ["en", "de"] or lang == code: return
	w.lang = code
	save()
	lang_changed.emit()

## A word or sentence of the menus in the chosen language. The English one is the key, the German ones are in data/de.json.
func t(key: String) -> String:
	return str(de.get("ui", {}).get(key, key)) if lang == "de" else key

