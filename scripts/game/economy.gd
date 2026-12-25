class_name Economy extends Object
## All the maths of the game: levels, prices, income, stars, and everything that can be bought.
## The state itself is in Game: Game.s is the city on screen, Game.w the whole save.

# ---- stars: every city earns them, they open other cities and raise the income there ----
## A sight earns its stars at these levels: none when it opens, five at the top.
const STAR_LEVELS := [10, 25, 50, 100, 200]

static func stars_of(level: int) -> int: return STAR_LEVELS.bsearch(level, false)

static func stars_in(c: String) -> int:
	var q := Game.saved(c)
	if q.is_empty(): return 0
	var n := 0
	for id in Game.meta(c).order: n += stars_of(int(q.levels.get(id, 0)))
	return n

static func stars() -> int:
	var n := 0
	for c in Game.cities: n += stars_in(c)
	return n

static func is_open_city(c: String) -> bool: return Game.w.openAll or Game.w.cities.has(c) or stars() >= Game.meta(c).stars

static func fame(c := Game.city) -> float: return 1 + Game.world.starBonus * (stars() - stars_in(c))

# ---- who would like to come ----
## How strong the stream of people is who set out for the city. Only its stars count; transport carries them (Tourism.rate)
## and makes room for them (Tourism.city_cap). How many would like to be in town at once is Tourism.wanted().
## The public interest the player sees is how happy the guests are, see happiness.gd.
const BASE_INTEREST := 35.0
const STAR_INTEREST := 3.0

static func transit_mult(_c := Game.city) -> float: return 1.0   # transport brings real tourist streams now (tourism.gd)

static func pull(c := Game.city) -> float: return BASE_INTEREST + stars_in(c) * STAR_INTEREST

# ---- levels of a sight ----
static func lv(id: String) -> int: return int(Game.s.levels.get(id, 0))

static func stage_of(level: int) -> int: return Game.world.stageLevels.bsearch(level, false)   # how many of them are reached

static func stage(id: String) -> int: return stage_of(lv(id))

static func site_stars(id: String) -> int: return stars_of(lv(id))

static func next_star(level: int) -> int:
	for v in STAR_LEVELS:
		if v > level: return v
	return 0

static func next_look(level: int) -> int:
	for v in Game.data.stageLevels:
		if v > level: return int(v)
	return (int(level / Game.data.lateStep) + 1) * int(Game.data.lateStep)

# ---- what a sight earns ----
static func level_mult(level: int) -> float:
	var m := 1.0
	for i in Game.world.stageLevels.size():
		if level >= Game.world.stageLevels[i]: m *= Game.world.stageMult[i]
	return m * pow(2, maxi(0, floori((level - 100) / Game.world.lateStep)))

static func city_mult() -> float:
	var m := fame() * transit_mult()
	for p in Game.data.city.projects:
		if Game.s.projects.has(p.id): m *= p.mult
	return m * (Game.data.festa.mult if Game.w.festa > 0 else 1.0)

static func payout(id: String, level := -1) -> float:
	var l := lv(id) if level < 0 else level
	return Game.site(id).income * l * level_mult(l) * city_mult() * Game.busy()

static func tour_time(id: String) -> float: return Game.site(id).time / (2.0 if Game.s.guides.has(id) and not is_fountain(id) and not sells(id) else 1.0)

static func rate(id: String) -> float: return payout(id) / tour_time(id) if lv(id) and Game.is_open(id) else 0.0

static func per_sec() -> float:      # the sum of all rates; what they have in common is worked out only once
	var t := 0.0
	for id in Game.sites:
		var l := lv(id)
		if l and Game.is_open(id): t += Game.site(id).income * l * level_mult(l) / tour_time(id)
	return t * city_mult() * Game.busy()

## What a city earns in a day of the game: the one on screen as counted, the others worked out, as if somebody were there.
static func per_day(c := Game.city) -> float:
	return Game.tourism.per_day() if c == Game.city else income_in(c) * efficiency(c) * float(Game.world.day.seconds)

## Per second, worked out.
static func income_in(c: String) -> float:
	var q := Game.saved(c)
	if q.is_empty(): return 0
	var m := fame(c) * transit_mult(c)
	for p in Game.meta(c).projects:
		if q.get("projects", {}).has(p.id): m *= p.mult
	var t := 0.0
	for id in Game.meta(c).order:
		var l := int(q.levels.get(id, 0))
		var x: Dictionary = Game.meta(c).sites[id]
		if l: t += x.income * l * level_mult(l) * m * Game.day_share(x) / (x.time / (2.0 if q.get("guides", {}).has(id) and not is_fountain(id) and not sells(id) else 1.0))
	return t

static func efficiency(c := Game.city) -> float:
	return float(Game.saved(c).get("stats", {}).get("eff", 0.75))

static func waiting_in(c: String) -> float:
	if not Game.w.cities.has(c) or c == Game.city: return 0
	return income_in(c) * efficiency(c) * (Gems.worth(Game.now() - float(Game.w.cities[c].last)) + Marketing.extra(c))

