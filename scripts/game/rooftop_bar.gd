class_name RooftopBar extends RefCounted
## The rooftop bar of Rome, a decoration (Gems.ROME) tourists really go to. It opens late: whoever has done with the sights by then may
## have a drink up there before they go home or to bed, and leaves a share of what they have spent that day.
## The house and what stands on its roof: scripts/decor_rome.gd. The ways to its door: data/rome_bar.json (tools/rooftop.py).
## tourism.gd asks wants(), sends them here and calls run(); people.gd walks them up and down again.

const PLACE := "b:rooftop"         # its name in the list of ways
const OPENS := 19.0
const CLOSES := 2.0
const SHARE := 0.25                # of what they have spent that day
const GO := 0.8                    # so many of those who could go do so
const FAR := 120.0                 # seconds to walk there at most
const LIST := 20                   # so many may be up there or on the way: more than there are places, for the way is long
const STAY := [32.0, 58.0]         # seconds on the roof
const ORDER := 5.0                 # and after so many of them they pay
## Where they stand: x, z and which way they look, in the frame of the roof (_rooftop() in decor_rome.gd), then the corners on the way there from the stairs
const SPOTS := [
	[2.9, 2.2, -2.7, [[-0.2, -1.1], [-0.2, 0.9], [0.1, 1.95], [2.2, 2.05]]],
	[0.28, -0.05, PI / 2, [[-0.2, -1.1], [-0.25, -0.1]]],
	[0.28, 0.65, PI / 2, [[-0.2, -1.1], [-0.25, 0.6]]],
	[-0.3, -1.6, -PI / 2, [[-0.1, -1.95]]],
	[-1.32, -1.95, 1.2, [[-0.3, -2.35], [-1.2, -2.35]]],
	[-0.25, 2.0, -PI / 2, [[-0.2, -1.1], [-0.2, 0.9]]],
	[-1.2, 1.55, 1.0, [[-0.2, -1.1], [-0.4, 0.9]]],
	[-1.1, 0.15, 2.5, [[-0.2, -1.1], [-0.5, -0.4]]],
	[-1.05, -0.65, 0.3, [[-0.2, -1.1]]],
	[1.3, 2.42, 0.4, [[-0.2, -1.1], [-0.2, 0.9], [0.1, 1.95]]],
	[-1.45, 2.35, 0.0, [[-0.2, -1.1], [-0.4, 0.9], [-1.45, 1.4]]],
	[-1.9, -0.6, -1.7, [[-0.2, -1.1], [-1.0, -0.95]]]]

var took := 0                      # so many have been up there since the city was loaded ...
var earned := 0.0                  # ... and what they have left
var guests := {}                   # Tourist -> {spot: -1 until they are there, pays: seconds until then, out: on the way down}. From the moment they decide to come

static func on() -> bool: return not Game.data.get("bar", {}).is_empty() and Gems.is_up("rooftop")
static func is_open(h := Game.hour()) -> bool: return h >= OPENS or h < CLOSES
static func seconds(hours: float) -> float: return hours * float(Game.data.day.hour)

## Would they (one, or all of a group) like to go, and is there room for them?
func wants(t: Tourism.Tourist, those: Array) -> bool:
	if not on() or not is_open() or t.partied or t.done.is_empty() or those.size() > LIST - guests.size(): return false
	if those.all(func(m): return m.today() <= 0): return false
	var way: float = Game.tourism.way_time(t.here, PLACE)
	return way <= FAR and is_open(fposmod(Game.hour() + (way + STAY[0]) / seconds(1.0), 24.0)) and randf() < GO

func book(those: Array) -> void:
	for t: Tourism.Tourist in those:
		t.partied = true
		guests[t] = {"spot": -1, "pays": ORDER * randf_range(0.7, 1.6), "out": false}

func spot(t: Tourism.Tourist) -> int: return guests[t].spot

## At the door. False if they are too late, or if it is full.
func enter(t: Tourism.Tourist) -> bool:
	if not guests.has(t) or not on() or not is_open(): return false
	var free := range(SPOTS.size())
	for q in guests.values(): free.erase(q.spot)
	if free.is_empty(): return false
	guests[t].spot = free.pick_random()
	t.state = "bar"
	t.ready = false
	t.t = lerpf(STAY[0], STAY[1], t.group.dice(-20 - t.step) if t.group else randf())
	if Game.tourism.people: Game.tourism.people.to_bar(t)
	return true

func run(dt: float) -> void:
	for t: Tourism.Tourist in guests.keys():
		var q: Dictionary = guests[t]
		if t.state != "bar":
			if t.state != "walk" or t.goal != PLACE: guests.erase(t)       # they have changed their mind
			continue
		if t.body and not on() and not q.get("shut", false):               # the player has put the bar away
			q.shut = true
			Game.tourism.people.off_roof(t)
			outside(t)
			continue
		if t.body and not t.ready: continue
		if q.out:
			outside(t)
			continue
		if not is_open(): t.t = minf(t.t, randf() * 6)
		q.pays -= dt
		if q.pays <= 0 and not q.has("paid"):
			q.paid = true
			var c := t.today() * SHARE
			took += 1
			earned += c
			Game.tourism.tip(t, c)
		t.t -= dt
		if t.t > 0: continue
		q.out = true
		t.ready = false
		if t.body: Game.tourism.people.out_of_bar(t)

## In the street again, and on to where they wanted to go before.
func outside(t: Tourism.Tourist) -> void:
	guests.erase(t)
	t.here = PLACE
	Game.tourism._next(t)
