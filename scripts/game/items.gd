class_name Items extends Object
## The items of the town halls (town_hall.gd): things that the specialists bring home (specialist.gd) and special people who are hired.
## Everything about them is in data/items.json, kept by hand: city = where it is found (people: where they like to be), rare = 0 to 4,
## gives = {effect: change}, and "only" = those of the effects that count just for sights with the tag "on" (see "tags" there).
## An item belongs to the player, not to a city: it works in the city whose town hall it stands in, and can be moved at any time.
## The same item works once in a city; who has two of them can use it in two cities, or sell one for gems.
## Saved: Game.w.items = {id: how many}, and per city Game.s.items = [those in its town hall].

const RARE := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const WORTH := [1, 2, 4, 8, 15]            # gems for one there is too many of

## What an item can change: picture, name, and whether less of it is better. All of them are shares (0.05 = 5 % more), except SUMS.
const EFFECTS := {
	"spend": ["cash", "Guests spend"], "evening": ["moon", "Income from 18:00"], "morning": ["sun", "Income before noon"], "seen": ["cash", "Per sight seen"],
	"desk": ["ticket", "Ticket speed"], "cap": ["temple", "Room at sights"], "room": ["person", "Room in town"], "visit": ["clock", "Length of visits", true], "wait": ["clock", "Waiting stress", true],
	"mood": ["smile", "Mood"], "hearts": ["heart", "Hearts"], "pull": ["marketing", "Rush to it"], "arrive": ["bag", "Arrivals"], "attract": ["crown", "Attractiveness"], "guests": ["bag", "Special guests"],
	"beds": ["bed", "Beds"], "night": ["cash", "Per night"], "away": ["manager", "Income while away"], "cost": ["up", "Price of upgrades", true], "gems": ["gem", "Gems a day"],
	"search": ["dig", "Search time", true], "luck": ["star", "Rare finds"], "talent": ["star", "Rare visitors"], "service": ["medic", "City service"],
	"heat": ["sun", "Heat stress", true], "crowd": ["person", "Crowd stress", true], "grumpy": ["moon", "Morning grumps", true],
}
const SUMS := ["mood", "seen", "attract", "gems"]      # added, not multiplied
const JUST := {"heat": "cairo", "crowd": "kyoto", "grumpy": "berlin"}      # these troubles exist in one city only
const LEAST := 0.25                        # no factor gets smaller than this, whatever stands in the town hall

static var book := {}                      # data/items.json
static var all := {}                       # id -> item, in the order of the file
static var _sums := {}                     # city -> {effect: {tag, or "" for everywhere: change}}

static func _static_init() -> void:
	book = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for q in book.items:
		q.rare = int(q.rare)
		all[q.id] = q

static func item(id: String) -> Dictionary: return all.get(id, {})
static func is_person(id: String) -> bool: return item(id).get("kind", "") == "person"
static func name_of(id: String) -> String: return item(id).name[1 if Game.lang == "de" else 0]
static func text_of(id: String) -> String: return item(id).text[1 if Game.lang == "de" else 0]
static func things_of(c: String) -> Array: return book.items.filter(func(q): return q.get("city", "") == c and not q.has("kind"))
static func people() -> Array: return book.items.filter(func(q): return q.has("kind"))

# ---- what the player has ----
static func owned(id: String) -> int: return int(Game.w.get("items", {}).get(id, 0))
static func has(id: String) -> bool: return owned(id) > 0
static func placed(c := Game.city) -> Array: return Game.saved(c).get("items", [])
static func in_cities(id: String) -> Array: return Game.w.cities.keys().filter(func(c): return Game.cities.has(c) and id in placed(c))
## How many stand in no town hall.
static func spare(id: String) -> int: return owned(id) - in_cities(id).size()

static func give(id: String) -> void: Game.w.get_or_add("items", {})[id] = owned(id) + 1

static func can_sell(id: String) -> bool: return owned(id) > 1 and spare(id) > 0
static func sell(id: String) -> bool:
	if not can_sell(id): return false
	Game.w.items[id] = owned(id) - 1
	Game.w.gems += WORTH[item(id).rare]
	Game.items_changed.emit()
	return true

