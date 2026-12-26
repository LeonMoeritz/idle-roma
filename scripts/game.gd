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
signal splurged(t, coins: float)      # this Tourism.Tourist is a special guest and has paid at a sight
signal tipped(t, coins: float)        # this Tourism.Tourist has paid at the rooftop bar, see game/rooftop_bar.gd
signal decorated(id: String)      # a decoration was bought, put up or put away, see game/gems.gd
signal wish_made(wish: Dictionary)         # a special guest would like something, see game/concierge.gd
signal wish_granted(wish: Dictionary, thanks: String)
signal found(city: String, items: Array)      # a specialist is back with these, see game/specialist.gd
signal lab_built                   # the house of the specialist has opened or got better
signal hall_built                  # the town hall has got a level, see game/town_hall.gd
signal visitor_came(id: String)    # somebody special waits at the town hall
signal items_changed               # what the player has, or what stands in a town hall, see game/items.gd
signal gem_made                    # an item has brought a gem
signal hotel_built                 # the hotel has opened or won a star, see game/hotel.gd
signal slept(coins: float)         # a guest has paid for a night there
signal service_built               # the city service has opened or got better, see game/city_service.gd
signal service_called              # something has happened, or it is over
signal service_done(site: String, choice: String)
signal woke                        # the device had put the game to sleep: the time in between has been paid, see wake()
signal discovered(id: String)     # the player gets to know something new, see game/discovery.gd
signal lang_changed

const SHARED := ["gems", "festa", "muted", "seen", "day", "year", "lang"]   # the same in every city; coins stay local
const OLD_AIRPORT := [12000.0, 45000.0, 140000.0, 400000.0, 1000000.0, 1000000.0]   # Bad Gastein once sold an airport nobody could see: its price is paid back
const OLD_BALLOONS := 250000.0        # and balloon rides, which are gone from there: paid back as well
## For checking (full=1 on the command line, see tools/check_cities.sh): everything built, always the busiest hour, RUSH times the cars and
## RUSH_PEOPLE people. Nothing of it is saved.
var full := false
const RUSH := 5
const RUSH_PEOPLE := 900
## A stress test from the developer page: so many tourists and so many cars at once (0 = as many as the city allows).
## It is not saved: should a device not cope with it, opening the game again is enough.
var stress := {"people": 0, "cars": 0, "rush": false, "rain": false}     # rush: always the busiest hour; rain: it never stops

var world: Dictionary              # rules shared by every city
var cities: Dictionary             # a short summary of every city
var data: Dictionary               # the city on screen, with the shared rules mixed in
var prices: Dictionary             # data/prices.json: all about money, laid over the other files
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
	prices = read_json("res://data/prices.json")
	for c in cities: _price(c, cities[c].sites, cities[c].projects)
	if FileAccess.file_exists("res://data/de.json"): de = read_json("res://data/de.json")
	Post.listen()
	_load()

## The files of the cities still hold the prices of the first web version (tools/web/js). Those of prices.json take their place.
func _price(c: String, places: Dictionary, projects: Array) -> void:
	for id in places:
		places[id].merge(prices.sites[c][id], true)
		places[id].growth = prices.growth
	for p in projects: p.merge(prices.projects[p.id], true)

func read_json(path: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(path))
func now() -> float: return Time.get_unix_time_from_system()
## A sight of the city on screen, or its hotel, which has the same shape.
func site(id: String) -> Dictionary: return data.hotel if id == data.hotel.get("id", "") else data.sites[id]
## A model of the city on screen.
func res(name: String) -> Resource: return load("res://models/%s/%s.res" % [city, name])
func has_res(name: String) -> bool: return ResourceLoader.exists("res://models/%s/%s.res" % [city, name])
func meta(c := city) -> Dictionary: return cities[c]

# ---- the files of a city: on the web each city is a download of its own (tools/stamp.py cuts them out, web/shell.html fetches them) ----
const PACK := "/cities/%s.pck"     # where the page puts the one it has fetched before the start
var page: JavaScriptObject = JavaScriptBridge.get_interface("touristTycoonCities") if OS.has_feature("web") else null

## Are the files of this city there? A download that has arrived is opened.
func has_city(c: String) -> bool:
	var has := "res://data/%s.json" % c
	if FileAccess.file_exists(has): return true
	var at := PACK % c
	if not FileAccess.file_exists(at):
		if not page or page.state(c) != 1: return false
		DirAccess.make_dir_recursive_absolute(at.get_base_dir())
		page.take(c)      # the page puts it there
	return ProjectSettings.load_resource_pack(at, false) and FileAccess.file_exists(has)

