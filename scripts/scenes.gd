class_name Scenes extends RefCounted
## Small scenes in the streets: musicians and those who listen to them, market stalls, dogs with their owners,
## pigeons that fly up when somebody comes too close. The places come from tools/life.py; those who listen or buy something
## take a break like any other, see life.gd. Dogs and pigeons are drawn as people are, see glide.gd and PET in lowpoly.gdshaderinc.

const SHADER := preload("res://shaders/pet.gdshader")
const PLAYS := 12.0                  # in looks.r, see lowpoly.gdshaderinc
const CLAPS := 13.0
const LISTENS := 14.0
const MUSIC := [10.0, 23.0]          # from when to when
const MARKET := [7.5, 19.0]
const DAYLIGHT := [6.0, 20.3]        # for the pigeons
const SONG := 32.0                   # seconds
const APPLAUSE := 3.5
const DOGS := 14
const DOG_OWNERS := 0.07             # share of the locals
const FLOCKS := 5
const BIRDS := 11
const SHY := 2.3                     # metres: closer than that they mind you
const FLY := 8.5                     # metres a second
const FAR := 120.0                   # from the camera: too small to be seen

class Stage:
	var at := Vector2.ZERO
	var ry := 0.0
	var who: People.Person
	var plays := false
	var t := 0.0
	var case: MeshInstance3D           # the open guitar case in front of them
	var tip: People.Person             # who is at the hat right now
	var ends := false                  # the last song has been played

class Stall:
	var cart: Life.Cart
	var behind := Vector2.ZERO
	var ry := 0.0

class Dog:
	var who: People.Person
	var pos := Vector3.ZERO
	var ry := 0.0
	var side := 1.0
	var size := 1.0
	var color := Color()               # a = what it does: 0 stands or runs, 2 sits, 3 sits down, 4 gets up
	var still := 0.0
	var msg := Transform3D()
	var told := false
	var own := randf() * 0.99

class Bird:
	var pos := Vector3.ZERO
	var ry := 0.0
	var next := 0.0
	var color := Color()
	var msg := Transform3D()
	var own := randf() * 0.99
	var home := Vector2.ZERO           # its place in the flock

class Flock:
	var spot := -1                     # -1 = asleep
	var birds: Array[Bird] = []
	var lands := 0.0
	var bored := 0.0                   # when it flies on by itself
	var calm := 0.0                    # until then nobody frightens it

var people: People
var life: Life
var stages: Array[Stage] = []
var stalls: Array[Stall] = []
var goods: MeshInstance3D
var dogs: Array[Dog] = []
var flocks: Array[Flock] = []
var spots: Array[Vector2] = []
var kennel: Glide
var loft: Glide
var flights := 0                     # counted for scripts/dev/simulation.gd

func _init(p: People, l: Life) -> void:
	people = p
	life = l
	var d: Dictionary = Game.data.life
	for q: Array in d.stages:
		var s := Stage.new()
		s.at = Vector2(q[0], q[1])
		s.ry = q[2]
		s.t = randf() * SONG
		stages.append(s)
	for q: Array in d.stalls:
		var s := Stall.new()
		s.ry = q[2]
		var f := Vector2(sin(s.ry), cos(s.ry))
		s.behind = Vector2(q[0], q[1]) - f * 0.85
		s.cart = l.add_cart(Life.STALL, Vector2(q[3][0], q[3][1]) - f, q[3])
		stalls.append(s)
	for q: Array in d.flocks: spots.append(Vector2(q[0], q[1]))
	kennel = many(_dog(), DOGS)
	loft = many(_pigeon(), FLOCKS * BIRDS)
	for i in mini(FLOCKS, spots.size()):
		var f := Flock.new()
		for k in BIRDS:
			var b := Bird.new()
			var a := TAU * k * 0.381966
			b.home = Vector2.from_angle(a) * (0.25 + 0.85 * sqrt(k / float(BIRDS)))
			var grey := 0.42 + randf() * 0.24
			b.color = Color(grey, grey, grey + 0.05, 1).srgb_to_linear() if randf() < 0.85 else Color(0.88, 0.86, 0.82, 1).srgb_to_linear()
			f.birds.append(b)
		flocks.append(f)

func many(mesh: Mesh, n: int) -> Glide:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = mesh
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	var g := Glide.new(mm)
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = SHADER
	node.material_override.set_shader_parameter("shade", 0.0)
	Sunlight.moves(node)
	people.add_child(node)
	return g

