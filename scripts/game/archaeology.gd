class_name Archaeology extends Object
## The archaeologist, the fourth of the staff: hired and promoted with gems. There is one dig at a time, in the city where it was begun.
## It goes on by the clock of the device, also while the game is closed. The longer it takes, the better the finds.
## Every city has six finds, each belongs to one of its sights. One that is new makes its sight famous for a day of the game: more guests
## want to go there, and they pay more. One the city has already goes to another museum, for a few gems. A whole collection makes the
## guests of that city happier for good.
## Saved: Game.w.archaeologist = level, Game.w.dig = {city, find, from, until}; per city finds = {id: how many}, famous = {site, t = seconds left}.
## What will be found is drawn at the start and saved with the dig, so that nobody can try again and again.

const COSTS := [60, 180, 380]          # gems for levels 1 to 3
const HOURS := [1, 4, 8]
const CHANCES := [[0.85, 0.15, 0.0], [0.45, 0.45, 0.1], [0.15, 0.5, 0.35]]      # common, rare, treasure, for each of HOURS
const NOSE := [0.3, 0.55, 0.8]         # how often they go straight for what is still missing, by level
const AGAIN := [2, 4, 8]               # gems for what the city has already
const RARE := ["Common", "Rare", "Treasure"]
const FAMOUS := 720.0                  # seconds, a day of the game, counted only while the player is there
const PULL := 1.5
const SPEND := 1.5
const WHOLE := 0.05                    # what the whole collection adds to every rating
const PRIZE := 50                      # and gems, once

## icon = icons/find_<icon>.svg, rare = 0 to 2. A new city needs six, their German names go in data/de.json.
const FINDS := {
	"rome": [
		{"id": "denarius", "site": "trevi", "rare": 0, "icon": "coin", "name": "Silver denarius"},
		{"id": "lamp", "site": "forum", "rare": 0, "icon": "pot", "name": "Clay oil lamp"},
		{"id": "dice", "site": "circus", "rare": 0, "icon": "tool", "name": "Gambler's dice"},
		{"id": "hand", "site": "pantheon", "rare": 1, "icon": "figure", "name": "Marble hand"},
		{"id": "helmet", "site": "colosseum", "rare": 1, "icon": "helmet", "name": "Gladiator's helmet"},
		{"id": "eagle", "site": "castel", "rare": 2, "icon": "bird", "name": "Golden eagle of a legion"}],
	"paris": [
		{"id": "coin", "site": "dame", "rare": 0, "icon": "coin", "name": "Coin from Roman Lutetia"},
		{"id": "sign", "site": "arc", "rare": 0, "icon": "paper", "name": "Old street map"},
		{"id": "rivet", "site": "eiffel", "rare": 0, "icon": "tool", "name": "Rivet of the tower"},
		{"id": "gargoyle", "site": "dame", "rare": 1, "icon": "figure", "name": "Lost gargoyle"},
		{"id": "poster", "site": "moulin", "rare": 1, "icon": "paper", "name": "First cabaret poster"},
		{"id": "crown", "site": "louvre", "rare": 2, "icon": "crown", "name": "Crown of a queen"}],
	"cairo": [
		{"id": "scarab", "site": "khan", "rare": 0, "icon": "crystal", "name": "Blue scarab"},
		{"id": "jar", "site": "citadel", "rare": 0, "icon": "pot", "name": "Painted jar"},
		{"id": "papyrus", "site": "sphinx", "rare": 0, "icon": "paper", "name": "Piece of papyrus"},
		{"id": "cat", "site": "sphinx", "rare": 1, "icon": "figure", "name": "Bronze cat"},
		{"id": "chisel", "site": "giza", "rare": 1, "icon": "tool", "name": "Chisel of a pyramid builder"},
		{"id": "mask", "site": "simbel", "rare": 2, "icon": "mask", "name": "Golden mask"}],
	"kyoto": [
		{"id": "bowl", "site": "zen", "rare": 0, "icon": "pot", "name": "Tea bowl"},
		{"id": "fox", "site": "inari", "rare": 0, "icon": "figure", "name": "Little stone fox"},
		{"id": "mon", "site": "castle", "rare": 0, "icon": "coin", "name": "Coin with a square hole"},
		{"id": "scroll", "site": "pagoda", "rare": 1, "icon": "paper", "name": "Painted scroll"},
		{"id": "kabuto", "site": "castle", "rare": 1, "icon": "helmet", "name": "Samurai helmet"},
		{"id": "phoenix", "site": "kinkaku", "rare": 2, "icon": "bird", "name": "Golden phoenix"}],
	"gastein": [
		{"id": "jug", "site": "therme", "rare": 0, "icon": "pot", "name": "Jug of a spa guest"},
		{"id": "ski", "site": "ski", "rare": 0, "icon": "tool", "name": "Buckle of an old ski"},
		{"id": "token", "site": "stollen", "rare": 0, "icon": "coin", "name": "Miner's token"},
		{"id": "crystal", "site": "steg", "rare": 1, "icon": "crystal", "name": "Rock crystal"},
		{"id": "cap", "site": "stollen", "rare": 1, "icon": "helmet", "name": "Miner's helmet"},
		{"id": "nugget", "site": "stollen", "rare": 2, "icon": "nugget", "name": "Nugget of Gastein gold"}],
	"berlin": [
		{"id": "groschen", "site": "tor", "rare": 0, "icon": "coin", "name": "Prussian penny"},
		{"id": "stein", "site": "berlinerdom", "rare": 0, "icon": "pot", "name": "Old beer mug"},
		{"id": "flyer", "site": "fernsehturm", "rare": 0, "icon": "paper", "name": "Flyer of a lost club"},
		{"id": "chisel", "site": "gallery", "rare": 1, "icon": "tool", "name": "Hammer of a wall pecker"},
		{"id": "pickelhaube", "site": "reichstag", "rare": 1, "icon": "helmet", "name": "Spiked helmet"},
		{"id": "crown", "site": "berlinerdom", "rare": 2, "icon": "crown", "name": "Crown of a king"}],
	"hongkong": [
		{"id": "token", "site": "wheel", "rare": 0, "icon": "coin", "name": "Token of the old ferry"},
		{"id": "teapot", "site": "temple", "rare": 0, "icon": "pot", "name": "Jar for tea leaves"},
		{"id": "poster", "site": "monster", "rare": 0, "icon": "paper", "name": "Old film poster"},
		{"id": "jade", "site": "peak", "rare": 1, "icon": "crystal", "name": "Piece of rare jade"},
		{"id": "chart", "site": "wheel", "rare": 1, "icon": "paper", "name": "Sea chart of a captain"},
		{"id": "ingot", "site": "buddha", "rare": 2, "icon": "nugget", "name": "Gold of a merchant"}],
}