## Begin to download a city, if that is still to be done.
func ask_city(c: String) -> void: if page and not has_city(c): page.ask(c)
## How much of it has arrived, 0 to 1, or -1 if it cannot be had.
func city_part(c: String) -> float: return float(page.state(c)) if page else -1.0

# ---- saving ----
func fresh_world() -> Dictionary: return {"v": 2, "euros": true, "city": "rome", "gems": 15, "festa": 0.0, "muted": false, "seen": false, "openAll": false, "day": 9.0 * world.day.hour, "year": this_season(), "lang": "de" if OS.get_locale_language() == "de" else "en", "manager": 0, "items": {}, "known": [], "unseen": [], "post": {"box": [], "sent": []}, "cities": {}}
func fresh_city(c: String) -> Dictionary: return {"coins": float(prices.budget), "total": 0.0, "levels": {meta(c).order[0]: 1}, "guides": {}, "lines": {}, "projects": {}, "transit": {"parking": 1}, "hub_stars": true, "stats": {}, "mood": Happiness.START, "hotel": 0, "service": 0, "helped": 0, "hall": 1, "lab": 0, "items": [], "desks": {}, "fast": {}, "quests": {}, "vips": 0, "decor": {}, "pots": {}, "reports": [], "today": {}, "last": now()}

func _load() -> void:
	w = fresh_world()
	var d = SaveFile.read()
	if d is Dictionary and d.get("v") == 1:   # the first Godot version held Rome only
		d = {"v": 2, "city": "rome", "gems": d.get("gems", 15), "day": d.get("day", w.day), "seen": true, "cities": {"rome": {"coins": d.get("coins", 20.0), "levels": d.get("levels", {}), "guides": d.get("guides", {}), "last": d.get("last", now())}}}
	if d is Dictionary and d.get("v") == 2:
		_to_shanghai(d)
		if not d.has("euros"): _to_euros(d)
		_no_hearts(d)
		_no_policies(d)
		w.merge(d, true)
		if not d.has("known"): w.erase("known")      # enter() finds out what it knows
		if not d.has("post"): w.erase("post")
	if w.has("archaeologist") or w.has("dig") or w.cities.values().any(func(q): return q.has("finds")): Specialist.from_archaeologist(w)
	for id in w.items.keys(): if not Items.all.has(id): w.items.erase(id)      # one that is no longer in data/items.json
	for k in ["tutorial", "tips", "tips_on"]: w.erase(k)      # the game had a tutorial until December 2026
	if w.get("lang", "en") not in ["en", "de"]: w.lang = "en"
	if not cities.has(w.city): w.city = "rome"
	if has_city(w.city): enter(w.city)
	else: city = w.city     # the page fetched another one: main.gd gets this one first

func save() -> void:
	if not saving: return
	wake()      # before the time of the last save is lost
	s.last = now()
	SaveFile.write(JSON.stringify(w))

## Shanghai was Hong Kong until December 2026: what was reached there counts here, sight for sight in the order in which they open.
const WERE := {"wheel": "pearl", "temple": "garden", "monster": "bund", "buddha": "jingan", "peak": "trees"}
func _to_shanghai(d: Dictionary) -> void:
	if d.get("city") == "hongkong": d.city = "shanghai"
	var all: Dictionary = d.get("cities", {})
	if not all.has("hongkong"): return
	var old: Dictionary = all.hongkong
	all.erase("hongkong")
	if all.has("shanghai"): return
	for k in ["levels", "guides", "lines", "desks", "fast", "pots"]:
		if not old.get(k) is Dictionary: continue
		for id: String in WERE:
			if not old[k].has(id): continue
			old[k][WERE[id]] = old[k][id]
			old[k].erase(id)
	all.shanghai = old

## Until December 2026 happy guests left hearts, which paid for policies and fast lanes. Those cost money and gems now: hearts that were
## not spent become gems, HEARTS for one, and no more than so many in a city.
const HEARTS := 25
const HEARTS_MOST := 100
func _no_hearts(d: Dictionary) -> void:
	for k in ["known", "unseen"]: if d.get(k) is Array: d[k] = d[k].map(func(id): return "interest" if id == "hearts" else id)
	for q in d.get("cities", {}).values():
		if not q is Dictionary: continue
		d.gems = int(d.get("gems", 0)) + clampi(int(q.get("hearts", 0)) / HEARTS, 0, HEARTS_MOST)
		for k in ["hearts", "hearts_ever"]: q.erase(k)

