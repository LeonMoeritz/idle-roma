class_name Metro extends Node3D
## Shanghai's ring line: trains of three cars that all go the same way round on one beam over the streets and the harbour
## (tools/web/js/metro.js builds the beam, the portals and the stations; extras.metro says where it runs).
## Once the project is bought tourists ride it: up in the lift, along the platform, and through the doors of a train that has room.

const TRAINS := 3
const CARS := 3
const TOP := 9.0           # metres a second between two stations
const PULL := 1.9          # how it gathers and loses speed
const DWELL := 5.0         # seconds with the doors open
const APART := 9.0         # so far behind the last car of the train in front the next one waits
const MOST := 5            # with one more for every CROWD people who wait
const CROWD := 14
const SEATS := 24          # in the three cars of a train
const ROOM := 22           # on a platform
const PLATFORM := 6.33     # its floor
const WAY := 4.6           # metres a second on the average, the stops counted in
const LIFT := 6.0          # seconds up or down, with the wait for it
const GLAD := 1.5          # people like to ride: they take it even if it needs that much longer than walking
const EACH := 0.35         # between two people at one door
const HOLD := 11.0         # no train waits longer than this

class Station extends Buses.Stop:
	var k := 0
	var line: Metro
	var frame := Transform3D()           # x towards the platform, z along the line
	var up := PackedVector4Array()       # from the foot of the lift to the platform
	var spots: Array[Vector4] = []
	var foot := Vector2.ZERO
	func ride(to: Buses.Stop) -> float: return line.takes(self, to)
	func out(p: People.Person) -> PackedVector4Array:
		var w := up.duplicate()
		w.reverse()
		w[-2].w = up[0].w
		w[-1].w = 0
		return PackedVector4Array([Vector4(p.pos.x, p.pos.y, p.pos.z, 0)]) + w

class Train:
	var s := 0.0           # its middle, along the line
	var v := 0.0
	var next := 0          # the station it is on its way to
	var rest := 0.0
	var stood := 0.0
	var cars: Array[MeshInstance3D] = []

var trains: Array[Train] = []
var pts := PackedVector2Array()
var stops := PackedFloat32Array()
var length := 0.0
var step := 1.0
var car := 3.65
var y := 6.0
var stations: Array[Station] = []
var bought := false
var people: People
var near_ := {}             # place -> [[station, metres on foot], ...]
var aboard := {}            # Person -> the train they are in or getting into
var rode := 0
var came := 0
var look_in := 0.0

func setup(main: Main) -> void:
	for t in trains: for c in t.cars: c.queue_free()
	trains.clear()
	pts.clear()
	stops.clear()
	var m: Dictionary = Game.data.extras.get("metro", {})
	visible = not m.is_empty()
	if m.is_empty(): return
	for i in range(0, m.pts.size(), 2): pts.append(Vector2(m.pts[i], m.pts[i + 1]))
	step = pts[0].distance_to(pts[1])
	length = step * pts.size()
	for q: Array in m.stops: stops.append(q[0] * step)
	car = m.car
	y = m.top + 0.03
	run(1, main)

## So many trains are on the line; the new ones set off from the stations furthest from the others.
func run(n: int, main: Main = get_parent()) -> void:
	if stops.is_empty(): return
	while trains.size() > n: for c in trains.pop_back().cars: c.queue_free()
	while trains.size() < n:
		var t := Train.new()
		t.next = _empty()
		t.s = stops[t.next]
		t.rest = DWELL
		for k in CARS:
			var c := main.mesh("metro_head" if k != 1 else "metro_car", self)
			Sunlight.moves(c)
			t.cars.append(c)
		trains.append(t)
		_place(t)
	trains.sort_custom(func(a, b): return a.s < b.s)      # each one looks at the next in the list

func _empty() -> int:
	var best := 0
	var most := -1.0
	for i in stops.size():
		var room := length
		for t in trains: room = minf(room, minf(fposmod(stops[i] - t.s, length), fposmod(t.s - stops[i], length)))
		if room > most:
			most = room
			best = i
	return best

func places() -> Array:
	return Array(stops).map(func(s): return Vector3(at(s).x, y, at(s).y))

