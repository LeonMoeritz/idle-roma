class_name People extends Node3D
## Everybody in the streets. Each of them is one instance of one model; the shader dresses them and swings their legs.
## Tourists are the ones of tourism.gd, one person each: bright shirts, sun hat, camera or backpack. They follow their trip
## from sight to sight and stand in line. Locals wear plain clothes, carry a shopping bag at most, come out of the house
## doors, run their errands and never stop at a sight. All ways come from tools/routes.gd.

const MAX := 380
const LOCALS := 60           # by day; fewer live in the valley
const MORE := {"shanghai": 50}      # so many more of them in the streets of a big town
const SHADER := preload("res://shaders/person.gdshader")
const HATS := ["#f7dfa6", "#ffffff", "#f3b35c", "#e8483f"]
const PACKS := ["#e8483f", "#3d8bea", "#36b08f", "#ffb52e", "#7a5238"]
const EXTRA_HAIR := ["#2a2a33", "#d8d3cf", "#2a2a33"]                                       # 7 Matteo, 8 VIP
const EXTRA_SHIRT := ["#d8372f", "#2f62c9", "#ffffff", "#ff8f2e", "#2a2a33", "#ffffff",     # 14 Matteo
	"#6f6c78", "#857a6e", "#4c586b", "#9a9288", "#5d6a5f", "#735a56"]                         # 16 to 21 the locals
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
	var stop: Buses.Stop     # the bus stop this person waits at
	var next: Buses.Stop     # and the one they get off at
	var moving := false
	var wob := 0.1
	var lane := 0.5          # where across a square or a pedestrian street they walk, and what those who walk together keep between them, see _spread
	var aside := 0.0
	var path := PackedVector4Array()   # w = 1: step inside here
	var sway := STRAIGHT     # the next point of it that has to be moved a little to the right, see _sway
	var leg := 0
	var porch := 0           # so many points at the start of the way lead out of a building or a bus
	var from := Vector3.INF
	var skip := 0.0
	var state := ""          # to_bar, bar, off_bar, walk, queue, enter, look, out, leave, go_home, to_stop, wait, board, ride, guide, errand, to_break, break, gone
	var t := 0.0
	var trip                 # the Tourism.Tourist this person is, or null
	var place: Place
	var spot := -1
	var slot := -1
	var held := 0.0
	var asks := 0
	var on := 0              # the crossing this person is on
	var last := -1.0         # when it had its last turn
	var near := false        # on a crossing, or about to use one
	var msg := Transform3D() # what the graphics card knows: from where to where, see glide.gd
	var told := false        # does it know anything yet?
	var own := 0.0           # rhythm of the steps
	var calm := false        # stands still ...
	var idle := 0            # stands still or is out of the picture: so many turns they do not need
	var was := Vector3.INF   # ... here ...
	var aim := INF           # ... and looks there: nothing new to tell
	var eyed := -1           # which view it was last compared with
	var whole := 0.0         # length of the part of the way it is on
	var into := 0            # the crossing this person is about to step on
	var cheer := 0.0
	var hop := 0.0
	var looks := Color()
	var kind := ""           # "" tourist or guide, "local", or "vip"
	var robe: MeshInstance3D  # carried along: the VIP's clothes, Matteo's roses, or the rose somebody bought
	var buy := 0.0            # stands still to buy a rose
	# see crowd.gd
	var end: Crowd.End        # the end of the crossing they wait at ...
	var nr := 0               # ... and their place there
	var go_in := 0.0          # seconds from green until they start
	var square := -1
	var fx := 0.0             # where they walk
	var fz := 0.0
	var minds := false        # goes round others: only who can be seen, see Crowd.CARE
	var jam := 0.0            # seconds they could not go on; < 0 while they squeeze past
	var look_in := 0.0        # seconds until they look again whether a crowd stands in their way
	var aware_in := 0.0       # ... and who will come close to them in a moment
	var alone := false        # nobody can be near before that
	var crowded := false      # somebody stands around ahead
	var dodge := 0.0          # metres they still want to go to the right to let somebody pass; < 0: to the left
	var slow := 1.0           # part of their pace: they let somebody go first, or walk behind them
	var now := 2.4            # how fast they really get on just now
	var veer := 0.0           # so far they turn while they step aside
	var file := 0.0           # seconds they still walk behind the one they belong to: no room for two side by side
	# see life.gd
	var fresh := 0.0          # seconds until they would like a break
	var rest: Life.Rest       # the one they take
	var restyle := false      # they look different now, tell the graphics card
	var act := 0.0            # seconds the movement takes that begins now: sitting down, lifting a camera
	# see weather.gd
	var brolly := -1          # the colour of their umbrella, or none
	var opened := 0.0         # how far it is open
	var opened_was := 0.0
	# see bands.gd
	var band: Bands.Band      # those they walk with
	var left := PackedFloat32Array()     # metres from every corner of the way to its end
	var hold := false         # stands still until the others are here
	var meets: Bands.Spot     # where they wait for them
	# see stroll.gd
	var brisk := 0.0          # their pace in the streets, while they stroll
	var stops: Array = []     # [leg, bench or -1] where they may stop in the park
	# see lifts.gd
	var ride: Lifts.Ride      # the cabin they wait for or stand in
	var lost := 0.0           # seconds that took on this visit
	var shown := false        # tracked by _put() / _hide() to avoid shapes.place hash lookups
	var has_top := false      # tracked by _put() / _hide() to avoid tops.place hash lookups

class Place:
	var id := ""
	var s: Dictionary
	var slots: Array[Vector2] = []   # places in line, the first at the desk
	var guide: Person
	var rose_in := 5.0       # until the next rose is sold, where the guide sells roses
	var dir := Vector2.ZERO
	var open := true
	var fountain := false    # coin-tossing fountain (no flag on keeper)
	var last := 0.0          # when it was last looked after

var list: Array[Person] = []
var places: Dictionary[String, Place] = {}
var traffic: Traffic
var buses: Buses
var metro: Metro
var stage_of: Callable       # id -> look on screen
var before_rails: Callable   # (where, dx) -> between a barrier that is down and the rails, on the way to them?
var blocked: Callable        # (x, z) -> is this the driveway of a garage in use?
var mm := MultiMesh.new()
var clothes: ShaderMaterial
var free_ids: Array[int] = []
var locals_count := 0
# walking map: 0 no, 1 tight, 2 comfortable, 3 crossing; and the number of the crossing
var ok: PackedByteArray
var zeb: PackedByteArray
var gw := 0
var gh := 0
var gs := 0.25
var _inv_gs := 4.0
var gx := 0.0
var gz := 0.0
var brollies_lin := PackedColorArray()
var _gate_x0 := PackedFloat32Array()
var _gate_x1 := PackedFloat32Array()
var _gate_z0 := PackedFloat32Array()
var _gate_z1 := PackedFloat32Array()
var _gate_n := 0
var _tired_rate := 1.0
var _g_eye := Transform3D()
var _g_open := Vector2.ONE
var _g_aside := 0.0
var _g_far := 700.0
var _g_spare := Vector2.ZERO
var _g_edge_top := 9.0
var _g_looks := -1
const SWAY_CROWD: Array[float] = [1.0, 0.75, 0.5, 0.25]
const SWAY_SOLO: Array[float] = [1.0, 0.6, 0.3]
const LOCAL_PACKS: Array[int] = [0, 1, 1, 3]
const TOURIST_WEAR: Array[int] = [2 + 4, 2 + 32, 4 + 32, 2 + 4 + 32]

func setup() -> void:
	var g: Dictionary = Game.data.grid
	gw = int(g.W); gh = int(g.H); gs = g.S; _inv_gs = 1.0 / gs; gx = g.X0; gz = g.Z0
	brollies_lin.resize(BROLLIES.size())
	for bi in BROLLIES.size():
		brollies_lin[bi] = Color(BROLLIES[bi]).srgb_to_linear()
	var raw := FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % Game.city)
	ok = raw.slice(0, gw * gh)
	zeb = raw.slice(gw * gh)
	_mark(Game.data.cells, 0, 0)      # the crossings are those of tools/crossings.py
	_mark(Game.data.paved, 1, 0)
	_mark(Game.data.roam.get("cells", []), 2, 0)
	for i in Game.data.stripes.size(): _mark(Game.data.stripes[i], 3, i + 1)
	crowd = Crowd.new(self)
	life = Life.new(self)
	bands = Bands.new(self)
	scenes = Scenes.new(self, life)
	stroll = Stroll.new(self)
	tops = scenes.many(Scenes.umbrella(), 600)
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = load("res://models/person.res")
	Far.add(mm, "res://models/person.res")
	var most: int = maxi(Game.RUSH_PEOPLE if Game.full else MAX, Game.stress.people + LOCALS + 40) + int(MORE.get(Game.city, 0)) + Game.data.get("folk", []).size()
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
	clothes = m
	Sunlight.moves(node)
	add_child(node)
	for d in Game.data.get("transit", []):
		if d.kind != "falls": hubs[d.node] = d
		if d.kind == "parking": gates.append(Rect2(d.x, d.z, 0, 0).grow(14))
		if d.has("line"): gates.append(Rect2(d.line.x - 5, -400, 10, 800))
	if Game.data.has("service"): gates.append(Rect2(Game.data.service.x, Game.data.service.z, 0, 0).grow(9))
	_gate_n = gates.size()
	_gate_x0.resize(_gate_n)
	_gate_x1.resize(_gate_n)
	_gate_z0.resize(_gate_n)
	_gate_z1.resize(_gate_n)
	for gi in _gate_n:
		var r := gates[gi]
		_gate_x0[gi] = r.position.x
		_gate_x1[gi] = r.end.x
		_gate_z0[gi] = r.position.y
		_gate_z1[gi] = r.end.y
	for i in range(most - 1, -1, -1):
		free_ids.append(i)
	for id: String in Game.sites:
		var h := Place.new()
		h.id = id
		h.s = Game.site(id)
		h.dir = Vector2(h.s.dir[0], h.s.dir[1])
		h.fountain = Economy.is_fountain(id)
		for p in h.s.slots: h.slots.append(Vector2(p[0], p[1]))
		places[id] = h
		rounds.append(h)
	_setup_tickets()
	_setup_hearts()
	_setup_notes()
	for q: Array in Game.data.get("folk", []): all_folk.append(Folk.new(q))

