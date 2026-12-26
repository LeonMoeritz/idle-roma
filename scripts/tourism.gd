class_name Tourism extends RefCounted
## The tourists. Each of them is one person in the streets (people.gd), here for the day: they come by car, train or plane,
## visit a handful of sights and go home the way they came. All the money comes from them.
## Their day: most come in the morning, with a list of what they want to see that fits into the hours they have. In between they
## sit down (life.gd) and walk through the park (stroll.gd). Is everything full, they try again later. In the evening they go
## home; where there is a hotel (scripts/game/hotel.gd), some sleep there and stay for a second day. Nobody else is in town at night but a few night owls.
##
## Every sight that sells tickets has a waiting line. Only the first in line is served; when the ticket is sold they pay and
## go in, and everybody moves up. While the sight is full nobody is served and the line stands still. Upgrading the line
## sells tickets faster and gives more people room to wait.
## Two desks serve the first two in line (Economy.second_desk). A fast lane lets some walk straight in for a higher price.
## How they liked it, and what that does to their spending: scripts/game/happiness.gd.
## The stars of the city set how many would like to come (wanted), its transport how many it has room for (city_cap). Tourists pick the next sight by its attraction,
## the way there and the length of the line, and pass by where the line is full.
## This script decides and does the sums; people.gd walks them there and reports back with arrived(), in_line(), seen() and
## outside(). Without a scene (tests, other cities) the same steps run on timers.

const STEP := 0.25
const WALK := 2.5            # metres per second on foot
const DETOUR := 1.3          # streets are longer than the straight line
const YARD := 7.0            # seconds from the ticket desk to a good view, and again back out
const BUS_FROM := 45.0       # shorter ways are walked
const EFF := 0.2             # how much of what is possible a new city earns, until it has been measured
const TICKET_TIME := 8.0     # seconds to sell one, without any upgrade
const LINE_FASTER := 0.79    # every level of the line takes this much of the time before
const LINE_MAX := 5
const TOWN_ROOM := 7         # so many tourists fit into a town without anything ...
const SIGHT_ROOM := 7        # ... and so many more with each open sight, whatever its stars
const HUB_ROOM := 12         # room for so many more with each further star of the station, the airport, the bus service or the waterfall
const HUB_FIRST := 24        # the first star of the station or the airport, which opens it, makes room for more
const PARKING_ROOM := 6      # and with each star of the car park, which is no public transport
const BUS_FIRST := 29        # and that of the bus service
const MOST := 300            # more than that no town holds
const WANT := 20             # so many would like to be in a town without a star ...
const WANT_STAR := 11        # ... and so many more with each star of its sights
const FAST_EVERY := 20.0     # seconds between two people in the fast lane
const FAST_SHARE := 0.35     # so many would pay for it
const FAST_PRICE := 1.5
const PARKING_CAPS := [12, 24, 40, 60, 85, 115, 150]   # car guests by parking level (0..6)
const FILL := 55.0           # seconds an empty town takes to fill up, however many want to come
const ROOM := 0.35           # with less than this share of the town free, fewer and fewer set out
const STAYS := 20            # so many visits make the average the panel of a sight shows
const KEEP := 24             # minutes in the charts: two days of the game, two hours each
const TAXI := 1.5             # they leave by the nearest edge of town if their own door is this much further
const NEAR := 2.2             # how much they like to go on to a sight nearby
const REST := 55.0            # seconds for the line and the breaks, on top of the way to a sight and the visit
const MODES := ["car", "train", "plane"]

class Tourist:
	var mode := "car"
	var gate := "parking"           # where they came in, and leave again
	var here := ""                  # the last place they were at, by its name in the list of ways (tools/routes.gd)
	var state := "walk"             # walk, queue, visit, out, meet, park, bar, inn, sleep, leave
	var t := 0.0                    # time left in this state
	var waited := 0.0               # time in this line
	var waits := 0.0                # and in all of them
	var hot := 0.0                  # how much of that was in the midday heat of Cairo
	var lines := 0                  # how many lines they stood in
	var full := 0                   # sights that had no room for them
	var let_down := false           # one of them was the one on the poster, see Marketing
	var sold := 0.0                 # how far their ticket is, 0 to 1
	var fast := false               # goes in by the fast lane
	func heat() -> float: return 1.0 + (hot / waits * CityService.guard("cairo") * TownHall.effect("heat") if waits > 0 else 0.0)      # waits in the heat count twice
	var goal := ""                   # a sight, "p:0" = the park by that gate, or "h:hirt" = to bed in that hotel
	var began := 0.0                 # the hour their day began ...
	var since := 0.0                # ... on the clock of this script ...
	var stay := 10.0                # ... and how many hours it has
	var parks := 0                  # so many walks in the park they would like
	var again := 0                  # how often they tried once more what was full
	var nights := 0
	var room := false               # has one in the hotel
	var up := 8.0                   # when they get up there
	var woke := false               # comes out of its door
	var done: Array[String] = []
	var turned := {}                # sights this one skipped
	var wants := 3
	var patience := 60.0
	var budget := 1.0
	var guest := ""                 # a special one: which kind, see SpecialGuests.KINDS
	var asked := false              # has had a wish, see Concierge
	var invited := ""               # the sight the concierge sends them to next, past the line if there is a way
	var booked := false             # the concierge has kept a bed for them
	var born := 0.0
	var came := 0.0                 # when they went into the sight they are in; 0 = before the game began
	var spent := 0.0
	var before := 0.0               # and how much of it before this day began
	func today() -> float: return spent - before
	var partied := false            # has been to the rooftop bar tonight, or is on the way there ...
	var after := "-"                # ... and where they go then: home or to bed. - = nothing planned
	var rated := false              # has said how they liked it, see Happiness.rate
	var ready := false              # stands in their place in the line
	var body                        # the person in the streets, a People.Person; none in tests
	var group: Group                # those they came with, or null
	var step := 0                   # how many times they have picked where to go next

## A couple, a family or a guided tour (scripts/bands.gd): they go everywhere together. The first one is in charge.
class Group:
	var kind := ""                  # couple, family, tour
	var members: Array[Tourist] = []
	var picks: Array[String] = []   # where they went, step by step
	var fits := {}                  # step -> was there room for all of them?
	var ways := {}                  # step and goal -> the way they take
	var luck := {}
	func dice(at: int) -> float: return luck.get_or_add(at, randf())       # the same for all of them
	var hat := randi() % 4          # a tour wears the same ones
	var part := randf() * 0.9       # how far they are already when the day begins
	var band                        # the People.Band they walk in