## The city starts afresh: nobody is there any more.
func clear() -> void:
	for s in stages:
		s.who = null
		s.tip = null
	for s in stalls: s.cart.seller = null
	dogs.clear()
	kennel.clear()

static func during(hours: Array) -> bool: return not Daily.on() or Game.hour() > hours[0] and Game.hour() < hours[1]

# ---- turns ----
var clock := 0.0
var slow := 0.0
var quick := 0.0
var turn := 0
func update(t: float, dt: float) -> void:
	clock = t
	slow += dt
	quick += dt
	if slow > 0.25:
		for s in stages:
			_play(s, slow)
			if s.case and s.case.visible != (s.who != null): s.case.visible = s.who != null
		var open := during(MARKET)
		for s in stalls: _trade(s, open)
		if goods and goods.visible != open: goods.visible = open
		slow = 0
	if quick > People.TURN:
		var gone := minf(quick, 0.3)
		quick = 0
		for i in range(dogs.size() - 1, -1, -1): _heel(dogs[i], gone)
		turn = (turn + 1) % maxi(1, flocks.size())
		if not flocks.is_empty(): _peck(flocks[turn])
		for f in flocks: if clock < f.lands: for b in f.birds: _see(b, false)      # somebody may just have turned the camera to them

# ---- music ----
## One song after the other. In between the audience claps.
func _play(s: Stage, dt: float) -> void:
	if not during(MUSIC) or Weather.wet():
		_finish(s)
		return
	s.ends = false
	if not s.who:
		s.who = _hire("plays", s.at, s.ry)
		if not s.who: return
		people.dress(s.who, randi() % 6, randi() % 7, 16 + randi() % 6, randi() % 4, randi() % 4 if randf() < 0.6 else -1, -1, randi() % 2)
		s.who.robe = people._carry(_guitar())
	s.t -= dt
	if s.t > 0: return
	s.plays = not s.plays
	s.t = SONG * (0.8 + randf() * 0.5) if s.plays else APPLAUSE + 1.5 + randf() * 2
	pose(s.who, PLAYS if s.plays else 1.0)
	for q in audience(s): if q.looks.r == LISTENS or q.looks.r == CLAPS: pose(q, LISTENS if s.plays else CLAPS)

## The last song is over: applause, the audience goes its way, and only then the musician packs up.
func _finish(s: Stage) -> void:
	s.plays = false
	if not s.who: return
	var crowd := audience(s)
	if not s.ends:
		s.ends = true
		pose(s.who, 1.0)
		for q: People.Person in crowd:
			pose(q, CLAPS)
			q.t = 0.8 + randf() * 2.2
			q.rest.acts = []
	if not crowd.is_empty() or s.tip: return
	s.who.state = "gone"
	s.who = null

func audience(s: Stage) -> Array:
	var n := stages.find(s)
	return life.seats.filter(func(q): return q.kind == Life.LISTEN and q.group == n and q.who and q.who.rest.stage == 1).map(func(q): return q.who)

static func pose(p: People.Person, how: float, sec := 0.0) -> void:
	p.looks.r = how
	p.act = sec
	p.restyle = true

func _hire(state: String, at: Vector2, ry: float) -> People.Person:
	var p := people.make(state, "works")
	if not p: return null
	p.size = 1.0 + randf() * 0.1
	people.put_at(p, Vector3(at.x, 0.12, at.y))
	p.ry = ry
	p.want = ry
	return p

# ---- the market ----
func _trade(s: Stall, open: bool) -> void:
	if open == (s.cart.seller != null): return
	if open:
		s.cart.seller = _hire("sells", s.behind, s.ry)
		if s.cart.seller:
			people.dress(s.cart.seller, randi() % 6, randi() % 7, 16 + randi() % 6, randi() % 4, 2 if randf() < 0.5 else -1, -1, randi() % 2)
			pose(s.cart.seller, 1.0)
	elif s.cart.who.is_empty():
		s.cart.seller.state = "gone"
		s.cart.seller = null

# ---- dogs ----
const COATS := ["#a8733f", "#5a4030", "#d8b98a", "#efe6d6", "#3c3835", "#c98a4b"]
## Somebody sets out: do they have a dog?
func adopt(p: People.Person) -> void:
	if dogs.size() >= DOGS or randf() > DOG_OWNERS: return
	var d := Dog.new()
	d.who = p
	d.side = 1.0 if randf() < 0.5 else -1.0
	d.size = (0.75 + randf() * 0.5) * Glide.SCALE
	d.color = Color(Color(COATS.pick_random()).srgb_to_linear(), 0)
	d.pos = p.pos
	d.ry = p.ry
	dogs.append(d)