# ---- in and out of the town hall ----
static func places_left(c := Game.city) -> int: return TownHall.item_places(c) - placed(c).size()

static func can_place(id: String) -> bool: return places_left() > 0 and spare(id) > 0 and id not in placed()
static func place(id: String) -> bool:
	if not can_place(id): return false
	Game.s.items.append(id)
	_changed()
	return true

static func take_out(id: String, c := Game.city) -> bool:
	if id not in placed(c): return false
	if c == Game.city: Game.s.items.erase(id)
	else: _take_from_afar(id, c)
	_changed()
	return true

## Straight from the town hall of another city into this one, if there is room.
static func fetch(id: String) -> bool:
	var from := in_cities(id).filter(func(c): return c != Game.city)
	if from.is_empty() or places_left() <= 0 or id in placed(): return false
	take_out(id, from[0])
	return place(id)

static func _changed() -> void:
	_sums.clear()
	Game.save()
	Game.items_changed.emit()

## A city nobody looks at earns by what was measured there last (Economy.efficiency). So what it has earned with the item so far is paid
## out there, and what was measured is brought down to what is left.
static func _take_from_afar(id: String, c: String) -> void:
	var q := Game.saved(c)
	var coins := Economy.waiting_in(c)
	q.coins += coins
	q.total += coins
	q.last = Game.now()
	var before := _income(c)
	q.items.erase(id)
	_sums.clear()
	var x := _income(c) / before
	if q.get("stats", {}).has("eff"): q.stats.eff = float(q.stats.eff) * x
	if q.get("stats", {}).get("hours") is Array: q.stats.hours = q.stats.hours.map(func(h): return float(h) * x)

## Roughly how much more a city earns with what stands in its town hall, 1 = no more.
static func _income(c: String) -> float:
	var x := 0.0
	var many := 0
	for id in Game.meta(c).order:
		if int(Game.saved(c).get("levels", {}).get(id, 0)) <= 0: continue
		many += 1
		x += _f("spend", id, c) * _f("cap", id, c) * sqrt(_f("desk", id, c) / _f("visit", id, c)) * (1.0 + 0.3 * sum("evening", "", c) + 0.2 * sum("morning", "", c) + sum("mood", "", c))
	return maxf(LEAST, x / many) if many else 1.0
static func _f(what: String, site: String, c: String) -> float: return maxf(LEAST, 1.0 + sum(what, site, c))

# ---- what they do ----
static func tags(site: String) -> Array: return book.tags.get(site, [])

## All items and complete sets in the town hall of this city together. With a sight: also what counts only for sights of its kind.
static func sum(what: String, site := "", c := Game.city) -> float:
	var q = _sums.get(c)
	if q == null: q = _add_up(c)
	var each = q.get(what)
	if each == null: return 0.0
	var x: float = each.get("", 0.0)
	if site: for t in tags(site): x += each.get(t, 0.0)
	return x

static func forget() -> void: _sums.clear()

static func _add_up(c: String) -> Dictionary:
	var out := {}
	for q in placed(c).map(item) + sets_in(c):
		for k in q.get("gives", {}):
			if JUST.get(k, c) != c: continue
			var each: Dictionary = out.get_or_add(k, {})
			var on: String = q.on if k in q.get("only", []) else ""
			each[on] = float(each.get(on, 0.0)) + float(q.gives[k])
	_sums[c] = out
	return out

static func sets_in(c := Game.city) -> Array:
	var here := placed(c)
	return [] if here.size() < 3 else book.sets.filter(func(q): return q.items.all(func(id): return id in here))
static func sets_of(id: String) -> Array: return book.sets.filter(func(q): return id in q.items)

## The sights of a city that have this tag.
static func sights_with(tag: String, c := Game.city) -> Array: return Game.meta(c).order.filter(func(id): return tag in tags(id))
## Does this effect of the item do anything in this city?
static func works(q: Dictionary, k: String, c := Game.city) -> bool: return JUST.get(k, c) == c and (k not in q.get("only", []) or not sights_with(q.on, c).is_empty())
## Is it a change for the better?
static func is_good(k: String, x: float) -> bool: return (x < 0) == (EFFECTS[k].size() > 2)
