class_name Discovery extends Object
## What the player has discovered so far. A new game begins with the sights and the goals; everything else comes step by step,
## with the stars won in all cities together, as soon as there are enough of them. Menus, signs over the city, goals and rules ask knows(id) before they show or do something.
## Whoever has something already (an old save, the developer page) knows it at once. What is known stays known, in every city.
## A new system: a line in STEPS, one in used(), its goals in GOALS, and ask knows() wherever it shows.
## Saved for the whole game: Game.w.known = ids, Game.w.unseen = those of them the player has not looked at yet.

## Never two things at once: each has a number of stars of its own, APART from the one before, and where it can be none at which a city
## opens (data/<city>.json). Only the world comes together with the first of them, Paris.
## stars = from so many on. Without a name it comes quietly, where it belongs. tab = its page of Build, dock = its button in the bar.
const STEPS := {
	"guide": {"stars": 1},          # guides, the numbers of a sight and several levels at once
	"projects": {"stars": 3, "icon": "crane", "name": "Projects", "text": "They raise the income of the whole city.", "dock": "projects", "tab": "projects"},
	"world": {"stars": 6, "icon": "globe", "name": "World", "text": "Stars open other cities.", "dock": "world"},
	"transit": {"stars": 8, "icon": "bus", "name": "Transport", "text": "Brings more tourists into town.", "dock": "projects", "tab": "transit"},
	"line": {"stars": 10},           # waiting lines and second desks
	"festa": {"stars": 13, "icon": "festa", "name": "Festa", "text": "Double income for a few gems.", "dock": "festa"},
	"interest": {"stars": 15, "icon": "smile", "name": "Public interest", "text": "Happy guests spend more."},      # and fast lanes
	"manager": {"stars": 17, "icon": "staff", "name": "Staff", "text": "The town manager earns more while you are away.", "dock": "staff"},
	"hotel": {"stars": 19, "icon": "hotel", "name": "Hotel", "text": "Guests stay the night and see more the next day.", "dock": "projects", "tab": "projects"},
	"decor": {"stars": 21, "icon": "crown", "name": "Decorations", "text": "They bring special guests who pay far more.", "dock": "projects", "tab": "decor"},
	"service": {"stars": 23},       # its name depends on the city, see step()
	"concierge": {"stars": 25, "icon": "concierge", "name": "Concierge", "text": "Grants the wishes of special guests.", "dock": "staff"},
	"marketing": {"stars": 27, "icon": "marketing", "name": "Marketing manager", "text": "Puts one sight on the poster.", "dock": "staff"},
	"hall": {"stars": 30, "icon": "townhall", "name": "Town hall", "text": "Policies and items for the whole city.", "dock": "projects", "tab": "hall"},
	"lab": {"stars": 32},           # the specialist of the city, see step()
}

## Goals of these kinds (goals.gd) wait until the thing is known.
const GOALS := {"guides": "guide", "project": "projects", "projects": "projects", "lines": "line", "line": "line", "desks": "line",
	"transport": "transit", "stars": "transit", "interest": "interest", "fast": "interest", "hotel": "hotel", "nights": "hotel",
	"service": "service", "helped": "service", "hall": "hall", "items": "hall", "policy": "hall", "lab": "lab", "finds": "lab"}

const APART := 2               # so many stars at least between two new things
const FEW := 12                # below so many stars Build shows only the next projects, not all of them

static var look := 0.0

static func knows(id: String) -> bool: return Game.full or id in Game.w.get("known", [])
static func goal(kind: String) -> bool: return not GOALS.has(kind) or knows(GOALS[kind])

## For what is there but locked: how many stars it needs, and how many there are.
static func needs(id: String) -> String:
	var most: int = STEPS[id].stars
	var have := Economy.stars()
	return Game.t("Opens with 1 star. You have %d.") % have if most == 1 else Game.t("Opens with %d stars. You have %d.") % [most, have]

## The line of STEPS, with what differs from city to city.
static func step(id: String) -> Dictionary:
	if id == "service" and CityService.exists():
		var q := CityService.info()
		return {"stars": STEPS[id].stars, "icon": q.icon, "name": q.name, "text": q.text, "dock": "projects", "tab": "projects"}
	if id == "lab": return {"stars": STEPS[id].stars, "icon": "spec_" + Game.city, "name": Specialist.info().name, "text": "Goes out to find items for the town hall.", "dock": "projects", "tab": "projects"}
	return STEPS[id]

## Does the player have it already?
static func used(id: String) -> bool:
	var any := func(f: Callable) -> bool: return Game.w.cities.values().any(f)
	match id:
		"guide": return any.call(func(q): return not q.get("guides", {}).is_empty())
		"festa": return Game.w.festa > 0
		"projects": return any.call(func(q): return q.get("projects", {}).keys().any(func(p): return p != "bus"))
		"line": return any.call(func(q): return not q.get("lines", {}).is_empty())
		"transit": return any.call(func(q): return q.get("projects", {}).has("bus") or q.get("transit", {}).keys().any(func(t): return int(q.transit[t]) > int(Economy.starts_open(t))))
		"interest": return any.call(func(q): return not q.get("fast", {}).is_empty() or not q.get("policies", {}).is_empty())
		"world": return Game.w.openAll or Game.w.cities.size() > 1
		"manager", "concierge": return int(Game.w.get(id, 0)) > 0
		"marketing": return not Game.w.get("marketing", {}).is_empty()
		"hotel", "service", "lab": return any.call(func(q): return int(q.get(id, 0)) > 0)
		"decor": return any.call(func(q): return not q.get("decor", {}).is_empty())
		"hall": return not Game.w.get("items", {}).is_empty() or any.call(func(q): return int(q.get("hall", 1)) > 1 or q.has("visitor") or not q.get("policies", {}).is_empty())
	return false

## Is there such a thing in the city on screen?
static func _here(id: String) -> bool: return Hotel.exists() if id == "hotel" else CityService.exists() if id == "service" else true

static func _learn(id: String) -> void:
	if id not in Game.w.known: Game.w.known.append(id)

## A save from before there was any of this: what it has reached or uses is known, without news about it.
static func settle() -> void:
	Game.w.known = []
	Game.w.unseen = []
	catch_up()

## After a jump on the developer page: what the stars are enough for is known without news about each.
static func catch_up() -> void:
	for id in STEPS: if used(id) or Economy.stars() >= STEPS[id].stars: _learn(id)

## For checking and for developers.
static func everything() -> void:
	for id in STEPS: _learn(id)

static func tick(dt: float) -> void:
	look -= dt
	if look > 0: return
	look = 0.2
	if Game.w.known.size() == STEPS.size(): return
	var stars := Economy.stars()
	for id in STEPS:
		if id in Game.w.known: continue
		if used(id): _learn(id)
		elif stars >= STEPS[id].stars and _here(id):
			if not step(id).has("name"): _learn(id)
			else:
				_learn(id)
				Game.w.unseen.append(id)
				Game.discovered.emit(id)

# ---- what is new ----
static func unseen() -> Array: return Game.w.get("unseen", [])
static func is_new(id: String) -> bool: return id in unseen()
## Something new behind this button of the bar, or on this page of Build?
static func new_at(where: String, name: String) -> bool: return unseen().any(func(id): return step(id).get(where, "") == name)
static func saw(id: String) -> void: Game.w.unseen.erase(id)