## Until December 2026 the town hall also had policies: three levels, the last one for gems. Items took their place. What each level
## had cost is paid back, the money to its city.
const POLICY_COINS := [5000.0, 40000.0]
const POLICY_GEMS := 40
func _no_policies(d: Dictionary) -> void:
	for q in d.get("cities", {}).values():
		if not q is Dictionary: continue
		if q.get("policies") is Dictionary:
			for l in q.policies.values():
				for i in mini(int(l), POLICY_COINS.size()): q.coins = float(q.get("coins", 0.0)) + POLICY_COINS[i]
				if int(l) > POLICY_COINS.size(): d.gems = int(d.get("gems", 0)) + POLICY_GEMS
		for k in ["policies", "active"]: q.erase(k)

## Until December 2026 a coin in the Trevi Fountain could be worth millions. Everything built stays; the money is brought down to
## the new prices: small sums hardly change, 1 million becomes about 1,500 and 1 trillion about 380,000.
const SHRINK := 0.4
func _to_euros(d: Dictionary) -> void:
	d.euros = true
	for c: String in d.get("cities", {}):
		if not cities.has(c): continue
		var q: Dictionary = d.cities[c]
		for k in ["coins", "total"]:
			var x := float(q.get(k, 0.0))
			if x > 20: q[k] = roundf(20.0 * pow(x / 20.0, SHRINK))
		q.erase("pots")
		var st = q.get("stats")
		if not st is Dictionary: continue
		var sum := 0.0
		var income := {}
		for id in st.get("visits", {}):      # as if everybody so far had paid today's price
			if not cities[c].sites.has(id): continue
			income[id] = float(st.visits[id]) * Economy.ticket(c, id, int(q.get("levels", {}).get(id, 1)))
			sum += income[id]
		st.income = income
		st.spent = sum
		for k in ["hist_inc", "hist_tou", "hours", "eff"]: st.erase(k)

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

## Station, airport and bus service used to open without a star (1), and five followed (6). Now opening gives the first one:
## nobody has fewer than before, and who had none has one. Marked with "hub_stars", so it happens once.
func _first_star(q: Dictionary) -> void:
	for k in [[q.transit, "termini"], [q.transit, "airport"], [q.projects, "bus"]]:
		if k[1] == "airport" and not data.get("transit", []).any(func(t): return t.id == "airport"): continue      # paid back in enter()
		if int(k[0].get(k[1], 0)) > 0: k[0][k[1]] = clampi(int(k[0][k[1]]) - 1, 1, Economy.HUB_MAX)

## Haus Hirt was a sight with tickets. Now it is the hotel, as grand as it was; what its upgrades have cost is paid back.
func _from_sight(id: String) -> void:
	var l := int(s.levels[id])
	var g: float = data.hotel.growth
	s.hotel = maxi(int(s.hotel), mini(Economy.stage_of(l), Hotel.MAX))
	if l > 0: s.coins += data.hotel.unlock + data.hotel.cost * (pow(g, l - 1) - 1) / (g - 1)
	if s.guides.has(id): s.coins += data.hotel.guide
	for i in int(s.lines.get(id, 0)): s.coins += Economy.line_price(id, i)
	if s.desks.has(id): s.coins += Economy.desk_cost(id)
	if s.fast.has(id): s.coins += Economy.fast_cost(id)
	for k in ["levels", "guides", "lines", "desks", "fast", "pots"]: s[k].erase(id)

func device() -> Dictionary:
	var keep := {}
	for k in ["lang", "muted", "quality", "uncapped", "ui_size", "lens", "fps", "volume"]: if w.has(k): keep[k] = w[k]   # how the device is set up is not progress
	return keep

func reset() -> void:
	started = false
	w = fresh_world().merged(device(), true)
	enter("rome")
	save()

