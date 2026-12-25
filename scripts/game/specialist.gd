class_name Specialist extends Object
## Every city has a specialist who goes out to look for items (items.gd): an archaeologist in Rome, a caravan leader in Cairo ...
## The player builds their house and sends them out for a quarter of an hour, two hours or eight. That time runs by the clock of the
## device, also while the game is closed and in every city by itself. Then they are back and show what they have found: the longer the
## journey, the more, and the better the house, the rarer. An item that is new makes the sight it belongs to famous for a day of the
## game: more guests want to go there, and they pay more. Who has found everything a city hides has happier guests there for good.
## Saved per city: Game.s.lab = level of the house (0 = not built), Game.s.trip = {items, from, until}, Game.s.famous = {site, t = seconds
## left}, Game.s.whole = everything found. What they will find is drawn when they set off, so that nobody can try again and again.

const MAX := 5
const HOURS := [0.25, 2.0, 8.0]
const FINDS := [1, 2, 3]                   # so many items does each of these journeys bring; the first is the best of as many draws
const ODDS := [[70, 25, 5, 0, 0], [55, 31, 12, 2, 0], [40, 33, 20, 6, 1], [28, 31, 26, 12, 3], [18, 27, 30, 18, 7]]      # by level: common to legendary
const MISSING := 3.0                       # what the player does not have yet is so many times as likely as the rest
const FAMOUS := 720.0                      # seconds, a day of the game, counted only while the player is there
const PULL := 1.5
const SPEND := 1.5
const WHOLE := 0.05                        # what a whole collection adds to every rating
const PRIZE := 50                          # and gems, once

## icon = the sign over the house (icons/sign_<icon>.svg); the portrait is icons/spec_<city>.svg.
const ALL := {
	"rome": {"icon": "dig", "name": "Archaeologist", "house": "Excavation", "text": "Digs wherever Rome wants to build an underground."},
	"paris": {"icon": "easel", "name": "Art dealer", "house": "Auction house", "text": "Knows every attic between here and the sea."},
	"cairo": {"icon": "camel", "name": "Caravan leader", "house": "Caravanserai", "text": "Comes back with more than the camels can carry."},
	"kyoto": {"icon": "kiln", "name": "Master craftsman", "house": "Workshop", "text": "Finds old things and mends them with gold."},
	"gastein": {"icon": "pickaxe", "name": "Prospector", "house": "Mine", "text": "Hears the mountain whisper. Mostly it says: deeper."},
	"berlin": {"icon": "stall", "name": "Flea market hunter", "house": "Market hall", "text": "Up at five, haggling by six, happy by seven."},
	"shanghai": {"icon": "container", "name": "Harbour trader", "house": "Trading house", "text": "Opens the containers nobody asks about."},
}

## What the last journey has brought, for the panel: {city, items = [{id, new}], whole}, or empty.
static var last := {}

static func info(c := Game.city) -> Dictionary: return ALL[c]
static func level(c := Game.city) -> int: return clampi(int(Game.saved(c).get("lab", 0)), 0, MAX)
static func cost() -> float: return Game.prices.lab[mini(level(), MAX - 1)]
static func can_improve() -> bool: return level() < MAX and Game.coins >= cost()
static func steps() -> int: return Economy.steps(Game.prices.lab.slice(level()), Game.coins)      # so many levels there is money for
static func improve() -> bool:
	if level() >= MAX or not Economy.spend(cost()): return false
	Game.s.lab = level() + 1
	Game.lab_built.emit()
	return true

# ---- the journey ----
static func trip(c := Game.city) -> Dictionary: return Game.saved(c).get("trip", {})
static func away(c := Game.city) -> bool: return not trip(c).is_empty()
static func left(c := Game.city) -> float: return clampf(float(trip(c).until) - Game.now(), 0.0, float(trip(c).until) - float(trip(c).from)) if away(c) else 0.0      # (somebody may set the clock back)
static func ready(c := Game.city) -> bool: return away(c) and left(c) <= 0
static func idle(c := Game.city) -> bool: return level(c) > 0 and not away(c)
## So many seconds does a journey from this city take.
static func time(i: int) -> float: return HOURS[i] * 3600.0 * TownHall.effect("search")

static func start(i: int) -> bool:
	if not idle(): return false
	last = {}
	var found: Array = [_best(FINDS[i])]
	while found.size() < FINDS[i]: found.append(_draw(found))
	Game.s.trip = {"items": found, "from": Game.now(), "until": Game.now() + time(i)}
	Game.save()
	return true