## The platforms, and which places can be reached from them. After the people are there: their lifts are part of the lifts of the city.
func open(p: People) -> void:
	people = p
	stations.clear()
	near_.clear()
	aboard.clear()
	rode = 0
	came = 0
	if stops.is_empty() or not Game.data.ways.keys().any(func(w): return ">s:m" in w or w.begins_with("s:m")): return
	var m: Dictionary = Game.data.extras.metro
	for k in stops.size():
		var s := Station.new()
		var i := int(m.stops[k][0])
		var u := (pts[(i + 1) % pts.size()] - pts[i]).normalized()
		var side: float = m.stops[k][1]
		var out: float = m.stops[k][2] if m.stops[k].size() > 2 else 2.75
		s.id = "m%d" % k
		s.k = k
		s.line = self
		s.frame = Transform3D(Basis(Vector3(u.y, 0, -u.x) * side, Vector3.UP, Vector3(u.x, 0, u.y)), Vector3(pts[i].x, 0, pts[i].y))
		var spot := func(x: float, h: float, z: float, w := 0.0) -> Vector4:
			var q := s.frame * Vector3(x, h, z)
			return Vector4(q.x, q.y, q.z, w)
		var lift := Lifts.Car.new({"pts": [[out, 0.16, -4.05], [out, PLATFORM, -4.05]], "stops": [0, 1], "off": k * 2.3, "stay": [2.6, 2.6], "speed": 3.2})
		lift.home = s.frame
		s.up = PackedVector4Array([spot.call(out, 0.12, -4.95, Lifts.all.size() + 2.0), spot.call(1.75, PLATFORM, -4.05), spot.call(1.62, PLATFORM, -3.4)])
		Lifts.all.append(lift)
		for n in 12: for x: float in [1.5, 1.95]: s.spots.append(spot.call(x + 0.05 * (n % 2), PLATFORM, 0.35 * (n / 2 + 1) * (1.0 if n % 2 else -1.0) * 1.9 + 0.35))
		s.foot = Vector2(s.up[0].x, s.up[0].z)
		s.stand = Vector2(s.frame.origin.x, s.frame.origin.z)
		s.door = s.stand - Vector2(u.y, -u.x) * side
		s.along = u
		stations.append(s)
	for key: String in Game.data.ways:
		for q: PackedStringArray in [key.split(">"), PackedStringArray([key.get_slice(">", 1), key.get_slice(">", 0)])]:
			if not q[0].begins_with("s:m") or not q[0].substr(3).is_valid_int(): continue
			var w: Array = Game.data.ways[key][0]
			var long := 0.0
			for i in range(2, w.size(), 2): long += Vector2(w[i] - w[i - 2], w[i + 1] - w[i - 1]).length()
			near_.get_or_add(q[1], []).append([stations[int(q[0].substr(3))], long])

func serves() -> bool: return bought and trains.size() > 1

func takes(a: Buses.Stop, b: Buses.Stop) -> float: return fposmod(stops[(b as Station).k] - stops[(a as Station).k], length) / WAY

## The two stations that make the quickest way from one place to another, or nothing if walking is as quick.
func between(from: String, to: String) -> Array:
	var best := Game.tourism.far(from, to) / Tourism.WALK * GLAD
	var pair := []
	for a: Array in near_.get(from, []):
		if a[0].waiting.size() >= ROOM: continue
		for b: Array in near_.get(to, []):
			if a[0] == b[0]: continue
			var t: float = (a[1] + b[1]) / Tourism.WALK + takes(a[0], b[0]) + 2 * LIFT + length / WAY / trains.size() * 0.35
			if t < best:
				best = t
				pair = [a[0], b[0]]
	return pair

func join(s: Station, p: People.Person) -> Vector4:
	var free := s.spots.filter(func(q): return not s.waiting.any(func(o): return o.path[-1] == q))
	if free.is_empty(): return Vector4.INF
	s.waiting.append(p)
	p.stop = s
	return free[randi() % mini(6, free.size())]

## From the platform into the car, through one of the six doors.
func _steps(s: Station, n: int) -> PackedVector4Array:
	var z := (1 - n % 3) * car + (0.86 if n % 2 else -0.86) * (car - 0.35) / 3.3
	var out := PackedVector4Array()
	for x: float in [1.3, 0.75]:
		var q := s.frame * Vector3(x, PLATFORM, z)
		out.append(Vector4(q.x, q.y, q.z, 0))
	return out