class Spot:
	var inside: Array[Tourist] = []  # everybody with a ticket who is not out again
	var queue: Array[Tourist] = []   # first in line first
	var selling := 0                 # how many of the first in line are being served
	var fast_in := 0.0               # seconds until the fast lane takes the next one
	var booked := 0                  # places for the rest of a group whose first ones are here
	var stays: Array[float] = []     # seconds from the desk until out again, of the last STAYS visitors

## A train at its platform or a plane at its stand, from the first passenger to the last (scripts/transit.gd).
class Trip:
	var mode := ""
	var id := ""                     # of the vehicle: at each of its doors they get off one after the other
	var left := 0                    # so many are still to come
	var doors: Array[PackedVector4Array] = []     # the way from each door into the building
	func door(t: Tourist) -> int: return absi((t.group if t.group else t).get_instance_id() >> 4) % doors.size()    # a family uses the same one

var spots := {}
var all: Array[Tourist] = []
var people: People            # walks them through town; null in tests
var clock := 0.0
var acc := 0.0
var owed := {"car": 0.0, "train": 0.0, "plane": 0.0}
var gap := {}                 # by mode: how much must be owed until the next one comes, by chance
var aboard := {"train": 0, "plane": 0}      # those on their way in the next train or plane. Only where people can see it; else they come one by one
var trips: Array[Trip] = []   # those that stand there and let people off
var tide := {}                # by mode: [how busy just now, where that is heading, seconds until it turns]
var bar := RooftopBar.new()
var parked := 0
var rate_now := 0.0           # total tourist income per second, smoothed; the menus show per_day()
var book := DayBook.new()
var _second := 0.0
var _earned := 0.0
var _bucket := 0.0
var _sample := 0.0
var _turn := 0

static func fresh_stats() -> Dictionary:
	return {"visits": {}, "income": {}, "skipped": {}, "gave_up": {}, "arrived": {"car": 0, "train": 0, "plane": 0}, "turned": {"car": 0, "train": 0, "plane": 0},
		"left": 0, "stay": 0.0, "sights": 0, "wanted": 0, "spent": 0.0, "peak": 0, "longest": 0.0, "eff": EFF, "hours": [], "hist_inc": [], "hist_tou": [], "book": {}, "minutes": 0.0, "total_visits": 0, "nights": 0, "came": 0}

func stats() -> Dictionary: return Game.s.stats

## A day in town has already begun: some are looking around, some wait in line, the rest are on their way.
func begin() -> void:
	spots = {}
	all = []
	people = null
	_long = {}
	_outs = {}
	_each = -1.0
	for q in trips: q.left = 0
	trips.clear()
	bar = RooftopBar.new()
	aboard = {"train": 0, "plane": 0}
	clock = 0.0
	acc = 0.0
	parked = 0
	rate_now = 0.0
	book = DayBook.new(stats().book)
	book.when = _counted()
	book.show()
	_second = 0.0
	_earned = 0.0
	_bucket = 0.0
	_sample = 0.0
	_turn = 0
	_hour = -1
	_could = 0.0
	_income = 0.0
	for m in MODES:
		owed[m] = 0.0
		gap[m] = _chance()
		tide[m] = [1.0, 1.0, 0.0]
	for id in Game.sites: spots[id] = Spot.new()
	var want := clampi(roundi((rate("car") + rate("train") + rate("plane")) * 110.0), 4, maxi(4, roundi(crowd() * 0.6)))
	want = maxi(1, roundi(want * Daily.share(Daily.GUESTS))) + (roundi(beds() * 0.7) if Daily.on() and _bedtime() else 0)
	if int(stats().total_visits) == 0 and not Game.full: want = mini(want, 4)     # a new city: the first few, the others come one by one
	if Game.stress.people: want = city_cap()
	var modes: Array[String] = ["car"]
	if Economy.transit_level("termini") > 0: modes.append("train")
	if Economy.transit_level("airport") > 0: modes.append("plane")
	for i in want:
		var m: String = modes[i % modes.size()]
		if m == "car" and parked >= garage_slots() and not Game.stress.people: continue
		var t := _spawn(m, false)
		if not t: break
		t.born = -10.0 - randf() * 60.0
		if _hotel_night(t): continue
		if all.size() >= want: break
		if not spots.has(t.goal) or i % 5 == 0: continue      # (home, or to the park)
		var sp: Spot = spots[t.goal]
		if t.group:
			if sp.inside.size() + t.group.members.size() > roundi(cap_of(t.goal) * 0.8): continue
			var stay := randf()
			for o in t.group.members:
				_enter(o, t.goal)
				o.t *= stay
			continue
		if sp.inside.size() < roundi(cap_of(t.goal) * 0.8):
			_enter(t, t.goal)
			t.t = randf() * t.t
		elif sp.queue.size() < max_queue(t.goal) / 2:
			t.state = "queue"
			t.waited = randf() * 6.0
			sp.queue.append(t)

# ---- capacities and arrival demand ----
func opened() -> Array[String]:
	var out: Array[String] = []
	for id in Game.sites:
		if Economy.lv(id) and Game.is_open(id): out.append(id)
	return out

func parking_level() -> int: return maxi(1, Economy.transit_level("parking"))

## How many the town has room for: mostly a matter of its transport.
func city_cap() -> int:
	if Game.stress.people: return Game.stress.people
	if Game.full: return 420
	var n := 0
	for id in Game.sites:
		if Economy.lv(id): n += 1
	var hubs := hub_room(Economy.transit_level("termini")) + hub_room(Economy.transit_level("airport")) + HUB_ROOM * Economy.transit_stars("falls")
	return mini(MOST, roundi(mini(MOST, TOWN_ROOM + SIGHT_ROOM * n + hubs + PARKING_ROOM * (parking_level() - 1) + hub_room(Economy.bus_level(), BUS_FIRST)) * TownHall.effect("room")))

## The room a station, an airport or the bus service makes with so many stars.
static func hub_room(stars: int, first := HUB_FIRST) -> int: return first + HUB_ROOM * (stars - 1) if stars else 0

## How many would like to be in town by day: a matter of the stars of its sights.
func wanted() -> int: return roundi((WANT + WANT_STAR * Economy.stars_in(Game.city)) * TownHall.effect("arrive"))

## So many are in town when it is busy: those who would like to, as far as there is room.
func crowd() -> int: return city_cap() if Game.stress.people or Game.full else mini(city_cap(), wanted())

func garage_slots(level := -1) -> int:
	var l := parking_level() if level < 0 else level
	return PARKING_CAPS[clampi(l, 0, PARKING_CAPS.size() - 1)]

