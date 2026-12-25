class_name Goals extends Object
## What there is to reach in a city, and the gems for it. Which goals are claimed is saved in Game.s.quests.

## Goals every city has besides its own. They are counted from EXTRA on in the save, so new ones go to the end.
const EXTRA := 1000
const MORE_GOALS := [
	{"text": "Upgrade a waiting line", "kind": "lines", "want": 1, "gems": 5}, {"text": "Welcome 200 visitors", "kind": "visits", "want": 200, "gems": 5},
	{"text": "Earn 5 stars in this city", "kind": "city_stars", "want": 5, "gems": 8}, {"text": "Improve transport 5 times", "kind": "transport", "want": 5, "gems": 8},
	{"text": "Have 80 tourists in town at once", "kind": "crowd", "want": 80, "gems": 8}, {"text": "Welcome 1,500 visitors", "kind": "visits", "want": 1500, "gems": 10},
	{"text": "Upgrade waiting lines 8 times", "kind": "lines", "want": 8, "gems": 10}, {"text": "Bring one waiting line to its top level", "kind": "line", "want": 5, "gems": 12},
	{"text": "Earn 12 stars in this city", "kind": "city_stars", "want": 12, "gems": 15}, {"text": "Have 150 tourists in town at once", "kind": "crowd", "want": 150, "gems": 15},
	{"text": "Welcome 6,000 visitors", "kind": "visits", "want": 6000, "gems": 20}, {"text": "Improve transport 12 times", "kind": "transport", "want": 12, "gems": 20},
	{"text": "Finish every city project", "kind": "projects", "want": 0, "gems": 25}, {"text": "Earn 18 stars in this city", "kind": "city_stars", "want": 18, "gems": 30},
	{"text": "Welcome 25,000 visitors", "kind": "visits", "want": 25000, "gems": 40}, {"text": "Raise every attraction to level 100", "kind": "all", "level": 100, "want": 1, "gems": 50},
	{"text": "Raise every attraction to level 150", "kind": "all", "level": 150, "want": 1, "gems": 80}, {"text": "Welcome 100,000 visitors", "kind": "visits", "want": 100000, "gems": 100},
	{"text": "Reach a public interest of 75%", "kind": "interest", "want": 75, "gems": 10}, {"text": "Open a second ticket desk", "kind": "desks", "want": 1, "gems": 12},
	{"text": "Open 2 fast lanes", "kind": "fast", "want": 2, "gems": 20}, {"text": "Bring a policy to level 3", "kind": "policy", "want": 3, "gems": 30},
	{"text": "Open the station of the city service", "kind": "service", "want": 1, "gems": 10}, {"text": "Let the crew help 10 times", "kind": "helped", "want": 10, "gems": 20},
	{"text": "Open the hotel", "kind": "hotel", "want": 1, "gems": 8}, {"text": "Let 100 guests stay the night", "kind": "nights", "want": 100, "gems": 15},
	{"text": "Give the hotel 5 stars", "kind": "hotel", "want": 5, "gems": 40},
	{"text": "Build a house for the specialist", "kind": "lab", "want": 1, "gems": 8}, {"text": "Put 2 items in the town hall", "kind": "items", "want": 2, "gems": 8},
	{"text": "Bring the town hall to level 3", "kind": "hall", "want": 3, "gems": 15}, {"text": "Find 6 items of this city", "kind": "finds", "want": 6, "gems": 20},
	{"text": "Bring the town hall to level 5", "kind": "hall", "want": 5, "gems": 40}]

static func goal(i: int) -> Dictionary: return MORE_GOALS[i - EXTRA] if i >= EXTRA else Game.data.city.goals[i]

## Can this goal be reached here? In Rome no crew goes out to help, and a new city may have no hotel yet.
static func possible(i: int) -> bool: return CityService.calls() if goal(i).kind == "helped" else Hotel.exists() if goal(i).kind in ["hotel", "nights"] else true

## Whoever claimed one before it was gone keeps it, so it still counts.
static func total() -> int:
	return Game.data.city.goals.size() + range(EXTRA, EXTRA + MORE_GOALS.size()).filter(func(i): return possible(i) or Game.s.quests.has(str(i))).size()

static func count(q: Dictionary) -> Array:
	var have := 0
	match q.kind:
		"level": have = Economy.lv(q.id)
		"open": have = 1 if Economy.lv(q.id) else 0
		"best": have = Game.sites.filter(func(id): return Economy.lv(id) >= q.level).size()
		"projects": return [Game.s.projects.keys().filter(func(id): return id != "bus").size(), int(q.want) if q.want else Game.data.city.projects.filter(func(p): return p.id != "bus").size()]      # (0: all this city has; the buses count as transport)
		"project": have = 1 if Game.s.projects.has(q.id) else 0
		"guides": have = Game.s.guides.size()
		"vips": have = int(Game.s.vips)
		"stars": have = Economy.transit_stars(q.id)
		"city_stars": have = Economy.stars_in(Game.city)
		"visits": have = int(Game.s.stats.total_visits)
		"crowd": have = int(Game.s.stats.peak)
		"transport":
			have = Economy.bus_level()
			for id in Game.s.transit: have += Economy.transit_stars(id)
		"lines": for id in Game.s.lines: have += int(Game.s.lines[id])
		"line": for id in Game.s.lines: have = maxi(have, int(Game.s.lines[id]))
		"interest": have = roundi(Happiness.mood() * 100)
		"service": have = CityService.level()
		"hotel": have = Hotel.level()
		"lab": have = Specialist.level()
		"hall": have = TownHall.level()
		"items": have = Items.placed().size()
		"finds": have = Items.things_of(Game.city).filter(func(q): return Items.has(q.id)).size()
		"nights": have = int(Game.s.stats.get("nights", 0))
		"helped": have = int(Game.s.get("helped", 0))
		"desks": have = Game.s.desks.size()
		"fast": have = Game.s.fast.size()
		"policy": for id in Game.s.policies: have = maxi(have, int(Game.s.policies[id]))
		"all": have = 1 if Game.sites.all(func(id): return Economy.lv(id) >= q.level) else 0
	return [have, int(q.want)]

## The next three goals of the city not yet claimed, among those about things the player knows (discovery.gd), and one of those every city has (more once the others are done).
static func open() -> Array:
	var out := []
	var all: Array = range(Game.data.city.goals.size()) + range(EXTRA, EXTRA + MORE_GOALS.size())
	for i in all:
		if out.size() >= (4 if i >= EXTRA else 3): continue
		if Game.s.quests.has(str(i)) or not possible(i) or not Discovery.goal(goal(i).kind): continue
		var c := count(goal(i))
		out.append({"i": i, "q": goal(i), "have": mini(c[0], c[1]), "want": c[1], "done": c[0] >= c[1]})
	return out

static func ready() -> Array: return open().filter(func(o): return o.done)

## All that are reached, also those that only come up because others are claimed.
static func claim_all() -> int:
	var n := 0
	while ready(): n += ready().reduce(func(sum, o): return sum + claim(o.i), 0)
	return n

static func claim(i: int) -> int:
	var q := goal(i)
	var c := count(q)
	if Game.s.quests.has(str(i)) or c[0] < c[1]: return 0
	Game.s.quests[str(i)] = 1
	Game.w.gems += int(q.gems)
	Game.claimed.emit(i)
	return int(q.gems)
