class_name CityService extends Object
## The one city service of each city: Rome restores its old stones, Paris catches pickpockets, Cairo looks after people in the
## heat, Kyoto watches over fire, Bad Gastein brings people down from the mountain, Berlin sweeps up
## after its long nights.
## The station helps all the time (guard). Now and then something happens at a sight, more often the harder the city is run,
## and the player chooses between a few gems and good business. Whoever does not look misses that reward, never more.
## Rome has no such calls: its workshop only makes guests spend more (care).
## Nothing happens without a station or while away.
## Saved per city: Game.s.service = level, Game.s.helped = how often the crew was out. What is going on right now is not saved.

const MAX := 3
const GEMS := 60                       # for the last level; the others cost money, see "service" in data/prices.json
const REWARD := [1, 2, 3]              # gems for helping, by level
const RUSH := [60.0, 90.0, 120.0]      # or so many seconds in which guests at that sight pay double
const EVERY := [150.0, 260.0]          # seconds between two calls
const PATIENCE := 90.0                 # seconds until it sorts itself out
const ALONE := 25.0                    # at the highest level the crew sets off by itself after this
const GUARD := [0.2, 0.35, 0.5]        # how much of a trouble the station takes away
const CARE := [1.04, 1.07, 1.1]        # Rome: what well-kept sights bring

const ALL := {
	"rome": {"icon": "restore", "name": "Restorers' workshop", "text": "Restorers look after the old stones.",
		"fact": ["cash", "Guests spend"]},
	"paris": {"icon": "police", "name": "Police station", "text": "Keeps pickpockets out of the lines.",
		"fact": ["clock", "Waiting stress"],
		"call": "A pickpocket is about at %s.", "help": "Bring the wallets back", "rush": "A chase as a show"},
	"cairo": {"icon": "medic", "name": "Clinic", "text": "Medics help guests in the heat.",
		"fact": ["sun", "Heat stress"],
		"call": "Somebody feels faint in the heat at %s.", "help": "Look after everybody", "rush": "Cold drinks for all"},
	"kyoto": {"icon": "fire", "name": "Fire brigade", "text": "Guards the wooden temples.",
		"fact": ["person", "Crowd stress"],
		"call": "Incense is smouldering at %s.", "help": "Put it out quietly", "rush": "Show the old fire drill"},
	"shanghai": {"icon": "fire", "name": "Fire station", "text": "Gets guests out of stuck lifts.",
		"fact": ["clock", "Waiting stress"],
		"call": "A lift is stuck at %s.", "help": "Get everybody out", "rush": "Sell tickets for the view"},
	"gastein": {"icon": "rescue", "name": "Mountain rescue", "text": "Brings lost hikers down safely.",
		"fact": ["temple", "Missed sights"],
		"call": "Somebody is stuck on the way to %s.", "help": "Bring them down safely", "rush": "Let the dog say hello"},
	"berlin": {"icon": "broom", "name": "Street sweepers", "text": "Sweep up after long nights.",
		"fact": ["moon", "Morning grumps"],
		"call": "Confetti everywhere at %s.", "help": "Sweep it up", "rush": "Let the party go on"},
}

## What is going on: {site, t = seconds since the call, state = "open" or "sent", choice = "help" or "rush"}, or empty.
static var job := {}
static var next := 40.0
static var rush := {}                  # {site, t = seconds left}

static func info() -> Dictionary: return ALL.get(Game.city, {})
static func exists() -> bool: return Game.data.has("service")
static func calls() -> bool: return info().has("call")      # does its crew go out?
static func level() -> int: return int(Game.s.get("service", 0)) if exists() else 0

static func for_gems() -> bool: return level() == MAX - 1      # is the next level paid with gems?
static func cost() -> float: return GEMS if for_gems() else Game.prices.service[mini(level(), MAX - 2)]

static func begin() -> void:
	job = {}
	rush = {}
	next = 40.0

# ---- the station ----
static func can_buy() -> bool:
	return level() < MAX and (Game.gems if for_gems() else Game.coins) >= cost()

## So many levels the player could buy, once the station stands.
static func steps() -> int:
	if not level() or level() >= MAX: return 0
	if for_gems(): return int(can_buy())
	var n := Economy.steps(Game.prices.service.slice(level()), Game.coins)
	return n + int(level() + n == MAX - 1 and Game.gems >= GEMS)

