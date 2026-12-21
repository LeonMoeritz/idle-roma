class_name Tourism extends RefCounted
## The tourists. They are the only ones who visit attractions, and all the money comes from them.
##
## First tourists arrive by car (underground parking garage), later also by train (station) and plane (airport).
## Public interest and each transport hub's level set how many come. Each tourist wants to visit a handful of sights,
## picking by attraction level (level, look stage and stars), distance and queue wait; sights with queues beyond their
## patience (or full open plazas) are skipped, and tourists stuck waiting too long give up. They walk between sights
## until the bus service is unlocked, which cuts travel and stay time so tourists leave faster, freeing capacity in
## the city and parking garage for new arrivals. The 3D crowds in people.gd mirror the numbers kept here.

const STEP := 0.25
const WALK := 3.5            # city units per second on foot
const BUS_SPEED := 14.0
const BUS_WAIT := 3.5
const BUS_FROM := 18.0       # shorter legs are walked
const SHUTTLE := 16.0        # seconds from the airport into town (faster with buses)
const TICKET := 1.65         # ticket scale relative to a sight's base rate
const PARKING_CAPS := [12, 20, 34, 54, 82, 120, 175]   # car slots by parking level (0..6)
const KEEP := 30             # minutes in the charts
const MODES := ["car", "train", "plane"]

class Tourist:
	var mode := "car"
	var gate := Vector2.ZERO        # where they came in, and leave again
	var at := Vector2.ZERO          # where they are, or were last
	var state := "walk"             # walk, queue, visit, leave
	var t := 0.0                    # time left in this state, or time waited in the queue
	var total := 0.0
	var goal := ""
	var done: Array[String] = []
	var turned := {}                # sights this one skipped
	var wants := 3
	var patience := 36.0
	var budget := 1.0
	var born := 0.0
	var spent := 0.0

class Spot:
	var inside: Array[Tourist] = []
	var queue: Array[Tourist] = []
	var rate := 0.0
	var earned := 0.0

var spots := {}
var all: Array[Tourist] = []
var clock := 0.0
var acc := 0.0
var owed := {"car": 0.0, "train": 0.0, "plane": 0.0}
var parked := 0
var rate_now := 0.0           # total tourist income per second, smoothed
var _earned := 0.0
var _bucket := 0.0
var _sample := 0.0
var _turn := 0

static func fresh_stats() -> Dictionary:
	return {"visits": {}, "income": {}, "skipped": {}, "gave_up": {}, "arrived": {"car": 0, "train": 0, "plane": 0}, "turned": {"car": 0, "train": 0, "plane": 0},
		"left": 0, "stay": 0.0, "sights": 0, "spent": 0.0, "peak": 0, "longest": 0.0, "eff": 0.75, "hist_inc": [], "hist_tou": [], "minutes": 0.0, "total_visits": 0}

func stats() -> Dictionary: return Game.s.stats

## Seed an initial wave of visitors already in town so sights aren't empty on load.
func begin() -> void:
	spots = {}
	all = []
	clock = 0.0
	acc = 0.0
	parked = 0
	rate_now = 0.0
	_earned = 0.0
	_bucket = 0.0
	_sample = 0.0
	_turn = 0
	owed = {"car": 0.0, "train": 0.0, "plane": 0.0}
	for id in Game.sites: spots[id] = Spot.new()
	var total_r := rate("car") + rate("train") + rate("plane")
	var want := clampi(roundi(minf(city_cap() * 0.55, maxf(6.0, total_r * 28.0))), 4, city_cap() - 2)
	var modes: Array[String] = ["car"]
	if Game.transit_level("termini") > 0: modes.append("train")
	if Game.transit_level("airport") > 0: modes.append("plane")
	for i in want:
		var m: String = modes[i % modes.size()]
		if m == "car" and parked >= garage_slots():
			if modes.size() == 1: break
			m = modes[(i + 1) % modes.size()]
			if m == "car": continue
		var t := _spawn(m, false)
		if not t: break
		t.born = -10.0 - randf() * 45.0
		if i % 2 == 0 and t.goal != "" and spots.has(t.goal):
			var sp: Spot = spots[t.goal]
			t.at = _site_at(t.goal)
			if sp.inside.size() < cap_of(t.goal):
				t.state = "visit"
				t.total = visit_time(t.goal)
				t.t = 0.5 + randf() * t.total
				sp.inside.append(t)
			elif Game.has_queue(t.goal) and sp.queue.size() < max_queue(t.goal):
				t.state = "queue"
				t.t = randf() * 6.0
				sp.queue.append(t)
	for id in spots:
		var c := maxi(1, cap_of(id))
		Game.tours[id] = float(spots[id].inside.size()) / c

