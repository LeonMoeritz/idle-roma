class_name Hotel extends Object
## The hotel of the city: a project under Build with one to five stars. Its beds are all the room there is for the night: only its
## guests stay in town until the next day, pay for their room and see more sights in the morning. Without a hotel everybody goes home.
## What stands where is in Game.data.hotel, shaped like a sight: Haus Hirt in Bad Gastein, in the other cities a house of
## tools/hotels.py (data/<city>_hotel.json). When they go to bed and get up: scripts/tourism.gd.
## Saved per city: Game.s.hotel = its stars, 0 = not built yet.

const MAX := 5
const BEDS := [0, 8, 14, 22, 32, 45]

static func exists() -> bool: return not Game.data.get("hotel", {}).is_empty()
static func id() -> String: return Game.data.hotel.id if exists() else ""
static func level() -> int: return clampi(int(Game.s.get("hotel", 0)), 0, MAX) if exists() else 0
static func beds(l := level()) -> int: return roundi(BEDS[l] * TownHall.effect("beds"))
static func cost() -> float: return Game.prices.hotel[mini(level(), MAX - 1)]
static func can_improve() -> bool: return exists() and level() < MAX and Game.coins >= cost()
static func steps() -> int: return Economy.steps(Game.prices.hotel.slice(level(), MAX), Game.coins) if exists() else 0      # so many stars there is money for

static func improve() -> bool:
	if not exists() or level() >= MAX or not Economy.spend(cost()): return false
	Game.s.hotel = level() + 1
	Game.hotel_built.emit()
	return true

## What a night costs: by its stars, and like a ticket more in a city that has more to offer.
static func price(l := level()) -> float: return Game.prices.night[l - 1] * Economy.city_mult() * TownHall.effect("night") if l > 0 else 0.0