# ---- money ----
static func spend(c: float) -> bool:
	if Game.s.coins < c * (1 - 1e-9): return false
	Game.s.coins = maxf(0.0, Game.s.coins - c); return true

static func earn(c: float) -> void:
	Game.s.coins += c
	Game.s.total += c

## A tourist pays for a visit.
static func take(id: String, c: float) -> void:
	if is_fountain(id):
		Game.tossed.emit(id, c)
		if not Game.s.guides.has(id):
			Game.s.pots[id] = minf(pot_cap(id), pot(id) + c)
			return
	earn(c); Game.paid.emit(id, c)

# ---- what can be bought for a sight ----
## What the next level of a waiting line costs, compared with the first upgrades of its sight.
const LINE_COSTS := [12.0, 90.0, 900.0, 12000.0, 200000.0]

static func cost(id: String, n := 1) -> float:
	var g: float = Game.site(id).growth
	return Game.site(id).cost * pow(g, lv(id) - 1) * (pow(g, n) - 1) / (g - 1)

static func can_buy(id: String) -> int:
	var g: float = Game.site(id).growth; var c: float = Game.site(id).cost * pow(g, lv(id) - 1)
	return maxi(0, floori(log(Game.s.coins * (g - 1) / c + 1) / log(g) + 1e-9))

static func amount(id: String, mode: String) -> int:
	return maxi(1, can_buy(id)) if mode == "max" else int(mode)

static func upgrade(id: String, mode: String) -> bool:
	var n := amount(id, mode); var before := stage(id)
	if not lv(id) or not spend(cost(id, n)): return false
	Game.s.levels[id] = lv(id) + n; Game.upgraded.emit(id)
	if stage(id) > before: Game.stage_reached.emit(id)
	return true

static func unlock(id: String) -> bool:
	if lv(id) or not spend(Game.site(id).unlock): return false
	Game.s.levels[id] = 1; Game.unlocked.emit(id); return true

static func hire(id: String) -> bool:
	if Game.s.guides.has(id) or not lv(id) or not spend(Game.site(id).guide): return false
	Game.s.guides[id] = 1; Game.hired.emit(id); return true

static func line_cost(id: String) -> float: return Game.site(id).cost * LINE_COSTS[mini(Game.tourism.line_level(id), LINE_COSTS.size() - 1)]

static func upgrade_line(id: String) -> bool:
	var l := Game.tourism.line_level(id)
	if not lv(id) or not has_queue(id) or l >= Tourism.LINE_MAX or not spend(line_cost(id)): return false
	Game.s.lines[id] = l + 1
	Game.lined.emit(id)
	return true

## A second ticket desk: twice as many tickets, once the line has got to level DESK_FROM.
const DESK_FROM := 3
const DESK_COST := 300000.0          # compared with the first upgrades of its sight, like LINE_COSTS
static func has_desk(id: String) -> bool: return Game.s.get("desks", {}).has(id)
static func desk_cost(id: String) -> float: return Game.site(id).cost * DESK_COST
static func second_desk(id: String) -> bool:
	if has_desk(id) or not has_queue(id) or Game.tourism.line_level(id) < DESK_FROM or not spend(desk_cost(id)): return false
	Game.s.desks[id] = 1
	Game.lined.emit(id)
	return true

## A fast lane, paid with hearts: some guests pay more and walk past the line. Every further one in the city costs more.
const FAST_COST := 100
## Only where there is a way past the line to the entrance (tools/queues.py).
static func can_fast(id: String) -> bool: return Game.site(id).has("fast")
static func has_fast(id: String) -> bool: return Game.s.get("fast", {}).has(id)
static func fast_cost() -> int: return FAST_COST * (1 + Game.s.fast.size())
static func fast_lane(id: String) -> bool:
	if has_fast(id) or not lv(id) or not can_fast(id) or not Happiness.pay(fast_cost()): return false
	Game.s.fast[id] = 1
	Game.lined.emit(id)
	return true

# ---- sights that work differently ----
## Fountains: no queue, visitors toss coins in. The coins wait in the water until you collect them,
## or until a keeper is hired who collects them for you. The water holds this many seconds of coins.
const FOUNTAINS := ["trevi"]
const POT_SECONDS := 600.0
## Attractions with no waiting line (visitors walk straight in).
const NO_QUEUE := ["trevi", "steps"]
## Here the one you hire is no guide: he sells roses to the visitors, one gem each.
const SELLERS := ["steps"]

static func is_fountain(id: String) -> bool: return id in FOUNTAINS

static func pot(id: String) -> float: return float(Game.s.get("pots", {}).get(id, 0.0))

static func pot_cap(id: String) -> float: return payout(id) / tour_time(id) * POT_SECONDS

static func collect(id: String) -> float:
	var c := pot(id)
	if c <= 0: return 0.0
	Game.s.pots[id] = 0.0
	earn(c)
	Game.collected.emit(id, c)
	return c

static func has_queue(id: String) -> bool: return id not in NO_QUEUE