func _mark(runs: Array, kind: int, crossing: int) -> void:
	for i in range(0, runs.size(), 2):
		for k in int(runs[i + 1]):
			ok[int(runs[i]) + k] = kind
			zeb[int(runs[i]) + k] = crossing

## Everybody tourism.gd knows of gets a body, wherever they are by now.
func populate() -> void:
	Game.tourism.people = self
	for t in Game.tourism.all: _embody(t)
	var most := list.size() + locals_now()
	while list.size() < most and not free_ids.is_empty() and not Game.data.errands.is_empty(): _send_local(randf())

func _exit_tree() -> void:
	if Game.tourism.people == self: Game.tourism.people = null

# ---- the walking map ----
func cell(x: float, z: float) -> int:
	var i := floori((x - gx) * _inv_gs)
	var j := floori((z - gz) * _inv_gs)
	return -1 if i < 0 or j < 0 or i >= gw or j >= gh else j * gw + i

func zebra(x: float, z: float) -> int:
	var i := floori((x - gx) * _inv_gs)
	var j := floori((z - gz) * _inv_gs)
	return 0 if i < 0 or j < 0 or i >= gw or j >= gh else zeb[j * gw + i]

## Pavement with some room around it?
func stands(x: float, z: float) -> bool:
	var c := cell(x, z)
	if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	c = cell(x + gs, z)
	if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	c = cell(x - gs, z)
	if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	c = cell(x, z + gs)
	if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	c = cell(x, z - gs)
	return c >= 0 and ok[c] >= 1 and ok[c] <= 2

## In the road already, a good step from the kerb?
func in_road(x: float, z: float) -> bool:
	var c := cell(x, z)
	if c < 0 or ok[c] > 0: return false
	c = cell(x + 0.25, z)
	if c < 0 or ok[c] > 0: return false
	c = cell(x - 0.25, z)
	if c < 0 or ok[c] > 0: return false
	c = cell(x, z + 0.25)
	if c < 0 or ok[c] > 0: return false
	c = cell(x, z - 0.25)
	return c >= 0 and ok[c] == 0

## Off the pavement, be it only by a foot?
func off_kerb(x: float, z: float) -> bool:
	var i := floori((x - gx) * _inv_gs)
	var j := floori((z - gz) * _inv_gs)
	return i >= 0 and j >= 0 and i < gw and j < gh and ok[j * gw + i] < 1

## A place to walk on that is no crossing
func dry_spot(p: Vector2) -> bool:
	var c := cell(p.x, p.y)
	return c >= 0 and (ok[c] == 1 or ok[c] == 2)

func clear(a: Vector2, b: Vector2) -> bool:
	var ax := (a.x - gx) * _inv_gs
	var az := (a.y - gz) * _inv_gs
	var bx := (b.x - gx) * _inv_gs
	var bz := (b.y - gz) * _inv_gs
	if ax < 0.0 or az < 0.0 or ax >= gw or az >= gh or bx < 0.0 or bz < 0.0 or bx >= gw or bz >= gh: return false
	var ix := int(ax)
	var iz := int(az)
	if ok[iz * gw + ix] < 1: return false
	var ex := int(bx)
	var ez := int(bz)
	if ok[ez * gw + ex] < 1: return false
	if ix == ex and iz == ez: return true
	var rdx := bx - ax
	var rdz := bz - az
	var step_x := 1 if rdx > 0.0 else (-1 if rdx < 0.0 else 0)
	var step_z := 1 if rdz > 0.0 else (-1 if rdz < 0.0 else 0)
	var t_dx := absf(1.0 / rdx) if rdx != 0.0 else 1e30
	var t_dz := absf(1.0 / rdz) if rdz != 0.0 else 1e30
	var tx := ((ix + 1) - ax) * t_dx if rdx > 0.0 else ((ax - ix) * t_dx if rdx < 0.0 else 1e30)
	var tz := ((iz + 1) - az) * t_dz if rdz > 0.0 else ((az - iz) * t_dz if rdz < 0.0 else 1e30)
	var steps_left := absi(ex - ix) + absi(ez - iz)
	for _k in steps_left:
		if ix != ex and (iz == ez or tx < tz):
			ix += step_x
			tx += t_dx
		else:
			iz += step_z
			tz += t_dz
		if ok[iz * gw + ix] < 1: return false
	return true

