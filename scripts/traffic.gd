class_name Traffic extends Node3D
## Cars drive on the right, keep their distance, take turns at junctions, give way on the roundabout,
## keep crossings clear and stop for people. Lanes and turns come from data/rome.json.

## A lane between two junctions (a, b) or a turn inside one (node, from, to).
class Way:
	var i := 0
	var pts := PackedVector2Array()
	var cum := PackedFloat32Array()
	var length := 0.0
	var zebras: Array = []          # [number of the crossing, distance]
	var cars: Array[Car] = []
	var a := ""
	var b := ""
	var street := 0.0
	var ring := false
	var outer := false
	var node := ""
	var from: Way
	var to: Way
	var bend := 0.0
	var clash := {}
	var turns: Array[Way] = []
	var tracks: Array = []   # where it crosses the railway: [from, to, middle]

var in_view := func(_p: Vector3) -> bool: return true   # is it in the picture, or close enough to throw a shadow into it?

class Car:
	var at := Transform3D()
	var placed := false
	var kind := ""
	var i := 0
	var half := 1.0
	var top := 5.0
	var segs: Array[Way] = []
	var si := 0
	var d := 0.0
	var v := 0.0
	var still := 0.0
	var blocked := 0.0
	var gone := 0.0
	var wait := 0.0
	var ry := INF
	var shown := 0.0
	var total := 0.0
	var done := 0.0
	var lead: Car
	var held: Array[String] = []   # junctions it has a place in
	var pos := Vector2.INF
	var tint := Color.WHITE
	var mesh: Node3D          # Vespas, and the bus are models of their own
	var on := true            # in the streets at all
	var loop := false         # a bus goes round and round
	var served: Buses.Stop    # the stop it is at, or has just left
	var dwell := 0.0          # how much longer it stays
	var errand := false       # sent on a way of its own by parking.gd, otherwise a car like any other
	var size := 1.0
	var stop := 0.0
	var arrived := false
	var seen := true          # in the picture
	var late := randf() * 0.05   # seconds it has not been moved for, because nobody can see it

## At any moment a crossing belongs to the people on it or to a car, never to both.
class Zebra:
	var busy := false
	var ask := false
	var car := false
	var kept := 0.0      # seconds it stays with a car that does not get a say in every frame
	var turn := 0.0      # seconds people leave to the cars
	var rest := 0.0

const LATE := 0.051      # cars out of sight move only this often: as much as a slow device leaves between two frames anyway
const BOX := AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))
var people: People
var buses: Buses
var signals: Signals
var shut := Callable()               # (x, z) -> are the barriers of a level crossing down here?
var halts := {}                     # part of the bus round -> stops on it
var ways: Array[Way] = []
var lanes := {}
var turns := {}
var out := {}
var zebras: Array[Zebra] = []
var cars: Array[Car] = []
var sets := {}
var holds := {}                     # junction -> [[car, turn], ...]
var in_ring := {}                   # junction -> turns that come off a roundabout
var gates: Array[String] = []
var crossings: Array[String] = []
var deg := {}
var beams := MultiMesh.new()
var beam_node := MultiMeshInstance3D.new()

## Where two streets meet in a bend, the lane on the inside ends behind the start of the next one and the lane on the
## outside before it. Both are bent to a point in the middle, so that nobody has to jump or turn back.
func _join(paths: Array) -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	for q in paths:
		var line := PackedVector2Array()
		for p in q.pts: line.append(Vector2(p[0], p[1]))
		all.append(line)
	for i in paths.size():
		var q: Dictionary = paths[i]
		if q.has("node") or int(deg.get(q.b, 0)) != 2: continue
		for j in paths.size():
			var o: Dictionary = paths[j]
			if o.has("node") or o.a != q.b or o.b == q.a: continue
			var last := all[i][-1]
			var first := all[j][0]
			var mid := (last + first) / 2
			for k in all[i].size(): all[i][k] += (mid - last) * (1 - smoothstep(0, 5, all[i][k].distance_to(last)))
			for k in all[j].size(): all[j][k] += (mid - first) * (1 - smoothstep(0, 5, all[j][k].distance_to(first)))
			var n := mini(6, mini(all[i].size(), all[j].size()) - 1)   # and the bend itself gets round
			var from := all[i].size() - 1 - n
			var bend := all[i].slice(from) + all[j].slice(1, n + 1)
			for pass_ in 10:
				var old := bend.duplicate()
				for k in range(1, bend.size() - 1): bend[k] = (old[k - 1] + old[k] * 2 + old[k + 1]) / 4
			for k in n + 1:
				all[i][from + k] = bend[k]
				all[j][k] = bend[n + k]
	return all