## How many tourists a sight holds at once. Grows with upgrades, look stages and stars.
func cap_of(id: String, level := -1) -> int:
	return roundi(plain_cap(id, Economy.lv(id) if level < 0 else level) * TownHall.effect("cap", 1.0, id))

## The same without the items of the town hall, for a sight in any city.
func plain_cap(id: String, l: int) -> int:
	if l <= 0: return 0
	var st := Economy.stage_of(l)
	var sr := Economy.stars_of(l)
	var c := 3 + 2 * st + sr + mini(6, l / 35)
	return roundi(c * 1.6) if not Economy.has_queue(id) else c

# ---- the waiting line ----
func line_level(id: String) -> int: return int(Game.s.get("lines", {}).get(id, 0))
## Room for this many in line. The places themselves are laid out by tools/queues.py.
func max_queue(id: String, level := -1) -> int:
	return 0 if not Economy.has_queue(id) else mini(Game.site(id).slots.size(), 6 + 2 * (line_level(id) if level < 0 else level))
## Seconds to sell one ticket.
func ticket_time(id: String, level := -1) -> float: return desk_time(line_level(id) if level < 0 else level) / TownHall.effect("desk", 1.0, id)
static func desk_time(level: int) -> float: return TICKET_TIME * pow(LINE_FASTER, level)
func desks(id: String) -> int: return 2 if Economy.has_desk(id) else 1
## How far the ticket of this one in line is, or -1 when they are not served. Runs on between two steps, so the circle turns smoothly.
func selling(id: String, n := 0) -> float: return minf(1.0, spots[id].queue[n].sold + acc / ticket_time(id)) if spots.has(id) and n < mini(spots[id].selling, spots[id].queue.size()) else -1.0
## The most visits per second this sight can manage: the desk or the room inside, whichever is less.
func most_visits(id: String) -> float:
	var room := cap_of(id) / (visit_time(id) + 2 * YARD)
	return minf(room, desks(id) / ticket_time(id)) if Economy.has_queue(id) else room

func visit_time(id: String) -> float: return Economy.tour_time(id) * TownHall.effect("visit", 1.0, id)

## Tourists per second arriving by each transport mode, driven by its level, the stars of the city and time of day.
func demand() -> float: return 0.0 if opened().is_empty() else (Economy.pull() / 40.0) * Game.busy() * TownHall.effect("arrive")
## more: with so many stars more than there are.
func rate(mode: String, demand := demand(), more := 0) -> float:
	match mode:
		"car":
			return (0.40 + 0.24 * (parking_level() + more - 1)) * demand
		"train":
			var l := Economy.transit_level("termini") + more
			return 0.0 if l < 1 else (0.57 + 0.25 * (l - 1)) * demand
		"plane":
			var l := Economy.transit_level("airport") + more
			return 0.0 if l < 1 else (0.55 + 0.27 * (l - 1)) * demand
	return 0.0

## How many more would arrive in the city, by all ways together, with one more star for this one: 0.2 = a fifth more.
func more_arrivals(mode: String) -> float:
	var sum := 0.0
	for m in MODES: sum += rate(m, 1.0)
	return (rate(mode, 1.0, 1) - rate(mode, 1.0)) / sum

func in_city() -> int: return all.size()
func inside(id: String) -> int: return spots[id].inside.size() if spots.has(id) else 0
func queue_len(id: String) -> int: return spots[id].queue.size() if spots.has(id) else 0

# ---- per day, see game/day_book.gd ----
## What is counted: "c:" + sight = its tickets, "x:" what the city service adds there, "t:" what is spent in the street on the way to it,
## "v:" its visits; the nights in the hotel, and everybody who comes to town. Everything about money is counted in tickets of the sight.
const NIGHTS := [1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 3, 2]      # when they go to bed, roughly

func _counted() -> Dictionary:
	var out := {"came": Daily.GUESTS, "nights": NIGHTS}
	if RooftopBar.on(): out.bar = range(24).map(func(h): return Daily.GUESTS[h] if RooftopBar.is_open(h + 0.5) else 0.0)
	for id in Game.sites:
		if not Economy.lv(id): continue
		var open := range(24).map(func(h): return Daily.GUESTS[h] if Game.is_open(id, h + 0.5) else 0.0)
		for k in ["c:", "x:", "t:", "v:"]: out[k + id] = Daily.GUESTS if k == "t:" else open
	return out

func site_per_day(id: String) -> float: return book.per_day("c:" + id) * price(id)
func visits_per_day(id: String) -> int: return roundi(book.per_day("v:" + id))
## A new city fills up within minutes, which would count as a rush: no town is filled more than twice a day.
func arrivals_per_day() -> int: return mini(roundi(book.per_day("came")), crowd() * 2)
func nights_per_day() -> float: return book.per_day("nights")
func hotel_per_day() -> float: return nights_per_day() * Hotel.price()
## The market, the ice cream, the musicians.
func street_per_day() -> float: return _all_sights("t:")
func service_per_day() -> float: return _all_sights("x:")
func _all_sights(k: String) -> float: return Game.sites.reduce(func(sum, id): return sum + book.per_day(k + id) * price(id), 0.0)
## The rooftop bar: counted in average tickets of the city
func bar_per_day() -> float: return book.per_day("bar") * _ticket() if RooftopBar.on() else 0.0
func _ticket() -> float:
	var ids := Game.sites.filter(func(id): return Economy.lv(id) > 0)
	return ids.reduce(func(sum, id): return sum + price(id), 0.0) / maxi(1, ids.size())
func per_day() -> float: return _all_sights("c:") + street_per_day() + service_per_day() + hotel_per_day() + bar_per_day()
## Seconds a visitor spends in the sight, ways in and out included. Worked out until the first one is out again.
func avg_visit(id: String) -> float:
	var last: Array = spots[id].stays if spots.has(id) else []
	return visit_time(id) + 2 * YARD if last.is_empty() else last.reduce(func(a, b): return a + b, 0.0) / last.size()

func wait_of(id: String) -> float:
	if not spots.has(id) or not Economy.has_queue(id): return 0.0
	return spots[id].queue.size() / maxf(0.01, most_visits(id))

## What one tourist pays at this sight: the ticket, and what the projects and the fame of the city add to it.
func price(id: String, level := -1) -> float:
	var l := Economy.lv(id) if level < 0 else level
	return Economy.ticket(Game.city, id, l) * Economy.city_mult() if l > 0 else 0.0