static func improve() -> bool:
	if not exists() or level() >= MAX: return false
	if not (Gems.pay(GEMS) if for_gems() else Economy.spend(cost())): return false
	Game.s.service = level() + 1
	if level() == 1: next = minf(next, 25.0)      # the first call soon, to see what it is about
	Game.service_built.emit()
	return true

## How much smaller a trouble is thanks to the station, 1 = as big as ever. Every city has one of its own.
static func guard(city: String) -> float: return 1.0 - GUARD[level() - 1] if level() and Game.city == city else 1.0
static func care() -> float: return 1.0 + (CARE[level() - 1] - 1.0) * TownHall.effect("service") if level() and Game.city == "rome" else 1.0

## The same for the menus, as a change: of what guests spend in Rome, of the trouble elsewhere. "fact" in ALL has its picture and name.
static func eases(l: int) -> float: return CARE[l - 1] - 1.0 if Game.city == "rome" else -GUARD[l - 1]

# ---- calls ----
## How hard the city is run just now, 0 to 1: this is what makes calls more frequent.
static func strain() -> float:
	var T := Game.tourism
	var full := clampf(float(T.in_city()) / maxi(1, T.city_cap()), 0, 1)
	match Game.city:
		"paris":
			var open := T.opened()
			var sum := 0.0
			for id in open: sum += minf(1.0, float(T.queue_len(id)) / maxi(1, T.max_queue(id)))
			return clampf(1.5 * sum / maxi(1, open.size()), 0, 1)
		"cairo": return 1.0 if CityRule.hot() else 0.1
		"berlin": return 1.0 if Game.hour() >= CityRule.NIGHT[0] or Game.hour() < CityRule.MORNING[1] else 0.4
		"gastein": return 1.0 if int(Game.year) % 4 == 3 else 0.5
	return full

## Where it happens: at the sight where it is worst.
static func _where() -> String:
	var T := Game.tourism
	var best := ""
	var most := 0.0
	for id in T.opened():
		if not Economy.has_queue(id): continue      # an open square needs no help
		var x := 0.3 + randf() * 0.7
		if Game.city in ["paris", "cairo"]: x *= 1.0 + T.queue_len(id)
		else: x *= 1.0 + T.inside(id)
		if id in ["ski", "steg"]: x *= 2.0
		if x > most:
			most = x
			best = id
	return best

static func tick(dt: float) -> void:
	if not rush.is_empty():
		rush.t -= dt
		if rush.t <= 0: rush = {}
	if not level() or not calls(): return
	if job.is_empty():
		next -= dt * lerpf(0.6, 1.4, strain())
		if next <= 0: happen()
		return
	job.t += dt
	if job.state == "open":
		if level() == MAX and job.t > ALONE: choose("help")
		elif job.t > PATIENCE: _over()
	elif job.t > 240.0: solve()       # the crew is stuck somewhere: they get there on foot

static func happen(site := "") -> void:
	if not calls(): return
	var id := site if site else _where()
	next = 10.0
	if id == "": return
	job = {"site": id, "t": 0.0, "state": "open", "choice": ""}
	Game.service_called.emit()

static func _over() -> void:
	job = {}
	next = randf_range(EVERY[0], EVERY[1])
	Game.service_called.emit()

static func choose(what: String) -> void:
	if job.is_empty() or job.state != "open": return
	job.choice = what
	job.state = "sent"
	job.t = 0.0
	Game.service_called.emit()

static func reward() -> int: return roundi(REWARD[maxi(1, level()) - 1] * TownHall.effect("service"))
static func rush_time() -> float: return RUSH[maxi(1, level()) - 1]

## The crew has done its work.
static func solve() -> void:
	if job.is_empty(): return
	var done := job
	if done.choice == "rush": rush = {"site": done.site, "t": rush_time()}
	else: Game.w.gems += reward()
	Game.s.helped = int(Game.s.get("helped", 0)) + 1
	_over()
	Game.service_done.emit(done.site, done.choice)

## What guests pay at a sight where the crew has just put on a show.
static func boost(site: String) -> float: return 2.0 if rush.get("site", "") == site else 1.0