func setup() -> void:
	var D: Dictionary = Game.data.traffic
	deg = D.deg
	for i in int(D.zebras): zebras.append(Zebra.new())
	var joined := _join(D.paths)
	for q in D.paths:
		var w := Way.new()
		w.i = ways.size()
		ways.append(w)
		w.pts = joined[w.i]
		w.cum.append(0)
		for i in range(1, w.pts.size()): w.cum.append(w.cum[-1] + w.pts[i].distance_to(w.pts[i - 1]))
		w.length = w.cum[-1]
		_find_tracks(w)
		w.zebras = q.zebras
		w.zebras.sort_custom(func(a, b): return a[1] < b[1])   # in driving order
		if q.has("node"):
			w.node = q.node
			w.bend = q.bend
			for c in q.clash: w.clash[int(c)] = true
		else:
			w.a = q.a; w.b = q.b; w.ring = q.ring; w.outer = q.outer; w.street = q.street
			lanes[w.a + ">" + w.b] = w
			if not out.has(w.a): out[w.a] = []
			out[w.a].append(w)
	for w in ways:
		if w.node == "": continue
		w.from = ways[int(D.paths[w.i].from)]
		w.to = ways[int(D.paths[w.i].to)]
		w.from.turns.append(w)
		turns["%d>%d" % [w.from.i, w.to.i]] = w
		if w.from.ring: in_ring.get_or_add(w.node, []).append(w)
	for n: String in deg:
		if n.begins_with("far"): gates.append(n)
		if deg[n] > 2: crossings.append(n)
	for id in Game.data.cars:
		var k: Dictionary = Game.data.cars[id]
		k.n = int(Game.data.traffic.counts.get(id, 0))
		if not k.n: continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
		mm.mesh = load("res://models/car_%s.res" % id)
		mm.instance_count = int(k.n)
		for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)
		sets[id] = mm
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.custom_aabb = BOX
		node.material_override = ShaderMaterial.new()
		node.material_override.shader = preload("res://shaders/tinted.gdshader")
		Sunlight.moves(node)
		add_child(node)
		for i in int(k.n):
			var c := Car.new()
			c.kind = id
			c.i = i
			c.half = k.len / 2
			c.top = k.speed * (0.9 + randf() * 0.2)
			cars.append(c)
			_hide(c)
			start(c, true)
	var counts: Dictionary = Game.data.traffic.counts
	var colors := [["#55c7b0", "#d92f36"], ["#d92f36", "#ffffff"], ["#ffc629", "#2f62c9"], ["#7aa7ff", "#ffc629"], ["#ffffff", "#d92f36"], ["#f58ab0", "#ffffff"]]
	for i in mini(int(counts.get("vespa", 0)), 6): _own("vespa", "res://models/vespa%d.res" % i, 0.65, 6.6 + randf())
	for i in int(Game.data.bus.count):
		var c := _own("bus", "res://models/bus.res", 2.35, 4.6)
		c.loop = true
		c.i = i
	_make_beams()

var mat: Material
## A vehicle with a model of its own, parked out of sight until it is needed.
func _own(kind: String, model: String, half: float, top: float) -> Car:
	var c := Car.new()
	c.kind = kind
	c.half = half
	c.size = half
	c.top = top
	c.on = false
	var m := MeshInstance3D.new()
	m.mesh = load(model)
	m.material_override = mat
	Sunlight.moves(m)
	add_child(m)
	m.visible = false
	c.mesh = m
	cars.append(c)
	return c

