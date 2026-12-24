class_name Lifts extends RefCounted
## The lifts of the Eiffel Tower. Every cabin follows a timetable that only depends on the clock, so whoever draws it (extras.gd) and
## whoever rides in it (people.gd) always agree where it is. The tracks come from eiffelLifts() in tools/web/js/paris.js.
##
## In the way of a guest, a point with w >= 2 means: wait here for cabin number w - 2 and leave it at the height of the next point.

const SEATS := [Vector2(-0.24, -0.24), Vector2(0.24, 0.24), Vector2(0.24, -0.24), Vector2(-0.24, 0.24)]
const STEP_IN := 0.7         # seconds from the landing into the cabin ...
const LAST_CALL := 1.0       # ... which nobody enters any more so shortly before it leaves
const AHEAD := 0.12          # where people are told to be is where the cabin will be at their next turn

static var all: Array[Car] = []      # with guests, in the city on screen
static var took := [0, 0, 0.0]       # guests who went up, who came down, and the longest that took, for scripts/dev/simulation.gd

class Car:
	var pts: Array[Vector3] = []     # the track
	var cum: Array[float] = [0.0]
	var halts: Array[float] = []     # how far along it the cabin stops
	var plan: Array = []             # [until, from, to, stop or -1], one after the other, up and down again
	var off := 0.0
	var home := Transform3D()        # the frame of the sight
	var riders: Array[People.Person] = []

	func _init(d: Dictionary) -> void:
		for p in d.pts:
			pts.append(Vector3(p[0], p[1], p[2]))
			if pts.size() > 1: cum.append(cum[-1] + pts[-1].distance_to(pts[-2]))
		for i in d.stops: halts.append(cum[int(i)])
		off = d.off
		var t := 0.0
		var n := halts.size()
		for k in 2 * n - 2:
			var a := k if k < n else 2 * n - 2 - k
			var b := a + 1 if k < n - 1 else a - 1
			t += float(d.stay[a])
			plan.append([t, halts[a], halts[a], a])
			t += absf(halts[b] - halts[a]) / float(d.speed) + 0.8      # it sets off and stops gently
			plan.append([t, halts[a], halts[b], -1])

	func _now(t: float) -> Array:    # the line of the timetable, when it began, and what time it is
		var u := fposmod(t + off, plan[-1][0])
		var since := 0.0
		for q in plan:
			if u < q[0]: return [q, since, u]
			since = q[0]
		return [plan[0], 0.0, 0.0]

	## Where the floor of the cabin is, in the frame of the sight.
	func at(t: float) -> Vector3:
		var q := _now(t)
		var d := lerpf(q[0][1], q[0][2], smoothstep(q[1], q[0][0], q[2]))
		var j := clampi(cum.bsearch(d) - 1, 0, pts.size() - 2)
		return pts[j].lerp(pts[j + 1], clampf((d - cum[j]) / maxf(0.001, cum[j + 1] - cum[j]), 0, 1))

	func seat(t: float, n: int) -> Vector3: return home * (at(t) + Vector3(SEATS[n].x, 0, SEATS[n].y))

	func stop_at(t: float) -> int: return _now(t)[0][3]
	func leaves_in(t: float) -> float:
		var q := _now(t)
		return q[0][0] - q[2]

	func stop_near(y: float) -> int:
		var best := 0
		for i in halts.size(): if absf(_high(i) - y) < absf(_high(best) - y): best = i
		return best
	func _high(i: int) -> float: return pts[cum.find(halts[i])].y

	## A free place in the cabin, or -1
	func room() -> int:
		riders = riders.filter(func(p): return p.ride and p.ride.car == self and p.ride.seat >= 0)
		for n in SEATS.size(): if not riders.any(func(p): return p.ride.seat == n): return n
		return -1

