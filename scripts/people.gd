class_name People extends Node3D
## Visitors and guides. Everybody is one instance of one model; the shader dresses them and swings their legs.

const MAX := 330
const SHADER := preload("res://shaders/person.gdshader")
const HATS := ["#f7dfa6", "#ffffff", "#f3b35c", "#e8483f"]
const PACKS := ["#e8483f", "#3d8bea", "#36b08f", "#ffb52e", "#7a5238"]
const EXTRA_HAIR := ["#2a2a33", "#d8d3cf", "#2a2a33"]                                       # 7 Matteo, 8 VIP
const EXTRA_SHIRT := ["#d8372f", "#2f62c9", "#ffffff", "#ff8f2e", "#2a2a33", "#ffffff"]     # 14 Matteo
const EXTRA_PANTS := ["#3a3f4a", "#26324a", "#e0343c", "#2f6f4f", "#2a2a33", "#f7cfa8"]     # 10 Matteo, 11 VIP

class Person:
	var i := 0
	var pos := Vector3.ZERO
	var h := 0.12            # drawn height, follows pos.y softly
	var ry := 0.0
	var want := INF          # direction to turn to
	var speed := 2.4
	var size := 1.0
	var grow := 0.0
	var show := 1.0
	var out := 1.0
	var hidden := false
	var stop: Buses.Stop     # the bus stop this person uses
	var moving := false
	var wob := 0.1
	var path := PackedVector4Array()   # w = 1: step inside here
	var leg := 0
	var from := Vector3.INF
	var skip := 0.0
	var yard := 0            # points of the path that lie inside the attraction
	var gate := 0            # points of the path up to the entrance, on the way in
	var state := ""          # walk, queue, enter, look, leave, guide, gone
	var t := 0.0
	var place: Place
	var spot := -1
	var slot := -1
	var ready := false
	var held := 0.0
	var asks := 0
	var on := 0              # the crossing this person is on
	var last := -1.0         # when it had its last turn
	var near := false        # on a crossing, or about to use one
	var msg := Transform3D() # what the graphics card knows: from where to where, see glide.gd
	var told := false        # does it know anything yet?
	var own := 0.0           # rhythm of the steps
	var calm := false        # stands still ...
	var idle := false        # stands still or is out of the picture: every second turn will do
	var was := Vector3.INF   # ... here ...
	var aim := INF           # ... and looks there: nothing new to tell
	var eyed := -1           # which view it was last compared with
	var whole := 0.0         # length of the part of the way it is on
	var into := 0            # the crossing this person is about to step on
	var cheer := 0.0
	var hop := 0.0
	var looks := Color()
	var kind := ""           # "" or vip: people who are not here to sightsee
	var robe: MeshInstance3D  # carried along: the VIP's clothes, Matteo's roses, or the rose somebody bought
	var buy := 0.0            # stands still to buy a rose

class Place:
	var id := ""
	var s: Dictionary
	var inside: Array[Person] = []
	var queue: Array[Person] = []
	var slots: Array[Vector2] = []
	var coming := 0
	var guide: Person
	var rose_in := 5.0       # until the next rose is sold, where the guide sells roses
	var dir := Vector2.ZERO
	var t := 0.0
	var adm := 0.0
	var open := true
	var fountain := false   # coin-tossing fountain (no flag on keeper)
	var no_queue := false   # no queue: visitors walk straight in
	var shown := 0          # people between entrance and exit right now: the number on the label
	var going := 0          # those of them who are on their way out
	var busy := -1.0        # how full the tourists in tourism.gd keep it, and their queue, averaged over a while
	var line := 0.0
	var holds := 0          # how many people it has room for
	var last := 0.0

var list: Array[Person] = []
var places := {}
var traffic: Traffic
var buses: Buses
var stage_of: Callable       # id -> look on screen
var blocked: Callable        # (x, z) -> is this the driveway of a garage in use?
var mm := MultiMesh.new()
var free_ids: Array[int] = []
# walking map: 0 no, 1 tight, 2 comfortable, 3 crossing; and the number of the crossing
var ok: PackedByteArray
var zeb: PackedByteArray
var gw := 0
var gh := 0
var gs := 0.25
var gx := 0.0
var gz := 0.0