## A car of the underground car park.
func add_guest(kind: String, node: Node3D, half: float, top: float) -> Car:
	var c := Car.new()
	c.kind = kind; c.half = half; c.size = half; c.top = top
	c.on = false; c.errand = true; c.mesh = node
	cars.append(c)
	beams.instance_count = cars.size()
	return c

## Vespas and the buses come with their city projects.
func show_kind(kind: String, on: bool) -> void:
	for c in cars:
		if c.kind != kind or c.on == on: continue
		c.on = on
		c.mesh.visible = on
		if on: start(c, true)
		else:
			_release(c)
			c.segs = []
			c.pos = Vector2.INF

func _make_beams() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for q in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			var t: float = q[0] / 5.0
			st.set_uv(Vector2(q[1] * 0.5 + 0.5, t))
			st.add_vertex(Vector3(q[1] * (0.55 + t * 1.15), 0, t * 5.2))
	beams.transform_format = MultiMesh.TRANSFORM_3D
	beams.mesh = st.commit()
	beams.instance_count = cars.size()
	beam_node.multimesh = beams
	beam_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_node.custom_aabb = BOX
	beam_node.material_override = ShaderMaterial.new()
	beam_node.material_override.shader = preload("res://shaders/beam.gdshader")
	add_child(beam_node)

# ---- trips ----
func route(a: String, b: String) -> Array:
	var dist := {a: 0.0}
	var prev := {}
	var todo := {a: true}
	while not todo.is_empty():
		var u := ""
		for n: String in todo:
			if u == "" or dist[n] < dist[u]: u = n
		if u == b: break
		todo.erase(u)
		for w: Way in out.get(u, []):
			var d: float = dist[u] + w.street
			if not dist.has(w.b) or d < dist[w.b]:
				dist[w.b] = d
				prev[w.b] = u
				todo[w.b] = true
	if not dist.has(b): return []
	var p := [b]
	while p[0] != a: p.push_front(prev[p[0]])
	return p

func segments(ids: Array, loop := false) -> Array[Way]:
	var s: Array[Way] = []
	var n := ids.size()
	for i in (n if loop else n - 1):
		var w: Way = lanes[ids[i] + ">" + ids[(i + 1) % n]]
		s.append(w)
		var nx: String = ids[(i + 2) % n] if loop or i + 2 < n else ""
		if nx != "" and deg[ids[(i + 1) % n]] > 2:
			s.append(turns["%d>%d" % [w.i, lanes[ids[(i + 1) % n] + ">" + nx].i]])
	return s

## Shortest way from a place on one lane to a place on another, without turning on the spot or leaving town.
## from / to = {a, b, d}
var plans := {}
func plan(from: Dictionary, to: Dictionary) -> Array[Way]:
	if from.a == to.a and from.b == to.b and to.d > from.d + 0.5: return [lanes[from.a + ">" + from.b]]
	var goal: String = to.a + ">" + to.b
	var key: String = from.a + ">" + from.b + ">" + goal
	if plans.has(key): return plans[key]
	var dist := {}
	var prev := {}
	var todo := {}
	var grow := func(w: Way, d: float, k: String) -> void:
		for o: Way in out.get(w.b, []):
			if o.b == w.a or o.b.begins_with("far"): continue
			var q := o.a + ">" + o.b
			if not dist.has(q) or d + o.street < dist[q]:
				dist[q] = d + o.street
				prev[q] = k
				todo[q] = o
	grow.call(lanes[from.a + ">" + from.b], 0.0, "")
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
	plans[key] = segments(ids) if ids.size() > 1 else ([] as Array[Way])
	return plans[key]

## Keep a stretch of lane free for a vehicle that is about to pull out; back = how far behind its place it needs.
func claim(c: Car, a: String, b: String, d: float, back := 0.0) -> bool:
	var s: Way = lanes[a + ">" + b]
	var h := c.size + back / 2
	if not room_at(s, d - back / 2, h): return false
	_release(c)
	c.segs = [s]; c.si = 0; c.d = d - back / 2; c.half = h; c.v = 0; c.on = false
	s.cars.append(c)
	return true