## Make a city the one on screen. It is created on the first visit; after that it pays out for the time away.
func enter(c: String, travelling := false) -> void:
	if not s.is_empty(): s.last = now()
	city = c
	data = world.duplicate()
	data.merge(read_json("res://data/%s.json" % c), true)
	_price(c, data.sites, data.city.projects)
	var built: Array = data.get("transit", [])
	if FileAccess.file_exists("res://data/%s_streets.json" % c): data.merge(read_json("res://data/%s_streets.json" % c), true)      # crossings, ways and places to stop (tools/crossings.py)
	var parks := "res://data/%s_parks.json" % c                      # the park and the door of the hotel (tools/parks.py)
	data.parks = read_json(parks) if FileAccess.file_exists(parks) else {}
	if data.has("ways"): data.ways.merge(data.parks.get("ways", {}))
	var inn := "res://data/%s_hotel.json" % c                        # the hotel and the ways to it (tools/hotels.py)
	data.hotel = read_json(inn) if FileAccess.file_exists(inn) else {}
	if data.parks.has("hotel"):                                      # Haus Hirt is modelled with the sights, but it is none
		data.hotel = data.sites[data.parks.hotel.site]
		data.hotel.way = data.parks.hotel.way
		data.sites.erase(data.hotel.id)
	elif data.has("ways"): data.ways.merge(data.hotel.get("ways", {}))
	if data.has("island_halos"): data.halos = data.halos + data.island_halos
	var roam := "res://data/%s_roam.json" % c                        # squares, courts and lanes away from the streets, and ways over them (tools/roam.py)
	data.roam = read_json(roam) if FileAccess.file_exists(roam) else {}
	for k: String in data.roam.get("ways", {}): if data.ways.has(k): data.ways[k] = data.ways[k] + data.roam.ways[k]
	if data.roam.has("errands"): data.errands = data.errands + data.roam.errands
	for t in data.get("transit", []):      # only where the cars turn in and out is new there: how it looks may have changed since (tools/sights.py)
		for b in built: if b.id == t.id: t.merge({"looks": b.looks, "tall": b.tall}, true)
	var bar := "res://data/%s_bar.json" % c                          # the rooftop bar and the ways to it (tools/rooftop.py)
	data.bar = read_json(bar) if FileAccess.file_exists(bar) else {}
	if data.has("ways"): data.ways.merge(data.bar.get("ways", {}))
	Relief.enter()
	Lifts.enter()
	sites.assign(meta(c).order)
	var fresh := fresh_city(c)
	w.city = c
	var old: Dictionary = w.cities.get(c, {})
	fresh.merge(old, true)
	if not old.is_empty() and not old.has("hub_stars"): _first_star(fresh)
	w.cities[c] = fresh
	if full: _fill(fresh)
	if full: for k in data.traffic.counts: if k != "vespa": data.traffic.counts[k] *= RUSH
	s = fresh
	s.items = s.items.filter(func(id): return Items.has(id)).slice(0, TownHall.item_places())
	Items.forget()
	for k in ["levels", "guides", "lines", "transit"]:
		for id in s[k]: s[k][id] = int(s[k][id])
	if int(s.transit.get("parking", 0)) < 1: s.transit.parking = 1
	if data.get("transit", []).any(func(t): return t.id == "falls"):
		_free_falls()
		for i in int(s.transit.get("airport", 0)): s.coins += OLD_AIRPORT[mini(i, 5)]
		s.transit.erase("airport")
	Gems.settle()
	if not w.has("known"): Discovery.settle()
	if c == "gastein" and s.projects.erase("balloon"): s.coins += OLD_BALLOONS
	if s.levels.has(data.hotel.get("id", "")): _from_sight(data.hotel.id)
	tours = {}
	s.stats = Tourism.fresh_stats().merged(s.stats, true)
	tourism.begin()
	CityService.begin()
	Concierge.begin()
	forget_away()
	if not w.has("post"): Post.settle()
	Post.begin()
	_welcome_back(travelling)
	entered.emit(c)

## Everything built, for a check at full load
func _fill(q: Dictionary) -> void:
	for id in sites:
		q.levels[id] = 100
		q.guides[id] = 1
		if Economy.has_queue(id):
			q.lines[id] = Tourism.LINE_MAX
			q.desks[id] = 1
			if Economy.can_fast(id): q.fast[id] = 1
	for p in data.city.projects: if p.id != "signals": q.projects[p.id] = 1      # (lights: look=5)
	q.projects["bus"] = Economy.HUB_MAX
	q.hotel = Hotel.MAX
	q.hall = TownHall.MAX
	q.lab = Specialist.MAX
	for t in data.get("transit", []): q.transit[t.id] = Economy.transit_max(t.id)
	for i in data.city.goals.size(): q.quests[str(i)] = 1
	for i in Goals.MORE_GOALS.size(): q.quests[str(Goals.EXTRA + i)] = 1

func travel(c: String) -> void:
	if c == city or not Economy.is_open_city(c): return
	enter(c, true)
	save()

## A phone or a browser stops a game nobody looks at and lets it go on later, without starting it anew: that time counts like time away.
## Called with every frame. The save is written every few seconds, so a long time since then means the game stood still.
func wake() -> void:
	if not saving or s.is_empty() or now() - float(s.last) < float(data.offline.min): return
	_welcome_back(false)
	woke.emit()