# ---- capacities and arrival demand ----
func opened() -> Array[String]:
	var out: Array[String] = []
	for id in Game.sites:
		if Game.lv(id) and Game.is_open(id): out.append(id)
	return out

func parking_level() -> int: return maxi(1, Game.transit_level("parking"))

func city_cap() -> int:
	var n := 0
	for id in Game.sites:
		if Game.lv(id): n += 1
	var tr := Game.transit_level("termini") + Game.transit_level("airport") + maxi(0, parking_level() - 1) + maxi(0, Game.transit_level("falls") - 1)
	return 24 + 9 * n + 3 * Game.stars_in(Game.city) + 7 * tr

func garage_slots(level := -1) -> int:
	var l := parking_level() if level < 0 else level
	return PARKING_CAPS[clampi(l, 0, PARKING_CAPS.size() - 1)]

## How many tourists a sight holds at once. Grows with upgrades, look stages and stars.
func cap_of(id: String, level := -1) -> int:
	var l := Game.lv(id) if level < 0 else level
	if l <= 0: return 0
	var st := Game.stage_of(l)
	var sr := Game.stars_of(l)
	var c := 2 + 2 * st + sr + mini(6, l / 35)
	return roundi(c * 1.6) if not Game.has_queue(id) else c

func max_queue(id: String) -> int:
	return 0 if not Game.has_queue(id) else 8 + 2 * Game.stage(id)

func visit_time(id: String) -> float: return Game.tour_time(id)

## Tourists per second arriving by each transport mode, driven by transport level, public interest and time of day.
func rate(mode: String) -> float:
	if opened().is_empty(): return 0.0
	var demand := (Game.interest() / 40.0) * Game.busy()
	match mode:
		"car":
			return (0.40 + 0.24 * (parking_level() - 1)) * demand
		"train":
			var l := Game.transit_level("termini")
			return 0.0 if l < 1 else (0.32 + 0.25 * (l - 1)) * demand
		"plane":
			var l := Game.transit_level("airport")
			return 0.0 if l < 1 else (0.28 + 0.27 * (l - 1)) * demand
	return 0.0

## Share of active arrivals coming from car, train or plane, so 3D pedestrians match.
func mode_share(mode: String) -> float:
	var rc := rate("car")
	var rt := rate("train")
	var rp := rate("plane")
	var tot := rc + rt + rp
	if tot <= 0.0001: return 1.0 if mode == "car" else 0.0
	return (rc if mode == "car" else rt if mode == "train" else rp) / tot

func in_city() -> int: return all.size()
func inside(id: String) -> int: return spots[id].inside.size() if spots.has(id) else 0
func queue_len(id: String) -> int: return spots[id].queue.size() if spots.has(id) else 0
func site_rate(id: String) -> float: return spots[id].rate if spots.has(id) else 0.0

func wait_of(id: String) -> float:
	if not spots.has(id) or not Game.has_queue(id): return 0.0
	var s: Spot = spots[id]
	var c := maxi(1, cap_of(id))
	var ahead := s.queue.size() + maxi(0, s.inside.size() - c + 1)
	return float(ahead) / float(c) * visit_time(id) if ahead > 0 else 0.0