func send(c: Car, segs: Array[Way], d: float, stop: float) -> void:
	_release(c)
	c.segs = segs; c.si = 0; c.d = d; c.stop = stop; c.half = c.size; c.v = 0; c.on = true; c.arrived = false
	c.still = 0; c.blocked = 0; c.gone = 0; c.shown = 1; c.done = d; c.total = 0
	for s in segs: c.total += s.length
	segs[0].cars.append(c)

func room_ahead(c: Car, m: float) -> bool:
	for o in c.segs[c.si].cars:
		if o != c and o.d >= c.d and o.d - o.half <= c.d + c.half + m: return false
	return true

func let_out(c: Car) -> void:
	_release(c)
	c.segs = []
	c.on = false
	c.half = c.size
	c.pos = Vector2.INF

## The point of a lane nearest to a spot.
func nearest(s: Way, p: Vector2) -> float:
	var best := INF
	var d := 0.0
	for i in s.pts.size() - 1:
		var a := s.pts[i]
		var u := s.pts[i + 1] - a
		var t := clampf((p - a).dot(u) / maxf(1e-6, u.length_squared()), 0, 1)
		var q := (p - a - u * t).length()
		if q < best:
			best = q
			d = s.cum[i] + (s.cum[i + 1] - s.cum[i]) * t
	return d

## A trip runs from gate to gate, usually through some junction on the way, never turning on the spot.
func trip() -> Array[Way]:
	for i in 60:
		var a: String = gates.pick_random()
		var b: String = gates.pick_random()
		if a == b and gates.size() > 1: continue
		var q := []
		if a == b:                      # a town with a single road in and out: a round through its streets
			var m: String = crossings.pick_random()
			var n: String = crossings.pick_random()
			q = route(a, m)
			q.append_array(route(m, n).slice(1))
			q.append_array(route(n, b).slice(1))
		elif randf() < 0.75:
			var m: String = crossings.pick_random()
			q = route(a, m)
			q.append_array(route(m, b).slice(1))
		else:
			q = route(a, b)
		var fine: bool = q.size() > 1 and q[-1] == b
		for j in range(2, q.size()):
			if q[j] == q[j - 2]: fine = false
		if fine: return segments(q)
	return []

func room_at(s: Way, d: float, half: float) -> bool:
	for o in s.cars:
		if absf(o.d - d) <= o.half + half + 1.2: return false
	return true

func _release(c: Car) -> void:
	for n in c.held: holds[n] = holds[n].filter(func(h): return h[0] != c)
	c.held.clear()
	if not c.segs.is_empty(): c.segs[c.si].cars.erase(c)

func start(c: Car, anywhere := false) -> void:
	_release(c)
	c.segs = segments(Game.data.bus.route, true) if c.loop else trip()
	if c.segs.is_empty():
		c.wait = 2
		return
	c.si = 0; c.d = 0.1; c.v = 0; c.still = 0; c.blocked = 0; c.gone = 0; c.ry = INF; c.shown = 0; c.done = 0.1; c.total = 0
	for s in c.segs: c.total += s.length
	if not c.mesh: c.tint = Color(Game.data.cars[c.kind].colors.pick_random()).srgb_to_linear()
	if c.loop:   # spread over the whole round
		c.served = null
		c.dwell = 0
		var want: float = c.total * c.i / Game.data.bus.count
		for t in 60:
			var d := fmod(want + t * 4.0, c.total)
			var i := 0
			while d > c.segs[i].length:
				d -= c.segs[i].length
				i += 1
			var s := c.segs[i]
			if s.node != "" or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not room_at(s, d, c.half): continue
			c.si = i
			c.d = d
			c.shown = 1
			break
	elif anywhere:
		for t in 30:
			var n := c.segs.size()
			var i := 2 + randi() % (n - 4) if n > 4 and randf() < 0.75 else randi() % n
			var s := c.segs[i]
			var d := randf() * s.length
			if s.node != "" or d < c.half + 0.5 or d > s.length - c.half - 0.3 or not room_at(s, d, c.half): continue
			c.si = i
			c.d = d
			c.done = d
			for k in i: c.done += c.segs[k].length
			c.v = c.top * 0.7
			c.shown = 1
			break
	if not room_at(c.segs[c.si], c.d, c.half):
		c.segs = []
		c.wait = 1 + randf() * 2
		return
	c.segs[c.si].cars.append(c)