## Time away from a city, or with the app closed, pays out at a reduced rate.
func _welcome_back(travelling: bool) -> void:
	var gap := maxf(0, now() - float(s.last))
	var worth := Gems.worth(gap) + Marketing.extra(city)
	s.last = now()
	if not travelling: w.day = fmod(w.day + gap, data.day.seconds); w.year = fmod(year + gap / season_seconds(), 4.0)
	Post.alone(gap)
	if gap < (1.0 if travelling else float(data.offline.min)) or not w.seen: return
	if not travelling: w.festa = maxf(0, w.festa - gap)   # the party clock already ran in the other city
	var c: float = Economy.income_in(city) * Economy.efficiency() * worth * (1.0 + Items.sum("away"))
	if c > 0:
		Economy.earn(c)
		away += c       # (perhaps the last sum has not been shown yet)
		away_for += gap
		Post.away(gap, c)

## The time away has been shown.
func forget_away() -> void:
	away = 0.0
	away_for = 0.0

## Goes on with a save from another device (SaveFile.unpack). What was here is the backup from now on. The settings of this device stay.
func take_over(d: Dictionary) -> void:
	started = false
	SaveFile.write(JSON.stringify(d.merged(device(), true)))
	s = {}
	_load()

## A city inside the save, {} if nobody has been there yet.
func saved(c: String) -> Dictionary: return s if c == city else w.cities.get(c, {})

# ---- time of day ----
## One clock for the whole world, in the time of Rome (w.day). Every city shows its own local time.
const ZONES := {"kyoto": 8, "cairo": 1, "shanghai": 7}   # hours ahead of Rome in winter; the other cities have the time of Rome
var summer_time := is_summer_time(Time.get_datetime_dict_from_system(true))
## Is it summer time in Europe? From the last Sunday in March to the last one in October, 1:00 UTC.
static func is_summer_time(d: Dictionary) -> bool:
	if d.month != 3 and d.month != 10: return d.month > 3 and d.month < 10
	var sunday: int = d.day - d.weekday   # the latest one, today included
	var over: bool = sunday + 7 > 31 and (d.weekday > 0 or d.hour >= 1)
	return over == (d.month == 3)
## Hours ahead of Rome. Japan and Shanghai have no summer time; Egypt has one much like Europe's.
func zone(c := city) -> int:
	var z := int(ZONES.get(c, 0))
	return z - 1 if summer_time and c in ["kyoto", "shanghai"] else z
func hour() -> float: return fposmod(w.day / data.day.hour + zone(), 24.0)
## The season is the same in every city and always in the header, but so far only Bad Gastein changes with it (has_seasons).
## Each lasts SEASON_DAYS days of the game (12 minutes each). year = 0 to 4: spring, summer, autumn, winter.
const SEASON_DAYS := 2      # the texts in climate_panel.gd say so too
func season_seconds() -> float: return data.day.seconds * SEASON_DAYS
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
var year: float:
	get: return w.get("year", 0.0)
	set(v): w.year = v
static func this_season() -> float:                      # the first one is that of the calendar
	return float([3, 3, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3][Time.get_datetime_dict_from_system().month - 1]) + 0.12
func has_seasons() -> bool: return data.get("valley", false)
func busy(h := hour()) -> float:
	if full or stress.rush: return 1.5
	var i := int(h); var a: float = data.busy[i % 24]; var b: float = data.busy[(i + 1) % 24]
	return snappedf(a + (b - a) * (h - i), 0.05)
func open_at(x: Dictionary, h: float) -> bool: return not x.has("hours") or (h >= x.hours[0] and h < x.hours[1])
func is_open(id: String, h := hour()) -> bool: return full or open_at(site(id), h)
## Income over a whole day, opening hours included, compared with an average hour.
func day_share(x: Dictionary) -> float:
	var t := 0.0
	for i in 24:
		if open_at(x, i + 0.5): t += busy(i + 0.5)
	return t / 24.0

## The time goes on: clock, season, tourists and party.
func tick(dt: float) -> void:
	w.day = fmod(w.day + dt, data.day.seconds)
	w.year = fmod(year + dt / season_seconds(), 4.0)
	w.seen = true
	tourism.tick(dt)
	CityService.tick(dt)
	Concierge.tick(dt)
	Specialist.tick(dt)
	TownHall.tick(dt)
	Discovery.tick(dt)
	Post.tick(dt)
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