static func sells(id: String) -> bool: return id in SELLERS

static func sell_rose() -> void:
	Game.w.gems += 1
	Game.rose_sold.emit()

# ---- city projects ----
static func project(id: String) -> Dictionary:
	for p in Game.data.city.projects:
		if p.id == id: return p
	return {}

static func has_project(id: String) -> bool: return Game.s.projects.has(id)

static func build(id: String) -> bool:
	if Game.s.projects.has(id) or not spend(project(id).cost): return false
	Game.s.projects[id] = 1; Game.built.emit(id); return true

# ---- parking garage, station and airport ----
const HUB_MAX := 5                  # opening the station, the airport or the bus service gives the first star, like the hotel
const OPEN_MAX := 6                 # the car park and the waterfall are there from the start: open, then five stars
## What the stars after the first cost, by kind. Opening costs the first of the "costs" in the data.
const HUB_STAR_COSTS := {"train": [300000.0, 20000000.0, 1500000000.0, 150000000000.0], "plane": [20000000.0, 1500000000.0, 120000000000.0, 10000000000000.0]}
const PARKING_STAR_COSTS := [1500.0, 25000.0, 600000.0, 20000000.0, 900000000.0]   # parking starts open at level 1

static func transit_list() -> Array:
	var out: Array = Game.data.get("transit", []).duplicate()
	var rank := {"falls": -1, "parking": 0, "train": 1, "plane": 2}
	out.sort_custom(func(a, b): return int(rank.get(a.kind, 9)) < int(rank.get(b.kind, 9)))
	return out

static func transit_info(id: String) -> Dictionary:
	for t in transit_list():
		if t.id == id: return t
	return {}

## Station and airport: 0 = not built, then their stars, 1 to 5. Car park and waterfall: 1 = open without a star, 6 = five stars.
static func transit_level(id: String) -> int: return int(Game.s.transit.get(id, 0))

static func starts_open(id: String) -> bool: return id in ["parking", "falls"]

static func transit_max(id: String) -> int: return OPEN_MAX if starts_open(id) else HUB_MAX

static func transit_stars(id: String) -> int: return maxi(0, transit_level(id) - 1) if starts_open(id) else transit_level(id)

## Which of the models it has: 0 = the empty site, 1 = without a star (never seen of station and airport), 6 = five stars.
static func transit_look(id: String) -> int:
	var l := transit_level(id)
	return l if l == 0 or starts_open(id) else l + 1

static func can_improve_transit(id: String) -> bool: return transit_level(id) < transit_max(id) and Game.coins >= transit_cost(id)

static func transit_cost(id: String) -> float:
	var l := transit_level(id)
	if id == "parking":
		return 0.0 if l < 1 else PARKING_STAR_COSTS[clampi(l - 1, 0, PARKING_STAR_COSTS.size() - 1)]
	var t := transit_info(id)
	if l < 1 or not HUB_STAR_COSTS.has(t.kind): return t.costs[mini(l, OPEN_MAX - 1)]
	return HUB_STAR_COSTS[t.kind][mini(l, HUB_MAX - 1) - 1]

static func build_transit(id: String) -> bool:
	if transit_level(id) >= transit_max(id) or not spend(transit_cost(id)): return false
	Game.s.transit[id] = transit_level(id) + 1
	Game.transit_built.emit(id)
	return true

# ---- the bus service ----
## A project in the data and in the save, where its number is that of its stars, 1 to 5. In the game it stands with the transport.
const BUS_STAR_COSTS := [300000.0, 20000000.0, 1200000000.0, 100000000000.0]      # after the first
const BUS_SEATS := [9, 12, 16, 20, 24]      # in each bus, per star (more would not get through the doors within Buses.HOLD)

static func bus_level() -> int: return int(Game.s.projects.get("bus", 0))

static func bus_seats(level := -1) -> int: return BUS_SEATS[clampi((bus_level() if level < 0 else level) - 1, 0, BUS_SEATS.size() - 1)]

static func bus_cost() -> float:
	var l := bus_level()
	return project("bus").cost if l < 1 else BUS_STAR_COSTS[mini(l, BUS_STAR_COSTS.size()) - 1]

static func can_improve_bus() -> bool: return bus_level() < HUB_MAX and Game.coins >= bus_cost()

static func improve_bus() -> bool:
	if bus_level() >= HUB_MAX or not spend(bus_cost()): return false
	Game.s.projects["bus"] = bus_level() + 1
	Game.built.emit("bus")
	return true

# ---- parties and famous guests ----
static func start_festa() -> bool:
	if Game.gems < Game.data.festa.gems or Game.w.festa + Game.data.festa.seconds > Game.data.festa.max + 1: return false
	Game.w.gems -= Game.data.festa.gems
	Game.w.festa += Game.data.festa.seconds
	Game.festa_started.emit()
	return true

static func vip_reward() -> float:
	var c := maxf(15, income_in(Game.city) * efficiency() * 50)   # so many seconds of what the city really earns
	earn(c)
	Game.w.gems += 3
	Game.s.vips += 1
	return c
