class_name Policies extends Object
## City policies: bought and improved with hearts, up to three of them in force at once. Each has a price of its own, so
## which ones are best depends on the city. Changing them costs nothing.
## Saved per city: Game.s.policies = level by name, Game.s.active = the names of those in force.

const MAX := 3
const COSTS := [50, 400, 2500]         # hearts for levels 1 to 3
const SLOTS := [0, 8, 16]               # stars in the city for the first, second and third place

## good: what gets better with each level; bad: the price of it, always the same. Factors, except "mood", which is added.
const ALL := {
	"slow": {"icon": "summer", "name": "Slow travel", "text": "Fewer guests, but they take their time and spend more.",
		"good": {"spend": [1.05, 1.1, 1.15]}, "bad": {"room": 0.65}},
	"tours": {"icon": "guide", "name": "Group tickets", "text": "Tickets sell faster, but crowds spoil the mood.",
		"good": {"desk": [1.2, 1.3, 1.4]}, "bad": {"mood": -0.16}},
	"night": {"icon": "moon", "name": "Night life", "text": "Guests spend more from 18:00 on and less before noon.",
		"good": {"evening": [1.4, 1.6, 1.8]}, "bad": {"morning": 0.8}},
	"water": {"icon": "falls", "name": "Free water and shade", "text": "Happier guests who no longer mind the heat, but tickets bring a little less.",
		"good": {"mood": [0.1, 0.14, 0.18]}, "bad": {"spend": 0.94}},
	"shops": {"icon": "gelato", "name": "Souvenir shops", "text": "Guests spend more with every sight they have seen, but each visit takes longer.",
		"good": {"seen": [0.12, 0.18, 0.24]}, "bad": {"visit": 1.15}},
	"luxury": {"icon": "gem", "name": "Luxury tickets", "text": "Higher prices, but every minute in line annoys twice as much.",
		"good": {"spend": [1.2, 1.3, 1.4]}, "bad": {"wait": 2.0}},
	"music": {"icon": "festa", "name": "Free concerts", "text": "Happy guests leave more hearts, but the city earns a little less.",
		"good": {"hearts": [1.5, 2.0, 2.5]}, "bad": {"spend": 0.9}},
}

static func level(id: String) -> int: return int(Game.s.get("policies", {}).get(id, 0))
static func active() -> Array: return Game.s.get("active", [])
static func is_on(id: String) -> bool: return id in active()

static func slots() -> int:
	var stars := Economy.stars_in(Game.city)
	return SLOTS.filter(func(n): return stars >= n).size()

## All policies in force together: a factor, or a sum if it starts at 0.
static func effect(what: String, start := 1.0) -> float:
	var x := start
	for id in active():
		var p: Dictionary = ALL.get(id, {})
		if p.is_empty(): continue
		for v in [p.bad.get(what), p.good[what][clampi(level(id), 1, MAX) - 1] if p.good.has(what) else null]:
			if v != null: x = x + v if start == 0.0 else x * v
	return x

## What the hour of the day does to spending.
static func hour_effect(h: float) -> float: return effect("evening") if h >= 18.0 else effect("morning") if h >= 6.0 and h < 12.0 else 1.0

static func cost(id: String) -> int: return COSTS[mini(level(id), MAX - 1)]

## The next level. A new policy comes into force at once if there is a free place.
static func improve(id: String) -> bool:
	if level(id) >= MAX or not Happiness.pay(cost(id)): return false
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