func attraction(id: String) -> float:
	var l := Economy.lv(id)
	if l <= 0: return 0.0
	return (1.0 + 0.8 * Economy.stage(id) + 0.65 * Economy.site_stars(id)) * (1.0 + 0.012 * mini(l, 120)) * CityRule.pull(id) * Marketing.pull(id) * Specialist.pull(id) * TownHall.effect("pull", 1.0, id)

# ---- simulation step ----
func tick(dt: float) -> void:
	acc += dt
	var n := mini(int(acc / STEP), 240)
	acc = 0.0 if acc / STEP > 240 else fmod(acc, STEP)
	for i in n: _step(STEP)

func _step(dt: float) -> void:
	clock += dt
	_earned = 0.0
	if spots.size() != Game.sites.size():
		for id in Game.sites:
			if not spots.has(id): spots[id] = Spot.new()
	_arrivals(dt)
	_let_off()
	for id in spots: _run(id, dt)
	bar.run(dt)
	for i in range(all.size() - 1, -1, -1):
		var t := all[i]
		if t.state == "meet":
			t.t -= dt
			if t.t <= 0: _next(t)        # the others are lost
			continue
		if t.state == "sleep":
			if _morning(t): _wake(t)
			continue
		if t.body or t.state not in ["walk", "leave", "park", "inn"]: continue
		t.t -= dt
		if t.t <= 0: arrived(t)
	rate_now += (_earned / dt - rate_now) * minf(1.0, dt / 12.0)
	_second += dt
	if _second >= 1.0:
		_second -= 1.0
		book.second(_counted(), int(Game.hour()) % 24, 1.0 / float(Game.data.day.hour))
		_income = Economy.income_in(Game.city)
	var st := stats()
	st.peak = maxi(int(st.peak), all.size())
	_bucket += dt
	_sample += dt
	st.hist_inc = _grow(st.hist_inc)
	st.hist_tou = _grow(st.hist_tou)
	st.hist_inc[-1] += _earned
	if _sample >= 2.0:
		_sample = 0.0
		st.hist_tou[-1] = maxf(float(st.hist_tou[-1]), all.size())
	if _bucket >= 60.0:
		_bucket = 0.0
		st.hist_inc.append(0.0)
		st.hist_tou.append(float(all.size()))
		while st.hist_inc.size() > KEEP: st.hist_inc.pop_front()
		while st.hist_tou.size() > KEEP: st.hist_tou.pop_front()
	st.minutes = float(st.minutes) + dt / 60.0
	_measure(dt, st)

## How much of what the sights could earn the city really earns, for the time away. At night it is next to nothing, so every
## hour of the day is measured on its own, and what counts is the average of all of them.
var _hour := -1
var _spent := 0.0            # seconds of it
var _income := 0.0           # Economy.income_in(), looked up once a second
var _made := 0.0
var _could := 0.0
func _measure(dt: float, st: Dictionary) -> void:
	var h := int(Game.hour()) % 24
	if h != _hour:
		if _hour >= 0 and _could > 0:
			if st.hours.size() != 24:
				st.hours = []
				for i in 24: st.hours.append(float(st.eff))
			st.hours[_hour] = lerpf(float(st.hours[_hour]), clampf(_made / _could, 0.0, 5.0), minf(1.0, _spent / float(Game.data.day.hour)))
			st.eff = clampf(st.hours.reduce(func(a, b): return a + float(b), 0.0) / 24, 0.02, 2.5)
		_hour = h
		_made = 0.0
		_could = 0.0
		_spent = 0.0
	_made += _earned
	_could += _income * (Game.data.festa.mult if Game.w.festa > 0 else 1.0) * dt
	_spent += dt

func _grow(a: Array) -> Array:
	if a.is_empty(): a = [0.0]
	return a

func _arrivals(dt: float) -> void:
	var st := stats()
	if Game.stress.people:      # whoever leaves is replaced; they come the ways guests come, so the town fills bit by bit
		for i in mini(4, city_cap() - all.size() - int(aboard.train) - int(aboard.plane)):
			var by: String = MODES[randi() % MODES.size()]
			if by != "car" and people and by in people.carriers and int(aboard[by]) < 150: aboard[by] += 1
			else: _spawn("car", true)
		return
	var now := demand()
	var sum := 0.0
	for m in MODES: sum += rate(m, now)
	if sum <= 0: return
	var cap := maxf(1.0, crowd() * Daily.share(Daily.GUESTS))
	now *= Daily.share(Daily.COMING)
	var calm := minf(1.0, cap / FILL / sum) * clampf((cap - all.size()) / (cap * ROOM), 0.0, 1.0)
	_turn = (_turn + 1) % MODES.size()
	for k in MODES.size():
		var m: String = MODES[(_turn + k) % MODES.size()]
		owed[m] = float(owed[m]) + rate(m, now) * calm * _tide(m, dt) * dt
		if float(owed[m]) >= float(gap[m]):
			owed[m] = 0.0
			gap[m] = _chance()
			if all.size() + int(aboard.train) + int(aboard.plane) >= cap or (m == "car" and parked >= garage_slots()):
				st.turned[m] = int(st.turned[m]) + 1
				continue
			if people and m in people.carriers: aboard[m] += 1
			else: _spawn(m, true)

## A train or a plane is in: everybody on board gets off.
func arrive(mode: String, id: String, doors: Array[PackedVector4Array]) -> Trip:
	var q := Trip.new()
	q.mode = mode
	q.id = id
	q.doors = doors
	q.left = aboard[mode]
	aboard[mode] = 0
	trips.append(q)
	return q

## A few at a time, so that no single picture has to wait for all of them.
var trip: Trip                # the one they get off right now, for people.gd
func _let_off() -> void:
	for q: Trip in trips.duplicate():
		for i in mini(2, q.left):
			q.left -= 1
			if all.size() >= city_cap(): stats().turned[q.mode] = int(stats().turned[q.mode]) + 1
			else:
				trip = q
				_spawn(q.mode, true)
				trip = null
		if q.left <= 0: trips.erase(q)

## Arrivals keep no beat: sometimes two come close together, sometimes nobody for a while. 1 on average.
func _chance() -> float: return clampf(-log(1.0 - randf()), 0.1, 3.5)

## Quieter and busier spells, for each way of travelling on its own.
func _tide(mode: String, dt: float) -> float:
	var q: Array = tide[mode]
	q[2] -= dt
	if q[2] <= 0:
		q[1] = randf_range(0.4, 1.6)
		q[2] = randf_range(15.0, 45.0)
	q[0] = lerpf(q[0], q[1], minf(1.0, dt / 8.0))
	return q[0]