## Beside its owner, or behind them where there is no room. While they stand it sits down.
func _heel(d: Dog, dt: float) -> void:
	var p := d.who
	if not is_instance_valid(p) or p.out <= 0 or p.state == "gone" or not people.list.has(p):
		kennel.take(d)
		dogs.erase(d)
		return
	var f := Vector2(sin(p.ry), cos(p.ry))
	var at := Vector2(p.pos.x, p.pos.z)
	if p.rest and p.rest.stage == 1 and p.rest.seat: f = Vector2(sin(p.rest.seat.ry), cos(p.rest.seat.ry))
	var to := at + f.orthogonal() * d.side * 0.52 - f * 0.12
	if p.on or not (people.stands(to.x, to.y) or p.rest): to = at - f * 0.75
	var now := Vector2(d.pos.x, d.pos.z)
	var far := now.distance_to(to)
	if far > 6: now = to                              # they got on a bus or were moved
	var runs := far > (0.12 if p.moving else 0.45)
	var old := d.color.a
	var sec := dt * 1.2
	if runs and old < 2:
		var next := now.move_toward(to, minf(far * 3.0, 4.5) * dt)
		d.ry += angle_difference(d.ry, atan2(next.x - now.x, next.y - now.y) if far > 0.35 else p.ry) * minf(1, dt * 9)
		now = next
	d.still = 0.0 if runs else d.still + dt
	if old == 2 and runs: d.color.a = 4
	elif old == 4 and _done(d): d.color.a = 0
	elif old == 0 and d.still > 0.8: d.color.a = 3
	elif old == 3 and _done(d): d.color.a = 2
	d.pos = Vector3(now.x, p.pos.y if absf(p.pos.y) < 1.0 else 0.12, now.y)
	var size := d.size * clampf(p.grow, 0, 1) * p.show
	if old != d.color.a and d.color.a > 2: sec = 0.45
	elif d.color.a > 2: return                        # in the middle of it
	var seen := size > 0 and Glide.sees(d.pos) and (Glide.eye * d.pos).z > -FAR
	if not seen:
		kennel.take(d)
		d.told = false
		return
	if d.told and old == d.color.a and d.still > 0.5 and kennel.place.has(d) and absf(d.msg.origin.y - size) < 0.001: return
	var x := d.msg
	if d.told:
		var u := Glide.part(x, clock)
		var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
		d.msg = Glide.say(x.basis.x.lerp(x.basis.y, u), d.pos, yaw, yaw + angle_difference(yaw, d.ry), clock, lerpf(x.origin.x, x.origin.y, u), size, sec, d.own)
	else: d.msg = Glide.say(d.pos, d.pos, d.ry, d.ry, clock, size, size, sec, d.own)
	d.told = true
	kennel.put(d, d.msg, d.color)

func _done(d: Dog) -> bool: return not d.told or Glide.part(d.msg, clock) >= 1

# ---- pigeons ----
## They walk about and peck. Whoever comes too close, or a while without anything happening, and they fly to another place.
func _peck(f: Flock) -> void:
	var day := during(DAYLIGHT) and not Weather.wet()
	if f.spot < 0:
		if clock < f.lands: return
		for b in f.birds: loft.take(b)
		if day: _fly(f, _free_spot(Vector2.INF))
		return
	if clock < f.lands: return
	if not day:
		_fly(f, -1)
		return
	var at := spots[f.spot]
	if clock > f.calm:
		for p in people.list:
			if absf(p.pos.x - at.x) > SHY or absf(p.pos.z - at.y) > SHY or not p.moving or p.hidden: continue
			f.calm = clock + 2.5
			if randf() < 0.45: f.bored = 0
			break
	if clock > f.bored:
		_fly(f, _free_spot(at))
		return
	for b in f.birds:
		if clock > b.next:
			var to := at + b.home + Vector2(randf() - 0.5, randf() - 0.5) * 0.5
			var now := Vector2(b.pos.x, b.pos.z)
			var sec := maxf(0.3, now.distance_to(to) / 0.55)
			var ry := atan2(to.x - now.x, to.y - now.y)
			b.msg = Glide.say(b.pos, Vector3(to.x, 0.12, to.y), b.ry, b.ry + angle_difference(b.ry, ry), clock, 0.85, 0.85, sec, b.own)
			b.pos = b.msg.basis.y
			b.ry = ry
			b.next = clock + sec + randf() * 5
			_see(b, true)
		else: _see(b, false)