# ---- driving ----
func at(s: Way, d: float) -> Vector2:
	d = clampf(d, 0, s.length)
	var i := clampi(s.cum.bsearch(d, false) - 1, 0, s.pts.size() - 2)
	var l := s.cum[i + 1] - s.cum[i]
	return s.pts[i].lerp(s.pts[i + 1], (d - s.cum[i]) / l if l > 0 else 0.0)

func ahead(c: Car, f: float) -> Vector2:
	var i := c.si
	var d := c.d + f
	while d > c.segs[i].length and (c.loop or i < c.segs.size() - 1):
		d -= c.segs[i].length
		i = (i + 1) % c.segs.size()
	return at(c.segs[i], d)

func behind(c: Car, f: float) -> Vector2:
	var i := c.si
	var d := c.d - f
	while d < 0 and (c.loop or i > 0):
		i = posmod(i - 1, c.segs.size())
		d += c.segs[i].length
	return at(c.segs[i], d) if d >= 0 else at(c.segs[i], 0) + (at(c.segs[i], 0) - at(c.segs[i], 0.4)).normalized() * -d

func next(c: Car, n := 1) -> Way:
	if c.loop: return c.segs[posmod(c.si + n, c.segs.size())]
	return c.segs[c.si + n] if c.si + n >= 0 and c.si + n < c.segs.size() else null

## Does this crossing belong to the cars right now?
func taken(i: int) -> bool: return zebras[i - 1].car or zebras[i - 1].turn > 0 or signals.cars_first(i - 1)

func gap_ahead(c: Car) -> float:
	var best := 99.0
	var s := c.segs[c.si]
	var base := -c.d
	c.lead = null
	for o in s.cars:
		if o == c or o.d <= c.d: continue
		var g := o.d - c.d - o.half - c.half
		if g < best:
			best = g
			c.lead = o
	for n in range(1, 5):
		base += s.length
		if base > 11: break
		var q := next(c, n)
		if not q: break
		for o in q.cars:
			if o == c: continue
			var g := o.d + base - o.half - c.half
			if g < best:
				best = g
				c.lead = o
		if q.node != "":
			for m in s.turns:
				if m == q: continue
				for o in m.cars:
					if o.d - o.half < 2.4: best = minf(best, o.d + base - o.half - c.half)
		s = q
	# inside a junction paths fan out, so look at what is physically in front as well
	if c.segs[c.si].node != "" and c.pos != Vector2.INF:
		var f := Vector2(sin(c.ry), cos(c.ry))
		for o in cars:
			if o == c or o.segs.is_empty() or o.pos == Vector2.INF: continue
			var q := o.pos - c.pos
			var along := q.dot(f)
			if along > 0.3 and along < c.half + o.half + 2 and absf(q.cross(f)) < 1.25 and cos(o.ry - c.ry) > -0.2:
				best = minf(best, along - c.half - o.half)
	return best

## A car that has waited for people for a moment gets its turn; after that people come first again for a while.
func let_go(c: Car, zs: Array, dt: float) -> void:
	c.blocked += dt
	if c.blocked <= 1.2: return
	for z: Zebra in zs:
		if z.rest > 0 and z.turn <= 0: return
	for z: Zebra in zs:
		if z.turn <= 0:
			z.turn = 3
			z.rest = 6
	c.blocked = 0