## What one tourist spends at this sight: depends on level, attraction (stage & stars) and capacity.
func price(id: String, level := -1) -> float:
	var l := Game.lv(id) if level < 0 else level
	if l <= 0: return 0.0
	var d: Dictionary = Game.site(id)
	var base: float = float(d.income) / float(d.time) * l * Game.level_mult(l) * Game.city_mult()
	var dur := pow(float(d.time) / 4.0, 0.65)
	var qual := 1.0 + 0.14 * Game.stage_of(l) + 0.10 * Game.stars_of(l) + 0.025 * cap_of(id, l)
	return base * dur * qual * TICKET

func attraction(id: String) -> float:
	var l := Game.lv(id)
	if l <= 0: return 0.0
	return (1.0 + 0.8 * Game.stage(id) + 0.65 * Game.site_stars(id)) * (1.0 + 0.012 * mini(l, 120))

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
	for id in spots: spots[id].earned = 0.0
	_arrivals(dt)
	for id in spots: _run(id, dt)
	for i in range(all.size() - 1, -1, -1):
		var t := all[i]
		if t.state in ["walk", "leave"]:
			t.t -= dt
			if t.t <= 0: _arrived(t)
	var alpha := minf(1.0, dt / 12.0)
	rate_now += (_earned / dt - rate_now) * alpha
	for id in spots:
		var sp: Spot = spots[id]
		sp.rate += (sp.earned / dt - sp.rate) * alpha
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
	var pot := Game.per_sec()
	if pot > 0: st.eff = clampf(float(st.eff) + (clampf(rate_now / pot, 0.1, 2.5) - float(st.eff)) * dt / 180.0, 0.1, 2.5)

func _grow(a: Array) -> Array:
	if a.is_empty(): a = [0.0]
	return a

func _arrivals(dt: float) -> void:
	var st := stats()
	for m in MODES: owed[m] = minf(float(owed[m]) + rate(m) * dt, 2.0)
	_turn = (_turn + 1) % MODES.size()
	for k in MODES.size():
		var m: String = MODES[(_turn + k) % MODES.size()]
		while float(owed[m]) >= 1.0:
			owed[m] = float(owed[m]) - 1.0
			if all.size() >= city_cap() or (m == "car" and parked >= garage_slots()):
				st.turned[m] = int(st.turned[m]) + 1
				continue
			_spawn(m, true)

func _spawn(mode: String, count_arrival := true) -> Tourist:
	var os := opened()
	if os.is_empty(): return null
	var t := Tourist.new()
	t.mode = mode
	t.born = clock
	match mode:
		"car":
			t.wants = 2 + randi() % 3
			t.patience = 18.0 + randf() * 26.0
			t.budget = 0.85 + randf() * 0.35
		"train":
			t.wants = 2 + randi() % 4
			t.patience = 22.0 + randf() * 30.0
			t.budget = 1.0 + randf() * 0.4
		"plane":
			t.wants = 3 + randi() % 4
			t.patience = 26.0 + randf() * 34.0
			t.budget = 1.25 + randf() * 0.5
	var pos := _gate_of(mode)
	t.gate = pos
	t.at = pos
	if mode == "car": parked += 1
	all.append(t)
	if count_arrival: stats().arrived[mode] = int(stats().arrived[mode]) + 1
	var extra := (SHUTTLE * (0.45 if Game.has_project("bus") else 1.0)) if mode == "plane" else 0.0
	_next(t, extra)
	return t

func _gate_of(mode: String) -> Vector2:
	var m: Dictionary = Game.data.map
	var c := Vector2(m.x, m.z)
	match mode:
		"car":
			var p := Game.transit_info("parking")
			if p.has("x") and randf() < 0.75: return Vector2(p.x, p.z)
		"train":
			var i := Game.transit_info("termini")
			if i.has("x"): return Vector2(i.x, i.z)
		"plane":
			var i := Game.transit_info("airport")
			if i.has("x"): return Vector2(i.x, i.z)
	return c + Vector2.from_angle(randf() * TAU) * float(m.a) * 0.72