func _spawn(mode: String, count_arrival := true) -> Tourist:
	var os := opened()
	if os.is_empty(): return null
	var t := Tourist.new()
	t.mode = mode
	t.born = clock
	match mode:
		"car":
			t.wants = 2 + randi() % 3
			t.patience = 45.0 + randf() * 40.0
			t.budget = 0.85 + randf() * 0.35
		"train":
			t.wants = 2 + randi() % 4
			t.patience = 50.0 + randf() * 45.0
			t.budget = 1.0 + randf() * 0.4
		"plane":
			t.wants = 3 + randi() % 4
			t.patience = 60.0 + randf() * 50.0
			t.budget = 1.25 + randf() * 0.5
	t.guest = SpecialGuests.draw()
	if t.guest:
		t.budget *= SpecialGuests.SPENDS
		t.wants += 2
		t.patience *= 1.5
	t.gate = _gate_of(mode)
	_plan(t)
	t.here = "g:" + t.gate
	if mode == "car": parked += 1
	all.append(t)
	if count_arrival: stats().arrived[mode] = int(stats().arrived[mode]) + 1
	if t.guest == "": _join_in(t)
	if count_arrival:
		var many := t.group.members.size() if t.group else 1
		book.add("came", many)
		stats().came = int(stats().came) + many
	_next(t)
	if t.group: for m in t.group.members: if m != t: _next(m)
	return t

## Few people travel alone. The others come with the first one, in the same car.
const KINDS := {"couple": 0.3, "family": 0.14, "tour": 0.04}
func _join_in(t: Tourist) -> void:
	var x := randf()
	var kind := ""
	for k: String in KINDS:
		if kind == "" and x < KINDS[k]: kind = k
		x -= KINDS[k]
	if kind == "tour" and t.mode == "car": kind = "family"
	var more: int = {"": 0, "couple": 1, "family": 2 + randi() % 2, "tour": 6}[kind]
	if more == 0 or all.size() + more > city_cap(): return
	var g := Group.new()
	g.kind = kind
	t.group = g
	g.members.append(t)
	for i in more:
		var m := Tourist.new()
		for k in ["mode", "gate", "here", "wants", "patience", "budget", "born", "began", "since", "stay", "parks", "up"]: m.set(k, t.get(k))
		if t.mode == "car": m.mode = "ride"
		m.group = g
		g.members.append(m)
		all.append(m)

## The door of the car park, the station or the airport; some leave the car at the edge of town and walk in.
func _gate_of(mode: String) -> String:
	var node: String = {"car": "parking", "train": "termini", "plane": "airport"}[mode]
	for q in Game.data.get("transit", []): if q.id == node: node = q.node
	if Game.data.starts.has(node) and (mode != "car" or randf() < 0.75): return node
	return Game.data.starts.keys().filter(func(g): return g.begins_with("gate")).pick_random()

## Where a place is, by its name in the list of ways.
func at(name: String) -> Vector2:
	var id := name.substr(2)
	if name == RooftopBar.PLACE: return Vector2(Game.data.bar.at[0], Game.data.bar.at[1])
	var p: Array = Game.data.starts[id][0] if name[0] == "g" else Game.data.parks.gates[int(id)].at if name[0] == "p" else Game.site(id).tail if name[0] == "t" else Game.site(id).stages[1].exit
	return Vector2(p[0], p[1])

func far(a: String, b: String) -> float: return at(a).distance_to(at(b)) * DETOUR
func _travel(a: String, b: String) -> float:
	var d := far(a, b)
	return d / WALK * (0.7 if Economy.has_project("bus") and d > BUS_FROM else 1.0)

## Where they are going, by its name in the list of ways.
static func place(t: Tourist) -> String:
	if t.state == "leave" or t.goal == "": return "g:" + t.gate
	return t.goal if t.goal.begins_with("p:") or t.goal == RooftopBar.PLACE else "t:" + t.goal.trim_prefix("h:")

# ---- the course of their day ----
const LAST := 0.5            # nobody begins anything new in the last half hour before they set off
const PACE := 1.9            # metres per second they get on, with other people and red lights in the way

## When it began is known by now. Most stay until the evening, a few until late at night.
func _plan(t: Tourist) -> void:
	var h := Game.hour()
	t.began = h
	t.since = clock
	t.stay = (18.0 + (randf() + randf()) * 2.5 if h < 13 else 20.5 + randf() * 2.5) - h
	if h >= 12 and randf() < 0.07 or t.stay < 2: t.stay = maxf(2.5, 24.0 + randf() * 3 - h if h >= 4 else 2.0)
	t.wants = clampi(t.wants, 1, maxi(1, roundi((t.stay - _home_hours(t)) / sight_hours()))) if Daily.on() else t.wants
	t.parks = 0 if not has_park() or t.stay < 4 else 1 if randf() < 0.8 else 0
	t.up = 7.0 + randf() * 2.5

## Hours for the way home, from a sight that is neither near nor far.
func _home_hours(t: Tourist) -> float:
	var sum := 0.0
	for id in opened(): sum += way_time("x:" + id, "g:" + way_out(t, "x:" + id))
	return sum / maxi(1, opened().size()) / float(Game.data.day.hour)

## Hours of the day one sight takes in this city, with the way there from one of the next two, the line and the breaks.
var _each := -1.0
var _for := []                # the sights it was worked out for
func sight_hours() -> float:
	var ids := opened()
	if _for == ids and _each > 0: return _each
	_for = ids
	var sum := 0.0
	for a in ids:
		var ways := []
		for b in ids: if a != b: ways.append(way_time("x:" + a, "t:" + b))
		ways.sort()
		sum += 40.0 if ways.is_empty() else (ways[0] + ways[mini(1, ways.size() - 1)]) * 0.65      # (now and then they go further)
		sum += visit_time(a) + 2 * YARD + REST
	_each = sum / maxi(1, ids.size()) / float(Game.data.day.hour)
	return _each

## Hours until they want to go home. While it is always rush hour, nobody looks at the clock.
func hours_left(t: Tourist) -> float:
	if not Daily.on() or Game.full: return INF
	return t.stay - maxf((clock - t.since) / float(Game.data.day.hour), fposmod(Game.hour() - t.began + 0.05, 24.0) - 0.05)

## The same without the way home
func time_left(t: Tourist) -> float: return hours_left(t) - way_time(t.here, "t:" + hotel() if t.room else "g:" + way_out(t, t.here)) / float(Game.data.day.hour)