func setup() -> void:
	var g: Dictionary = Game.data.grid
	gw = int(g.W); gh = int(g.H); gs = g.S; gx = g.X0; gz = g.Z0
	var raw := FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % Game.files())
	ok = raw.slice(0, gw * gh)
	zeb = raw.slice(gw * gh)
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = load("res://models/person.res")
	var most := Game.RUSH_PEOPLE if Game.testing() else MAX
	mm.instance_count = most
	for i in most: mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	shapes = Glide.new(mm)
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("shade", 0.0)
	var L: Dictionary = Game.data.look
	# after the visitors' own colours come those of Matteo and the VIP (see dress())
	for q in [["skin", L.SKIN], ["hair", L.HAIR + EXTRA_HAIR], ["shirt", L.SHIRT + EXTRA_SHIRT], ["pants", L.PANTS + EXTRA_PANTS], ["hats", HATS], ["packs", PACKS]]:
		var colors := PackedVector3Array()
		for c in q[1]:
			var k := Color(c).srgb_to_linear()
			colors.append(Vector3(k.r, k.g, k.b))
		m.set_shader_parameter(q[0], colors)
	node.material_override = m
	Sunlight.moves(node)
	add_child(node)
	for d in Game.data.get("transit", []):
		if d.kind == "parking": gates.append(Rect2(d.x, d.z, 0, 0).grow(14))
		if d.has("line"): gates.append(Rect2(d.line.x - 5, -400, 10, 800))
	for i in range(most - 1, -1, -1):
		free_ids.append(i)
	for id in Game.sites:
		var h := Place.new()
		h.id = id
		h.s = Game.site(id)
		h.dir = Vector2(h.s.dir[0], h.s.dir[1])
		h.fountain = Game.is_fountain(id)
		h.no_queue = not Game.has_queue(id)
		for p in h.s.slots: h.slots.append(Vector2(p[0], p[1]))
		places[id] = h
		rounds.append(h)

# ---- the walking map ----
func cell(x: float, z: float) -> int:
	var i := floori((x - gx) / gs)
	var j := floori((z - gz) / gs)
	return -1 if i < 0 or j < 0 or i >= gw or j >= gh else j * gw + i

func zebra(x: float, z: float) -> int:
	var c := cell(x, z)
	return 0 if c < 0 else zeb[c]

## Pavement with some room around it?
func stands(x: float, z: float) -> bool:
	for v in [Vector2.ZERO, Vector2(gs, 0), Vector2(-gs, 0), Vector2(0, gs), Vector2(0, -gs)]:
		var c := cell(x + v.x, z + v.y)
		if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	return true

func clear(a: Vector2, b: Vector2) -> bool:
	if cell(a.x, a.y) < 0 or cell(b.x, b.y) < 0: return false
	var n := maxi(1, ceili(a.distance_to(b) / 0.1))
	var x := (a.x - gx) / gs
	var z := (a.y - gz) / gs
	var dx := (b.x - a.x) / gs / n
	var dz := (b.y - a.y) / gs / n
	for i in n + 1:
		if ok[int(z + dz * i) * gw + int(x + dx * i)] < 1: return false
	return true