func _site_at(id: String) -> Vector2:
	var s: Dictionary = Game.site(id)
	return Vector2(s.x, s.z)

func _travel(a: Vector2, b: Vector2) -> float:
	var d := a.distance_to(b)
	if Game.has_project("bus") and d > BUS_FROM: return d / BUS_SPEED + BUS_WAIT
	return d / WALK

## Pick the next sight weighted by attraction, distance and queue wait, or head home.
func _next(t: Tourist, extra := 0.0) -> void:
	var st := stats()
	var best := ""
	if t.done.size() < t.wants:
		var picks: Array = []
		var weights: Array = []
		for id in opened():
			if id in t.done or t.turned.has(id): continue
			var sp: Spot = spots[id]
			if not Game.has_queue(id):
				if sp.inside.size() >= cap_of(id):
					t.turned[id] = true
					st.skipped[id] = int(st.skipped.get(id, 0)) + 1
					continue
			else:
				var wait := wait_of(id)
				if sp.queue.size() >= max_queue(id) or wait > t.patience:
					t.turned[id] = true
					st.skipped[id] = int(st.skipped.get(id, 0)) + 1
					continue
			var way := _travel(t.at, _site_at(id))
			var wait_pen := wait_of(id) if Game.has_queue(id) else 0.0
			picks.append(id)
			weights.append(attraction(id) / (1.0 + way / 20.0) / (1.0 + wait_pen / 12.0))
		if not picks.is_empty():
			var total := 0.0
			for x in weights: total += float(x)
			var r: float = randf() * total
			for i in picks.size():
				r -= float(weights[i])
				if r <= 0 or i == picks.size() - 1:
					best = picks[i]
					break
	if best == "":
		t.state = "leave"
		t.goal = ""
		var back := (SHUTTLE * (0.45 if Game.has_project("bus") else 1.0)) if t.mode == "plane" else 0.0
		t.total = _travel(t.at, t.gate) + back
		t.t = t.total
		return
	t.state = "walk"
	t.goal = best
	t.total = _travel(t.at, _site_at(best)) + extra
	t.t = t.total

func _arrived(t: Tourist) -> void:
	if t.state == "leave":
		_gone(t)
		return
	var id := t.goal
	t.at = _site_at(id)
	if not Game.is_open(id):
		t.turned[id] = true
		_next(t)
		return
	var s: Spot = spots[id]
	var st := stats()
	if not Game.has_queue(id):
		if s.inside.size() >= cap_of(id):
			t.turned[id] = true
			st.skipped[id] = int(st.skipped.get(id, 0)) + 1
			_next(t)
			return
		t.state = "visit"
		t.total = visit_time(id) * (0.85 + randf() * 0.3)
		t.t = t.total
		s.inside.append(t)
		return
	if s.queue.size() >= max_queue(id) or wait_of(id) > t.patience * 1.25:
		t.turned[id] = true
		st.skipped[id] = int(st.skipped.get(id, 0)) + 1
		_next(t)
		return
	t.state = "queue"
	t.t = 0.0
	s.queue.append(t)

func _gone(t: Tourist) -> void:
	var st := stats()
	all.erase(t)
	if t.mode == "car": parked = maxi(0, parked - 1)
	var stay := maxf(1.0, clock - t.born)
	st.left = int(st.left) + 1
	st.stay = float(st.stay) + stay
	st.sights = int(st.sights) + t.done.size()
	st.spent = float(st.spent) + t.spent
	st.longest = maxf(float(st.longest), stay)

