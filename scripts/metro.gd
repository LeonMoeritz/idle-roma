class_name Metro extends Node3D
## Hong Kong's ring line: trains of three cars that all go the same way round on one beam over the streets and the harbour
## (tools/web/js/metro.js builds the beam, the portals and the stations; extras.metro says where it runs).

const TRAINS := 3
const CARS := 3
const TOP := 9.0           # metres a second between two stations
const PULL := 1.9          # how it gathers and loses speed
const DWELL := 5.0         # seconds with the doors open
const APART := 9.0         # so far behind the last car of the train in front the next one waits

class Train:
	var s := 0.0           # its middle, along the line
	var v := 0.0
	var next := 0          # the station it is on its way to
	var rest := 0.0
	var cars: Array[MeshInstance3D] = []

var trains: Array[Train] = []
var pts := PackedVector2Array()
var stops := PackedFloat32Array()
var length := 0.0
var step := 1.0
var car := 3.65
var y := 6.0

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

func stations() -> Array:
	return Array(stops).map(func(s): return Vector3(at(s).x, y, at(s).y))

func update(dt: float, here: bool) -> void:
	visible = here and not trains.is_empty()
	if trains.is_empty(): return
	dt = minf(dt, 0.1)
	for i in trains.size():
		var t := trains[i]
		if t.rest > 0:
			t.rest -= dt
			if t.rest <= 0: t.next = (t.next + 1) % stops.size()
			continue
		var goal := fposmod(stops[t.next] - t.s, length)
		var ahead := (fposmod(trains[(i + 1) % trains.size()].s - t.s, length) if trains.size() > 1 else length) - CARS * car - APART
		t.v = minf(minf(t.v + PULL * dt, TOP), sqrt(2 * PULL * maxf(0, minf(goal, ahead))) + 0.02)
		if goal < 0.06 or goal > length - 0.5:
			t.s = stops[t.next]
			t.v = 0
			t.rest = DWELL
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