func taken(t: Train) -> int:
	for p: People.Person in aboard.keys(): if p.state not in ["board", "ride"]: aboard.erase(p)
	return aboard.values().count(t)

## A train has stopped: first those who get off, then those who wait, each at the nearest door.
func _pull_up(t: Train, s: Station) -> void:
	s.doors.clear()
	t.stood = 0
	var doors := [0, 0, 0, 0, 0, 0]
	for p: People.Person in s.riders.duplicate():
		if aboard.get(p) != t: continue
		s.riders.erase(p)
		aboard.erase(p)
		var n := doors.find(doors.min())
		var off := _steps(s, n)
		off.reverse()
		people.from_bus(p, off, 0.4 + doors[n] * EACH, s.out(p).slice(1))
		doors[n] += 1
		came += 1
	var room := SEATS - taken(t)
	for p: People.Person in s.waiting.duplicate():
		if room <= 0: break
		if p.state != "wait": continue
		var best := 0
		for n in 6:
			var q := _steps(s, n)[0]
			var o := _steps(s, best)[0]
			if Vector2(q.x - p.pos.x, q.z - p.pos.z).length() + doors[n] * 0.8 < Vector2(o.x - p.pos.x, o.z - p.pos.z).length() + doors[best] * 0.8: best = n
		p.state = "board"
		aboard[p] = t
		people.go(p, _steps(s, best))
		p.t = 0.5 + doors[best] * EACH
		doors[best] += 1
		s.waiting.erase(p)
		s.doors.append(p)
		room -= 1
		rode += 1

func _all_in(t: Train) -> bool:
	return stations.is_empty() or t.stood > HOLD or not stations[t.next].doors.any(func(p): return p.state == "board" and aboard.get(p) == t)

## More trains when many wait, fewer when the platforms are empty again.
func _demand() -> void:
	if not serves(): return
	var many := 0
	for s in stations: many += s.waiting.size()
	var n := clampi(TRAINS + many / CROWD, TRAINS, MOST)
	if n > trains.size(): run(trains.size() + 1)
	elif n < trains.size() and trains.size() > TRAINS and many < CROWD / 2:
		for i in trains.size():
			if trains[i].rest <= 0 or taken(trains[i]) > 0: continue
			for c in trains[i].cars: c.queue_free()
			trains.remove_at(i)
			return

func reset() -> void:
	aboard.clear()
	for s in stations:
		s.waiting.clear()
		s.riders.clear()
		s.doors.clear()

func update(dt: float, here: bool) -> void:
	visible = here and not trains.is_empty()
	if trains.is_empty(): return
	dt = minf(dt, 0.1)
	look_in -= dt
	if look_in <= 0:
		look_in = 4.0
		_demand()
	for i in trains.size():
		var t := trains[i]
		if t.rest > 0:
			t.rest -= dt
			t.stood += dt
			if t.rest <= 0 and not _all_in(t): t.rest = 0.1
			if t.rest <= 0: t.next = (t.next + 1) % stops.size()
			continue
		var goal := fposmod(stops[t.next] - t.s, length)
		var ahead := (fposmod(trains[(i + 1) % trains.size()].s - t.s, length) if trains.size() > 1 else length) - CARS * car - APART
		t.v = minf(minf(t.v + PULL * dt, TOP), sqrt(2 * PULL * maxf(0, minf(goal, ahead))) + 0.02)
		if goal < 0.06 or goal > length - 0.5:
			t.s = stops[t.next]
			t.v = 0
			t.rest = DWELL
			if not stations.is_empty(): _pull_up(t, stations[t.next])
		else: t.s = fposmod(t.s + minf(t.v * dt, goal), length)
		if visible: _place(t)

func at(s: float) -> Vector2:
	var d := fposmod(s, length) / step
	var i := int(d) % pts.size()
	return pts[i].lerp(pts[(i + 1) % pts.size()], d - int(d))

func _place(t: Train) -> void:
	for k in CARS:
		var s := t.s + (1 - k) * car
		var a := at(s + car * 0.3)
		var b := at(s - car * 0.3)
		var mid := (a + b) / 2
		t.cars[k].position = Vector3(mid.x, y, mid.y)
		t.cars[k].rotation.y = atan2(a.x - b.x, a.y - b.y) + (PI if k == 2 else 0.0)