## Back at once, with nothing.
static func call_off() -> void: Game.s.erase("trip")

## They are back: what have they got? From any city.
static func collect(c := Game.city) -> bool:
	if not ready(c): return false
	var s := Game.saved(c)
	var list: Array = trip(c).items.filter(func(id): return Items.all.has(id))
	s.erase("trip")
	last = {"city": c, "items": [], "whole": false}
	for id in list:
		var fresh := not Items.has(id)
		Items.give(id)
		last["items"].append({"id": id, "new": fresh})
		if fresh and s.get("famous", {}).get("t", 0.0) < FAMOUS: s.famous = {"site": _open_site(c, Items.item(id).get("site", "")), "t": FAMOUS}
	if not s.get("whole", false) and complete(c):
		s.whole = true
		Game.w.gems += PRIZE
		last.whole = true
	Game.save()
	Game.found.emit(c, list)
	return true

## The sight that a find belongs to, or the first one that is open.
static func _open_site(c: String, id: String) -> String: return id if int(Game.saved(c).get("levels", {}).get(id, 0)) > 0 else Game.meta(c).order[0]

static func complete(c: String) -> bool: return Items.things_of(c).all(func(q): return Items.has(q.id))

# ---- chance ----
## How likely each kind is for one find, from 0 to 1. Luck makes everything from "Rare" on likelier.
static func odds(l := level()) -> Array:
	var luck := Items.sum("luck")
	var list := range(5).map(func(r): return ODDS[maxi(1, l) - 1][r] * (1.0 + (luck if r >= 2 else 0.0)))
	var all: float = list.reduce(func(a, b): return a + b, 0.0)
	return list.map(func(x): return x / all)

## The same for the best of so many.
static func best_odds(many: int, l := level()) -> Array:
	var out := []
	var below := 0.0
	for x in odds(l):
		out.append(pow(below + x, many) - pow(below, many))
		below += x
	return out

static func _best(many: int) -> String:
	var best := ""
	for i in many:
		var id := _draw([])
		if best == "" or Items.item(id).rare > Items.item(best).rare: best = id
	return best

## One find of this city: first how rare it is, then what. Never twice the same on one journey.
static func _draw(but: Array) -> String:
	var o := odds()
	var list := Items.things_of(Game.city).filter(func(q): return q.id not in but)
	var kinds := range(5).filter(func(r): return o[r] > 0 and list.any(func(q): return q.rare == r))
	var kind: int = pick(kinds, func(r): return o[r])
	return pick(list.filter(func(q): return q.rare == kind), func(q): return 1.0 if Items.has(q.id) else MISSING).id

## One of a list, by weight.
static func pick(list: Array, weight: Callable) -> Variant:
	var x: float = randf() * list.reduce(func(a, q): return a + weight.call(q), 0.0)
	for q in list:
		x -= weight.call(q)
		if x <= 0: return q
	return list[-1] if list else {}

# ---- a famous sight, a happier city ----
static func famous() -> String: return str(Game.s.get("famous", {}).get("site", ""))
static func pull(id: String) -> float: return PULL if id == famous() else 1.0
static func spend(id: String) -> float: return SPEND if id == famous() else 1.0
static func mood() -> float: return WHOLE if Game.s.get("whole", false) else 0.0

static func tick(dt: float) -> void:
	if famous() == "": return
	Game.s.famous.t -= dt
	if Game.s.famous.t <= 0: Game.s.erase("famous")

# ---- saves from before there were specialists ----
## Until December 2026 there was one archaeologist for all cities, hired with gems. What they had cost is paid back, what they had found
## are items now, also what they were just digging for.
const WERE := {"cost": [60, 180, 380]}
static func from_archaeologist(w: Dictionary) -> void:
	for i in mini(int(w.get("archaeologist", 0)), 3): w.gems = int(w.gems) + WERE.cost[i]
	w.erase("archaeologist")
	var items: Dictionary = w.get_or_add("items", {})
	var dig: Dictionary = w.get("dig", {})
	w.erase("dig")
	if dig.has("find") and w.cities.has(dig.get("city", "")):
		var had: Dictionary = w.cities[dig.city].get_or_add("finds", {})
		had[dig.find] = int(had.get(dig.find, 0)) + 1
	for c: String in w.cities:
		var finds = w.cities[c].get("finds")
		if not finds is Dictionary: continue
		for id: String in finds: if Items.all.has(c + "_" + id): items[c + "_" + id] = int(items.get(c + "_" + id, 0)) + int(finds[id])
		if finds.size() >= 6: w.cities[c].whole = true
		w.cities[c].erase("finds")