func _see(b: Bird, news: bool) -> void:
	if (Glide.eye * b.pos).z < -FAR or not (Glide.sees(b.pos) or Glide.part(b.msg, clock) < 1 and Glide.sees(Glide.pose(b.msg, clock).origin)): loft.take(b)
	elif news or not loft.place.has(b): loft.put(b, b.msg, b.color)

func _free_spot(from: Vector2) -> int:
	var free := range(spots.size()).filter(func(i): return flocks.all(func(f): return f.spot != i))
	var near := free.filter(func(i): return from.distance_to(spots[i]) < 60)
	return near.pick_random() if not near.is_empty() else free.pick_random() if not free.is_empty() else -1

## All of them together, nearly at the same time. To -1: to the roofs, for the night.
func _fly(f: Flock, to: int) -> void:
	if to < 0 and f.spot < 0: return
	var away := Vector2.from_angle(randf() * TAU) * 45
	var high := 0.12
	var goal := spots[to] if to >= 0 else spots[f.spot] + away
	if to < 0: high = 16.0
	flights += 1
	var last := 0.0
	for b in f.birds:
		if f.spot < 0: b.pos = Vector3(goal.x - away.x + b.home.x * 3, 16, goal.y - away.y + b.home.y * 3)     # in the morning, from the roofs
		var v := goal + b.home
		var from := Vector2(b.pos.x, b.pos.z)
		var ry := atan2(v.x - from.x, v.y - from.y)
		var sec := from.distance_to(v) / (FLY * (0.85 + b.own * 0.3))
		var start := clock + randf() * 0.35
		b.msg = Glide.say(b.pos, Vector3(v.x, high, v.y), ry, ry, start, 0.85, 0.85, sec, b.own)
		b.pos = b.msg.basis.y
		b.ry = ry
		b.next = start + sec + randf() * 2
		last = maxf(last, start + sec)
		_see(b, true)
	f.spot = to
	f.lands = last
	f.bored = last + 25 + randf() * 60
	f.calm = last + 1

# ---- what they look like ----
static func _box(st: SurfaceTool, at: Vector3, size: Vector3, color: String, part := 0, tilt := 0.0) -> void:
	Roads.box(st, Transform3D(Basis(Vector3.RIGHT, tilt), at), size, Color(color), 0.0, part)

static func _dog() -> Mesh:       # its nose points to +z; white = its coat, see PET
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.3, -0.02), Vector3(0.17, 0.18, 0.44), "#ffffff")
	_box(st, Vector3(0, 0.4, 0.22), Vector3(0.12, 0.2, 0.13), "#ffffff", 6, 0.5)
	_box(st, Vector3(0, 0.5, 0.29), Vector3(0.16, 0.15, 0.17), "#ffffff", 6)
	_box(st, Vector3(0, 0.465, 0.41), Vector3(0.085, 0.08, 0.12), "#ffffff", 6)
	_box(st, Vector3(0, 0.49, 0.475), Vector3(0.045, 0.04, 0.02), "#201c1c", 4)
	_box(st, Vector3(0, 0.37, 0.21), Vector3(0.145, 0.045, 0.15), "#c8372d", 4, 0.5)
	for x: float in [-1, 1]:
		_box(st, Vector3(x * 0.088, 0.5, 0.26), Vector3(0.03, 0.14, 0.08), "#b9b0a8", 6)
		_box(st, Vector3(x * 0.045, 0.53, 0.377), Vector3(0.025, 0.025, 0.01), "#201c1c", 4)
		_box(st, Vector3(x * 0.055, 0.11, 0.15), Vector3(0.05, 0.22, 0.055), "#ffffff", 1 if x > 0 else 2)
		_box(st, Vector3(x * 0.055, 0.11, -0.19), Vector3(0.05, 0.22, 0.055), "#ffffff", 2 if x > 0 else 1)
	_box(st, Vector3(0, 0.44, -0.3), Vector3(0.04, 0.04, 0.2), "#ffffff", 3, 0.7)
	return st.commit()

