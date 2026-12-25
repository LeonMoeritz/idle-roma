class_name Gems extends Object
## What gems are good for besides the Festa. They count in every city, so they never buy money directly.
## The town manager makes the time away pay better, in all cities and for good: Game.w.manager = level.
## Decorations belong to one city: Game.s.decor = {id: 1 put up, 0 put away}. What they look like is in scripts/decor.gd.
## Those that are up make the city more attractive (points, 100 in all), and that brings special guests: special_guests.gd.

const COSTS := [40, 120, 300]          # for levels 1 to 3 of the manager
const RATES := [0.15, 0.2, 0.3]        # what a city earns while away, compared with an open one; without a manager see "offline" in data/world.json
const HOURS := [9, 10, 12]             # and for how long

const DECOR := [
	{"id": "flowers", "cost": 30, "points": 5, "icon": "spring", "name": "Hanging baskets", "text": "Flowers on the street lamps."},
	{"id": "banners", "cost": 60, "points": 8, "icon": "banner", "name": "Banners", "text": "The colours of the city on the street lamps."},
	{"id": "clocks", "cost": 90, "points": 12, "icon": "clock", "name": "Street clocks", "text": "Fine old clocks at the roadside. They tell the time of the city."},
	{"id": "gold", "cost": 150, "points": 20, "icon": "goldcar", "name": "Golden car", "text": "There is only one of it. Can you find it in the traffic?"},
	{"id": "fireworks", "cost": 200, "points": 25, "icon": "festa", "name": "Fireworks", "text": "Every evening from 21:00 to 23:00."},
	{"id": "statue", "cost": 300, "points": 30, "icon": "statue", "name": "Golden statue", "text": "%s in gold, on a pedestal of marble."},
]
const STATUES := {"rome": "The she-wolf", "paris": "The proud rooster", "cairo": "The cat of the pharaohs", "kyoto": "The fox of the shrines", "gastein": "The ibex", "berlin": "The Berlin bear", "shanghai": "The golden dragon"}

static func text(q: Dictionary) -> String: return Game.t(q.text) % Game.t(STATUES[Game.city]) if q.id == "statue" else Game.t(q.text)

static func pay(n: int) -> bool:
	if Game.gems < n: return false
	Game.gems -= n
	return true

# ---- the town manager ----
static func level() -> int: return clampi(int(Game.w.get("manager", 0)), 0, COSTS.size())
static func rate(l := level()) -> float: return RATES[l - 1] if l else float(Game.world.offline.rate)
static func hours(l := level()) -> int: return HOURS[l - 1] if l else int(Game.world.offline.hours)
## So many seconds of full income is a time away worth.
static func worth(seconds: float) -> float: return minf(seconds, hours() * 3600.0) * rate()

static func can_promote() -> bool: return level() < COSTS.size() and Game.gems >= COSTS[level()]

static func promote() -> bool:
	if level() >= COSTS.size() or not pay(COSTS[level()]): return false
	Game.w.manager = level() + 1
	return true

# ---- decorations ----
static func decor(id: String) -> Dictionary: return DECOR[DECOR.find_custom(func(q): return q.id == id)]
static func has(id: String) -> bool: return Game.s.get("decor", {}).has(id)
static func is_up(id: String) -> bool: return int(Game.s.get("decor", {}).get(id, 0)) == 1

static func buy(id: String) -> bool:
	if has(id) or not pay(int(decor(id).cost)): return false
	Game.s.decor[id] = 1
	Game.decorated.emit(id)
	return true

## Put it away or up again, as often as one likes.
static func switch(id: String) -> bool:
	if not has(id): return false
	Game.s.decor[id] = 0 if is_up(id) else 1
	Game.decorated.emit(id)
	return true
