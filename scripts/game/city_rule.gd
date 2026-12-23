class_name CityRule extends Object
## What is special about each city, so that none of them is run like the one before.
## Rome: a stop at an open square makes people happy. Paris: the evening pays best. Cairo: at midday nobody wants to stand in line.
## Kyoto: it should be quiet. Bad Gastein: every season has its favourite sight.

const TEXTS := {
	"rome": ["temple", "Street life", "Whoever stops at the Trevi Fountain or the Spanish Steps goes home happier."],
	"paris": ["moon", "City of Light", "From 18:00 on guests spend 35% more, before noon 15% less."],
	"cairo": ["sun", "Midday heat", "From 11:00 to 16:00 waiting in line is twice as bad. Shade helps."],
	"kyoto": ["spring", "Quiet, please", "Guests are happiest while the town is at most 60% full. A crowded town spoils the mood."],
	"gastein": ["winter", "Four seasons", "Every season has a favourite sight. It draws more guests, and they pay 50% more there."],
}
const SQUARES := ["trevi", "steps"]
const STREET := 0.06         # what a square adds to a rating
const HEAT := [11.0, 16.0]
const CALM := 0.6            # share of the town that may be full
const QUIET := 0.1
const NOISE := 0.3           # what a completely full town takes away
const FAVOURITES := ["hirt", "steg", "therme", "ski"]     # spring, summer, autumn, winter

static func id() -> String: return Game.files()

static func mood(t: Tourism.Tourist) -> float:
	match id():
		"rome": return STREET if t.done.any(func(q): return q in SQUARES) else 0.0
		"kyoto":
			var full := float(Game.tourism.all.size()) / maxi(1, Game.tourism.city_cap())
			return QUIET if full <= CALM else lerpf(QUIET, -NOISE * CityService.guard("kyoto"), minf(1.0, (full - CALM) / (1.0 - CALM)))
	return 0.0

static func hot() -> bool: return id() == "cairo" and Game.hour() >= HEAT[0] and Game.hour() < HEAT[1]

static func favourite() -> String: return FAVOURITES[int(Game.year) % 4] if id() == "gastein" else ""

static func spend(site: String) -> float:
	if id() == "paris": return 1.35 if Game.hour() >= 18.0 else 0.85 if Game.hour() >= 6.0 and Game.hour() < 12.0 else 1.0
	return 1.5 if site == favourite() else 1.0

static func pull(site: String) -> float: return 1.6 if site == favourite() else 1.0
