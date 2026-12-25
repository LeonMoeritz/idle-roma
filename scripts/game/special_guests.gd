class_name SpecialGuests extends Object
## How attractive a city is, and who comes because of that. Every decoration that is up (Gems.list()) makes it more attractive, up to 100, and so do some items (items.gd).
## The more attractive, the likelier somebody who arrives is a special guest: one who travels alone, looks special
## (scripts/costumes.gd) and pays far more for everything. They are ordinary tourists of tourism.gd in all other ways.

const KINDS := {"king": "A king", "tycoon": "A tycoon", "star": "A film star", "astronaut": "An astronaut"}
const SPENDS := 5.0             # times as much as others
const FEW := 0.005              # share of the arrivals in a city without any decoration ...
const MANY := 0.06              # ... and in one that has them all

static var always := -1.0       # for pictures: this share instead

static var wanted := false      # from the developer page: the next one who arrives

static func attractiveness() -> int:
	return clampi(Gems.list().reduce(func(sum, q): return sum + (int(q.points) if Gems.is_up(q.id) else 0), 0) + roundi(Items.sum("attract")), 0, 100)

static func chance(points := attractiveness()) -> float: return always if always >= 0 else lerpf(FEW, MANY, points / 100.0) * TownHall.effect("guests")

## The same as text: "0.5%".
static func share(points := attractiveness()) -> String: return ("%.1f%%" % (chance(points) * 100)).replace(".", "," if Game.lang == "de" else ".")

## "" for nearly everybody. With a concierge one comes at least every few minutes.
static func draw() -> String:
	if not wanted and always < 0 and not Discovery.knows("decor"): return ""
	if not wanted and randf() >= chance() and not Concierge.due(): return ""
	wanted = false
	Concierge.since = 0.0
	return KINDS.keys().pick_random()

static func in_town() -> Array: return Game.tourism.all.filter(func(t): return t.guest != "")