## Room to turn in: nobody on a clashing path or on a crossing, space to leave the junction, and the roundabout goes first.
func may_enter(c: Car, t: Way, through := false) -> bool:
	if not holds.has(t.node): holds[t.node] = []
	var h: Array = holds[t.node]
	for q in h:
		if q[0] == c: return true
	if not through and not signals.open(t.node, t.from.a): return false
	if not t.to.tracks.is_empty() and t.to.tracks[0][0] < c.half * 2 + 1.4:   # the barrier right behind the junction
		var k: Array = t.to.tracks[0]
		if shut.call(k[2].x, k[2].y): return false
		for o in t.to.cars: if o.d - o.half < k[1] + c.half * 2 + 0.9: return false
	for q in h:
		if t.clash.has(q[1].i): return false
	# keep the junction clear: there must be a place for this car behind it even if everybody there has to stop
	var size := c.half * 2 + 0.9
	var short := not t.to.ring and t.to.length < size
	var need := size
	var coming := 0
	for q in h:
		var o: Car = q[0]
		if q[1].to == t.to and o.segs[o.si] != t.to:
			coming += 1
			need += o.half * 2 + 0.9
	if t.to.ring:
		for o in t.to.cars:
			if o.d - o.half < size and o.v < 2: return false
	elif short:
		if not t.to.cars.is_empty() or coming: return false
	else:
		for o in t.to.cars: need += o.half * 2 + 0.9
		if need > t.to.length + 0.9: return false
	for q in t.zebras:
		var z := zebras[int(q[0])]
		if z.busy or (z.ask and z.turn <= 0):
			if c.v < 0.4: let_go(c, t.zebras.map(func(k): return zebras[int(k[0])]), 0.05)
			return false
	if not t.from.ring:
		for u: Way in in_ring.get(t.node, []):
			if not t.clash.has(u.i): continue
			for o in u.from.cars:
				if u.from.length - o.d < 3.6 and o.v > 0.3 and next(o) == u: return false
	# a street too short to wait in: only go when the way through the junction behind it is free as well
	var on := next(c, 3)
	if short and on and on.node != "" and on != t and not may_enter(c, on, true): return false
	h.append([c, t])
	c.held.append(t.node)
	for q in t.zebras: _claim(zebras[int(q[0])])
	return true

## This crossing belongs to the car that is being moved, at least until that car is moved again.
var _keep := 0.0
func _claim(z: Zebra) -> void:
	z.car = true
	z.kept = maxf(z.kept, _keep)

func update(t: float, dt: float, night: float) -> void:
	for z in zebras:
		z.busy = false
		z.ask = false
		z.kept -= dt
		z.car = z.kept > 0
		z.rest -= dt
	# a car in a junction keeps the crossings on its way until it has passed them
	for n in holds:
		for q in holds[n]:
			var c: Car = q[0]
			var w: Way = q[1]
			var s := c.segs[c.si]
			var gone := c.d if s == w else w.length + c.d if s == w.to else -9.0
			for k in w.zebras:
				if gone - c.half < k[1] + 0.75 and (c.still < 1.5 or gone + c.half > k[1] - 0.75): zebras[int(k[0])].car = true
	for p in people.list:
		var i := people.zebra(p.pos.x, p.pos.z) if p.pos.y < 0.2 and not p.hidden else 0
		if i: zebras[i - 1].busy = true
		elif p.into: zebras[p.into - 1].busy = true
		if p.asks and not signals.cars_first(p.asks - 1):
			var z := zebras[p.asks - 1]
			z.ask = true
			if signals.on and p.held > 9:   # red for the cars, and still no chance to cross: no more turning cars for a moment
				z.turn = 0
				z.rest = 4
	var driving := 0
	for z in zebras:
		if z.turn > 0: z.turn -= dt
	var fleet := 0
	for c in cars:
		if c.mesh: continue
		fleet += 1
		if not c.segs.is_empty(): driving += 1
	for c in cars:
		if not c.on: continue
		if not c.segs.is_empty():
			c.late += dt
			if not c.seen and c.late + dt < LATE: continue
			_keep = 0.0 if c.seen else LATE
			_drive(c, t, minf(c.late, LATE))
			c.late = 0
			continue
		c.wait -= dt
		if c.wait > 0: continue
		if not c.mesh and driving >= fleet * (0.4 + 0.6 * minf(1, Game.busy() / 1.1)): c.wait = 2 + randf() * 3   # fewer cars at night
		else: start(c)
	# only the cars in the picture are sent to the graphics card (a hidden one costs as much as any other)
	var used := {}
	for c in cars:
		c.seen = c.pos != Vector2.INF and in_view.call(Vector3(c.pos.x, 0, c.pos.y))
		if c.mesh or not c.placed or not c.seen: continue
		var n: int = used.get(c.kind, 0)
		used[c.kind] = n + 1
		sets[c.kind].set_instance_transform(n, c.at)
		sets[c.kind].set_instance_custom_data(n, c.tint)
	for k in sets: sets[k].visible_instance_count = used.get(k, 0)
	beam_node.visible = night > 0.03
	if not beam_node.visible: return
	var lit := 0
	for c in cars:
		if not c.seen or c.segs.is_empty() or c.gone > 0 or c.shown < 0.5 or c.ry == INF or (c.mesh and not c.mesh.visible): continue
		var b := Basis(Vector3.UP, c.ry)
		var front := c.size if c.mesh else c.half
		beams.set_instance_transform(lit, Transform3D(b.scaled(Vector3(0.55 if front < 0.8 else 1.0, 1, 1)), Vector3(c.pos.x, 0.165, c.pos.y) + b.z * (front - 0.1)))
		lit += 1
	beams.visible_instance_count = lit