## Where they leave town. Whoever has the car in the car park has to go back there. The others take a taxi or a bus at the edge
## of town if that is much nearer than where they came in.
func way_out(t: Tourist, from: String) -> String:
	if t.gate == "parking" or not people: return t.gate
	if not _outs.has(from):
		var near := ""
		for g: String in Game.data.starts:
			if g.begins_with("gate") and people.has_way(from, "g:" + g) and (near == "" or way_time(from, "g:" + g) < way_time(from, "g:" + near)): near = g
		_outs[from] = near
	var other: String = _outs[from]
	return other if other != "" and way_time(from, "g:" + other) * TAXI < way_time(from, "g:" + t.gate) else t.gate

## Seconds from one place to another on the ways they really take: often twice as long as the straight line.
var _long := {}
var _outs := {}                # place -> the nearest edge of town
func way_time(a: String, b: String) -> float:
	if not people: return _travel(a, b)
	var k := a + b
	if not _long.has(k):
		var w := people.way(a, b)
		var sum := 0.0
		for i in range(1, w.size()): sum += Vector2(w[i].x - w[i - 1].x, w[i].z - w[i - 1].z).length()
		_long[k] = sum if w.size() > 1 else far(a, b)
	return _long[k] / PACE

func has_park() -> bool: return Game.data.parks.has("gates")
func _park_hours() -> float: return (people.stroll.time() if people and people.stroll else 60.0) / float(Game.data.day.hour)
func _in_park(t: Tourist) -> bool: return t.here.begins_with("p:")
## A gate of the park, rather the one nearby.
func _park(t: Tourist) -> String:
	if not has_park() or Weather.wet(): return ""
	var best := ""
	var least := INF
	for i in Game.data.parks.gates.size():
		var d := far(t.here, "p:%d" % i) * (0.7 + randf() * 0.6)
		if d < least:
			least = d
			best = "p:%d" % i
	return best

## The hotel, if there is one, and how many can sleep there.
func hotel() -> String: return Hotel.id()
func beds() -> int: return Hotel.beds()
## So many of them have a room for tonight.
func sleepers() -> int: return all.reduce(func(n, t): return n + (1 if t.room or t.booked else 0), 0)

## The day is over: to a room, if there is one left, or home.
func _evening(t: Tourist, many: int) -> String:
	if t.room: return "h:" + hotel()
	if t.nights or not t.booked and (t.stay + t.began > 24 or sleepers() + many > beds() or randf() > 0.7): return ""
	var longer := 0.0 if Game.hour() < 6 else maxf(0.0, 19.5 + randf() * 2.5 - Game.hour())       # nobody has to go home now: they have the evening as well
	for m: Tourist in t.group.members if t.group else [t]:
		m.room = true
		m.stay += longer
		m.parks = 1 if has_park() else 0
	return _pick(t) if longer > 1 else "h:" + hotel()

func _sleep(t: Tourist) -> void:
	t.state = "sleep"
	t.booked = false
	t.nights += 1
	if t.group: t.up = 7.0 + t.group.dice(-1) * 2.5
	var c := Hotel.price() * t.budget
	t.spent += c
	_earned += c
	stats().nights = int(stats().nights) + 1
	if Hotel.price() > 0: book.add("nights", c / Hotel.price())
	Economy.earn(c)
	Game.slept.emit(c)
	if people: people.home(t)

func _morning(t: Tourist) -> bool: return not Daily.on() or Game.hour() >= t.up and Game.hour() < 17

## A second day begins.
func _wake(t: Tourist) -> void:
	if not t.woke:                   # the first of a group plans for all
		_plan(t)
		t.stay = 18.0 + randf() * 4.0 - t.began
		t.wants = t.done.size() + 1 + randi() % 3
		for m: Tourist in t.group.members if t.group else [t]:
			for k in ["began", "since", "stay", "wants", "parks"]: m.set(k, t.get(k))
			m.woke = true
	t.room = false
	t.before = t.spent
	t.partied = false
	t.after = "-"
	t.again = 0
	t.turned.clear()
	_next(t)
	t.woke = false

func _bedtime() -> bool: return Game.hour() < 6.5 or Game.hour() > 22.5
## At the start of the game it may be night: then some are asleep already.
func _hotel_night(t: Tourist) -> bool:
	if not Daily.on() or not _bedtime() or beds() == 0: return false
	for m: Tourist in t.group.members if t.group else [t]:
		if sleepers() >= beds() and not m.room: return false
		m.state = "sleep"
		m.goal = "h:" + hotel()
		m.here = "x:" + hotel()
		m.room = true
		m.nights = 1
	return true

func _next(t: Tourist) -> void:
	var best := ""
	if t.group:                      # the first who has to know decides for all
		if t.group.picks.size() <= t.step: t.group.picks.append(_choose(t))
		best = t.group.picks[t.step]
	else: best = _choose(t)
	t.step += 1
	t.ready = false
	if best.begins_with("p:"):
		if t.parks > 0: t.parks -= 1
		else: t.again += 1
		t.turned.clear()                # by then there may be room again
	if best.begins_with("h:"): t.room = true
	t.goal = best
	t.state = "leave" if best == "" else "walk"
	if best == "":
		t.gate = way_out(t, t.here)
		if not t.done.is_empty(): Happiness.rate(t)      # here, not at the station door
	t.t = _travel(t.here, place(t))
	if people: people.send(t)

## Where to now? Whoever is done for the day may go to the rooftop bar first, and does what they had in mind after that.
func _choose(t: Tourist) -> String:
	var those: Array = t.group.members if t.group else [t]
	var best := t.after
	if best != "-":
		for m: Tourist in those: m.after = "-"
		return best
	best = _pick(t)
	if (best == "" or best.begins_with("h:")) and bar.wants(t, those):
		bar.book(those)
		for m: Tourist in those: m.after = best
		return RooftopBar.PLACE
	return best

## What somebody leaves at the bar
func tip(t: Tourist, c: float) -> void:
	if c <= 0: return
	t.spent += c
	_earned += c
	book.add("bar", c / maxf(0.001, _ticket()))
	Economy.earn(c)
	Game.tipped.emit(t, c)