func points(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for p in a: out.append(Vector4(p[0], p[1], p[2], p[3] if p.size() > 3 else 0.0))
	return out

## Everybody keeps a little to the right of the ideal line, each by their own amount, wherever there is room.
## Worked out on the way, one point after the other, just before it is needed: a whole way at once took too long for one picture.
func _sway(p: Person) -> void:
	var i := p.sway
	p.sway += 1
	if i >= p.path.size() - 1:
		p.sway = STRAIGHT
		return
	if crowd and _spread(p, i): return
	var at := p.path[i]
	var a := Vector2(p.path[i - 1].x, p.path[i - 1].z)
	var n := Vector2(p.path[i + 1].x, p.path[i + 1].z)
	var d := (n - a).normalized() * p.wob
	var steps := SWAY_CROWD if crowd else SWAY_SOLO
	for k: float in steps:
		var v := Vector2(at.x - d.y * k, at.z + d.x * k)
		if clear(a, v) and clear(v, n):
			p.path[i] = Vector4(v.x, at.y, v.y, 0)
			return

const PIECE := 4.0           # metres: so long is a stretch of the way before the next look to both sides
const BROAD := 3.4           # from this width on a walk is a place to stroll across, and no longer two streams
const REACH := 7.0           # nobody looks further to one side
const RIM := 0.45            # so much stays free at walls and kerbs

## Squares and pedestrian streets are used from one side to the other: everybody has a share of the width (`lane`, 0 = left, 1 = right) that changes a little
## on the way. Long straight parts are cut into pieces for it. False = this is a common pavement, or a crossing is near.
func _spread(p: Person, i: int) -> bool:
	var a := Vector2(p.path[i - 1].x, p.path[i - 1].z)
	var at := Vector2(p.path[i].x, p.path[i].z)
	var far := a.distance_to(at)
	if far < 1.2 or p.path[i].w != 0.0 or p.path[i - 1].w != 0.0: return false
	var cut := far > PIECE * 1.5
	var c := a.lerp(at, PIECE / far) if cut else at
	var side := Vector2(a.y - at.y, at.x - a.x) / far        # to the right
	var left := _free(c, -side)
	var width := left + _free(c, side)
	if width < BROAD: return false
	var share := clampf(p.lane + 0.16 * sin(c.x * 0.21 + p.lane * 40.0) + 0.12 * sin(c.y * 0.27 - p.lane * 25.0), 0.0, 1.0)
	var most := a.distance_to(c) * 0.55                      # nobody turns off sharply
	var off := clampf(clampf(RIM - left + share * (width - 2.0 * RIM) + p.aside, RIM - left, width - left - RIM), -most, most)
	var n := at if cut else Vector2(p.path[i + 1].x, p.path[i + 1].z)
	for k: float in [1.0, 0.6, 0.3]:
		var v := c + side * off * k
		if not (clear(a, v) and clear(v, n) and dry(a, v)): continue
		var y := lerpf(p.path[i - 1].y, p.path[i].y, PIECE / far) if cut else p.path[i].y
		if cut: p.path.insert(i, Vector4(v.x, y, v.y, 0))
		else: p.path[i] = Vector4(v.x, y, v.y, 0)
		return true
	return false

## So many metres can be walked from here in this direction before a wall, a kerb or a crossing
func _free(at: Vector2, to: Vector2) -> float:
	var d := 0.0
	while d < REACH and dry_spot(at + to * (d + 0.3)): d += 0.3
	return d

const STRAIGHT := 1 << 30
var transit_level := Callable()

func has_way(a: String, b: String) -> bool: return Game.data.ways.has(a + ">" + b) or Game.data.ways.has(b + ">" + a)

## The way from one place to another, by their names in the list of ways; empty when there is none.
func way(a: String, b: String) -> PackedVector4Array:
	var ways: Dictionary = Game.data.ways
	if ways.has(a + ">" + b): return _line(ways[a + ">" + b].pick_random())
	if ways.has(b + ">" + a): return reversed(_line(ways[b + ">" + a].pick_random()))
	return PackedVector4Array()

func _line(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in range(0, a.size(), 2): out.append(Vector4(a[i], 0.12, a[i + 1], 0))
	return out

## The same with the height in between: x, y, z, x, y, z ...
func points3(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in range(0, a.size(), 3): out.append(Vector4(a[i], a[i + 1], a[i + 2], 0))
	return out

func reversed(a: PackedVector4Array) -> PackedVector4Array:
	var b := a.duplicate()
	b.reverse()
	return b

# ---- coming and going ----
func make(state: String, kind := "") -> Person:
	if free_ids.is_empty(): return null
	var p := Person.new()
	p.i = free_ids.pop_back()
	p.state = state
	p.kind = kind
	p.own = randf() * 0.99
	p.speed = 2.1 + p.own * 0.9
	p.size = (0.94 + randf() * 0.2) * (0.72 if randf() < 0.14 else 1.0)
	if crowd: p.size = 0.94 + randf() * 0.2     # children do not walk through town alone, see bands.gd
	p.fresh = 5 + randf() * (120 if kind == "local" else 70)
	p.lane = randf()
	p.wob = 0.42 + randf() * 0.3 if crowd else 0.03 + randf() * 0.36      # two streams on every pavement
	var hair := 1 if randf() < 0.45 else 0
	if kind == "local":
		locals_count += 1
		p.looks = Color(0, randi() % 6 + 6 * (randi() % 7) + 60 * (16 + randi() % 6), LOCAL_PACKS[randi() % 4], hair + (64 if randf() < 0.35 and p.size > 0.9 else 0))
	else:   # nobody is taken for a tourist without at least two of these: sun hat, backpack, camera
		var wear: int = TOURIST_WEAR[randi() % 4]
		p.looks = Color(0, randi() % 6 + 6 * (randi() % 7) + 60 * (randi() % 9), randi() % 6 + 12 * (randi() % 4) + 96 * (randi() % 5), hair + wear)
	if crowd and (kind == "" or kind == "local") and randf() < 0.62: p.brolly = randi() % BROLLIES.size()
	list.append(p)
	return p

func _free_slot(id: int) -> int:
	var lo := 0
	var hi := free_ids.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if free_ids[mid] > id: lo = mid + 1
		else: hi = mid
	return lo

func drop(p: Person) -> void:
	if p.kind == "local": locals_count -= 1
	if p.robe: p.robe.queue_free()
	if life:
		life.release(p)
		bands.leave(p)
	dressed.erase(p)
	if p == vip: vip = null
	if p.trip and p.trip.body == p: p.trip.body = null
	if p.stop: p.stop.waiting.erase(p)
	list.erase(p)
	_hide(p)
	if crowd: crowd.forget(p)
	kerb.erase(p)
	# smallest numbers are handed out first, so the people on the map stay at the front of the list
	free_ids.insert(_free_slot(p.i), p.i)

## loose: from which point on they may leave the ideal line; this one and the last one stay.
func go(p: Person, pts: PackedVector4Array, loose := STRAIGHT) -> void:
	if p.end: crowd.leave(p)
	p.path = pts; p.leg = 0; p.porch = 0; p.from = Vector3.INF; p.skip = 0; p.hidden = false; p.ride = null
	p.left.clear()
	p.sway = loose + 1 if loose < pts.size() else STRAIGHT

func put_at(p: Person, a: Vector3) -> void:
	p.pos = a
	p.h = a.y
	p.told = false
	if crowd != null and p.square >= 0: crowd.note(p)

func xyz(v: Vector4) -> Vector3: return Vector3(v.x, v.y, v.z)
func look(h: Place) -> int: return stage_of.call(h.id)
func map(h: Place) -> Dictionary: return h.s.stages[maxi(1, look(h))]
func visitors(id: String) -> Array: return Game.tourism.spots[id].inside if places.has(id) and Game.tourism.spots.has(id) else []

## The people on the grounds and in line: exactly those tourism.gd counts.
func shown(id: String) -> int: return Game.tourism.inside(id)
func waiting(id: String) -> int: return Game.tourism.queue_len(id)

func spot_at(h: Place, i: int) -> Vector3:
	var q: Array = map(h).spots[i]
	return Vector3(q[0], q[1], q[2])

func face(p: Person, h: Place) -> void:
	p.want = atan2(h.s.lookAt[0] - p.pos.x, h.s.lookAt[1] - p.pos.z) + (randf() - 0.5) * 0.7
	if p.spot >= map(h).get("ground", 1 << 30): p.want += PI       # up on a platform they look out over the town

## Of a few good places, the one with the most room around it.
func choose(h: Place) -> int:
	var spots: Array = map(h).spots
	var count := spots.size()
	var full := PackedVector2Array()
	for t in visitors(h.id):
		var o: Person = t.body
		if not o or o.place != h or o.spot < 0 or o.spot >= count: continue
		var q: Array = spots[o.spot]
		full.append(Vector2(q[0], q[2]))
	var low: int = map(h).get("ground", count)       # where there is a lift, half of them want to go up
	var up := low < count and randf() < 0.5
	var best := low if up else 0
	var most := -1.0
	for k in 7:
		var n := low + randi() % (count - low) if up else randi() % low
		var a := Vector2(spots[n][0], spots[n][2])
		var room := 81.0
		for b in full: room = minf(room, a.distance_squared_to(b))
		if room > most:
			most = room
			best = n
	return best

## A tourist sets off: to the line of the next sight, or home. Further ways are sometimes done by bus.
func send(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p:
		p = make("new")
		if not p: return          # the streets are full: this one gets there unseen
		_join(p, t)
	var fresh := p.state == "new"
	var trip := Game.tourism.trip if fresh and t.step == 1 else null
	if p.meets: bands.go_on(p)
	var to := Tourism.place(t)
	var pts := PackedVector4Array()
	if p.state == "queue" and p.slot >= 0:           # out of the line, back past the others
		for n in range(_line_at(p), p.place.slots.size()): pts.append(Vector4(p.place.slots[n].x, 0.12, p.place.slots[n].y, 0))
	p.slot = -1
	p.spot = -1
	p.place = places.get(t.goal)
	var porch := 0
	if fresh and t.here.begins_with("g:"):           # they come out of the door
		pts = Doors.way_out(hubs.get(t.here.substr(2), {}), _hub_look(t.here.substr(2)))
		if trip and not pts.is_empty(): pts = trip.doors[trip.door(t)] + pts      # off the train or the plane first
		porch = pts.size()
	elif fresh and t.woke:                           # or of their hotel, in the morning
		pts = reversed(points3(Game.data.hotel.way))
		porch = pts.size()
	if t.group and t.group.kind == "tour" or not _by_metro(p, t, to, pts) and not _by_bus(p, t, to, pts):
		var n := pts.size()
		pts.append_array(bands.way(t, to) if t.group else way(t.here, to))
		if p.state == "meet": pts = shortcut(p, pts)
		p.state = t.state
		go(p, pts, n)
	p.porch = porch
	if fresh and not p.path.is_empty(): put_at(p, xyz(p.path[0]))
	if fresh and bands and (t.step == 1 or t.woke): bands.file_out(p, "%s %d" % [trip.id, trip.door(t)] if trip else t.here)

func _join(p: Person, t: Tourism.Tourist) -> void:
	p.trip = t
	t.body = p
	if t.group: bands.join(p, t.group)
	if t.guest: _dress_up(p, t.guest)

## A special guest: a little taller than the others, in a costume.
func _dress_up(p: Person, kind: String) -> void:
	var q: Array = Costumes.WEARS[kind]
	p.size = 1.28
	p.brolly = -1
	dress(p, q[0], q[1], q[2], q[3], -1, -1, q[4])
	p.robe = _carry(Costumes.of(kind))

## They stand near the beginning of this way: straight on to its next corner if they can.
func shortcut(p: Person, pts: PackedVector4Array) -> PackedVector4Array:
	if pts.size() < 2: return pts
	var a := Vector2(p.pos.x, p.pos.z)
	var b := Vector2(pts[1].x, pts[1].z)
	return pts.slice(1) if clear(a, b) and dry(a, b) else pts

## No crossing between the two
func dry(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in n + 1:
		var v := a.lerp(b, i / float(maxi(1, n)))
		if zebra(v.x, v.y): return false
	return true

## Out of the sight before the others: wait for them here. False if there is no room for that.
func meet(t: Tourism.Tourist) -> bool:
	return t.body != null and bands.meet(t.body, t.here.substr(2))

func _by_bus(p: Person, t: Tourism.Tourist, to: String, pts: PackedVector4Array) -> bool:
	if not buses.on or (t.group.dice(t.step) if t.group else randf()) < (0.1 if hubs.has(t.here.substr(2)) and t.here != "g:parking" else 0.45) or Game.tourism.far(t.here, to) < Tourism.BUS_FROM: return false
	var a := buses.near(t.here)
	var b := buses.near(to)
	if not a or not b or a == b or not buses._used(a) or not buses._used(b): return false
	var w := bands.way(t, "s:" + a.id) if t.group else way(t.here, "s:" + a.id)
	if w.is_empty() or way("s:" + b.id, to).is_empty(): return false
	var spot := buses.join(a, p)
	if spot == Vector4.INF: return false
	p.next = b
	if crowd and w.size() > 1:          # straight to their own place under the roof, not all over the same point
		var in_ := (a.stand - a.door).normalized() * Buses.INSIDE
		var v := Vector2(spot.x, spot.z) - in_
		if clear(Vector2(w[-2].x, w[-2].z), v): w[-1] = Vector4(v.x, 0.12, v.y, 0)
	w.append(spot)
	var n := pts.size()
	pts.append_array(w)
	p.state = "to_stop"
	go(p, pts, n)
	return true

## Up to the platform of the loop, if that is quicker than walking and somebody has a mind to.
func _by_metro(p: Person, t: Tourism.Tourist, to: String, pts: PackedVector4Array) -> bool:
	if metro.stations.is_empty() or not metro.serves() or Game.tourism.far(t.here, to) < Tourism.BUS_FROM or (t.group.dice(t.step + 57) if t.group else randf()) < 0.15: return false
	var pair := metro.between(t.here, to)
	if pair.is_empty(): return false
	var a: Metro.Station = pair[0]
	var spot := metro.join(a, p)
	if spot == Vector4.INF: return false
	p.next = pair[1]
	pts.append_array(bands.way(t, "s:" + a.id) if t.group else way(t.here, "s:" + a.id))
	var n := pts.size()
	pts.append_array(a.up)
	pts.append(spot)
	p.state = "to_stop"
	go(p, pts, n)
	return true

## Is somebody still getting off?
func alighting(q: Tourism.Trip) -> bool:
	if q.left > 0: return true
	if not bands: return false
	for i in q.doors.size():
		if bands.doors.get("%s %d" % [q.id, i], 0.0) > clock: return true
	return false

var carriers: Array[String] = []       # "train", "plane": they bring their tourists themselves (scripts/transit.gd)
## Station, airport and car park by the name of their gate.
var hubs := {}
func _hub_look(gate: String) -> int: return transit_level.call(hubs[gate].id) if hubs.has(gate) and transit_level.is_valid() else 0

## Back where they came from: in through the door, if there is one. False when they are at the edge of town.
func _walk_in(p: Person) -> bool:
	var gate: String = p.trip.gate
	if not hubs.has(gate): return false
	var pts := Doors.way_in(hubs[gate], _hub_look(gate))
	if pts.is_empty(): return false
	p.state = "go_home"
	go(p, pts)
	return true

## The bus has brought them to their stop, or they have waited long enough and walk after all (steps = the way out of the bus).
func from_bus(p: Person, steps: PackedVector4Array, wait := 0.0, down := PackedVector4Array()) -> void:
	var t: Tourism.Tourist = p.trip
	var to := Tourism.place(t)
	var pts := steps + down
	var w := way("s:" + p.next.id, to)
	if w.is_empty():         # no bus came: the stop only knows the way to its own sight, so back there and on from there
		w = way("s:" + p.next.id, t.here)
		w.append_array(way(t.here, to))
	pts.append_array(w)
	p.next = null
	p.state = t.state
	go(p, pts, steps.size() + down.size())
	p.porch = steps.size() + down.size()
	if steps.is_empty(): return
	put_at(p, xyz(pts[0]))
	p.hidden = true          # they get up inside the bus one after the other
	p.show = 0
	p.skip = 0.3 + wait

func line_up(t: Tourism.Tourist) -> void:
	if not t.body: return
	t.body.state = "queue"
	t.body.slot = -1

## The place in line somebody is at or has just walked past; one more than there are while they are still at its open end.
func _line_at(p: Person) -> int: return p.place.slots.size() if p.slot < 0 else p.slot + p.path.size() - p.leg

## The way along the line from there to place n, never across the ropes.
func _up_line(p: Person, n: int) -> PackedVector4Array:
	var pts := PackedVector4Array()
	for k in range(_line_at(p) - 1, n - 1, -1): pts.append(Vector4(p.place.slots[k].x, 0.15, p.place.slots[k].y, 0))
	return pts

## The ticket is sold, or there is none to buy: on to a good view.
func go_in(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	var h: Place = places[t.goal]
	p.place = h
	var pts := _up_line(p, 0) if p.state == "queue" and p.slot >= 0 else PackedVector4Array()
	p.slot = -1
	p.state = "enter"
	p.spot = choose(h)
	p.lost = 0.0
	if t.fast and p.spot >= map(h).get("ground", 1 << 30): p.spot = randi() % int(map(h).ground)       # (the way up only goes from the front)
	if t.fast:       # past the line to the way out, and in through there
		pts = _line(h.s.fast)
		pts.append_array(reversed(points(map(h).leave[p.spot])))
	else: pts.append_array(points(map(h).enter[p.spot]))
	go(p, pts)

func go_out(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	p.state = "out"
	p.hop = 0
	go(p, points(map(p.place).leave[p.spot]))

## From the street to the door of their hotel, for the night.
func to_bed(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	p.state = "inn"
	var pts := _line(Game.data.hotel.get("fast", []))
	pts.append_array(points3(Game.data.hotel.way))
	go(p, pts)

## Up to the rooftop bar: in through the door of the house, out of the little stair house on its roof and to their place.
func _up_there(n: int) -> Array[Vector4]:
	var q: Array = RooftopBar.SPOTS[n]
	var out: Array[Vector4] = []
	for a: Array in [DecorRome.STAIRS, [DecorRome.STAIRS[0] - 0.9, DecorRome.STAIRS[1]]] + q[3] + [[q[0], q[1]]]:
		var v := DecorRome.on_roof(a[0], a[1])
		out.append(Vector4(v.x, v.y, v.z, 0))
	return out

func _bar_door(inside: float) -> Vector4:
	var at_: Array = Game.data.bar.at
	var door: Array = Game.data.bar.door
	return Vector4(lerpf(at_[0], door[0], inside), 0.15, lerpf(at_[1], door[1], inside), 1.0 if inside else 0.0)

func to_bar(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	if not p: return
	p.state = "to_bar"
	go(p, PackedVector4Array([_bar_door(0), _bar_door(1)] + _up_there(Game.tourism.bar.spot(t))))

func out_of_bar(t: Tourism.Tourist) -> void:
	var p: Person = t.body
	p.state = "off_bar"
	var pts := _up_there(Game.tourism.bar.spot(t))
	pts.reverse()
	pts[-1].w = 1
	var door := _bar_door(1)
	door.w = 0
	go(p, PackedVector4Array(pts + [door, _bar_door(0)]))

## The bar is gone from under their feet.
func off_roof(t: Tourism.Tourist) -> void:
	t.body.state = "off_bar"
	go(t.body, PackedVector4Array())
	put_at(t.body, xyz(_bar_door(0)))

func home(t: Tourism.Tourist) -> void:
	if t.body: t.body.state = "gone"
	t.body = null

## Puts a tourist where the trip has got to.
func _embody(t: Tourism.Tourist) -> void:
	if t.state == "sleep": return
	if t.state == "park" or t.state == "inn": t.state = "walk"
	var p := make(t.state)
	if not p: return
	_join(p, t)
	if t.state == "out": t.state = "visit"
	match t.state:
		"bar":
			var n: int = Game.tourism.bar.spot(t)
			put_at(p, xyz(_up_there(n)[-1]))
			p.want = RooftopBar.SPOTS[n][2] + DecorRome.BAR_TURN
			p.ry = p.want
			p.state = "bar"
			t.ready = true
		"visit":
			_seat(p, places[t.goal])
			t.ready = true
		"queue":
			p.place = places[t.goal]
			p.state = "queue"
			p.slot = Game.tourism.spots[t.goal].queue.find(t)
			var q: Vector2 = p.place.slots[mini(p.slot, p.place.slots.size() - 1)]
			put_at(p, Vector3(q.x, 0.15, q.y))
			_turn_in_line(p)
			t.ready = true
		_:
			p.state = "new"
			send(t)
			if p.state == t.state: _skip_ahead(p, t.group.part if t.group else randf() * 0.9)

func _seat(p: Person, h: Place) -> void:
	p.state = "look"
	p.hop = 0
	p.place = h
	p.spot = choose(h)
	go(p, PackedVector4Array())
	put_at(p, spot_at(h, p.spot))
	face(p, h)
	p.ry = p.want

## People who stay at one place of the city: at the stalls, on the stools, under the shelters. They turn to each other and back now and then,
## the rest is up to the graphics card; one of them is looked at per picture.
class Folk:
	var at: Vector3
	var ry: float
	var turned := 0.0
	var until := 0.0
	var own := randf() * 0.99
	var msg: Transform3D
	var looks: Color
	var layer := 0       # 1 and more: comes with a project of the streets, counted as in Game.data.layers
	func _init(q: Array) -> void:
		layer = int(q[5]) if q.size() > 5 else 0
		at = Vector3(q[0], q[1], q[2])
		ry = q[3]
		looks = Color(q[4], randi() % 6 + 6 * (randi() % 3) + 60 * (randi() % 9), randi() % 6 + 12 * (randi() % 4), (1 if randf() < 0.45 else 0) + (256 if q[4] == 2 and randf() < 0.5 else 4 if randf() < 0.2 else 0))
		msg = Glide.say(at, at, ry, ry, 0, Glide.BODY, Glide.BODY, 1, own)

var folk: Array[Folk] = []
var all_folk: Array[Folk] = []
var folk_at := 0
var folk_seen := -1
## Those at the stalls are only there once the stalls are.
func show_folk(has: Callable) -> void:
	var ids: Array = Game.data.get("layers", {}).keys()
	var there := all_folk.filter(func(f): return f.layer < 1 or f.layer > ids.size() or has.call(ids[f.layer - 1]))
	for f in folk: if f not in there: shapes.take(f)
	folk.assign(there)
	folk_seen = -1

func _mind_folk(t: float) -> void:
	if folk.is_empty(): return
	if folk_seen != Glide.looks_new:
		folk_seen = Glide.looks_new
		for f in folk:
			if Glide.sees(f.at): shapes.put(f, f.msg, f.looks)
			else: shapes.take(f)
	folk_at = (folk_at + 1) % folk.size()
	var f := folk[folk_at]
	if t < f.until or not shapes.place.has(f): return
	f.until = t + randf_range(5, 16)
	var to := 0.0 if f.turned != 0 or f.looks.r == 2 else randf_range(0.5, 1.1) * (1 if randf() < 0.5 else -1)
	f.msg = Glide.say(f.at, f.at, f.ry + f.turned, f.ry + to, t, Glide.BODY, Glide.BODY, 0.7, f.own)
	f.turned = to
	shapes.put(f, f.msg, f.looks)

## Somewhere along the way already.
func _skip_ahead(p: Person, part: float) -> void:
	var n := int(p.path.size() * part)
	while crowd and n > 0 and _by_road(p.path, n): n -= 1       # nobody begins on a crossing, where a car may be
	if n < 1 or n >= p.path.size(): return
	if p.sway < STRAIGHT:
		p.sway = maxi(p.sway, n)
		_sway(p)
	var loose := p.sway < STRAIGHT
	var porch := maxi(0, p.porch - n)
	put_at(p, xyz(p.path[n]))
	go(p, p.path.slice(n), porch if loose else STRAIGHT)
	p.porch = porch

func _by_road(pts: PackedVector4Array, n: int) -> bool:
	return zebra(pts[n].x, pts[n].z) or n + 1 < pts.size() and not dry(Vector2(pts[n].x, pts[n].z), Vector2(pts[n + 1].x, pts[n + 1].z))

## Everybody moves up; whoever is new comes in at the open end and walks all along the ropes to the last one waiting.
func _run_line(h: Place) -> void:
	var line: Array = Game.tourism.spots[h.id].queue
	for n in line.size():
		var t: Tourism.Tourist = line[n]
		var p: Person = t.body
		if not p or p.slot == n: continue
		var pts := _up_line(p, n)
		p.slot = n
		t.ready = false
		go(p, pts)

func _turn_in_line(p: Person) -> void:
	var h := p.place
	if p.slot > 0:
		var d := h.slots[mini(p.slot, h.slots.size() - 1) - 1] - h.slots[mini(p.slot, h.slots.size() - 1)]
		p.want = atan2(d.x, d.y)
	else: p.want = atan2(-h.dir.x, -h.dir.y)

# ---- the locals ----
func locals_now() -> int:
	return roundi((Game.RUSH_PEOPLE - 470 if Game.full else LOCALS + int(MORE.get(Game.city, 0))) * (0.6 if Game.has_seasons() else 1.0) * Daily.share(Daily.LOCALS))

## Out of one door and in at another, or out of town; part = how far they are already.
func _send_local(part := 0.0) -> void:
	var errands: Array = Game.data.errands
	if errands.is_empty(): return
	var p := make("errand", "local")
	if not p: return
	var h := Game.hour() if bands and Daily.on() else 12.0
	var into := randf() < Daily.at(Daily.TO_WORK, h)        # in the morning into town, in the evening out of it
	var out := not into and randf() < Daily.at(Daily.HOME, h)
	var stroll := not into and randf() < Daily.at(Daily.STROLL, h)
	var w := _line((_commutes() if into or out else errands).pick_random())
	if out or not into and randf() < 0.5: w = reversed(w)
	if stroll: p.speed *= 0.68
	elif into: p.speed *= 1.12
	if into or out: p.fresh = 60 + randf() * 60
	put_at(p, xyz(w[0]))
	go(p, w, 0)
	_skip_ahead(p, part)
	if scenes: scenes.adopt(p)
	if bands and part == 0: bands.file_out(p, str(w[0]))
	if not bands or randf() > (0.55 if stroll else 0.03 if into else 0.22): return
	var b := Bands.Band.new()              # those who belong together: a couple, or parents and children
	b.kind = "couple" if stroll or randf() < 0.55 else "family"
	bands.add(p, b)
	for i in (1 if b.kind == "couple" else 1 + randi() % 2):
		var q := make("errand", "local")
		if not q: return
		put_at(q, xyz(w[0]))
		go(q, w, 0)
		_skip_ahead(q, part)
		bands.add(q, b)
		if part == 0: bands.file_out(q, str(w[0]))

## The errands that begin at the edge of town
var commutes := []
func _commutes() -> Array:
	if commutes.is_empty():
		var ends: Array = Game.data.starts.values().reduce(func(a, b): return a + b, [])
		for e: Array in Game.data.errands:
			for k: int in [0, e.size() - 2]:
				if not ends.any(func(g): return Vector2(g[0] - e[k], g[1] - e[k + 1]).length() < 8): continue
				var w := e.duplicate()
				if k:
					w = []
					for i in range(e.size() - 2, -1, -2): w.append_array([e[i], e[i + 1]])
				commutes.append(w)
				break
	return commutes if not commutes.is_empty() else Game.data.errands

## Somebody at the water who can toss a coin now.
func tosser(id: String) -> Person:
	var all: Array[Person] = []
	for t: Tourism.Tourist in visitors(id):
		var p: Person = t.body
		if p and p.state == "look" and not p.moving and p.cheer <= 0.0:
			all.append(p)
	return all.pick_random() if not all.is_empty() else null

## One step along the way; true when there.
## Is there a garage drive or a level crossing nearby that could be closed?
var gates: Array[Rect2] = []
func _gates(p: Vector3) -> bool:
	var x := p.x
	var z := p.z
	for gi in _gate_n:
		if x >= _gate_x0[gi] and x < _gate_x1[gi] and z >= _gate_z0[gi] and z < _gate_z1[gi]: return true
	return false

var kerb_gap := 0.5         # how far from a crossing people wait for the cars
func step(p: Person, dt: float) -> bool:
	if p.ride:
		Lifts.turn(p, time)
		return false
	if p.skip > 0.0:   # behind a wall, on the way to a seat
		p.moving = false
		p.skip -= dt
		if p.skip > 0.0: return false
		put_at(p, xyz(p.path[p.leg]))
		p.hidden = false
		p.leg += 1
		p.from = Vector3.INF
		return p.leg >= p.path.size()
	var path_sz := p.path.size()
	if p.leg >= path_sz:
		p.moving = false
		return true
	if p.end and crowd.wait(p, dt): return false
	while p.sway <= p.leg + 1: _sway(p)
	var tgt := p.path[p.leg]
	var px := p.pos.x
	var py := p.pos.y
	var pz := p.pos.z
	if p.from == Vector3.INF:
		p.from = p.pos
		var wx := tgt.x - px
		var wz := tgt.z - pz
		p.whole = maxf(0.001, sqrt(wx * wx + wz * wz))
	var dx := tgt.x - px
	var dz := tgt.z - pz
	var d := sqrt(dx * dx + dz * dz)
	var mv := p.speed * dt
	var has_crowd := crowd != null
	if has_crowd and Weather.rain > 0.3 and p.brolly < 0 and not p.band and p.kind != "vip": mv *= 1.3        # those without an umbrella hurry
	if has_crowd and p.on and traffic.signals.cars_first(p.on - 1): mv *= 1.3      # their light has changed: off the road
	# wait in front of a garage while its vehicle comes out or goes in
	var low := py < 0.2
	var ahead := maxf(0.6, mv)
	if low and _gate_n > 0 and d > 0.01 and p.kind != "vip":
		var in_gate := false
		for gi in _gate_n:
			if px >= _gate_x0[gi] and px < _gate_x1[gi] and pz >= _gate_z0[gi] and pz < _gate_z1[gi]:
				in_gate = true
				break
		if in_gate and ((blocked.call(px + dx / d * ahead, pz + dz / d * ahead) and not blocked.call(px, pz)) or before_rails.call(p.pos, dx)):
			p.moving = false
			return false
	# At the kerb: wait while the crossing belongs to the cars. Whoever has waited for a moment asks to cross.
	if low:
		var gi := floori((px - gx) * _inv_gs)
		var gj := floori((pz - gz) * _inv_gs)
		var pc := -1 if gi < 0 or gj < 0 or gi >= gw or gj >= gh else gj * gw + gi
		var p_asks := p.asks
		var p_on := p.on
		var nz := 3
		if has_crowd and p_asks == 0 and p_on == 0 and pc >= 0 and kerb_gap <= crowd.near_gap:
			nz = crowd.near_zone[pc]
		if nz == 0:
			p.into = 0
		else:
			var zeb_here := 0 if pc < 0 else zeb[pc]
			var in_road_flag := -1
			var swept_flag := -1
			if has_crowd and p_asks != 0 and p_on == 0 and traffic.taken(p_asks):
				in_road_flag = 1 if in_road(px, pz) else 0
				if in_road_flag == 0:
					swept_flag = 1 if (pc >= 0 and crowd.swept[pc] > 0) else 0
					var off_k := pc >= 0 and ok[pc] < 1
					if not off_k and swept_flag == 1 and crowd.claim(p, p_asks):
						return false
					if crowd.back(p, p_asks, mv):      # nobody waits with their feet in the gutter, nor where cars cut the corner
						p.held += dt
						return false
					if swept_flag == 0:    # found no place, and waits further back
						p.moving = false
						p.held += dt
						var d_safe := maxf(d, 0.001)
						crowd.step(p, dx / d_safe, dz / d_safe, 0.0, dt, Vector2(tgt.x, tgt.z))
						return false
			var i := 0
			if (nz & 2) != 0:
				if d < kerb_gap and p.leg + 1 < path_sz:
					var n := p.path[p.leg + 1]
					var nx := n.x - tgt.x
					var nz_d := n.z - tgt.z
					var f := (kerb_gap - d) / maxf(0.001, sqrt(nx * nx + nz_d * nz_d))
					i = zebra(tgt.x + nx * f, tgt.z + nz_d * f)
				else:
					var f := kerb_gap / maxf(0.001, d)
					i = zebra(px + dx * f, pz + dz * f)
			p.into = i if i != 0 and zeb_here == 0 else 0
			var j := 0
			if has_crowd and i == 0 and p_on == 0 and (nz & 1) != 0 and pc >= 0 and crowd.close[pc] == 1:       # in time, so that they do not walk into those who wait already
				j = _crossing_ahead(p, tgt, dx, dz, d, 2.7)
				if j != 0 and traffic.taken(j):
					if in_road_flag < 0: in_road_flag = 1 if in_road(px, pz) else 0
					if in_road_flag == 0:
						if crowd.claim(p, j): return false
						if swept_flag < 0: swept_flag = 1 if crowd.swept[pc] > 0 else 0
						if swept_flag == 0:      # no place left: a few steps back, but not on the road
							i = j
							p.into = j
			if p.into != 0 and traffic.taken(i):
				var allow_go := false
				if has_crowd:
					if in_road_flag < 0: in_road_flag = 1 if in_road(px, pz) else 0
					allow_go = in_road_flag == 1
				if not allow_go:      # (who is in the road beside the crossing goes on, § 25, 3)
					if has_crowd and i != j and crowd.claim(p, i): return false
					p.into = 0
					p.moving = false
					if has_crowd and not crowd.back(p, i, mv):
						var d_safe := maxf(d, 0.001)
						crowd.step(p, dx / d_safe, dz / d_safe, 0.0, dt, Vector2(tgt.x, tgt.z))     # no place left: at least not on top of each other
					p.held += dt
					p.asks = i if p.held > 0.5 else 0
					return false
			if has_crowd and p_asks != 0 and p_on == 0:
				p.asks = 0
				p.held = 0.0
				p.from = Vector3.INF
				crowd.go_on(p, p_asks)
				return step(p, dt)
	p.held = 0.0
	p.asks = 0
	var st := p.state
	var fx := 0.0
	var fz := 0.0
	var has_dir := false
	if p.minds and low and d > 0.05 and (st == "walk" or st == "errand" or st == "leave" or st == "to_stop" or st == "to_break" or st == "meet") and not (p.rest != null and p.rest.back == "park"):
		var inv_d := 1.0 / d
		fx = dx * inv_d
		fz = dz * inv_d
		has_dir = true
		p.aware_in -= dt
		if p.aware_in <= 0.0 and d > 0.4: crowd.look_ahead(p, fx, fz, d)
		p.look_in -= dt
		if p.crowded and p.look_in <= 0.0 and p.on == 0:
			p.look_in = Crowd.LOOK
			if crowd.go_round(p): return step(p, dt)
		var tgt_2d := Vector2(tgt.x, tgt.z)
		mv = crowd.step(p, fx, fz, mv, dt, tgt_2d)
		p.now = mv / maxf(dt, 0.001)
		if mv < 0.001:
			p.moving = false
			return false
		if p.from == Vector3.INF:          # moved aside
			px = p.pos.x
			pz = p.pos.z
			p.from = p.pos
			dx = tgt.x - px
			dz = tgt.z - pz
			d = maxf(sqrt(dx * dx + dz * dz), 0.001)
			p.whole = d
			inv_d = 1.0 / d
			fx = dx * inv_d
			fz = dz * inv_d
		if crowd.passes(p, d):
			p.leg += 1
			p.from = Vector3.INF
			p.moving = true
			return false
	if d <= mv:
		p.pos = Vector3(tgt.x, tgt.y, tgt.z)
		p.leg += 1
		p.from = Vector3.INF
		if tgt.w > 1.5 and p.leg < path_sz:
			Lifts.call_for(p, time)
			return false
		if tgt.w > 0.5 and p.leg < path_sz:
			var n := p.path[p.leg]
			p.hidden = true
			p.skip = 0.6 + Vector2(n.x - p.pos.x, n.z - p.pos.z).length() / p.speed * 0.6
			return false
		var rest := dt - d / p.speed      # on along the next part with what is left of this turn
		return step(p, rest) if rest > 0.005 and p.leg < path_sz else p.leg >= path_sz
	if not has_dir:
		var inv_d := 1.0 / d
		fx = dx * inv_d
		fz = dz * inv_d
	p.pos = Vector3(px + fx * mv, p.from.y + (tgt.y - p.from.y) * minf(1.0, 1.0 - (d - mv) / p.whole), pz + fz * mv)
	p.want = atan2(dx, dz) + p.veer
	p.moving = true
	return false

## The crossing this many metres further along the way, or 0.
func _crossing_ahead(p: Person, tgt: Vector4, dx: float, dz: float, d: float, m: float) -> int:
	if d >= m: return zebra(p.pos.x + dx * m / d, p.pos.z + dz * m / d)
	if p.leg + 1 >= p.path.size(): return 0
	var n := p.path[p.leg + 1]
	var nx := n.x - tgt.x
	var nz := n.z - tgt.z
	var f := minf(1.0, (m - d) / maxf(0.001, sqrt(nx * nx + nz * nz)))
	return zebra(tgt.x + nx * f, tgt.z + nz * f)

var crowd: Crowd
var life: Life
var bands: Bands
var scenes: Scenes
var stroll: Stroll
const OUTSIDE := ["walk", "leave", "to_stop", "errand", "to_break", "meet"]       # on the way through the streets, not on the grounds of a sight

const TURN := 0.1            # seconds from one turn of a person to the next; the graphics card fills in the way between
const PACE := 0.2            # and of a sight
var rounds: Array[Place] = []
var rota := 0.0
var next := 0
var shapes: Glide
var turn := 0.0              # whose turn it is
var clock := 0.0
var time := 0.0              # the one everything is drawn by
var kerb: Dictionary[Person, bool] = {} # those on a crossing or about to use one, for traffic.gd
var local_in := 0.0
func update(t: float, dt: float) -> void:
	_mind_folk(t)
	clock += dt
	time = t
	_tired_rate = Daily.share(Daily.TIRED)
	var looks_now := Glide.looks_new
	if _g_looks != looks_now:
		_g_looks = looks_now
		_g_eye = Glide.eye
		_g_open = Glide.open
		_g_aside = Glide.aside
		_g_far = Glide.far
		_g_spare = Glide.spare
		_g_edge_top = Glide.EDGE + Ground.top
	if life:
		life.update(dt)
		bands.update(dt)
		scenes.update(t, dt)
	local_in -= dt
	if local_in <= 0.0:
		local_in = 0.4
		if locals_count < locals_now():
			var before := list.size()
			_send_local()
			local_in *= maxi(1, list.size() - before)       # those who come together count one by one
	rota += rounds.size() * dt / PACE
	while rota >= 1.0:
		rota -= 1.0
		next = (next + 1) % rounds.size()
		var h := rounds[next]
		if look(h): _run_place(h, clock - h.last)
		h.last = clock
	# a few at a time, one after the other
	var list_sz := list.size()
	var pace := 0.2 if Glide.dist > Glide.OFF else clampf(list_sz / 1700.0, TURN * Glide.calm, 0.2)   # less often in a big crowd
	if still_view and views != looks_now:
		for p in list: p.idle = mini(p.idle, 1)      # the camera sets off
	still_view = views == looks_now
	views = looks_now
	turn = minf(turn + list_sz * dt / pace, list_sz)
	var has_crowd := crowd != null
	while turn >= 1.0:
		turn -= 1.0
		at -= 1
		if at < 0 or at >= list.size(): at = list.size() - 1
		var p := list[at]
		if p.idle > 0: p.idle -= 1
		else:
			_turn(p, t)
			# (never at a crossing, and nobody may take too long a step; whoever is out of a picture that does not move can take their time)
			var out := not p.shown
			if p.near or not (p.calm or (pace < 0.16 and out)):
				p.idle = 0
			elif out and pace < 0.12 and still_view and not (has_crowd and crowd.by_crossing(p)):
				p.idle = 2
			else:
				p.idle = 1
	for p in dressed: if is_instance_valid(p.robe): p.robe.transform = Relief.lift(pose(p, t))
	_draw_tickets(t)
	_draw_hearts(t)
	_draw_notes(t)

var at := 0
var views := 0                    # which view it was last time, see Glide.look
var still_view := false
var dressed: Array[Person] = []   # carry something that is a node of its own
func _turn(p: Person, t: float) -> void:
	var gone := minf(clock - p.last, 0.4) if p.last >= 0.0 else 0.0
	p.last = clock
	p.grow += gone * 3.0
	_think(p, t, gone)
	if p.state == "gone":
		p.out -= gone * 3.0
		p.grow = p.out
		if p.out <= 0.0:
			drop(p)
			return
	if crowd and (p.minds or p.square >= 0): crowd.note(p)
	if p.moving or p.on != 0:
		var i := 0
		var pc := -1
		if p.pos.y < 0.2 and not p.hidden:
			var gi := floori((p.pos.x - gx) * _inv_gs)
			var gj := floori((p.pos.z - gz) * _inv_gs)
			if gi >= 0 and gj >= 0 and gi < gw and gj < gh:
				pc = gj * gw + gi
				i = zeb[pc]
		# (pushed off the stripes a little they are still on the road, and drivers look out for them)
		if i != 0 or p.on == 0 or p.pos.y >= 0.2 or p.hidden or (pc >= 0 and ok[pc] > 0): p.on = i
	if p.on != 0 or p.into != 0 or p.asks != 0:
		p.near = true
		kerb[p] = true
		if p.on != 0 or p.into != 0: traffic.wake((p.on if p.on != 0 else p.into) - 1).busy = true
	elif p.near:
		p.near = false
		kerb.erase(p)
	_show(p, t, gone)

## The pie chart over whoever is being served.
var pies := MultiMesh.new()
var facing := Basis()        # of the camera
var solid := 1.0             # the rings fade away when the camera is far out (GameUI.FADE_SMALL)
func _setup_tickets() -> void:
	pies.transform_format = MultiMesh.TRANSFORM_3D
	pies.use_custom_data = true
	pies.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	pies.mesh = q
	pies.instance_count = places.size() * 2      # two desks
	for i in pies.instance_count: pies.set_instance_color(i, Color.WHITE)
	pies.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = pies
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ticket.gdshader")
	m.render_priority = 5
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _draw_tickets(t: float) -> void:
	if solid <= 0.01:
		pies.visible_instance_count = 0
		return
	var n := 0
	var tourism := Game.tourism
	var spots: Dictionary = tourism.spots
	for id: String in places:
		for i in tourism.desks(id):
			var part: float = tourism.selling(id, i)
			if part < 0.0: break
			var p: Person = spots[id].queue[i].body
			if not p or not p.shown: continue
			pies.set_instance_transform(n, Transform3D(facing, Ground.on(Glide.pose(p.msg, t).origin) + Vector3(0, (2.15 * p.size + 0.25) * Glide.SCALE, 0)))
			pies.set_instance_custom_data(n, Color(part, solid, 0, 0))
			n += 1
	pies.visible_instance_count = n

## A heart over whoever sets off home happy and leaves one (Happiness.rate): it pops up, beats, rises and is gone.
const HEARTS := 48
const HEART_TIME := 2.6      # seconds
const HEART_NEXT := 0.35     # if they leave more than one: so long until the next
var love := MultiMesh.new()
var hearts: Array = []       # [person, when it began]
func _setup_hearts() -> void:
	love.transform_format = MultiMesh.TRANSFORM_3D
	love.use_custom_data = true
	love.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	love.mesh = q
	love.instance_count = HEARTS
	for i in HEARTS: love.set_instance_color(i, Color.WHITE)
	love.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = love
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/heart.gdshader")
	m.render_priority = 6
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	Game.hearts_left.connect(_on_hearts)

func _on_hearts(t: Tourism.Tourist, n: int) -> void:
	if not t.body or not Discovery.knows("hearts"): return
	for i in n: hearts.append([t.body, clock + i * HEART_NEXT])

func _draw_hearts(t: float) -> void:
	if hearts.is_empty():
		love.visible_instance_count = 0
		return
	var n := 0
	for i in range(hearts.size() - 1, -1, -1):
		var p: Person = hearts[i][0]
		var u: float = (t - hearts[i][1]) / HEART_TIME
		if u >= 1.0 or p.state == "gone":
			hearts.remove_at(i)
			continue
		if u < 0.0 or n >= HEARTS or solid <= 0.01 or p.hidden or not p.shown: continue
		var pop := minf(1.0, u * 7.0)
		var pm := pop - 1.0
		var size := (1.0 + 1.7 * pm * pm * pm + 0.7 * pm * pm) * (1.0 + 0.1 * maxf(0.0, sin(u * TAU * 3.0)))      # a little too big at first
		var over := (2.15 * p.size + 0.45 + 1.3 * u * u) * Glide.SCALE
		love.set_instance_transform(n, Transform3D(facing * size, Ground.on(Glide.pose(p.msg, t).origin) + Vector3(0, over, 0)))
		love.set_instance_custom_data(n, Color(solid * (1.0 - smoothstep(0.7, 1.0, u)), 0, 0, 0))
		n += 1
	love.visible_instance_count = n

## Bank notes over whoever pays at the rooftop bar: they pop up, flutter down on them and are gone.
const NOTES := 36
const NOTE_TIME := 1.9       # seconds
const NOTE_NEXT := 0.28      # until the next one
const NOTE_EACH := 3
var cash := MultiMesh.new()
var notes: Array = []        # [person, when it began, a number of its own]
func _setup_notes() -> void:
	cash.transform_format = MultiMesh.TRANSFORM_3D
	cash.use_custom_data = true
	cash.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.56)
	cash.mesh = q
	cash.instance_count = NOTES
	for i in NOTES: cash.set_instance_color(i, Color.WHITE)
	cash.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = cash
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/banknote.gdshader")
	m.render_priority = 6
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	Game.tipped.connect(func(t: Tourism.Tourist, _c): if t.body: for i in NOTE_EACH: notes.append([t.body, clock + i * NOTE_NEXT, i]))

func _draw_notes(t: float) -> void:
	var n := 0
	for i in range(notes.size() - 1, -1, -1):
		var p: Person = notes[i][0]
		var u: float = (t - notes[i][1]) / NOTE_TIME
		if u >= 1 or p.state == "gone":
			notes.remove_at(i)
			continue
		if u < 0 or n >= NOTES or solid <= 0.01 or p.hidden or not shapes.place.has(p): continue
		var side: float = notes[i][2] - 1.0
		var swing := u * TAU * 1.5 + side * 2.0
		var size := minf(1.0, u * 6)
		var over := (2.15 * p.size + 0.3 + 1.7 * (1 - u * u * 0.5 - u * 0.5)) * Glide.SCALE
		var turned := facing * Basis(Vector3.BACK, 0.45 * cos(swing)) * Basis(Vector3.RIGHT, 0.7 * sin(swing * 1.3)) * size
		cash.set_instance_transform(n, Transform3D(turned, Ground.on(Glide.pose(p.msg, t).origin) + Vector3(0, over, 0) + facing.x * (side * 0.5 + 0.22 * sin(swing))))
		cash.set_instance_custom_data(n, Color(solid * (1 - smoothstep(0.75, 1.0, u)), 0, 0, 0))
		n += 1
	cash.visible_instance_count = n

func _run_place(h: Place, dt: float) -> void:
	var open := Game.is_open(h.id)
	h.open = open
	_run_line(h)
	if open and Game.guides.has(h.id) and not h.guide:
		var g := make("guide")
		if g:
			g.place = h
			g.size = Glide.BODY
			g.looks = Color(0, 2 + 6 * (randi() % 7), 4, 2 if h.fountain else 2 + 8)   # red shirt, straw hat; a flag for guides, not for the fountain keeper
			put_at(g, Vector3(h.s.post[0], 0.15, h.s.post[1]))
			g.want = atan2(h.dir.x, h.dir.y)
			if Economy.sells(h.id):   # Matteo: dressed in black, a bunch of roses in his hand
				dress(g, 1, 7, 14, 10)
				g.robe = _carry(_roses(7, true))
			h.guide = g
	if h.guide and (not open or not Game.guides.has(h.id)):
		h.guide.state = "gone"
		h.guide = null
	if h.guide and Economy.sells(h.id): _sell(h, dt)

## Every now and then a visitor who walks past the rose seller stops and buys one.
signal rose_bought(seller: Person, buyer: Person)
func _sell(h: Place, dt: float) -> void:
	var g := h.guide
	h.rose_in -= dt
	if h.rose_in > 0.0: return
	g.want = atan2(h.dir.x, h.dir.y)
	var gx_pos := g.pos.x
	var gz_pos := g.pos.z
	for p in list:
		if p.robe or not p.trip or p.grow < 1.0: continue
		var dx := p.pos.x - gx_pos
		var dz := p.pos.z - gz_pos
		if dx * dx + dz * dz > 11.56: continue
		var st := p.state
		if st != "walk" and st != "enter" and st != "look" and st != "out" and st != "leave": continue
		p.buy = 2.2
		p.want = atan2(gx_pos - p.pos.x, gz_pos - p.pos.z)
		g.want = p.want + PI
		h.rose_in = 25.0 + randf() * 15.0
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

func _think(p: Person, t: float, dt: float) -> void:
	if p.buy > 0.0:
		p.buy -= dt
		p.moving = false
		if p.buy <= 0.0 and p.place: p.want = INF
		return
	var st := p.state
	if st == "walk" or st == "errand" or st == "leave":
		if p.hold and p.on == 0 and p.into == 0 and p.end == null:      # the others are not here yet
			p.moving = false
			return
		if life:
			if p.trip == null:
				var nf := p.fresh - dt
				if nf > 0.0: p.fresh = nf
				elif life.tempt(p, dt): return
			elif not p.trip.guest:
				var nf := p.fresh - dt * _tired_rate
				if nf > 0.0: p.fresh = nf
				elif life.tempt(p, dt): return
		if step(p, dt): _there(p)
		return
	match st:
		"look":
			p.moving = false
			p.cheer -= dt
			p.hop = maxf(0.0, sin(t * 7.0 + p.i) * (0.22 if p.cheer > 0.0 else 0.0))
		"guide", "gone", "plays", "sells", "bar": pass
		"wait":
			p.moving = false
			p.t -= dt
			if p.t < 0.0:                       # no bus for so long: on foot, then
				p.stop.waiting.erase(p)
				p.next = p.stop
				p.stop = null
				from_bus(p, PackedVector4Array(), 0.0, p.next.out(p))
		"ride":
			p.t -= dt
			if p.t < -50.0:                     # the bus is stuck somewhere: they get off and walk the rest
				p.next.riders.erase(p)
				from_bus(p, PackedVector4Array([Vector4(p.next.stand.x, 0.12, p.next.stand.y, 0)]))
		"board":
			p.t -= dt
			if p.t > 0.0: p.moving = false      # after those in front, and after whoever gets off
			elif step(p, dt): _there(p)
		"break": life.turn(p, dt)
		_:
			if p.hold and p.on == 0 and p.into == 0 and p.end == null:      # the others are not here yet
				p.moving = false
				return
			if st == "park" and stroll.turn(p): return
			if step(p, dt): _there(p)

## The end of the way.
func _there(p: Person) -> void:
	match p.state:
		"walk": Game.tourism.arrived(p.trip)
		"leave": if not _walk_in(p): Game.tourism.arrived(p.trip)
		"park":
			stroll.leave(p)
			Game.tourism.arrived(p.trip)
		"go_home", "inn":
			p.show = 0                        # indoors: nothing is left to fade away
			p.hidden = true
			Game.tourism.arrived(p.trip)
		"to_bar":
			p.state = "bar"
			p.moving = false
			p.want = RooftopBar.SPOTS[Game.tourism.bar.spot(p.trip)][2] + DecorRome.BAR_TURN
			p.trip.ready = true
		"off_bar": p.trip.ready = true
		"queue":
			if p.slot >= 0 and not p.trip.ready:
				_turn_in_line(p)
				Game.tourism.in_line(p.trip)
		"enter":
			p.state = "look"
			p.trip.ready = true
			if p.lost > 0: p.trip.t = maxf(5.0, p.trip.t - 2 * p.lost)      # up and down again is part of the visit
			face(p, p.place)
		"out": Game.tourism.outside(p.trip, p.place.id)
		"to_stop":
			p.state = "wait"
			p.t = 100
			var d := p.stop.door - p.stop.stand
			p.want = atan2(d.x, d.y) + (randf() - 0.5) * 1.2
		"board":                              # on the bus: out of sight until it gets there
			p.state = "ride"
			p.hidden = true
			p.t = p.stop.ride(p.next)
			p.stop = null
			p.next.riders.append(p)
		"to_break", "break": life.arrived(p)
		"meet":
			if not p.trip.ready: bands.wait(p)
		_: p.state = "gone"

## Tell the graphics card where this person will be at the next turn.
func _show(p: Person, t: float, dt: float) -> void:
	var has_crowd := crowd != null
	var p_mov := p.moving
	var p_pos := p.pos
	var p_want := p.want
	var looks_now := _g_looks
	var rain_now := Weather.rain
	var pre_checked_off := false
	if not p.shown and p.robe == null and p.act <= 0.0 and p.grow >= 1.0:
		var q_off := _g_eye * p_pos
		if not (q_off.z < _g_edge_top and -q_off.z < _g_far and absf(q_off.x + _g_aside * q_off.z) < _g_spare.x - q_off.z * _g_open.x and absf(q_off.y) < _g_spare.y - q_off.z * _g_open.y):
			if rain_now > 0.0 or p.opened > 0.0:
				_brolly(p, dt)
			p.told = false
			if p_want != INF: p.ry = p_want
			p.h = p_pos.y
			p.show = 0.0 if p.hidden else 1.0
			p.opened_was = p.opened
			p.minds = crowd.always if has_crowd else false
			p.calm = not p_mov
			p.was = p_pos
			p.aim = p_want
			p.eyed = looks_now
			return
		pre_checked_off = true
	var looks_new := false
	if has_crowd:        # those who wait look around, shift their weight, check the time ... (PERSON in lowpoly.gdshaderinc)
		var st := p.state
		var idle_ := 0.0
		if not p_mov and (p.end != null or p.asks != 0 or p.hold or p.ride != null or st == "wait" or st == "queue" or st == "meet" or st == "bar"):
			idle_ = 1.0
		if p.ride != null and p.ride.seat >= 0: idle_ = 14.0       # they stand, however fast the cabin goes
		var pr := p.rest
		if (pr != null and pr.stage == 1) or st == "plays" or st == "sells": idle_ = p.looks.r
		elif pr != null and pr.cart != null and st == "break" and not p_mov:
			idle_ = Life.REACH_OUT if pr.cart.sold >= Life.SELL and pr.cart.who[0] == p else 1.0
		looks_new = p.restyle or p.looks.r != idle_
		if p.trip != null and p.trip.guest: idle_ = 0.0       # a crown does not turn with the head
		if (rain_now > 0.0 or p.opened > 0.0) and _brolly(p, dt): looks_new = true
		p.looks.r = idle_
		p.restyle = false
	if p.calm and not looks_new and not p_mov and p.told and p.hop == 0.0 and not p.hidden and p.grow >= 1.0 and p_pos == p.was and p_want == p.aim:
		if p.eyed != looks_now:
			p.eyed = looks_now
			var qc := _g_eye * p_pos
			var there := qc.z < _g_edge_top and -qc.z < _g_far and absf(qc.x + _g_aside * qc.z) < _g_spare.x - qc.z * _g_open.x and absf(qc.y) < _g_spare.y - qc.z * _g_open.y
			if has_crowd: p.minds = crowd.always or (there and qc.z > -Crowd.CARE)
			if not there: _hide(p)
			elif not p.shown: _put(p)
		return
	var p_act := p.act
	var p_ry := p.ry
	var rem_yaw := 0.0
	if p_want != INF:
		if p_act > 0.0:
			p_ry = p_want
		else:
			var dy := angle_difference(p_ry, p_want)
			var k := minf(1.0, dt * 8.0)
			p_ry += dy * k
			rem_yaw = absf(dy) * (1.0 - k)
		p.ry = p_ry
	var p_h := p.h
	p_h = p_pos.y if absf(p_pos.y - p_h) > 1.2 or p_act > 0.0 else p_h + (p_pos.y - p_h) * minf(1.0, dt * 14.0)
	p.h = p_h
	var p_show := clampf(p.show + (-dt if p.hidden else dt) * 5.0, 0.0, 1.0)
	p.show = p_show
	var size := p.size * clampf(p.grow, 0.0, 1.0) * p_show * Glide.BODY
	var to := Vector3(p_pos.x, p_h + p.hop, p_pos.z)
	var x := p.msg
	var news := not p.told or p_act > 0.0 or p.opened != p.opened_was or x.basis.y != to or absf(x.origin.y - size) > 0.0001 or absf(angle_difference(x.basis.z.y, p_ry)) > 0.01
	if news:
		var sec := p_act if p_act > 0.0 else clampf(dt, TURN, 0.25) * 1.2      # a little longer than it takes, so nobody ever stops in between
		var enc := floorf(sec * 1000.0) + p.own
		p.act = 0.0
		if not p.told:
			var out := p.was if p_mov and p.was.distance_squared_to(p_pos) < 1.5 else p_pos       # they come into the picture walking
			p.msg = Transform3D(Vector3(out.x, to.y, out.z), to, Vector3(p_ry, p_ry, t), Vector3(size, size, enc))
		else:
			var u := clampf((t - x.basis.z.z) * 1000.0 / maxf(1.0, floorf(x.origin.z)), 0.0, 1.0)
			var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
			p.msg = Transform3D(x.basis.x.lerp(x.basis.y, u), to, Vector3(yaw, yaw + angle_difference(yaw, p_ry), t), Vector3(lerpf(x.origin.x, x.origin.y, u), size, enc))
		p.told = true
	p.calm = not news and not looks_new and p_show >= 1.0 and absf(p_pos.y - p_h) < 0.001 and rem_yaw < 0.01
	p.was = p_pos
	p.aim = p_want
	p.eyed = looks_now
	var qs := _g_eye * to
	var seen := qs.z < _g_edge_top and -qs.z < _g_far and absf(qs.x + _g_aside * qs.z) < _g_spare.x - qs.z * _g_open.x and absf(qs.y) < _g_spare.y - qs.z * _g_open.y
	if not seen and pre_checked_off:
		if has_crowd: p.minds = crowd.always
		_hide(p)
		if p.robe != null and p not in dressed: dressed.append(p)
		return
	if has_crowd: p.minds = crowd.always or (seen and qs.z > -Crowd.CARE)
	if (size > 0.0 or news) and seen:
		if news or looks_new or not p.shown: _put(p)
	else: _hide(p)
	if p.robe != null and p not in dressed: dressed.append(p)

const BROLLIES := ["#d8402f", "#2f6fb0", "#e6b32e", "#2f8f5b", "#34343c", "#34343c", "#8b4fa8", "#e8e2d6", "#e77f9f"]
var tops: Glide              # the umbrellas
## Opens or closes the umbrella. True if that changes how they look.
func _brolly(p: Person, dt: float) -> bool:
	var st := p.state
	var pr := p.rest
	var under := p.hidden or p.brolly < 0 or p.size < 0.85 or st == "wait" or st == "ride" or st == "board" or st == "plays" or st == "sells" or st == "guide" or st == "gone" or (pr != null and pr.stage == 1 and pr.seat != null and (pr.seat.kind == Life.CAFE or pr.seat.kind == Life.SHELTER))
	var want := 1.0 if Weather.rain > 0.08 + 0.3 * p.own and not under else 0.0
	if p.opened == want and p.opened_was == want: return false
	p.opened_was = p.opened
	p.opened = move_toward(p.opened, want, dt * 1.8)
	p.looks.a = int(p.looks.a) | 512 if p.opened > 0.0 else int(p.looks.a) & ~512
	return true

func _put(p: Person) -> void:
	shapes.put(p, p.msg, p.looks)
	p.shown = true
	if p.opened > 0.0 or p.opened_was > 0.0:
		var c := brollies_lin[p.brolly]
		c.a = 8 + 16 * roundi(p.opened_was * 15.0) + roundi(p.opened * 15.0)
		tops.put(p, p.msg, c)
		p.has_top = true
	elif p.has_top:
		if tops: tops.take(p)
		p.has_top = false

func _hide(p: Person) -> void:
	if p.shown:
		shapes.take(p)
		p.shown = false
	if p.has_top:
		if tops: tops.take(p)
		p.has_top = false

## Where this person is drawn right now. pos is where the next few steps end: it jumps ahead a few times a second.
func seen_at(p: Person, t: float) -> Vector3:
	return p.msg.basis.x.lerp(p.msg.basis.y, Glide.part(p.msg, t)) if p.told else p.pos

## Where this person can be seen right now, for things that are carried
func pose(p: Person, t: float) -> Transform3D:
	var x := Glide.pose(p.msg, t)
	var far := p.msg.basis.y - p.msg.basis.x
	var pace := Vector2(far.x, far.z).length() * 1000 / maxf(1, p.msg.origin.z)
	var walks := smoothstep(0.2, 1.1, pace * (1 - smoothstep(0.05, 0.35, t - p.msg.basis.z.z - floorf(p.msg.origin.z) * 0.001)))      # as in the shader
	var gait := t * (10.6 + 4.4 * p.own) + p.own * 40
	var size := x.basis.get_scale().x
	var up := lerpf(sin(t * 2 + p.own * 40) * 0.012, absf(cos(gait)) * 0.07, walks)
	return Transform3D(x.basis * Basis(Vector3.BACK, sin(gait) * 0.05 * walks), x.origin + Vector3.UP * (0.42 + up) * size)

## After a new look the old viewpoints may be inside walls.
func reseat(id: String) -> void:
	for t in visitors(id):
		var p: Person = t.body
		if not p: continue
		if t.state == "out":
			t.state = "visit"
			t.t = 1 + randf() * 3
		_seat(p, places[id])
		t.ready = true
		p.grow = 0
		p.show = 1

# ---- people who are not here to sightsee ----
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
	var p := make("stroll", "vip")
	if not p: return
	p.size = 1.45
	p.speed = 1.7
	dress(p, 0, 8, 0, 11, -1, -1, 16)
	var pts := points(w[0])
	var b := points(w[1])
	b.reverse()
	put_at(p, xyz(pts[0]))
	pts = pts.slice(1)
	pts.append_array(b.slice(1))
	p.wob = 0.15
	go(p, pts, 0)
	p.robe = MeshInstance3D.new()
	p.robe.mesh = Game.res("toga")
	p.robe.material_override = robe_mat
	Sunlight.moves(p.robe)
	add_child(p.robe)
	vip = p

func cheer(id: String, sec: float) -> void:
	for t in visitors(id): if t.body: t.body.cheer = sec

func clear_all() -> void:
	hearts.clear()
	if buses: buses.reset()
	if metro: metro.reset()
	while not list.is_empty(): drop(list[0])
	for id in places: places[id].guide = null
	if scenes: scenes.clear()
	populate()