## In front of the one who plays it: its neck to their left
static var guitar: Mesh
static func _guitar() -> Mesh:
	if guitar: return guitar
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := Transform3D(Basis(Vector3.BACK, 0.32), Vector3(-0.1, 0.12, 0.27))
	var outline := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20
		outline.append(Vector2(cos(a) * 0.235, sin(a) * (0.165 + 0.02 * cos(a * 2) - 0.03 * cos(a)) * (0.86 if absf(cos(a) - 0.1) < 0.2 else 1.0)))
	for i in 20:
		var a := outline[i]
		var b := outline[(i + 1) % 20]
		var n := at.basis * Vector3(a.x + b.x, a.y + b.y, 0).normalized()
		for z: float in [-0.05, 0.05]: Roads._tri(st, at * Vector3(0, 0, z), at * Vector3(a.x, a.y, z), at * Vector3(b.x, b.y, z), at.basis * Vector3(0, 0, signf(z)), Color("#d98a3d"))
		Roads._tri(st, at * Vector3(a.x, a.y, -0.05), at * Vector3(b.x, b.y, -0.05), at * Vector3(b.x, b.y, 0.05), n, Color("#8a4a22"))
		Roads._tri(st, at * Vector3(a.x, a.y, -0.05), at * Vector3(b.x, b.y, 0.05), at * Vector3(a.x, a.y, 0.05), n, Color("#8a4a22"))
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8) * 0.055
		var b := Vector2.from_angle(TAU * (i + 1) / 8) * 0.055
		Roads._tri(st, at * Vector3(0.05, 0, 0.054), at * Vector3(0.05 + a.x, a.y, 0.054), at * Vector3(0.05 + b.x, b.y, 0.054), at.basis.z, Color("#3a2216"))
	Roads.box(st, at * Transform3D(Basis(), Vector3(0.35, 0, 0.045)), Vector3(0.46, 0.042, 0.035), Color("#4a2c1a"))
	Roads.box(st, at * Transform3D(Basis(), Vector3(0.62, 0, 0.035)), Vector3(0.12, 0.075, 0.03), Color("#8a4a22"))
	Roads.box(st, at * Transform3D(Basis(), Vector3(-0.12, 0, 0.056)), Vector3(0.03, 0.1, 0.012), Color("#3a2216"))
	Roads.box(st, at * Transform3D(Basis(), Vector3(0.22, 0, 0.066)), Vector3(0.68, 0.02, 0.004), Color("#f2e7d0"))
	guitar = st.commit()
	return guitar

static func umbrella() -> Mesh:   # as high as it is held; white = its colour
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 1.56, 0)
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8 + 0.39)
		var b := Vector2.from_angle(TAU * (i + 1) / 8 + 0.39)
		var p := [Vector3(a.x * 0.34, 1.47, a.y * 0.34), Vector3(b.x * 0.34, 1.47, b.y * 0.34), Vector3(a.x * 0.6, 1.3, a.y * 0.6), Vector3(b.x * 0.6, 1.3, b.y * 0.6)]
		var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		var c := Color.WHITE if i % 2 else Color(0.9, 0.9, 0.9)
		Roads._tri(st, top, p[0], p[1], (out * 0.25 + Vector3.UP).normalized(), c, 0.0, 7)
		Roads._tri(st, p[0], p[2], p[3], (out * 0.6 + Vector3.UP).normalized(), c, 0.0, 7)
		Roads._tri(st, p[0], p[3], p[1], (out * 0.6 + Vector3.UP).normalized(), c, 0.0, 7)
	Roads.box(st, Transform3D(Basis(), Vector3(0, 0.92, 0)), Vector3(0.028, 1.4, 0.028), Color("#5a4a40"), 0.0, 8)
	Roads.box(st, Transform3D(Basis(), Vector3(0, 0.24, 0)), Vector3(0.05, 0.12, 0.05), Color("#3a2a24"), 0.0, 8)
	return st.commit()

static func _pigeon() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.135, 0), Vector3(0.1, 0.095, 0.17), "#ffffff", 0, -0.25)
	_box(st, Vector3(0, 0.19, 0.075), Vector3(0.06, 0.09, 0.055), "#7f9a94", 0, 0.25)
	_box(st, Vector3(0, 0.235, 0.09), Vector3(0.055, 0.05, 0.06), "#a9adb8")
	_box(st, Vector3(0, 0.23, 0.13), Vector3(0.018, 0.018, 0.03), "#4a4040", 4)
	_box(st, Vector3(0, 0.12, -0.125), Vector3(0.065, 0.018, 0.11), "#9a9aa4", 0, 0.1)
	for x: float in [-1, 1]:
		_box(st, Vector3(x * 0.022, 0.045, 0.01), Vector3(0.014, 0.09, 0.03), "#c9604a", 1 if x > 0 else 2)
		_box(st, Vector3(x * 0.15, 0.155, 0.0), Vector3(0.2, 0.012, 0.12), "#d5d5dc", 5)
		_box(st, Vector3(x * 0.27, 0.155, -0.015), Vector3(0.07, 0.01, 0.08), "#6a6a74", 5)
	return st.commit()