## The next sight, weighted by attraction, distance and queue wait, or "" to head home.
func _pick(t: Tourist) -> String:
	var many := t.group.members.size() if t.group else 1
	var st := stats()
	var best := ""
	var left := time_left(t)
	if t.invited and Game.is_open(t.invited) and t.invited not in t.done: return t.invited
	if left < LAST: return _evening(t, many)
	if t.parks > 0 and not t.done.is_empty() and not _in_park(t) and left > _park_hours() + 1 and (t.done.size() >= t.wants or randf() < 0.55): best = _park(t)
	if best != "": return best
	if t.done.size() >= t.wants and left < INF and left > sight_hours() * 1.2: t.wants += 1      # still time for one more
	if t.done.size() < t.wants:
		# (whoever is on the way there already will be in line too: without them everybody runs to the same sight)
		var coming := {}
		for o in all: if o.state == "walk": coming[o.goal] = int(coming.get(o.goal, 0)) + 1
		var picks: Array = []
		var weights: Array = []
		for id in opened():
			if id in t.done or t.turned.has(id): continue
			var sp: Spot = spots[id]
			if not Economy.has_queue(id):
				if sp.inside.size() + sp.booked + many > maxi(cap_of(id), many):
					t.turned[id] = true
					st.skipped[id] = int(st.skipped.get(id, 0)) + 1
					_no_room(t, id)
					continue
			else:
				var wait := wait_of(id)
				if sp.queue.size() + sp.booked + many > max_queue(id) or wait > t.patience:
					t.turned[id] = true
					st.skipped[id] = int(st.skipped.get(id, 0)) + 1
					_no_room(t, id)
					continue
			var way := way_time(t.here, "t:" + id)
			var home := way_time("x:" + id, "g:" + way_out(t, "x:" + id)) - way_time(t.here, "g:" + way_out(t, t.here))      # so much further from home
			if t.room: home = 0.0
			if (way + home + wait_of(id) + visit_time(id) + 2 * YARD) / float(Game.data.day.hour) > left: continue      # too late for that one
			var wait_pen := wait_of(id) + int(coming.get(id, 0)) * ticket_time(id) if Economy.has_queue(id) else 0.0
			picks.append(id)
			weights.append(attraction(id) / pow(1.0 + way / 25.0, NEAR) / (1.0 + wait_pen / 20.0))
		if not picks.is_empty():
			var total := 0.0
			for x in weights: total += float(x)
			var r: float = randf() * total
			for i in picks.size():
				r -= float(weights[i])
				if r <= 0 or i == picks.size() - 1:
					best = picks[i]
					break
	# everything they still want to see is full or closed just now: a walk in the park, and then they look again
	if best == "" and t.done.size() < mini(t.wants, opened().size()) and t.again < 2 and left < INF and left > _park_hours() + 2 and not _in_park(t): best = _park(t)
	if best == "" and left < INF and (t.room or t.booked or Game.hour() > 17): return _evening(t, many)      # seen it all: home, or to bed
	return best

## What a visitor pays here right now, on average: the price, and how much the mood, the hour and the policies make of it.
func spend(id: String) -> float: return Happiness.spend() * _extras(id)
func _extras(id: String) -> float: return CityService.care() * CityService.boost(id) * CityRule.spend(id) * Specialist.spend(id) * TownHall.effect("spend", 1.0, id) * TownHall.hour_effect(Game.hour())

## At the end of the line of the sight they picked, or back where they came from.
func arrived(t: Tourist) -> void:
	match t.state:
		"leave":
			_gone(t)
			return
		"park":                         # once round it
			_next(t)
			return
		"inn":
			_sleep(t)
			return
	if t.goal.begins_with("p:"):
		if time_left(t) < 0:            # it has got late on the way
			t.here = t.goal
			_next(t)
			return
		t.state = "park"
		t.t = 60.0
		t.here = "p:%d" % (int((t.group.dice(-10 - t.step) if t.group else randf()) * 0.999 * Game.data.parks.gates.size()))      # where they come out again
		if people: people.stroll.enter(t)
		return
	if t.goal == RooftopBar.PLACE:
		t.here = t.goal
		if not bar.enter(t): _next(t)
		return
	if t.goal.begins_with("h:"):
		t.state = "inn"
		t.t = YARD
		t.here = "x:" + hotel()
		if people: people.to_bed(t)
		return
	var id := t.goal
	t.here = "t:" + id
	var s: Spot = spots[id]
	var g := t.group
	var full := false
	if not g or not g.fits.has(t.step):           # the first of a group looks whether there is room for all
		var many := g.members.size() if g else 1
		full = s.queue.size() + s.booked + many > max_queue(id) if Economy.has_queue(id) else s.inside.size() + s.booked + many > maxi(cap_of(id), many)
		if g:
			g.fits[t.step] = not full
			if not full: s.booked += many - 1
	else:                                         # the others do what the first one does
		full = not g.fits[t.step]
		if not full: s.booked -= 1
	var led := t.invited == id and Economy.has_fast(id)
	if full and not led or not Game.is_open(id):
		var st := stats()
		if full:
			st.skipped[id] = int(st.skipped.get(id, 0)) + 1
			_no_room(t, id)
		t.turned[id] = true
		t.invited = ""
		_next(t)
	elif led or _takes_fast(t, id):
		t.fast = true
		s.fast_in = FAST_EVERY
		_pay(t, id)
		_enter(t, id)
	elif Economy.has_queue(id):
		t.state = "queue"
		t.waited = 0.0
		t.sold = 0.0
		t.lines += 1
		t.t = 1.0
		s.queue.append(t)
		if people: people.line_up(t)
	else: _enter(t, id)
	if t.invited == id: t.invited = ""

## This sight is too full for them.
func _no_room(t: Tourist, id: String) -> void:
	t.full += 1
	if id == Marketing.poster(): t.let_down = true

## Does this one walk past the line, and is there room? Groups stay together in the line.
func _takes_fast(t: Tourist, id: String) -> bool:
	var s: Spot = spots[id]
	return Economy.has_fast(id) and not t.group and s.fast_in <= 0 and not s.queue.is_empty() and s.inside.size() + s.selling < cap_of(id) and randf() < FAST_SHARE

## They stand in their place in the line now.
func in_line(t: Tourist) -> void: t.ready = true

func _enter(t: Tourist, id: String) -> void:
	t.state = "visit"
	t.came = clock
	t.ready = false
	t.t = visit_time(id) * (1.0 if t.group else 0.85 + randf() * 0.3) + (0.0 if people else YARD)
	spots[id].inside.append(t)
	if people: people.go_in(t)
	t.fast = false

## The visitor is out in the street again.
func outside(t: Tourist, id: String) -> void:
	var s: Spot = spots[id]
	s.inside.erase(t)
	if t.came > 0:
		s.stays.append(clock - t.came)
		if s.stays.size() > STAYS: s.stays.pop_front()
	t.done.append(id)
	t.here = "x:" + id
	if not t.group:
		_next(t)
		return
	t.state = "meet"                 # they wait for each other in front
	t.ready = not t.body
	t.t = 90.0
	if t.body and not people.meet(t): _next(t)     # no room to wait: slowly on, then
	else: _all_here(t.group)