## Somebody who waits for a cabin (seat < 0) or is in it.
class Ride:
	var car: Car
	var to := 0
	var from := 0
	var seat := -1
	var since := 0.0        # got in
	var began := 0.0
	var pos := Vector3.ZERO  # where they stood

## Adds the views from the platforms to the places where guests of a sight stand, with the ways there. Once, when the city is loaded.
static func enter() -> void:
	all.clear()
	took = [0, 0, 0.0]
	for id in Game.data.sites:
		var s: Dictionary = Game.data.sites[id]
		var home := Transform3D(Basis(Vector3.UP, s.ry), Vector3(s.x, 0, s.z))
		for st: Dictionary in s.stages:
			for mv: Dictionary in st.get("move", []):
				if mv.mode != "lift" or not st.has("spots") or st.spots.is_empty(): continue
				st.ground = st.spots.size()
				for d: Dictionary in mv.cars: if d.has("ways"): _views(st, d, home)

static func _views(st: Dictionary, d: Dictionary, home: Transform3D) -> void:
	var place := func(p: Array, w := 0) -> Array:
		var q := home * Vector3(p[0], p[1], p[2])
		return [q.x, q.y, q.z, w]
	var foot: Array = place.call(d.ways[0][0][-1])
	var base := 0           # whoever can get to this place can get to the lift
	for i in st.ground:
		if absf(st.spots[i][1] - foot[1]) < 0.3 and Vector2(st.spots[i][0] - foot[0], st.spots[i][2] - foot[2]).length() < Vector2(st.spots[base][0] - foot[0], st.spots[base][2] - foot[2]).length(): base = i
	var w := 2 + all.size()
	var car := Car.new(d)
	car.home = home
	all.append(car)
	for k in range(1, d.ways.size()):
		for way: Array in d.ways[k]:
			var enter_: Array = st.enter[base].duplicate()
			var leave_: Array = way.map(func(p): return place.call(p))
			leave_.reverse()
			leave_[-1][3] = w
			for p in d.ways[0][0]: leave_.append(place.call(p))
			leave_.append_array(st.leave[base])
			var out: Array = d.ways[0][0].duplicate()
			out.reverse()
			for p in out: enter_.append(place.call(p))
			enter_[-1][3] = w
			for p in way: enter_.append(place.call(p))
			st.spots.append(enter_[-1].slice(0, 3))
			st.enter.append(enter_)
			st.leave.append(leave_)

## A guest has come to the landing p.path[p.leg - 1].
static func call_for(p: People.Person, t: float) -> void:
	var r := Ride.new()
	r.car = all[int(p.path[p.leg - 1].w) - 2]
	r.from = r.car.stop_near(p.path[p.leg - 1].y)
	r.to = r.car.stop_near(p.path[p.leg].y)
	r.pos = p.pos
	r.began = t
	p.ride = r

## One turn of somebody who waits for a cabin or rides in it.
static func turn(p: People.Person, t: float) -> void:
	var r: Ride = p.ride
	p.moving = false
	if r.seat < 0:
		var c := r.car.home * r.car.at(t)
		p.want = atan2(c.x - p.pos.x, c.z - p.pos.z)
		if r.car.stop_at(t) != r.from or r.car.leaves_in(t) < LAST_CALL: return
		var n := r.car.room()
		if n < 0: return
		r.seat = n
		r.since = t
		r.car.riders.append(p)
	p.pos = r.car.seat(t + AHEAD, r.seat)
	if t - r.since < STEP_IN: p.pos = r.pos.lerp(p.pos, (t - r.since) / STEP_IN)
	elif r.car.stop_at(t) == r.to:       # there: out they walk
		p.lost += t - r.began
		took[0 if r.to > r.from else 1] += 1
		took[2] = maxf(took[2], t - r.began)
		p.ride = null
		p.from = Vector3.INF
	else:                                 # they look out
		var mid := r.car.home.origin
		p.want = atan2(p.pos.x - mid.x, p.pos.z - mid.z)
