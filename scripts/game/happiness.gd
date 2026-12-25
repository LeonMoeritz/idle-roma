class_name Happiness extends Object
## How happy the tourists are, and what comes of it. Everybody who goes home leaves a rating between 0 and 1: long waits,
## sights that were too full and sights they never got to see pull it down. The running average of these ratings is the public
## interest of the city. The happier they are, the more they spend and the more likely they leave a heart.
## Hearts pay for the policies of the city (policies.gd) and for fast lanes (economy.gd).

const START := 0.6           # before anybody has rated a city
const SLOW := 30.0           # so many ratings until the average has mostly followed
const SPEND := [0.5, 1.15]   # what a tourist pays at a rating of 0 and of 1, compared with the price
const EASY := 8.0            # seconds in line at one sight that nobody minds
const HARD := 55.0           # and so many more until the wait could not be worse
const WAIT := 0.5            # what each of these takes away at most
const SKIP := 0.08           # for every sight that was too full ...
const SKIPS := 0.3           # ... but no more than this
const UNSEEN := 0.3
const HEART := 0.25          # nobody below this rating leaves a heart ...
const MOST := 0.25           # ... and after a perfect day this share of them does
const CURVE := 1.5           # above 1: a middling day brings few hearts, a good one many

static func mood() -> float: return clampf(float(Game.s.get("mood", START)), 0.0, 1.0)

static func wait_loss(t: Tourism.Tourist) -> float:
	var each := t.waits / maxi(1, t.lines)
	return minf(WAIT, WAIT * maxf(0.0, each - EASY) / HARD * Policies.effect("wait") * t.heat() * CityService.guard("paris") * CityService.guard("hongkong"))

static func skip_loss(t: Tourism.Tourist) -> float: return minf(SKIPS, SKIP * t.full)

## What they missed of all they had in mind. Nobody expects more sights than are open.
static func unseen_loss(t: Tourism.Tourist) -> float:
	var hoped := mini(t.wants, maxi(1, Game.tourism.opened().size()))
	return UNSEEN * CityService.guard("gastein") * (1.0 - minf(1.0, float(t.done.size()) / hoped))

## How they feel so far: what they have not seen yet does not count.
static func so_far(t: Tourism.Tourist) -> float: return clampf(1.0 - wait_loss(t) - skip_loss(t) + extra(t), 0.0, 1.0)

## What the city itself adds or takes away.
static func extra(t: Tourism.Tourist) -> float: return Policies.effect("mood", 0.0) + CityRule.mood(t) + Marketing.mood(t) + Archaeology.mood()

## How likely somebody with this rating leaves a heart.
static func chance(r: float) -> float: return MOST * pow(clampf(inverse_lerp(HEART, 1.0, r), 0.0, 1.0), CURVE)

## Somebody sets off home: their rating counts, once, and perhaps they leave hearts.
static func rate(t: Tourism.Tourist) -> void:
	if t.rated: return
	t.rated = true
	Marketing.count(t)
	var parts := {"wait": wait_loss(t), "skip": skip_loss(t), "unseen": unseen_loss(t), "extra": extra(t)}
	var r := clampf(1.0 - parts.wait - parts.skip - parts.unseen + parts.extra, 0.0, 1.0)
	Game.s.mood = lerpf(mood(), r, 1.0 / SLOW)
	var why: Dictionary = Game.s.stats.get_or_add("why", {})
	for k in parts: why[k] = lerpf(float(why.get(k, parts[k])), parts[k], 1.0 / SLOW)
	var likely := 0.0 if t.done.is_empty() else chance(r)      # (who has seen nothing has nothing to thank for)
	Game.s.stats.love = lerpf(float(Game.s.stats.get("love", likely)), likely, 1.0 / SLOW)
	if randf() >= likely: return
	var more := Policies.effect("hearts")
	var n := int(more) + (1 if randf() < fmod(more, 1.0) else 0)
	Game.s.hearts = hearts() + n
	Game.s.hearts_ever = int(Game.s.get("hearts_ever", 0)) + n
	Game.hearts_left.emit(t, n)

## What people pay compared with the price: half of it is what is said about the city, half how their own day goes.
static func spend(own := -1.0) -> float:
	var m := mood()
	return lerpf(SPEND[0], SPEND[1], m if own < 0 else (m + own) / 2)

## Hearts per minute to be expected: so many guests go home in a minute, and so many hearts each of them leaves on average.
## Worked out, not counted: hearts are few, and a count over the last minute would jump about. Below 0 before anybody went home.
static func per_minute() -> float:
	if not int(Game.s.stats.get("left", 0)): return -1.0
	var each := float(Game.s.stats.get("love", chance(mood())))
	return 60.0 * Game.tourism.in_city() / maxf(1.0, Game.tourism.avg_stay()) * each * Policies.effect("hearts")

static func hearts() -> int: return int(Game.s.get("hearts", 0))

static func pay(n: int) -> bool:
	if hearts() < n: return false
	Game.s.hearts = hearts() - n
	return true