## Somebody waits for the others now.
func met(t: Tourist) -> void:
	t.ready = true
	if t.group: _all_here(t.group)

## All out again? Then on together.
func _all_here(g: Group) -> void:
	var step := 1 << 30
	for m in g.members: if m.state == "meet": step = mini(step, m.step)
	for m in g.members: if m.step == step and not (m.state == "meet" and m.ready): return
	for m in g.members.duplicate(): if m.state == "meet" and m.step == step: _next(m)

func _gone(t: Tourist) -> void:
	var st := stats()
	all.erase(t)
	if t.group: t.group.members.erase(t)
	if t.mode == "car": parked = maxi(0, parked - 1)
	var stay := maxf(1.0, clock - t.born)
	st.left = int(st.left) + 1
	st.stay = float(st.stay) + stay
	st.sights = int(st.sights) + t.done.size()
	st.wanted = int(st.wanted) + mini(t.wants, opened().size())
	st.spent = float(st.spent) + t.spent
	st.longest = maxf(float(st.longest), stay)
	Happiness.rate(t)
	if people: people.home(t)

func _run(id: String, dt: float) -> void:
	var s: Spot = spots[id]
	var open := Game.is_open(id) and Economy.lv(id) > 0
	var cap := cap_of(id)
	for i in range(s.inside.size() - 1, -1, -1):
		var t := s.inside[i]
		if t.body and not t.ready: continue       # still on the way to a good view, or on the way out
		if not open and t.state == "visit": t.t = minf(t.t, 0.5 + randf() * 7)     # closing time
		t.t -= dt
		if t.t > 0: continue
		if t.state == "visit":
			if not Economy.has_queue(id): _pay(t, id)     # here nobody buys a ticket: they toss a coin, or spend something on the steps
			t.state = "out"
			t.ready = false
			t.t = YARD
			if people: people.go_out(t)
		else: outside(t, id)
	s.selling = 0
	s.fast_in -= dt
	if not open:
		var line := s.queue.duplicate()
		s.queue.clear()
		for t in line:
			t.turned[id] = true
			_next(t)
		Game.tours[id] = 0.0
		return
	for i in range(s.queue.size() - 1, -1, -1):
		var t := s.queue[i]
		t.waited += dt
		t.waits += dt
		if CityRule.hot() and not Policies.is_on("water"): t.hot += dt
		if not t.body and not t.ready:
			t.t -= dt
			t.ready = t.t <= 0
		if i > 0 and t.sold == 0 and t.waited > t.patience * 1.7 and not t.group:
			s.queue.remove_at(i)
			t.turned[id] = true
			_no_room(t, id)
			var st := stats()
			st.gave_up[id] = int(st.gave_up.get(id, 0)) + 1
			_next(t)
	# each desk serves one of the first in line. Who has begun goes on while they move up, so the first is always done first.
	for i in mini(desks(id), s.queue.size()):
		var t := s.queue[i]
		if t.sold == 0 and not t.ready or s.inside.size() + i >= cap: break
		s.selling += 1
		t.sold += dt / ticket_time(id)
	while not s.queue.is_empty() and s.queue[0].sold >= 1.0 and s.inside.size() < cap:
		var t: Tourist = s.queue.pop_front()
		s.selling -= 1
		_pay(t, id)
		_enter(t, id)
	Game.tours[id] = float(s.inside.size()) / maxi(1, cap)

func _pay(t: Tourist, id: String) -> void:
	var c := price(id) * t.budget * Happiness.spend(Happiness.so_far(t)) * _extras(id) * (1.0 + TownHall.effect("seen", 0.0, id) * t.done.size()) * (FAST_PRICE if t.fast else 1.0)
	var st := stats()
	t.spent += c
	st.visits[id] = int(st.visits.get(id, 0)) + 1
	st.income[id] = float(st.income.get(id, 0.0)) + c
	st.total_visits = int(st.total_visits) + 1
	var own := c / (CityService.care() * CityService.boost(id))      # the rest is thanks to the city service
	book.add("c:" + id, own / price(id))
	if c > own: book.add("x:" + id, (c - own) / price(id))
	book.add("v:" + id)
	_earned += c
	Economy.take(id, c)
	if t.guest: Game.splurged.emit(t, c)

## Something small on the way: from the market, a coin for a musician (scripts/life.gd). share = compared with a ticket for the next sight.
func treat(t: Tourist, share: float) -> void:
	var id := t.goal if Game.data.sites.has(t.goal) else t.done[-1] if t.done else ""
	if id == "": return
	var c := price(id) * t.budget * share
	book.add("t:" + id, t.budget * share)
	t.spent += c
	_earned += c
	Economy.earn(c)

# ---- what everybody is at, for the statistics ----
## Right now: sight, line, walk, bus, rest, park, meet (waits for the others) or bed.
static func doing(t: Tourist) -> String:
	var p: People.Person = t.body
	if t.state in ["sleep", "inn"]: return "bed"
	if p and p.rest or t.state == "bar": return "rest"
	match t.state:
		"visit", "out": return "sight"
		"queue": return "line"
		"park", "meet": return t.state
	return "bus" if p and p.state in ["to_stop", "wait", "board", "ride"] else "walk"

## And what for: new (on the way to their first sight), see, stay (to bed in the hotel) or home.
static func plan(t: Tourist) -> String:
	if t.state in ["sleep", "inn"] or t.goal.begins_with("h:"): return "stay"
	if t.state == "leave": return "home"
	return "new" if t.done.is_empty() and t.state == "walk" else "see"

## How many are at each of these.
func count(what: Callable) -> Dictionary:
	var out := {}
	for t in all:
		var k: String = what.call(t)
		out[k] = int(out.get(k, 0)) + 1
	return out

# ---- numbers for the statistics ----
func avg_stay() -> float:
	var st := stats()
	return float(st.stay) / maxi(1, int(st.left))
func avg_sights() -> float:
	var st := stats()
	return float(st.sights) / maxi(1, int(st.left))
func avg_spend() -> float:
	var st := stats()
	return float(st.spent) / maxi(1, int(st.left))
func turned_share() -> float:
	var st := stats()
	var a := 0
	var b := 0
	for m in MODES:
		a += int(st.arrived[m])
		b += int(st.turned[m])
	return float(b) / maxf(1.0, a + b)
## Sights that are open, the most visited first.
func ranking() -> Array[String]:
	var out: Array[String] = []
	for id in Game.sites:
		if Economy.lv(id): out.append(id)
	var v: Dictionary = stats().visits
	out.sort_custom(func(a, b): return int(v.get(a, 0)) > int(v.get(b, 0)))
	return out
