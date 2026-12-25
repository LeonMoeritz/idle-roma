class_name TownHall extends Object
## The town hall of each city. It stands there from the start, but opens late in the game (discovery.gd); every level has room for more policies (policies.gd) and more items (items.gd).
## effect() is what everybody asks who wants to know what policies and items do together.
## Special people hear of a city that is praised and attractive: now and then one of them waits at its town hall for a day of the game.
## Hired with gems they are items like all others. There is only one of each.
## Where it stands: data/halls.json (tools/halls.py), what it looks like: scripts/halls.gd.
## Saved per city: Game.s.hall = level, Game.s.visitor = {id, t = seconds left}, Game.s.word = how far word has got round, 0 to 1.

const MAX := 5
const POLICIES := [1, 2, 2, 3, 4]          # places by level
const ITEMS := [1, 2, 3, 4, 6]
const HIRE := [8, 16, 30, 55, 90]          # gems, by how rare they are
const STAY := 720.0                        # seconds, a day of the game
const EVERY := [2400.0, 480.0]             # seconds until the next one comes, to a city nobody talks about and to the best of all
const WHO := [[70, 25, 5, 0, 0], [15, 25, 30, 20, 10]]      # how rare they are, for the same two
const AT_HOME := 3.0                       # so much likelier somebody comes to the city they belong to

static func level(c := Game.city) -> int: return clampi(int(Game.saved(c).get("hall", 1)), 1, MAX)
static func policy_places(l := level()) -> int: return POLICIES[l - 1]
static func item_places(c := Game.city) -> int: return ITEMS[level(c) - 1]

static func cost() -> float: return Game.prices.hall[mini(level(), MAX - 1) - 1]
static func can_improve() -> bool: return level() < MAX and Game.coins >= cost()
static func steps() -> int: return Economy.steps(Game.prices.hall.slice(level() - 1), Game.coins)      # so many levels there is money for
static func improve() -> bool:
	if level() >= MAX or not Economy.spend(cost()): return false
	Game.s.hall = level() + 1
	Game.hall_built.emit()
	return true

## Until December 2026 places for policies came with the stars of the city: nobody has fewer than before.
static func from_stars(stars: int) -> int: return 4 if stars >= 16 else 2 if stars >= 8 else 1

# ---- what policies and items do together ----
## A factor, or a sum if it starts at 0. With a sight: also the items that help only sights of its kind.
static func effect(what: String, start := 1.0, site := "") -> float:
	var x := Policies.effect(what, start)
	var more := Items.sum(what, site)
	return x + more if start == 0.0 else x * maxf(Items.LEAST, 1.0 + more) if more else x

## What the hour of the day does to spending.
static func hour_effect(h: float) -> float: return effect("evening") if h >= 18.0 else effect("morning") if h >= 6.0 and h < 12.0 else 1.0

# ---- special people ----
## How much people talk about the city, 0 to 1: how happy its guests are and how attractive it is.
static func renown() -> float: return clampf((Happiness.mood() + SpecialGuests.attractiveness() / 100.0) / 2, 0.0, 1.0)
static func wait_for() -> float: return lerpf(EVERY[0], EVERY[1], renown())
static func odds() -> Array: return range(5).map(func(r): return lerpf(WHO[0][r], WHO[1][r], renown()) * (1.0 + (Items.sum("talent") if r >= 2 else 0.0)))

static func visitor() -> String: return str(Game.s.get("visitor", {}).get("id", ""))
static func visitor_left() -> float: return float(Game.s.get("visitor", {}).get("t", 0.0))
static func price_of(id: String) -> int: return HIRE[Items.item(id).rare]

## Somebody nobody has hired yet, or "" if all of them work for the player.
static func _draw() -> String:
	var there: Array = Game.w.cities.values().map(func(q): return q.get("visitor", {}).get("id", ""))      # nobody waits in two cities
	var list := Items.people().filter(func(q): return not Items.has(q.id) and q.id not in there and q.get("city", Game.city) == Game.city)
	var o := odds()
	var many := [0, 0, 0, 0, 0]
	for q in list: many[q.rare] += AT_HOME if q.has("city") else 1.0
	return Specialist.pick(list, func(q): return o[q.rare] * (AT_HOME if q.has("city") else 1.0) / many[q.rare]).get("id", "")

static func invite(id := "") -> void:
	if id == "": id = _draw()
	Game.s.word = 0.0
	if id == "": return
	Game.s.visitor = {"id": id, "t": STAY}
	Game.visitor_came.emit(id)

static func can_hire() -> bool: return visitor() != "" and Game.gems >= price_of(visitor())
static func hire() -> bool:
	var id := visitor()
	if id == "" or not Gems.pay(price_of(id)): return false
	Game.s.erase("visitor")
	Items.give(id)
	Items.place(id)      # to work at once, if there is a free place
	Game.save()
	Game.items_changed.emit()
	return true

static func send_away() -> void:
	Game.s.erase("visitor")
	Game.items_changed.emit()

static func tick(dt: float) -> void:
	if not Discovery.knows("hall"): return
	var gems := Items.sum("gems")
	if gems > 0:
		Game.s.gem_part = float(Game.s.get("gem_part", 0.0)) + gems * dt / float(Game.data.day.seconds)
		if Game.s.gem_part >= 1:
			Game.s.gem_part -= 1
			Game.w.gems += 1
			Game.gem_made.emit()
	if visitor():
		Game.s.visitor.t = visitor_left() - dt
		if visitor_left() <= 0: send_away()
		return
	Game.s.word = float(Game.s.get("word", 0.0)) + dt / wait_for()
	if Game.s.word >= 1: invite()