## What the last dig has brought, for the panel: {city, find, new, whole}, or empty.
static var last := {}

static func level() -> int: return clampi(int(Game.w.get("archaeologist", 0)), 0, COSTS.size())
static func can_promote() -> bool: return level() < COSTS.size() and Game.gems >= COSTS[level()]
static func promote() -> bool:
	if level() >= COSTS.size() or not Gems.pay(COSTS[level()]): return false
	Game.w.archaeologist = level() + 1
	return true

# ---- the collection ----
static func finds(c := Game.city) -> Array: return FINDS.get(c, [])
static func find(c: String, id: String) -> Dictionary:
	for q in finds(c): if q.id == id: return q
	return {}
static func has(id: String, c := Game.city) -> bool: return Game.saved(c).get("finds", {}).has(id)
static func whole(c := Game.city) -> bool: return not finds(c).is_empty() and finds(c).all(func(q): return has(q.id, c))
static func mood() -> float: return WHOLE if whole() else 0.0

# ---- digging ----
static func dig() -> Dictionary: return Game.w.get("dig", {})
static func busy() -> bool: return not dig().is_empty()
static func left() -> float: return clampf(float(dig().until) - Game.now(), 0.0, float(dig().until) - float(dig().from)) if busy() else 0.0      # (somebody may set the clock back)
static func ready() -> bool: return busy() and left() <= 0
static func idle() -> bool: return level() > 0 and not busy() and not finds().is_empty()

static func start(i: int) -> bool:
	if not idle(): return false
	last = {}
	Game.w.dig = {"city": Game.city, "find": _draw(i).id, "from": Game.now(), "until": Game.now() + HOURS[i] * 3600.0}
	Game.save()
	return true

## Back without a find.
static func call_off() -> void: Game.w.erase("dig")

static func _draw(i: int) -> Dictionary:
	var missing := finds().filter(func(q): return not has(q.id) and CHANCES[i][q.rare] > 0)
	var list: Array = missing if missing and randf() < NOSE[level() - 1] else finds()
	# how rare it is comes first, among those there are to choose from
	var sum := 0.0
	var kinds := [0, 1, 2].filter(func(r): return CHANCES[i][r] > 0 and list.any(func(q): return q.rare == r))
	for r in kinds: sum += CHANCES[i][r]
	var x := randf() * sum
	for r in kinds:
		x -= CHANCES[i][r]
		if x <= 0 or r == kinds[-1]: return list.filter(func(q): return q.rare == r).pick_random()
	return list.pick_random()

## The sight that a find belongs to, or the first one that is open.
static func site_of(c: String, q: Dictionary) -> String:
	var open: Dictionary = Game.saved(c).get("levels", {})
	return q.site if int(open.get(q.site, 0)) > 0 else Game.meta(c).order[0]

## They are back: what have they got? From any city.
static func collect() -> bool:
	if not ready(): return false
	var c: String = dig().city
	var q := find(c, dig().find)
	Game.w.erase("dig")
	if q.is_empty() or Game.saved(c).is_empty(): return false
	var s := Game.saved(c)
	var fresh := not has(q.id, c)
	var had := whole(c)
	s.get_or_add("finds", {})[q.id] = int(s.finds.get(q.id, 0)) + 1
	if fresh: s.famous = {"site": site_of(c, q), "t": FAMOUS}
	else: Game.w.gems += AGAIN[q.rare]
	var now_whole := whole(c) and not had
	if now_whole: Game.w.gems += PRIZE
	last = {"city": c, "find": q, "new": fresh, "whole": now_whole}
	Game.save()
	Game.found.emit(c, q)
	return true

# ---- a famous sight ----
static func famous() -> String: return str(Game.s.get("famous", {}).get("site", ""))
static func pull(id: String) -> float: return PULL if id == famous() else 1.0
static func spend(id: String) -> float: return SPEND if id == famous() else 1.0

static func tick(dt: float) -> void:
	if famous() == "": return
	Game.s.famous.t -= dt
	if Game.s.famous.t <= 0: Game.s.erase("famous")
