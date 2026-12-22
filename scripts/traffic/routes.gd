class_name Routes extends RefCounted
## Finds the way: a trip through the city, another way round a jam, the shortest way for an errand.

var map: StreetMap
var spots := {}                     # the junctions by number, for route()
var names := PackedStringArray()
var exits: Array[Array] = []        # lanes that begin there
var streets: Array[Way] = []
var tolls := 0                      # the street whose cost was worked out last
var plans := {}                     # what plan() has found so far

func _init(m: StreetMap) -> void: map = m

## The way that feels shortest right now (Dijkstra). Works on numbers, because a trip asks for two or three of these at once.
## bad: streets to keep out of if there is any other way; back: the street that would be a U-turn.
func route(a: String, b: String, bad := {}, back: Way = null) -> Array:
	if spots.is_empty(): _number()
	var from: int = spots[a]
	var goal: int = spots[b]
	var dist := PackedFloat32Array()
	var prev := PackedInt32Array()
	dist.resize(names.size())
	dist.fill(INF)
	prev.resize(names.size())
	dist[from] = 0
	var todo := PackedInt32Array([from])
	while not todo.is_empty():
		var k := 0
		var near := INF
		for i in todo.size():
			var x := dist[todo[i]]
			if x < near:
				near = x
				k = i
		var u := todo[k]
		if u == goal: break
		todo[k] = todo[-1]
		todo.resize(todo.size() - 1)
		for w: Way in exits[u]:
			var v := w.goes
			var d := near + w.cost
			if u == from and back:
				if w == back: continue
			if bad and bad.has(w): d += 250.0
			var old := dist[v]
			if d >= old: continue
			if old == INF: todo.append(v)
			dist[v] = d
			prev[v] = u
	if dist[goal] == INF: return []
	var p := [b]
	while goal != from:
		goal = prev[goal]
		p.push_front(names[goal])
	return p

## Gives every junction a number.
func _number() -> void:
	streets.assign(map.lanes.values())
	for w in streets:
		for n in [w.a, w.b]:
			if spots.has(n): continue
			spots[n] = names.size()
			names.append(n)
			exits.append(map.out.get(n, []))
		w.goes = spots[w.b]
		w.cost = _cost(w)

## How full the streets are: a few at a time, all of them within a second.
func look_around() -> void:
	for i in mini(4, streets.size()):
		tolls = (tolls + 1) % streets.size()
		streets[tolls].cost = _cost(streets[tolls])

## How long a street feels: the fuller, the longer.
func _cost(w: Way) -> float:
	var used := 0.0
	for o in w.cars: used += o.half * 2 + 0.9
	var f := used / maxf(4.0, w.length)
	return w.street / w.pace + w.length * 2.0 * f + (40.0 if f > 0.75 else 0.0)

## Another way to the same place, around whatever is full right now. The first streets of the old way count as blocked.
func detour(c: Car) -> bool:
	var s := c.segs[c.si]
	var goal := c.segs[-1]
	var t := c.next()
	if s.node != "" or t == null or t.node == "" or s == goal: return false
	var bad := {t.to: true}
	var on := c.next(3)
	if on and on.node != "" and t.to.length < c.half * 2 + 0.9: bad[on.to] = true
	var ids := route(s.b, goal.a, bad, map.lanes.get(s.b + ">" + s.a))
	if ids.is_empty() or (ids.size() > 1 and ids[-2] == goal.b) or (ids.size() == 1 and goal.b == s.a): return false
	ids.push_front(s.a)
	ids.append(goal.b)
	var way := map.segments(ids)
	if way.size() < 2 or (way[1] == t and (way.size() < 4 or way[3] == on)): return false
	c.segs = c.segs.slice(0, c.si) + way
	c.total = c.done - c.d
	for q in way: c.total += q.length
	return true

## Shortest way from a place on one lane to a place on another, without turning on the spot or leaving town.
## from / to = {a, b, d}
func plan(from: Dictionary, to: Dictionary) -> Array[Way]:
	if from.a == to.a and from.b == to.b and to.d > from.d + 0.5: return [map.lanes[from.a + ">" + from.b]]
	var goal: String = to.a + ">" + to.b
	var key: String = from.a + ">" + from.b + ">" + goal
	if plans.has(key): return plans[key]
	var dist := {}
	var prev := {}
	var todo := {}
	var grow := func(w: Way, d: float, k: String) -> void:
		for o: Way in map.out.get(w.b, []):
			if o.b == w.a or o.b.begins_with("far"): continue
			var q := o.a + ">" + o.b
			if not dist.has(q) or d + o.street < dist[q]:
				dist[q] = d + o.street
				prev[q] = k
				todo[q] = o
	grow.call(map.lanes[from.a + ">" + from.b], 0.0, "")
	while not todo.is_empty():
		var k := ""
		for q: String in todo:
			if k == "" or dist[q] < dist[k]: k = q
		if k == goal: break
		var w: Way = todo[k]
		todo.erase(k)
		grow.call(w, dist[k], k)
	var ids: Array = []
	if dist.has(goal):
		var k := goal
		while k != "":
			ids.push_front(k.split(">")[1])
			k = prev[k]
		ids = [from.a, from.b] + ids
	plans[key] = map.segments(ids) if ids.size() > 1 else ([] as Array[Way])
	return plans[key]

## A trip runs from gate to gate, usually through some junction on the way, never turning on the spot.
func trip() -> Array[Way]:
	for i in 60:
		var a: String = map.gates.pick_random()
		var b: String = map.gates.pick_random()
		if a == b and map.gates.size() > 1: continue
		var q := []
		if a == b:                      # a town with a single road in and out: a round through its streets
			var m: String = map.forks.pick_random()
			var n: String = map.forks.pick_random()
			q = route(a, m)
			q.append_array(route(m, n).slice(1))
			q.append_array(route(n, b).slice(1))
		elif randf() < 0.75:
			var m: String = map.forks.pick_random()
			q = route(a, m)
			q.append_array(route(m, b).slice(1))
		else:
			q = route(a, b)
		var fine: bool = q.size() > 1 and q[-1] == b
		for j in range(2, q.size()):
			if q[j] == q[j - 2]: fine = false
		if fine: return map.segments(q)
	return []
