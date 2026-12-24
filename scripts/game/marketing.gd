class_name Marketing extends Object
## The marketing manager, the second of the staff: hired and promoted with gems, but there is only one, who works in one city at a time.
## Sending them elsewhere is free. In the city on screen one sight is on their poster: more guests want to go there. Who has seen it goes
## home happier, who found it full goes home disappointed, so it is worth choosing one that has room.
## The city they are left in earns more while the player is away.
## Saved: Game.w.marketing = {level, city, since = when they came there}, and per city Game.s.poster = the sight,
## Game.s.ads = how many went home since then, saw it, found it full.

const COSTS := [50, 150, 350]          # gems for levels 1 to 3
const PULL := [1.8, 2.4, 3.0]          # how much more the sight on the poster attracts, see Tourism.attraction
const AWAY := [0.2, 0.35, 0.5]         # so much more a city earns while away
const SEEN := 0.06                     # what the sight adds to a rating ...
const MISSED := 0.12                   # ... and what it takes away if there was no room

static func _job() -> Dictionary: return Game.w.get("marketing", {})
static func level() -> int: return clampi(int(_job().get("level", 0)), 0, COSTS.size())
static func city() -> String: return str(_job().get("city", "")) if level() else ""
static func here() -> bool: return city() == Game.city

static func can_promote() -> bool: return level() < COSTS.size() and Game.gems >= COSTS[level()]

## The first level hires them, and they begin in the city on screen.
static func promote() -> bool:
	if level() >= COSTS.size() or not Gems.pay(COSTS[level()]): return false
	if not level(): Game.w.marketing = {"level": 0, "city": Game.city, "since": Game.now()}
	Game.w.marketing.level = level() + 1
	return true

## Off to another city. What the one they leave has earned through them so far is paid out there.
static func send(c: String) -> bool:
	if not level() or c == city() or not Game.w.cities.has(c): return false
	var from := city()
	if from != Game.city and Game.w.cities.has(from):
		var coins := Economy.income_in(from) * Economy.efficiency(from) * extra(from)
		Game.w.cities[from].coins += coins
		Game.w.cities[from].total += coins
	Game.w.marketing.city = c
	Game.w.marketing.since = Game.now()
	return true

# ---- the poster ----
## The sight on it in the city on screen, or "".
static func poster() -> String:
	var id := str(Game.s.get("poster", "")) if here() else ""
	return id if id and Economy.lv(id) else ""

static func show(id: String) -> void:
	if not here() or not Economy.lv(id) or id == Game.s.get("poster", ""): return
	Game.s.poster = id
	Game.s.ads = {"home": 0, "seen": 0, "missed": 0}

## Somebody goes home: did they see it, or was there no room? Counted from the day the sight went on the poster.
static func count(t: Tourism.Tourist) -> void:
	var id := poster()
	if id == "" or not Game.s.has("ads"): return
	Game.s.ads.home += 1
	if id in t.done: Game.s.ads.seen += 1
	elif t.let_down: Game.s.ads.missed += 1

## [share who saw it, share who found it full], or [] while too few have gone home to tell.
static func result() -> Array:
	var q: Dictionary = Game.s.get("ads", {})
	return [q.seen / float(q.home), q.missed / float(q.home)] if poster() and q.get("home", 0) >= 10 else []

static func pull(id: String) -> float: return PULL[level() - 1] if id == poster() else 1.0

## What the poster does to the rating of a guest.
static func mood(t: Tourism.Tourist) -> float:
	var id := poster()
	if id == "": return 0.0
	return SEEN if id in t.done else -MISSED if t.let_down else 0.0

# ---- while away ----
static func away(c: String) -> float: return AWAY[level() - 1] if city() == c else 0.0

## So many seconds of full income are to be added in this city, on top of Gems.worth(). Only the time they were there counts.
static func extra(c: String) -> float:
	if away(c) == 0: return 0.0
	return Gems.worth(maxf(0.0, Game.now() - maxf(float(Game.saved(c).get("last", Game.now())), float(_job().get("since", 0.0))))) * away(c)