const WOOD := Color("#a9743f")
const GOODS := [["#e23b2e", "#f39a1e", "#7fb53a", "#f2cf2f"], ["#f39a1e", "#8e3fa0", "#e23b2e", "#7fb53a"], ["#ef6fa5", "#f4f0ff", "#f2cf2f", "#b45ad0"], ["#7fb53a", "#e23b2e", "#c98a4b", "#f39a1e"], ["#f2cf2f", "#ef6fa5", "#5b8fe0", "#f4f0ff"]]
const AWNINGS := ["#d8402f", "#2f8f5b", "#e0912a", "#2f6fb0", "#b8433f"]
## The stalls of the market, and the hats of the musicians
func build(mat: Material) -> void:
	var st := SurfaceTool.new()
	var wares := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	wares.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in stalls.size():
		var s := stalls[i]
		var q: Array = Game.data.life.stalls[i]
		var at := Transform3D(Basis(Vector3.UP, s.ry).scaled(Vector3.ONE * 0.75), Vector3(q[0], 0.1, q[1]))
		var put := func(to: SurfaceTool, x: float, y: float, z: float, size: Vector3, color: Color, tilt := 0.0): Roads.box(to, at * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, y, z)), size, color)
		put.call(st, 0.0, 0.72, 0.0, Vector3(2.3, 0.07, 0.9), WOOD)
		put.call(st, 0.0, 0.38, 0.4, Vector3(2.2, 0.64, 0.04), Color(AWNINGS[i % 5]).lightened(0.55))
		for x: float in [-1.1, 1.1]:
			put.call(st, x, 1.05, 0.42, Vector3(0.06, 2.1, 0.06), WOOD)
			put.call(st, x, 1.17, -0.42, Vector3(0.06, 2.34, 0.06), WOOD)
		for k in 8:
			var c := Color(AWNINGS[i % 5]) if k % 2 == 0 else Color("#fbf3e2")
			put.call(st, -1.12 + k * 0.32, 2.24, 0.06, Vector3(0.32, 0.04, 1.3), c, 0.24)
			put.call(st, -1.12 + k * 0.32, 2.0, 0.695, Vector3(0.32, 0.18, 0.03), c)
		for k in 4:
			var x := -0.81 + k * 0.54
			put.call(st, x, 0.83, 0.1, Vector3(0.48, 0.12, 0.6), Color("#c89b62"), 0.16)
			for n in 6: put.call(wares, x - 0.15 + (n % 3) * 0.15, 0.93 + (0.05 if n < 3 else -0.02), -0.05 + (n / 3) * 0.27, Vector3(0.13, 0.12, 0.22), Color(GOODS[i % 5][k]).lightened((n * 7 % 5) * 0.05))
	var box := SurfaceTool.new()      # an open guitar case, with a few coins in it
	box.begin(Mesh.PRIMITIVE_TRIANGLES)
	Roads.box(box, Transform3D(Basis(), Vector3(0, 0.05, 0)), Vector3(0.95, 0.08, 0.3), Color("#3a2a24"))
	Roads.box(box, Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.85, 0.04, 0.22), Color("#a2303a"))
	Roads.box(box, Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.2, -0.2)), Vector3(0.95, 0.3, 0.04), Color("#3a2a24"))
	for k in 5: Roads.box(box, Transform3D(Basis(), Vector3(-0.3 + k * 0.14, 0.11, 0.06 * sin(k * 2.0))), Vector3(0.05, 0.02, 0.05), Color("#f5c93b"))
	var mesh := box.commit()
	for s in stages:
		s.case = MeshInstance3D.new()
		s.case.mesh = mesh
		s.case.material_override = mat
		s.case.transform = Transform3D(Basis(Vector3.UP, s.ry).scaled(Vector3.ONE * Glide.SCALE), Relief.up(Vector3(s.at.x + sin(s.ry) * 0.5, 0.1, s.at.y + cos(s.ry) * 0.5)))
		Plate.still(s.case)
		people.add_child(s.case)
	for tool: SurfaceTool in [st, wares]:
		var m := MeshInstance3D.new()
		m.mesh = Relief.lay(tool.commit())
		m.material_override = mat
		Plate.still(m)
		people.add_child(m)
		goods = m