func points(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for p in a: out.append(Vector4(p[0], p[1], p[2], p[3] if p.size() > 3 else 0.0))
	return out

## Everybody keeps a little to the right of the ideal line, each by their own amount, wherever there is room.
func stroll(pts: PackedVector4Array, wob: float) -> PackedVector4Array:
	if pts.is_empty(): return pts
	var out := PackedVector4Array([pts[0]])
	for i in range(1, pts.size()):
		var p := pts[i]
		if i == pts.size() - 1:
			out.append(p)
			break
		var a := Vector2(out[-1].x, out[-1].z)
		var n := Vector2(pts[i + 1].x, pts[i + 1].z)
		var d := (n - a).normalized()
		var q := p
		for k in [1.0, 0.6, 0.3]:
			var v := Vector2(p.x - d.y * wob * k, p.z + d.x * wob * k)
			if clear(a, v) and clear(v, n):
				q = Vector4(v.x, p.y, v.y, 0)
				break
		out.append(q)
	return out

## Where somebody enters or leaves town. The station and the airport join in once they are open, and are used more with every star.
var transit_level := Callable()
func _gate(routes: Dictionary = {}) -> String:
	var all := Game.data.entrances as Array
	var hub_nodes := {}
	for t in Game.data.get("transit", []):
		all = all.filter(func(e): return e != t.node)
		if t.kind == "falls": continue          # nobody arrives by waterfall
		var mode := "car" if t.kind == "parking" else "train" if t.kind == "train" else "plane"
		var l: int = transit_level.call(t.id) if transit_level.is_valid() else 0
		if l > 0 and (routes.is_empty() or routes.has(t.node)): hub_nodes[mode] = t.node
	var r := randf()
	for mode in hub_nodes:
		var sh := Game.tourism.mode_share(mode) * (0.75 if mode == "car" else 1.0)
		if r < sh: return hub_nodes[mode]
		r -= sh
	return all.pick_random()

func route(h: Place, goal: String) -> PackedVector4Array:
	var rts: Dictionary = h.s.routes[goal]
	var gate := _gate(rts)
	return points(rts[gate].pick_random())

func reversed(a: PackedVector4Array) -> PackedVector4Array:
	var b := a.duplicate()
	b.reverse()
	return b

# ---- coming and going ----
func make(place: Place, state: String) -> Person:
	if free_ids.is_empty(): return null
	var p := Person.new()
	p.i = free_ids.pop_back()
	p.place = place
	p.state = state
	p.own = randf() * 0.99
	p.speed = 2.1 + p.own * 0.9
	p.size = (0.94 + randf() * 0.2) * (0.72 if randf() < 0.14 else 1.0)
	p.wob = 0.03 + randf() * 0.36
	var wear := (1 if randf() < 0.45 else 0) + (2 if randf() < 0.28 else 0) + (4 if randf() < 0.35 else 0)
	p.looks = Color(0, randi() % 6 + 6 * (randi() % 7) + 60 * (randi() % 10), randi() % 6 + 12 * (randi() % 4) + 96 * (randi() % 5), wear)
	list.append(p)
	return p

func drop(p: Person) -> void:
	if p.robe: p.robe.queue_free()
	dressed.erase(p)
	if p == vip: vip = null
	if p.stop: p.stop.waiting.erase(p)
	list.erase(p)
	shapes.take(p)
	kerb.erase(p)
	# smallest numbers are handed out first, so the people on the map stay at the front of the list
	free_ids.insert(free_ids.bsearch_custom(p.i, func(a, b): return a > b), p.i)

func go(p: Person, pts: PackedVector4Array) -> void:
	p.path = pts; p.leg = 0; p.from = Vector3.INF; p.skip = 0; p.hidden = false

func put_at(p: Person, a: Vector3) -> void:
	p.pos = a
	p.h = a.y
	p.told = false

func xyz(v: Vector4) -> Vector3: return Vector3(v.x, v.y, v.z)
func look(h: Place) -> int: return stage_of.call(h.id)
func map(h: Place) -> Dictionary: return h.s.stages[maxi(1, look(h))]
## How many people an attraction shows right now, and how long its queue is: what the tourists in tourism.gd do, none when closed.
const CALM := 12.0   # seconds of averaging: a visit in tourism.gd can be over in 3 seconds, nobody walks that fast
const SPARE := 2     # this many more are on their way, to take the place of those who have seen enough
func _follow(h: Place, dt: float) -> void:
	var on := Game.is_open(h.id)
	var a := float(Game.tourism.inside(h.id)) if on else 0.0
	var b := float(Game.tourism.queue_len(h.id)) if on else 0.0
	var f := 1.0 if h.busy < 0 else minf(1, dt / CALM)
	h.busy = maxf(0, h.busy) + (a - maxf(0, h.busy)) * f
	h.line += (b - h.line) * f
func room(h: Place) -> int: return h.holds
func _room(h: Place) -> int: return mini(map(h).spots.size(), Game.tourism.cap_of(h.id))
func cap_of(h: Place) -> int: return clampi(roundi(h.busy), 1, maxi(1, room(h) - (SPARE if h.no_queue else 0))) if Game.is_open(h.id) and room(h) > 0 else 0
func line_of(h: Place) -> int: return 0 if h.no_queue or not Game.is_open(h.id) else mini(h.slots.size() - SPARE, roundi(h.line))

## The people who are on the grounds: past the entrance and not yet out of the exit.
func shown(id: String) -> int: return places[id].shown if places.has(id) else 0
func waiting(id: String) -> int: return places[id].queue.size() if places.has(id) else 0
const LEAVING := ["leave", "to_stop"]
func _count() -> void:
	for id in places:
		var h: Place = places[id]
		h.going = 0
		h.shown = 0
		for p in h.inside:
			if p.state == "look" or p.leg > p.gate: h.shown += 1
	for p in list:
		if p.place and p.state in LEAVING and p.leg < p.yard:
			p.place.going += 1
			p.place.shown += 1

func spot_at(h: Place, i: int) -> Vector3:
	var q: Array = map(h).spots[i]
	return Vector3(q[0], q[1], q[2])

func face(p: Person, h: Place) -> void:
	p.want = atan2(h.s.lookAt[0] - p.pos.x, h.s.lookAt[1] - p.pos.z) + (randf() - 0.5) * 0.7

## Of a few good places, the one with the most room around it.
func choose(h: Place) -> int:
	var best := 0
	var most := -1.0
	var count: int = map(h).spots.size()
	for k in 7:
		var q := randi() % count
		var a := spot_at(h, q)
		var room := 9.0
		for o in h.inside:
			if o.spot < 0 or o.spot >= count: continue
			var b := spot_at(h, o.spot)
			room = minf(room, Vector2(b.x - a.x, b.z - a.z).length())
		if room > most:
			most = room
			best = q
	return best

func arrive(h: Place) -> void:
	var s: Buses.Stop = buses.of.get(h.id) if buses.on else null
	if s and s.due < Buses.ROOM - 1 and randf() < Buses.SHARE:   # this one comes with the next bus
		s.due += 1
		h.coming += 1
		return
	var pts := route(h, "tail")
	if pts.is_empty(): return
	var p := make(h, "walk")
	if not p: return
	put_at(p, xyz(pts[0]))
	go(p, stroll(pts, p.wob).slice(1))
	h.coming += 1

func leave(p: Person) -> void:
	var h := p.place
	var way := route(h, "exit%d" % maxi(1, look(h)))
	if way.is_empty():
		p.t = 2
		return
	h.inside.erase(p)
	p.state = "leave"
	var s: Buses.Stop = buses.of.get(h.id) if buses.on and randf() < Buses.SHARE else null
	if s:
		var by_bus: Array = h.s.routes["exit%d" % maxi(1, look(h))].get("bus", [])
		var spot := buses.join(s, p) if not by_bus.is_empty() else Vector4.INF
		if spot != Vector4.INF:
			p.state = "to_stop"
			way = points(by_bus.pick_random())
			way.insert(0, spot)
	var a := points(map(h).leave[p.spot])
	p.yard = a.size()
	a.append_array(stroll(reversed(way), p.wob))
	if p.yard > 0: h.going += 1
	go(p, a)

func go_home(p: Person, h: Place) -> void:
	p.state = "leave"
	p.yard = 0
	p.speed *= 0.9
	go(p, stroll(reversed(route(h, "tail")), p.wob))

func enter(p: Person, h: Place) -> void:
	p.state = "enter"
	p.spot = choose(h)
	p.gate = 0
	h.inside.append(p)
	go(p, points(map(h).enter[p.spot]))

func walk_in(p: Person, h: Place) -> void:
	p.state = "enter"
	p.spot = choose(h)
	h.inside.append(p)
	var pts := PackedVector4Array()
	for n in range(h.slots.size() - 2, -1, -1): pts.append(Vector4(h.slots[n].x, 0.15, h.slots[n].y, 0))
	p.gate = pts.size()
	pts.append_array(points(map(h).enter[p.spot]))
	go(p, pts)

## Somebody at the water who can toss a coin now.
func tosser(id: String) -> Person:
	var all: Array = places[id].inside.filter(func(p): return p.state == "look" and not p.moving and p.cheer <= 0)
	return all.pick_random() if not all.is_empty() else null

## One step along the way; true when there.
## Is there a garage drive or a level crossing nearby that could be closed?
var gates: Array[Rect2] = []
func _gates(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for r in gates: if r.has_point(q): return true
	return false

func step(p: Person, dt: float) -> bool:
	if p.skip > 0:   # behind a wall, on the way to a seat
		p.moving = false
		p.skip -= dt
		if p.skip > 0: return false
		put_at(p, xyz(p.path[p.leg]))
		p.hidden = false
		p.leg += 1
		p.from = Vector3.INF
		return p.leg >= p.path.size()
	if p.leg >= p.path.size():
		p.moving = false
		return true
	var tgt := p.path[p.leg]
	if p.from == Vector3.INF:
		p.from = p.pos
		p.whole = maxf(0.001, Vector2(tgt.x - p.pos.x, tgt.z - p.pos.z).length())
	var dx := tgt.x - p.pos.x
	var dz := tgt.z - p.pos.z
	var d := sqrt(dx * dx + dz * dz)
	var mv := p.speed * dt
	# wait in front of a garage while its vehicle comes out or goes in
	var low := p.pos.y < 0.2
	if low and _gates(p.pos) and d > 0.01 and p.kind == "" and blocked.call(p.pos.x + dx / d * 0.6, p.pos.z + dz / d * 0.6) and not blocked.call(p.pos.x, p.pos.z):
		p.moving = false
		return false
	# At the kerb: wait while the crossing belongs to the cars. Whoever has waited for a moment asks to cross.
	if low:
		var i := 0
		if d < 0.65 and p.leg + 1 < p.path.size():
			var n := p.path[p.leg + 1]
			var f := (0.65 - d) / maxf(0.001, Vector2(n.x - tgt.x, n.z - tgt.z).length())
			i = zebra(tgt.x + (n.x - tgt.x) * f, tgt.z + (n.z - tgt.z) * f)
		else:
			var f := 0.65 / maxf(0.001, d)
			i = zebra(p.pos.x + dx * f, p.pos.z + dz * f)
		p.into = i if i and not zebra(p.pos.x, p.pos.z) else 0
		if p.into and traffic.taken(i):
			p.into = 0
			p.moving = false
			p.held += dt
			p.asks = i if p.held > 0.5 else 0
			return false
	p.held = 0
	p.asks = 0
	if d <= mv:
		p.pos = xyz(tgt)
		p.leg += 1
		p.from = Vector3.INF
		if tgt.w > 0.5 and p.leg < p.path.size():
			var n := p.path[p.leg]
			p.hidden = true
			p.skip = 0.6 + Vector2(n.x - p.pos.x, n.z - p.pos.z).length() / p.speed * 0.6
			return false
		var rest := dt - d / p.speed      # on along the next part with what is left of this turn
		return step(p, rest) if rest > 0.005 and p.leg < p.path.size() else p.leg >= p.path.size()
	p.pos = Vector3(p.pos.x + dx / d * mv, p.from.y + (tgt.y - p.from.y) * minf(1, 1 - (d - mv) / p.whole), p.pos.z + dz / d * mv)
	p.want = atan2(dx, dz)
	p.moving = true
	return false

const TURN := 0.1            # seconds from one turn of a person to the next; the graphics card fills in the way between
const PACE := 0.2            # and of a sight
var rounds: Array[Place] = []
var rota := 0.0
var next := 0
var shapes: Glide
var turn := 0.0              # whose turn it is
var late := 0.0
var clock := 0.0
var kerb := {}               # those on a crossing or about to use one, for traffic.gd
func update(t: float, dt: float) -> void:
	clock += dt
	late += dt
	if late >= PACE:
		_count()
		if Game.testing(): for i in 4: if free_ids.size() > 40: arrive(places.values().pick_random())   # streets full of people: whoever finds the queue full goes home
		late = 0
	rota += rounds.size() * dt / PACE
	while rota >= 1:
		rota -= 1
		next = (next + 1) % rounds.size()
		var h := rounds[next]
		h.holds = _room(h)
		_follow(h, clock - h.last)
		if look(h): _run_place(h, clock - h.last)
		h.last = clock
	# a few at a time, one after the other
	var pace := clampf(list.size() / 5000.0, TURN * Glide.calm, 0.2)   # less often in a big crowd
	turn = minf(turn + list.size() * dt / pace, list.size())
	while turn >= 1:
		turn -= 1
		at -= 1
		if at < 0 or at >= list.size(): at = list.size() - 1
		var p := list[at]
		if p.idle: p.idle = false
		else:
			_turn(p, t)
			p.idle = not p.near and (p.calm or pace < 0.11 and not shapes.place.has(p))   # never at a crossing, and nobody may take too long a step
	for p in dressed: if is_instance_valid(p.robe): p.robe.transform = pose(p, t)

var at := 0
var dressed: Array[Person] = []   # carry something that is a node of its own
func _turn(p: Person, t: float) -> void:
	var gone := minf(clock - p.last, 0.4) if p.last >= 0 else 0.0
	p.last = clock
	p.grow += gone * 3
	_think(p, p.place, t, gone)
	if p.state == "gone":
		p.out -= gone * 3
		p.grow = p.out
		if p.out <= 0:
			drop(p)
			return
	if p.moving or p.on: p.on = zebra(p.pos.x, p.pos.z) if p.pos.y < 0.2 and not p.hidden else 0
	if p.on or p.into or p.asks:
		p.near = true
		kerb[p] = true
		if p.on or p.into: traffic.zebras[(p.on if p.on else p.into) - 1].busy = true
	elif p.near:
		p.near = false
		kerb.erase(p)
	_show(p, t, gone)

func _run_place(h: Place, dt: float) -> void:
	var open := Game.is_open(h.id)
	var cap := cap_of(h)
	h.t -= dt
	h.adm -= dt
	# closing time: nobody new, the queue goes home and the others make their way to the exit
	if not open:
		for p in h.queue: go_home(p, h)
		h.queue.clear()
		if h.open:
			for p in h.inside: p.t = minf(p.t, 0.5 + randf() * 7)
	h.open = open
	if open and h.inside.size() + h.queue.size() + h.coming < cap + line_of(h) + SPARE and h.t <= 0:
		arrive(h)
		h.t = 0.35 + randf() * 0.7
	while h.queue.size() > line_of(h) + SPARE: go_home(h.queue.pop_back(), h)
	for n in h.queue.size():
		var p := h.queue[n]
		if p.slot == n: continue
		p.slot = n
		var q := h.slots[mini(n, h.slots.size() - 1)]
		go(p, PackedVector4Array([Vector4(q.x, 0.15, q.y, 0)]))
	if not h.queue.is_empty() and h.queue[0].ready and h.inside.size() < cap and h.inside.size() + h.going < room(h) and h.adm <= 0:
		enter(h.queue.pop_front(), h)
		h.adm = 0.35
	if open and Game.guides.has(h.id) and not h.guide:
		var g := make(h, "guide")
		if g:
			g.size = 1.12
			g.looks = Color(0, 2 + 6 * (randi() % 7), 4, 2 if h.fountain else 2 + 8)   # red shirt, straw hat; a flag for guides, not for the fountain keeper
			put_at(g, Vector3(h.s.post[0], 0.15, h.s.post[1]))
			g.want = atan2(h.dir.x, h.dir.y)
			if Game.sells(h.id):   # Matteo: dressed in black, a bunch of roses in his hand
				dress(g, 1, 7, 14, 10)
				g.robe = _carry(_roses(7, true))
			h.guide = g
	if h.guide and (not open or not Game.guides.has(h.id)):
		h.guide.state = "gone"
		h.guide = null
	if h.guide and Game.sells(h.id): _sell(h, dt)

## Every now and then a visitor who walks past the rose seller stops and buys one.
signal rose_bought(seller: Person, buyer: Person)
func _sell(h: Place, dt: float) -> void:
	var g := h.guide
	h.rose_in -= dt
	if h.rose_in > 0: return
	g.want = atan2(h.dir.x, h.dir.y)
	for p in list:
		if p.place != h or p.kind != "" or p.robe or p.grow < 1 or p.state not in ["walk", "enter", "look", "leave"]: continue
		if Vector2(p.pos.x - g.pos.x, p.pos.z - g.pos.z).length() > 3.4: continue
		p.buy = 2.2
		p.want = atan2(g.pos.x - p.pos.x, g.pos.z - p.pos.z)
		g.want = p.want + PI
		h.rose_in = 25 + randf() * 15
		rose_bought.emit(g, p)
		return

func give_rose(p: Person) -> void:
	if p.state != "gone" and not p.robe and p in list: p.robe = _carry(_roses(1, false))

func _carry(m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = rose_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ZERO
	add_child(n)
	return n

## Roses held in front of the body, with the arm that holds them if sleeve is set. Same size and origin as a person.
var rose_mat: Material
func _roses(n: int, sleeve: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hand := Vector3(0.27, 0.2, 0.36)
	if sleeve: _block(st, Vector3(0.27, 0.27, 0.16), Vector3(0.13, 0.13, 0.36), Color("#2a2a33"))
	_block(st, hand, Vector3(0.13, 0.13, 0.12), Color("#e8b48a"))
	for i in n:
		var a := i * 2.4
		var r := 0.0 if i == 0 else 0.13 + 0.02 * (i % 2)
		var top := hand + Vector3(cos(a) * r, 0.42 - r * 0.5, 0.06 + sin(a) * r)
		var mid := (hand + top) / 2
		_block(st, mid, Vector3(0.03, 0.4, 0.03), Color("#3f8a3a"))
		_block(st, top, Vector3(0.13, 0.12, 0.13), Color("#e0213a") if i % 3 else Color("#f0384f"))
		_block(st, top + Vector3(0, 0.07, 0), Vector3(0.08, 0.05, 0.08), Color("#b3142b"))
	return st.commit()

func _block(st: SurfaceTool, c: Vector3, s: Vector3, color: Color) -> void:
	var q := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3):
		for v in [a, b, d, a, d, e]:
			st.set_color(color)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(c + v * s / 2)
	for k in [1.0, -1.0]:
		q.call(Vector3(-1, k, -1), Vector3(1, k, -1), Vector3(1, k, 1), Vector3(-1, k, 1))
		q.call(Vector3(k, -1, -1), Vector3(k, 1, -1), Vector3(k, 1, 1), Vector3(k, -1, 1))
		q.call(Vector3(-1, -1, k), Vector3(1, -1, k), Vector3(1, 1, k), Vector3(-1, 1, k))

const BUS := ["to_stop", "wait", "board", "off"]
const STANDS := ["look", "guide", "gone"]
func _think(p: Person, h: Place, t: float, dt: float) -> void:
	if p.buy > 0:
		p.buy -= dt
		p.moving = false
		if p.buy <= 0 and h: p.want = INF
		return
	if p.state in BUS:   # bus passengers
		if not step(p, dt): return
		if p.state == "to_stop":
			p.state = "wait"
			p.t = 150
			var d := p.stop.door - p.stop.stand
			p.want = atan2(d.x, d.y) + (randf() - 0.5) * 1.2
		elif p.state != "wait": p.state = "gone"
		else:
			p.t -= dt
			if p.t < 0: p.state = "gone"
		return
	if not h:   # the VIP walks where he is sent
		if p.state != "gone" and step(p, dt) and p.kind == "vip": p.state = "gone"
		return
	if p.state not in STANDS and step(p, dt):
		match p.state:
			"walk":
				if h.no_queue and h.open and h.inside.size() + h.going >= room(h): return   # full: wait until somebody has left
				h.coming -= 1
				if h.no_queue:   # straight on along the old line into the site
					walk_in(p, h)
					return
				p.state = "queue"
				p.ready = false
				p.slot = -1
				h.queue.append(p)
			"queue":
				p.ready = true
				p.want = atan2(-h.dir.x, -h.dir.y)
			"enter":
				p.state = "look"
				p.t = 5 + randf() * 9
				face(p, h)
			"leave":
				p.state = "gone"
	elif p.state == "look":
		p.moving = false
		p.t -= dt
		p.cheer -= dt
		p.hop = maxf(0, sin(t * 7 + p.i) * (0.22 if p.cheer > 0 else 0.0))
		var next := 1 if not h.queue.is_empty() and h.queue[0].ready else 0   # somebody is waiting for this place
		if p.t <= 0 and h.inside.size() > cap_of(h) - next:
			p.hop = 0
			leave(p)

## Tell the graphics card where this person will be at the next turn.
func _show(p: Person, t: float, dt: float) -> void:
	if p.calm and not p.moving and p.told and p.hop == 0 and not p.hidden and p.grow >= 1 and p.pos == p.was and p.want == p.aim:
		if p.eyed != Glide.looks_new:
			p.eyed = Glide.looks_new
			if not Glide.sees(p.pos): shapes.take(p)
			elif not shapes.place.has(p): shapes.put(p, p.msg, p.looks)
		return
	if p.want != INF: p.ry += angle_difference(p.ry, p.want) * minf(1, dt * 8)
	p.h = p.pos.y if absf(p.pos.y - p.h) > 1.2 else p.h + (p.pos.y - p.h) * minf(1, dt * 14)
	p.show = clampf(p.show + (-dt if p.hidden else dt) * 5, 0, 1)
	var size := p.size * clampf(p.grow, 0, 1) * p.show * 1.12
	var to := Vector3(p.pos.x, p.h + p.hop, p.pos.z)
	var x := p.msg
	var news := not p.told or x.basis.y != to or x.origin.y != size or absf(angle_difference(x.basis.z.y, p.ry)) > 0.01
	if news:
		var sec := clampf(dt, TURN, 0.25) * 1.2      # a little longer than it takes, so nobody ever stops in between
		if not p.told: p.msg = Glide.say(to, to, p.ry, p.ry, t, size, size, sec, p.own)
		else:
			var u := Glide.part(x, t)
			var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
			p.msg = Glide.say(x.basis.x.lerp(x.basis.y, u), to, yaw, yaw + angle_difference(yaw, p.ry), t, lerpf(x.origin.x, x.origin.y, u), size, sec, p.own)
		p.told = true
	p.calm = not news and p.show >= 1 and absf(p.pos.y - p.h) < 0.001 and (p.want == INF or absf(angle_difference(p.ry, p.want)) < 0.01)
	p.was = p.pos
	p.aim = p.want
	p.eyed = Glide.looks_new
	if (size > 0 or news) and Glide.sees(to):
		if news or not shapes.place.has(p): shapes.put(p, p.msg, p.looks)
	else: shapes.take(p)
	if p.robe and p not in dressed: dressed.append(p)

## Where this person can be seen right now, for things that are carried
func pose(p: Person, t: float) -> Transform3D:
	var x := Glide.pose(p.msg, t)
	var moves := p.moving and p.msg.basis.x.distance_to(p.msg.basis.y) * 1000 / p.msg.origin.z > 0.3
	var gait := t * (8.8 + 3.8 * p.own) + p.own * 40
	var size := x.basis.get_scale().x
	var up := absf(cos(gait)) * 0.07 if moves else sin(t * 2 + p.own * 40) * 0.012
	return Transform3D(x.basis * Basis(Vector3.BACK, sin(gait) * 0.05 if moves else 0.0), x.origin + Vector3.UP * (0.42 + up) * size)

## Put a crowd in place at once, for the first load and newly opened sites.
func seed_crowd(id: String) -> void:
	var h: Place = places[id]
	if not look(h): return
	h.holds = _room(h)
	h.open = Game.is_open(id)
	h.busy = -1.0
	_follow(h, 0)
	for i in range(h.inside.size() + h.going, cap_of(h)):
		var p := make(h, "look")
		if not p: break
		p.t = 3 + randf() * 10
		p.spot = choose(h)
		h.inside.append(p)
		put_at(p, spot_at(h, p.spot))
		face(p, h)
		p.ry = p.want
	for i in range(h.queue.size(), line_of(h) - 1):
		var p := make(h, "queue")
		if not p: break
		h.queue.append(p)
		var q := h.slots[mini(i, h.slots.size() - 1)]
		put_at(p, Vector3(q.x, 0.15, q.y))
	_count()

## After a new look the old viewpoints may be inside walls.
func reseat(id: String) -> void:
	var h: Place = places[id]
	var group := h.inside
	h.inside = []
	for p in group:
		p.state = "look"
		p.hop = 0
		p.t = 4 + randf() * 8
		p.spot = choose(h)
		h.inside.append(p)
		go(p, PackedVector4Array())
		put_at(p, spot_at(h, p.spot))
		p.grow = 0
		p.show = 1
		face(p, h)
		p.ry = p.want
	for p in list:
		if p.place == h and p.state in ["leave", "to_stop"] and p.leg < p.yard:
			go(p, p.path.slice(p.yard))
			put_at(p, xyz(p.path[0]))
			p.yard = 0
			p.grow = 0
	_count()

# ---- people who are not here to sightsee ----
## Clothes by number: skin, hair, shirt, pants, hat (-1 none), pack (-1 none), more = 16 for a VIP in robes.
func dress(p: Person, skin: int, hair: int, shirt: int, pants: int, hat := -1, pack := -1, more := 0) -> void:
	p.looks = Color(0, skin + 6 * hair + 60 * shirt, pants + 12 * maxi(0, hat) + 96 * maxi(0, pack), more + (2 if hat >= 0 else 0) + (4 if pack >= 0 else 0))

## The city's famous guest strolls from one gate to another through the middle of town.
var vip: Person
var robe_mat: Material
func spawn_vip() -> void:
	var walks: Array = Game.data.vip.walks
	if vip or walks.is_empty(): return
	var w: Array = walks.pick_random()
	var p := make(null, "stroll")
	if not p: return
	p.kind = "vip"
	p.size = 1.45
	p.speed = 1.7
	dress(p, 0, 8, 0, 11, -1, -1, 16)
	var pts := points(w[0])
	var b := points(w[1])
	b.reverse()
	put_at(p, xyz(pts[0]))
	pts = pts.slice(1)
	pts.append_array(b.slice(1))
	go(p, stroll(pts, 0.15))
	p.robe = MeshInstance3D.new()
	p.robe.mesh = Game.res("toga")
	p.robe.material_override = robe_mat
	Sunlight.moves(p.robe)
	add_child(p.robe)
	vip = p

func cheer(id: String, sec: float) -> void:
	for p in places[id].inside: p.cheer = sec

func clear_all() -> void:
	if buses: buses.reset()
	while not list.is_empty(): drop(list[0])
	for id in places:
		var h: Place = places[id]
		h.inside = []
		h.queue = []
		h.coming = 0
		h.guide = null
		h.shown = 0
		h.going = 0
		h.busy = -1.0
		h.line = 0.0
