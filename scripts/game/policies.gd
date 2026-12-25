class_name Policies extends Object
## City policies: bought and improved with money, the last level with gems; as many in force at once as the town hall has places (town_hall.gd). Each has a price of its own, so
## which ones are best depends on the city. Changing them costs nothing.
## Saved per city: Game.s.policies = level by name, Game.s.active = the names of those in force.

const MAX := 3
const GEMS := 40                       # for the last level; the others cost money, see "policy" in data/prices.json

## good: what gets better with each level; bad: the price of it, always the same. Factors, except "mood", which is added.
const ALL := {
	"slow": {"icon": "summer", "name": "Slow travel",
		"good": {"spend": [1.05, 1.1, 1.15]}, "bad": {"room": 0.65}},
	"tours": {"icon": "guide", "name": "Group tickets",
		"good": {"desk": [1.2, 1.3, 1.4]}, "bad": {"mood": -0.16}},
	"night": {"icon": "moon", "name": "Night life",
		"good": {"evening": [1.4, 1.6, 1.8]}, "bad": {"morning": 0.8}},
	"water": {"icon": "falls", "name": "Free water and shade",
		"good": {"mood": [0.1, 0.14, 0.18]}, "bad": {"spend": 0.94}},
	"shops": {"icon": "gelato", "name": "Souvenir shops",
		"good": {"seen": [0.12, 0.18, 0.24]}, "bad": {"visit": 1.15}},
	"luxury": {"icon": "gem", "name": "Luxury tickets",
		"good": {"spend": [1.2, 1.3, 1.4]}, "bad": {"wait": 2.0}},
	"music": {"icon": "festa", "name": "Free concerts",
		"good": {"guests": [1.5, 2.0, 2.5]}, "bad": {"spend": 0.9}},
}

static func level(id: String) -> int: return int(Game.s.get("policies", {}).get(id, 0))
static func active() -> Array: return Game.s.get("active", [])
static func is_on(id: String) -> bool: return id in active()

static func slots() -> int: return TownHall.policy_places()

## All policies in force together: a factor, or a sum if it starts at 0. The items count as well: whoever wants to know asks TownHall.effect().
static func effect(what: String, start := 1.0) -> float:
	var x := start
	for id in active():
		var p: Dictionary = ALL.get(id, {})
		if p.is_empty(): continue
		for v in [p.bad.get(what), p.good[what][clampi(level(id), 1, MAX) - 1] if p.good.has(what) else null]:
			if v != null: x = x + v if start == 0.0 else x * v
	return x

static func for_gems(id: String) -> bool: return level(id) == MAX - 1      # is the next level paid with gems?
static func cost(id: String) -> float: return GEMS if for_gems(id) else Game.prices.policy[mini(level(id), MAX - 2)]
static func can_improve(id: String) -> bool: return level(id) < MAX and (Game.gems if for_gems(id) else Game.coins) >= cost(id)

## The next level. A new policy comes into force at once if there is a free place.
static func improve(id: String) -> bool:
	if level(id) >= MAX or not (Gems.pay(GEMS) if for_gems(id) else Economy.spend(cost(id))): return false
	Game.s.policies[id] = level(id) + 1
	if level(id) == 1 and active().size() < slots(): Game.s.active.append(id)
	Game.policy_changed.emit(id)
	return true

static func switch(id: String) -> bool:
	if is_on(id): Game.s.active.erase(id)
	elif level(id) and active().size() < slots(): Game.s.active.append(id)
	else: return false
	Game.policy_changed.emit(id)
	return true
