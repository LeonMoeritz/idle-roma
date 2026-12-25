class_name CityRule extends Object
## What is special about each city, so that none of them is run like the one before.
## Rome: a stop at an open square makes people happy. Paris: the evening pays best. Cairo: at midday nobody wants to stand in line.
## Kyoto: it should be quiet. Bad Gastein: every season has its favourite sight. Hong Kong: the show of lights in the evening.

const TEXTS := {
	"rome": ["temple", "Street life", "The Trevi Fountain and the Spanish Steps make guests happier."],
	"paris": ["moon", "City of Light", "Guests spend 35% more from 18:00, 15% less before noon."],
	"cairo": ["sun", "Midday heat", "11:00 to 16:00: waiting is twice as bad."],
	"kyoto": ["spring", "Quiet, please", "Guests are happiest while the town is at most 60% full."],
	"hongkong": ["lamp", "Symphony of Lights", "19:00 to 22:00: the towers shine, more guests come and spend 40% more."],
	"gastein": ["winter", "Four seasons", "Each season's favourite sight draws more guests, who pay 50% more."],
}
const SQUARES := ["trevi", "steps"]
const STREET := 0.06         # what a square adds to a rating
const HEAT := [11.0, 16.0]
const CALM := 0.6            # share of the town that may be full
const QUIET := 0.1
const NOISE := 0.3           # what a completely full town takes away
const SHOW := [19.0, 22.0]    # Hong Kong: when the towers shine
const FAVOURITES := ["stollen", "steg", "therme", "ski"]     # spring, summer, autumn, winter

static func id() -> String: return Game.city

static func mood(t: Tourism.Tourist) -> float:
	match id():
		"rome": return STREET if t.done.any(func(q): return q in SQUARES) else 0.0
		"kyoto":
			var full := float(Game.tourism.all.size()) / maxi(1, Game.tourism.city_cap())
			return QUIET if full <= CALM else lerpf(QUIET, -NOISE * CityService.guard("kyoto"), minf(1.0, (full - CALM) / (1.0 - CALM)))
	return 0.0

static func hot() -> bool: return id() == "cairo" and Game.hour() >= HEAT[0] and Game.hour() < HEAT[1]

static func favourite() -> String: return FAVOURITES[int(Game.year) % 4] if id() == "gastein" else ""

static func show() -> bool: return id() == "hongkong" and Game.hour() >= SHOW[0] and Game.hour() < SHOW[1]

static func spend(site: String) -> float:
	if show(): return 1.4
	if id() == "paris": return 1.35 if Game.hour() >= 18.0 else 0.85 if Game.hour() >= 6.0 and Game.hour() < 12.0 else 1.0
	return 1.5 if site == favourite() else 1.0

static func pull(site: String) -> float: return 1.6 if site == favourite() else 1.3 if show() else 1.0