## Would this car have to stop on the rails, because the street behind them is full or its junction is closed?
func _no_room(c: Car, q: Way, k: Array, n: int) -> bool:
	var size := c.half * 2 + 0.9
	var room: float = q.length - k[1]
	if room < size:                                 # straight into the junction
		var t := next(c, n + 1)
		return t != null and t.node != "" and not may_enter(c, t)
	for o in q.cars:
		if o != c and (n > 0 or o.d > c.d): room -= o.half * 2 + 0.9
	return room < size

func _find_tracks(w: Way) -> void:
	for d in Game.data.get("transit", []):
		if not d.has("line"): continue
		var on := -1
		for i in w.pts.size():
			var near: bool = absf(w.pts[i].x - d.line.x) < 3.8
			if near and on < 0: on = i
			if on >= 0 and (not near or i == w.pts.size() - 1):
				w.tracks.append([w.cum[on], w.cum[i], w.pts[(on + i) / 2]])
				on = -1

func _drive(c: Car, t: float, dt: float) -> void:
	var s := c.segs[c.si]
	var left := s.length - c.d
	var nx := next(c)
	var vmax := c.top * (1.6 if s.outer else 1.0)
	var gap := gap_ahead(c)
	var reason := false
	if s.node != "": vmax = minf(vmax, 3.1 if s.bend > 0.5 else 4.6)
	elif nx and nx.node != "":
		if nx.bend > 0.5 and left < 4: vmax = minf(vmax, 3 + left * 0.5)
		if left < c.half + 1 + c.v * c.v / 9 and not may_enter(c, nx): gap = minf(gap, left - c.half + 0.7)
	var last := c.errand and c.si == c.segs.size() - 1
	if last: vmax = minf(vmax, sqrt(maxf(0, c.stop - c.d) * 9) + 0.12)   # roll up to the spot
	if c.loop: vmax = minf(vmax, _to_stop(c, dt))
	# Crossings: stop in front of one when people are on it or have been waiting, and when there is no room behind it.
	var base := -c.d
	for n in range(-1, 3):
		if base >= 10: break
		var q := next(c, n)
		if not q:
			if n < 0: continue
			break
		var from := -c.d - q.length if n < 0 else base
		for k in q.tracks:                          # a level crossing: wait at the barrier, and never stop on the rails
			var near: float = from + k[0] - c.half - 0.5
			if near < 0 or near > 10: continue
			var room: float = from + k[1] + c.half + 0.6
			var down: bool = shut.call(k[2].x, k[2].y) and near > c.v * c.v / 30 - 0.2
			if down and near < 1: c.still = 0       # patient, as long as the train takes
			if down or gap < room or _no_room(c, q, k, n):
				if near + 0.6 < gap:
					gap = near + 0.6
					reason = true
		for k in q.zebras:
			var z := zebras[int(k[0])]
			var mid: float = from + k[1]
			var near := mid - c.half - 0.75
			var brake := c.v * c.v / 30 + c.v * 0.15
			if mid + c.half + 0.75 < 0: continue
			if near < 0:
				_claim(z)
				continue
			if near > 8: break
			if q.node != "" and not z.busy: continue
			var hold: bool = z.busy or (z.ask and near > brake + 0.3)
			var jam: bool = c.lead != null and c.lead.v < 1.5 and gap < near + 2 + c.half * 2
			if hold or jam:
				if near + 0.62 < gap:
					gap = near + 0.62
					reason = hold
				if hold and c.v < 0.4: let_go(c, [z], dt)
			elif near < brake + 0.4: _claim(z)
		if n >= 0: base += q.length
	var goal := minf(vmax, sqrt(maxf(0, gap - 0.7) * 11))
	c.v += clampf(goal - c.v, -15 * dt, 4.2 * dt)
	if gap < 0.3 and reason: c.v = 0
	if c.v > 1: c.blocked = 0
	c.still = c.still + dt if c.v < 0.08 else 0.0
	if c.still > (45 if signals.on else 16) and c.gone == 0: c.gone = 0.01
	c.d += c.v * dt
	c.done += c.v * dt
	var cur := s
	if last and c.d >= c.stop - 0.03:
		c.d = c.stop
		c.v = 0
		c.on = false
		c.arrived = true
	while c.d >= cur.length:
		if not c.loop and c.si == c.segs.size() - 1:
			c.gone = 1
			break
		cur.cars.erase(c)
		c.d -= cur.length
		c.si = (c.si + 1) % c.segs.size() if c.loop else c.si + 1
		cur = c.segs[c.si]
		cur.cars.append(c)
	if not c.held.is_empty() and cur.node == "" and c.d > c.half + 0.2:
		var keep := [next(c), next(c, 3)]
		for j in range(c.held.size() - 1, -1, -1):
			var h: Array = holds[c.held[j]]
			var mine := false
			for i in range(h.size() - 1, -1, -1):
				if h[i][0] != c: continue
				if h[i][1] in keep: mine = true
				else: h.remove_at(i)
			if not mine: c.held.remove_at(j)
	if c.gone > 0:
		c.gone += dt * 3
		if c.gone >= 1:
			_release(c)
			c.segs = []
			c.pos = Vector2.INF
			c.wait = 0.5 + randf() * 3
			_hide(c)
			return
	# both axles follow the lane, so a long bus swings round a bend instead of spinning on the spot
	var axle := maxf(1.0, c.half * 0.7)
	var front := ahead(c, axle)
	var back := behind(c, axle)
	c.pos = (front + back) / 2
	var f := front - back
	if f.length_squared() > 1e-8:
		var ry := atan2(f.x, f.y)
		c.ry = ry if c.ry == INF or (c.si == 0 and c.d <= 0.55) else c.ry + angle_difference(c.ry, ry) * minf(1, dt * 16)
	c.shown = minf(1, c.shown + dt * 2.5)
	var k := clampf(1 - c.gone if c.gone > 0 else 1.0 if c.loop or c.errand else minf(c.shown, (c.total - c.done) / 1.6), 0.001, 1)
	var y := 0.125 + (absf(sin(t * 9 + c.half * 7 + c.i)) * 0.018 if c.v > 0.5 else 0.0)
	var b := Basis(Vector3.UP, c.ry if c.ry != INF else 0.0).scaled(Vector3.ONE * k)
	if c.mesh:
		c.mesh.transform = Transform3D(b, Vector3(c.pos.x, y, c.pos.y))
		return
	c.at = Transform3D(b, Vector3(c.pos.x, y, c.pos.y))
	c.placed = true

## How fast a bus may go because of the next stop.
func _to_stop(c: Car, dt: float) -> float:
	if c.dwell > 0:
		c.dwell -= dt
		c.still = 0
		c.v = 0
		return 0.0
	if c.served and c.served.si != c.si: c.served = null
	for s: Buses.Stop in halts.get(c.si, []):
		if s == c.served or s.d < c.d - 0.3 or not buses.wanted(s): continue
		if c.d >= s.d - 0.08:
			c.served = s
			c.dwell = buses.pull_up(s)
			return 0.0
		return sqrt((s.d - c.d) * 7) + 0.12
	return INF

func _hide(c: Car) -> void:
	if c.mesh:
		c.mesh.scale = Vector3.ONE * 0.001
		return
	c.placed = false
