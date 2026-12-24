class_name Stroll extends RefCounted
## A walk through the park: in by one of its gates, round the pond, out again by the same or another one. On the way some sit
## down on a bench or stand still and look at the water. The places come from tools/parks.py (Game.data.parks); a city
## without a park has none of this. tourism.gd says who goes there and when (state "park").
## Nobody here is on the map of the pavements (People.ok), so they go round nobody and only keep their own side of the walk.

const EASY := 0.68           # part of their usual pace
const SIT := 0.7             # so many of those who pass a free bench sit down
const WATER := 0.5           # so many stop once to look at the water

var people: People
var mid := Vector2.ZERO
var loop := PackedVector4Array()
var gates: Array[PackedVector4Array] = []      # from the pavement to the loop
var ends: Array[int] = []                      # and the point of it where they come in
var round_ := true                             # does the walk lead all the way round?
var benches := {}                              # number -> its seats
var by := {}                                   # point of the loop -> number of the bench there

func _init(p: People) -> void:
	people = p
	var d: Dictionary = Game.data.parks
	if not d.has("gates"): return
	mid = Vector2(d.mid[0], d.mid[1])
	loop = people.points3(d.loop)
	round_ = d.round
	for g: Dictionary in d.gates:
		gates.append(people.points3(g.way))
		ends.append(int(g.n))
	for q: Array in d.seats:
		var s := Life.Seat.new()
		s.kind = Life.BENCH
		s.group = int(q[0])
		s.pos = Vector3(q[2], q[3], q[4])
		s.ry = q[5]
		s.door = Vector2(q[6], q[8])
		s.y = q[7]
		s.way = PackedVector4Array([Vector4(s.pos.x + sin(s.ry) * 0.42, s.y, s.pos.z + cos(s.ry) * 0.42, 0)])
		benches.get_or_add(s.group, []).append(s)
		by[int(q[1])] = s.group

## Seconds one walk takes, more or less: a little more than once round, with a rest on a bench.
var _time := 0.0
func time() -> float:
	if _time == 0 and loop.size() > 1:
		for i in range(1, loop.size()): _time += people.xyz(loop[i]).distance_to(people.xyz(loop[i - 1])) / 1.5
		_time = _time * 1.2 + 25
	return _time

## The points of the loop from one gate to the other: never just a few steps.
func _around(a: int, b: int, dice: float) -> Array[int]:
	var out: Array[int] = []
	var n := loop.size()
	if round_:
		var dir := 1 if dice < 0.5 else -1
		var far := posmod((b - a) * dir, n)
		if far < n * 0.4: far += n
		for i in far + 1: out.append(posmod(a + i * dir, n))
		return out
	var turn := 0 if dice < 0.5 else n - 1          # to one end first
	for to: int in [turn, b]:
		while a != to:
			out.append(a)
			a += signi(to - a)
	out.append(b)
	return out

## They are at a gate. t.here is the one they will leave by.
func enter(t: Tourism.Tourist) -> void:
	var p: People.Person = t.body
	if not p: return
	var g := t.group
	var a := int(t.goal.substr(2))
	var b := int(t.here.substr(2))
	var pts := gates[a].duplicate()
	var first := pts.size()
	var knots := _around(ends[a], ends[b], g.dice(-1000 - t.step) if g else randf())
	p.stops.clear()
	for i in knots.size():
		pts.append(loop[knots[i]])
		if by.has(knots[i]): p.stops.append([first + i, by[knots[i]]])
	if randf() < WATER: p.stops.append([first + randi() % knots.size(), -1])
	p.stops.sort_custom(func(x, y): return x[0] < y[0])
	pts.append_array(people.reversed(gates[b]))
	var side := randf_range(-0.16, 0.16)
	if g: side = 0.24 if g.members.find(t) % 2 else -0.24
	p.state = "park"
	people.go(p, _beside(pts, side))
	p.brisk = p.speed
	if not p.band: p.speed *= EASY

## The same way a little further to the right; the first and the last point stay.
func _beside(pts: PackedVector4Array, side: float) -> PackedVector4Array:
	var out := pts.duplicate()
	for i in range(1, pts.size() - 1):
		var d := Vector2(pts[i + 1].x - pts[i - 1].x, pts[i + 1].z - pts[i - 1].z).normalized() * side
		out[i] = Vector4(pts[i].x - d.y, pts[i].y, pts[i].z + d.x, 0)
	return out

func leave(p: People.Person) -> void:
	if p.brisk > 0: p.speed = p.brisk
	p.brisk = 0
	p.stops.clear()

## Is there something to stop for here? True if they do. Those who belong together stop together.
func turn(p: People.Person) -> bool:
	if p.stops.is_empty() or p.leg <= int(p.stops[0][0]): return false
	var bench: int = p.stops.pop_front()[1]
	var all: Array = p.band.people if p.band else [p]
	if all[0] != p or Weather.wet() or Game.tourism.time_left(p.trip) < 0: return false      # (late: they want to get home)
	if not all.all(func(q): return q.state == "park" and q.grow >= 1 and q.pos.distance_to(p.pos) < 4): return false
	if bench < 0:
		var time := randf_range(4, 9)
		for q: People.Person in all:
			q.buy = time + randf()
			q.want = atan2(mid.x - q.pos.x, mid.y - q.pos.z)
		return true
	var free: Array = benches[bench].filter(func(s): return not s.who)
	if free.size() < all.size() or randf() > SIT: return false
	var time := people.life.how_long(free[0])
	for i in all.size():
		all[i].stops.clear()
		people.life._set_off(all[i], free[i], time)
	return true