func _run(id: String, dt: float) -> void:
	var s: Spot = spots[id]
	var open := Game.is_open(id) and Game.lv(id) > 0
	var cap := cap_of(id)
	for i in range(s.inside.size() - 1, -1, -1):
		var t := s.inside[i]
		t.t -= dt
		if t.t <= 0 or not open:
			s.inside.remove_at(i)
			if t.t <= 0: _pay(t, id)
			_next(t)
	if not open:
		for t in s.queue:
			t.turned[id] = true
			_next(t)
		s.queue.clear()
		Game.tours[id] = 0.0
		return
	for t in s.queue: t.t += dt
	for i in range(s.queue.size() - 1, -1, -1):
		var t := s.queue[i]
		if t.t > t.patience * 1.45:
			s.queue.remove_at(i)
			t.turned[id] = true
			var st := stats()
			st.gave_up[id] = int(st.gave_up.get(id, 0)) + 1
			_next(t)
	while s.inside.size() < cap and not s.queue.is_empty():
		var t: Tourist = s.queue.pop_front()
		t.state = "visit"
		t.total = visit_time(id) * (0.85 + randf() * 0.3)
		t.t = t.total
		s.inside.append(t)
	Game.tours[id] = float(s.inside.size()) / maxi(1, cap)

func _pay(t: Tourist, id: String) -> void:
	var c := price(id) * t.budget
	var st := stats()
	t.done.append(id)
	t.spent += c
	st.visits[id] = int(st.visits.get(id, 0)) + 1
	st.income[id] = float(st.income.get(id, 0.0)) + c
	st.total_visits = int(st.total_visits) + 1
	spots[id].earned += c
	_earned += c
	Game.take(id, c)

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
func visitors_by_mode() -> Dictionary:
	var out := {"car": 0, "train": 0, "plane": 0}
	for t in all: out[t.mode] += 1
	return out
func walking() -> int:
	var n := 0
	for t in all:
		if t.state in ["walk", "leave"]: n += 1
	return n
func sightseeing() -> int:
	var n := 0
	for id in spots: n += spots[id].inside.size()
	return n
func queued() -> int:
	var n := 0
	for id in spots: n += spots[id].queue.size()
	return n

## Sights that are open, the most visited first.
func ranking() -> Array[String]:
	var out: Array[String] = []
	for id in Game.sites:
		if Game.lv(id): out.append(id)
	var v: Dictionary = stats().visits
	out.sort_custom(func(a, b): return int(v.get(a, 0)) > int(v.get(b, 0)))
	return out

## One sentence on what holds the city back right now.
func advice() -> String:
	var st := stats()
	if int(st.total_visits) < 3: return Game.t("The first tourists are still on their way. Numbers appear here soon.")
	if parked >= garage_slots() and int(st.turned.car) > 5 and all.size() < city_cap() * 0.88:
		return Game.t("The parking garage is full and cars are turned away. Upgrade it under Build, Transport.")
	var worst := ""
	var most := 0
	for id in Game.sites:
		if not Game.lv(id): continue
		var live: int = queue_len(id) * 3
		var n: int = int(st.skipped.get(id, 0)) + int(st.gave_up.get(id, 0)) * 2 + live
		if n > most:
			most = n
			worst = id
	if worst != "" and (queue_len(worst) >= maxi(4, cap_of(worst) / 2) or most >= 10):
		return Game.t("Long queues at %s: tourists skip it or give up. Upgrade it so more can enter at once.") % Game.site_name(worst)
	if all.size() >= city_cap() * 0.95:
		if not Game.has_project("bus"): return Game.t("The town is full of tourists. Unlock the bus service so they finish faster and make room for new ones.")
		return Game.t("The town is full of tourists. Guides, new sights and stars make room for more.")
	if not Game.has_project("bus") and avg_stay() > 80.0: return Game.t("Tourists spend a lot of their stay walking. A bus service gets them through town faster.")
	return Game.t("Things run smoothly. More public interest and more transport bring more tourists.")
