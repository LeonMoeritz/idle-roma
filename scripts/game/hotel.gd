class_name Hotel extends Object
## The hotel of the city: a project under Build with one to five stars. Its beds are all the room there is for the night: only its
## guests stay in town until the next day, pay for their room and see more sights in the morning. Without a hotel everybody goes home.
## What stands where is in Game.data.hotel, shaped like a sight: Haus Hirt in Bad Gastein, in the other cities a house of
## tools/hotels.py (data/<city>_hotel.json). When they go to bed and get up: scripts/tourism.gd.
## Saved per city: Game.s.hotel = its stars, 0 = not built yet.

const MAX := 5
const COSTS := [6000.0, 300000.0, 20000000.0, 1500000000.0, 80000000000.0]
const BEDS := [0, 8, 14, 22, 32, 45]
const NIGHT := 2.0           # a night in it costs so many tickets of an average sight ...
const BETTER := 0.2          # ... and so much more with every further star

static func exists() -> bool: return not Game.data.get("hotel", {}).is_empty()
static func id() -> String: return Game.data.hotel.id if exists() else ""
static func level() -> int: return clampi(int(Game.s.get("hotel", 0)), 0, MAX) if exists() else 0
static func beds(l := level()) -> int: return BEDS[l]
static func cost() -> float: return COSTS[mini(level(), MAX - 1)]
static func can_improve() -> bool: return exists() and level() < MAX and Game.coins >= cost()

static func improve() -> bool:
	if not exists() or level() >= MAX or not Economy.spend(cost()): return false
	Game.s.hotel = level() + 1
	Game.hotel_built.emit()
	return true

## What a night costs. It goes with the tickets of the city, so a bed is worth something at every stage of the game.
static func price(l := level()) -> float:
	var open := Game.sites.filter(func(q): return Economy.lv(q) > 0)
	if l < 1 or open.is_empty(): return 0.0
	return open.reduce(func(sum, q): return sum + Game.tourism.price(q), 0.0) / open.size() * NIGHT * (1.0 + BETTER * (l - 1))
