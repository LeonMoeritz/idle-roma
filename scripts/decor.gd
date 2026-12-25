class_name Decor extends Node3D
## The decorations a player buys with gems (scripts/game/gems.gd). Nothing of them is in the models: some hang on the street lamps every
## city has, others stand where tools/decor.py found room (data/decor.json). Each is only made when it is first put up.
## Pictures: decor=all or decor=flowers,statue; rocket=1: fireworks at any hour; follow=1: look at the golden car.

const HOURS := [21.0, 23.0]            # when the fireworks are
const EVERY := 1.1                     # seconds between two rockets
const SHELLS := 6                      # so many of them in the air at once
const SPARKS := 72
const LEAF := [Color("#4f8f3a"), Color("#3f7d34")]
## Two colours of the banners, then those of the flowers
const LOOKS := {
	"rome": ["#9c1f33", "#f2b632", "#e8476a", "#fff3e2", "#f2a03c"],
	"paris": ["#2b4a9b", "#f4efe4", "#d94f7d", "#fff3e2", "#8f63b8"],
	"cairo": ["#12806f", "#f0c04a", "#e23f6d", "#f58a3c", "#fff3e2"],
	"kyoto": ["#c4342d", "#f7efe0", "#f3a5c0", "#ffffff", "#e26a93"],
	"gastein": ["#c22f38", "#f7f3ea", "#d8303f", "#ffffff", "#e8476a"],
	"berlin": ["#c9282d", "#f7f3ea", "#f0b428", "#ffffff", "#d8303f"],
	"shanghai": ["#c8282a", "#ffd36a", "#e884c0", "#ffffff", "#ffb01f"]}
const GOLD := Color("#e3a21f")
const MARBLE := [Color("#e9e2d3"), Color("#cfc5b2"), Color("#8c4a3c")]
const IRON := Color("#33413f")
const SEEN := PI / 4                   # from here the camera looks at the city at first
const BURSTS := ["#ff5a4a", "#ffc94a", "#7ad0ff", "#8dff9a", "#ff8ad0", "#fff0c8"]

var main: Main
var parts := {}                        # decoration -> its nodes
var shells: Array[ShaderMaterial] = []
var turn := 0
var rocket_in := 0.0
var salute := 0                        # rockets still to come whatever the hour is, just after they were bought

func setup() -> void:
	if main.shot.has("decor"): for q in Gems.DECOR: if main.shot.decor == "all" or q.id in main.shot.decor.split(","): Game.s.decor[q.id] = 1
	refresh()
	Game.decorated.connect(func(_id): refresh())

func refresh() -> void:
	for q in Gems.DECOR:
		var up := Gems.is_up(q.id)
		if up and not parts.has(q.id): parts[q.id] = call("_make_" + q.id)
		for n: Node3D in parts.get(q.id, []): n.visible = up
	main.traffic.show_kind("gold", Gems.is_up("gold"))
	main.sunlight.stale = true

## Where to look when something new is there, for the camera.
func spots(id: String) -> Array:
	match id:
		"flowers": return _posts(0).map(func(p): return Vector3(p.x, 0, p.z))
		"banners": return _posts(1).map(func(p): return Vector3(p.x, 0, p.z))
		"clocks": return _places().clocks.map(func(q): return Vector3(q[0], 0, q[1]))
		"statue": return [Vector3(_places().statue[0], 0, _places().statue[1])]
		"gold": return main.traffic.cars.filter(func(c): return c.kind == "gold" and not c.segs.is_empty()).map(func(c):
			var p := main.traffic.at(c.segs[c.si], minf(c.d + 6, c.segs[c.si].length))
			return Vector3(p.x, 0, p.y))
	return []

# ---- on the lamps ----
## The feet of every other street lamp: baskets on some, banners on the others. None beside a traffic light, there is no room.
func _posts(which: int) -> Array:
	var out := []
	var y := 1.8 if Game.city == "kyoto" else 2.9      # where their light is: these are the lamps along the streets, not those of a sight
	var n := 0
	for q in Game.data.halos:
		if absf(q[1] - y) > 0.01 or not is_equal_approx(q[3], 1.0): continue
		n += 1
		var p := Vector3(q[0], 0, q[2])
		if n % 2 != which: continue
		if main.signals.posts.any(func(s): return Vector2(s[3][0].x - p.x, s[3][0].z - p.z).length() < 1.3): continue
		out.append(p)
	return out

func _look() -> Array: return LOOKS.get(Game.city, LOOKS.rome)

func _made(m: Mesh, at: Array) -> Array:
	return main._tiled(m, at, [], main.mat, true)

func _make_flowers() -> Array:
	var st := _begin()
	var low := Game.city == "kyoto"
	var y := 1.0 if low else 1.75
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 4:                  # four baskets around the pole
		var a := TAU * i / 4 + 0.4
		var c := Vector3(cos(a) * 0.26, y, sin(a) * 0.26)
		_blob(st, c, Vector3(0.24, 0.17, 0.24), LEAF[i % 2])
		for k in 5:
			var b := a + (k - 2) * 0.5
			_blob(st, c + Vector3(cos(b) * 0.18, rng.randf_range(-0.05, 0.15), sin(b) * 0.18), Vector3.ONE * rng.randf_range(0.075, 0.11), Color(_look()[2 + (i + k) % 3]))
	var at := []
	for p in _posts(0): at.append(Transform3D(Basis(Vector3.UP, p.x * 1.7 + p.z).scaled(Vector3(1.25, 1, 1.25)), p))
	return _made(st.commit(), at)

## A ball of eight faces
func _blob(st: SurfaceTool, c: Vector3, r: Vector3, color: Color) -> void:
	for i in 4:
		var a := Vector3(cos(TAU * i / 4), 0, sin(TAU * i / 4)) * r
		var b := Vector3(cos(TAU * (i + 1) / 4), 0, sin(TAU * (i + 1) / 4)) * r
		for up: float in [r.y, -r.y]: _tri(st, c + a, c + b, c + Vector3(0, up, 0), c, color)

## A triangle that looks away from a spot behind it
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, behind: Vector3, color: Color, glow := 0.0) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.dot((a + b + c) / 3 - behind) < 0:
		var t := b
		b = c; c = t; n = -n
	for v: Vector3 in [a, b, c]:
		st.set_color(color)
		st.set_uv(Vector2(0, glow))
		st.set_uv2(Vector2.ZERO)
		st.set_normal(n)
		st.add_vertex(v)

static func _box(st: SurfaceTool, c: Vector3, size: Vector3, color: Color) -> void:
	for axis in 3: for side: float in [-0.5, 0.5]:
		var n := Vector3.ZERO; n[axis] = side
		var u := Vector3.ZERO; u[(axis + 1) % 3] = 0.5
		var v := Vector3.ZERO; v[(axis + 2) % 3] = 0.5
		_tri(st, c + (n + u + v) * size, c + (n - u + v) * size, c + (n - u - v) * size, c, color)
		_tri(st, c + (n + u + v) * size, c + (n - u - v) * size, c + (n + u - v) * size, c, color)

## A cloth on an arm, away from the street: buses pass close by.
func _make_banners() -> Array:
	var st := _begin()
	var one := Color(_look()[0])
	var two := Color(_look()[1])
	var top := 1.35 if Game.city == "kyoto" else 2.5
	var tall := 0.65 if Game.city == "kyoto" else 1.05
	_box(st, Vector3(0.36, top, 0), Vector3(0.72, 0.05, 0.05), Color("#3f4252"))
	_box(st, Vector3(0.4, top - tall / 2 - 0.02, 0), Vector3(0.52, tall, 0.03), one)
	for y: float in [0.16, tall - 0.12]: _box(st, Vector3(0.4, top - y, 0), Vector3(0.525, 0.09, 0.04), two)
	for side: float in [-0.02, 0.02]:         # its tip, and a diamond in the middle
		_tri(st, Vector3(0.14, top - tall - 0.02, side), Vector3(0.66, top - tall - 0.02, side), Vector3(0.4, top - tall - 0.24, side), Vector3(0.4, top, 0), one)
		var m := Vector3(0.4, top - tall / 2, side)
		for q: float in [-0.17, 0.17]: _tri(st, m + Vector3(-0.13, 0, 0), m + Vector3(0.13, 0, 0), m + Vector3(0, q, 0), m - Vector3(0, 0, side), two)
	var at := []
	for p in _posts(1):
		var out := _off_street(p)
		at.append(Transform3D(Basis(Vector3.UP, atan2(-out.y, out.x)), p))
	return _made(st.commit(), at)

## Which way it is from the nearest street to this spot.
func _off_street(p: Vector3) -> Vector2:
	var here := Vector2(p.x, p.z)
	var best := INF
	var out := Vector2.RIGHT
	for w in main.traffic.ways:
		for i in w.pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(here, w.pts[i], w.pts[i + 1])
			var d := here.distance_squared_to(q)
			if d < best and d > 0.01:
				best = d
				out = (here - q).normalized()
	return out

func _paint(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m

# ---- in the sky ----
func _many(n: int, shader: Shader, set_one: Callable) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true               # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, Color.WHITE)
		set_one.call(mm, i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _paint(shader)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))
	add_child(node)
	return node

func _make_fireworks() -> Array:
	var out := []
	shells.clear()
	for k in SHELLS:
		var n := _many(SPARKS * 3, preload("res://shaders/firework.gdshader"), func(mm: MultiMesh, i: int):      # each spark with two more behind it, as its tail
			var j := i / 3
			var y := 1 - 2 * (j + 0.5) / SPARKS
			var a := j * 2.39996
			var way := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			mm.set_instance_transform(i, Transform3D())
			mm.set_instance_custom_data(i, Color(way.x * 0.5 + 0.5, way.y * 0.5 + 0.5, way.z * 0.5 + 0.5, float(i % 3) / 3)))
		shells.append(n.material_override)
		out.append(n)
	return out

## A rocket over what is on the screen: from close by it bursts lower and smaller, or nobody would see it.
func _rocket(t: float) -> void:
	var view: Dictionary = main.camera.now
	var far := clampf(view.dist, 30.0, 130.0)
	var side := Vector2(cos(view.az), -sin(view.az)) * randf_range(-0.34, 0.34) * far
	var back := Vector2(sin(view.az), cos(view.az)) * randf_range(0.0, 0.3) * far
	var p := Vector3(view.x + side.x + back.x, 0, view.z + side.y + back.y)
	p.y = Relief.around(p.x, p.z)
	var m := shells[turn % SHELLS]
	turn += 1
	m.set_shader_parameter("from", p)
	m.set_shader_parameter("high", far * randf_range(0.17, 0.24))
	m.set_shader_parameter("wide", far * randf_range(0.09, 0.14))
	m.set_shader_parameter("born", t)
	var c := Color(BURSTS.pick_random()).srgb_to_linear()
	m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))

func update(t: float, dt: float) -> void:
	_tell_time()
	_glitter(dt)
	if shells.is_empty() or not Gems.is_up("fireworks") or main.globe.on: return
	rocket_in -= dt
	if rocket_in > 0: return
	var h := Game.hour()
	if salute <= 0 and not main.shot.has("rocket") and (h < HOURS[0] or h >= HOURS[1]): return
	salute -= 1
	rocket_in = EVERY * randf_range(0.5, 1.5)
	_rocket(t)

# ---- on the ground ----
func _places() -> Dictionary: return Game.read_json("res://data/decor.json").get(Game.city, {"statue": [0, 0], "clocks": []})

## A shape of Godot's own, painted in one colour
static func _shape(st: SurfaceTool, m: PrimitiveMesh, at: Transform3D, color: Color, glow := 0.0) -> void:
	var a := m.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var p := at * v[ix[i]]
		var q := at * v[ix[i + 1]]
		var r := at * v[ix[i + 2]]
		if (q - p).cross(r - p).length_squared() > 1e-12: _tri(st, p, q, r, at.origin, color, glow)

static func _ball(st: SurfaceTool, c: Vector3, size: Vector3, color: Color, turned := Vector3.ZERO) -> void:
	var m := SphereMesh.new()
	m.radius = 1; m.height = 2; m.radial_segments = 9; m.rings = 5
	_shape(st, m, Transform3D(Basis.from_euler(turned) * Basis.from_scale(size), c), color)

## A round bar from a to b, thinner or thicker at its end
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float, end: float, color: Color, sides := 7, glow := 0.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r; m.top_radius = end; m.height = a.distance_to(b); m.radial_segments = sides; m.rings = 0
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	_shape(st, m, Transform3D(Basis(side, up, side.cross(up)), (a + b) / 2), color, glow)

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _place(m: Mesh, parent: Node3D, material: Material, cast := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = Ground.top
	parent.add_child(n)
	return n

func _stand(at: Array, ry: float) -> Node3D:
	var n := Node3D.new()
	n.transform = Relief.lift(Transform3D(Basis(Vector3.UP, ry), Vector3(at[0], 0, at[1])))
	add_child(n)
	return n

## A clock on an iron column with a face on either side
const EYE := 2.45                      # how high the middle of the face is
func _make_clocks() -> Array:
	var st := _begin()
	_bar(st, Vector3(0, 0, 0), Vector3(0, 0.3, 0), 0.24, 0.2, IRON, 8)
	_bar(st, Vector3(0, 0.3, 0), Vector3(0, 0.5, 0), 0.13, 0.08, IRON, 8)
	_bar(st, Vector3(0, 0.5, 0), Vector3(0, 1.95, 0), 0.065, 0.055, IRON, 8)
	_ball(st, Vector3(0, 1.2, 0), Vector3(0.1, 0.06, 0.1), GOLD)
	_bar(st, Vector3(0, 1.9, 0), Vector3(0, 2.02, 0), 0.07, 0.15, IRON, 8)
	_bar(st, Vector3(0, EYE, -0.12), Vector3(0, EYE, 0.12), 0.47, 0.47, IRON, 16)
	_ball(st, Vector3(0, EYE + 0.52, 0), Vector3(0.09, 0.13, 0.09), GOLD)
	for side: float in [-1, 1]:
		_bar(st, Vector3(0, EYE, side * 0.11), Vector3(0, EYE, side * 0.135), 0.43, 0.43, GOLD, 16)
		_bar(st, Vector3(0, EYE, side * 0.12), Vector3(0, EYE, side * 0.145), 0.38, 0.38, Color("#fbf6e6"), 16, -1.55)
		for i in 12:
			var a := TAU * i / 12
			_box(st, Vector3(sin(a) * 0.31, EYE + cos(a) * 0.31, side * 0.147), Vector3.ONE * (0.055 if i % 3 == 0 else 0.03), Color("#2b2430"))
	var body := st.commit()
	st = _begin()
	_box(st, Vector3(0, 0.08, 0), Vector3(0.055, 0.24, 0.015), Color("#2b2430"))
	var short := st.commit()
	st = _begin()
	_box(st, Vector3(0, 0.12, 0), Vector3(0.035, 0.32, 0.015), Color("#2b2430"))
	var long := st.commit()
	var out := []
	hands.clear()
	for q in _places().clocks:
		var n := _stand(q, SEEN)
		_place(body, n, main.mat)
		for side in 2:
			var face := Node3D.new()
			face.transform = Transform3D(Basis(Vector3.UP, PI * side), Vector3(0, EYE, 0.16 * (1 - 2 * side)))
			n.add_child(face)
			hands.append([_place(short, face, main.mat, false), _place(long, face, main.mat, false)])
		out.append(n)
	return out

var hands := []                        # [the short one, the long one] of every face
func _tell_time() -> void:
	if hands.is_empty() or not Gems.is_up("clocks"): return
	var h := Game.hour()
	for q in hands:
		q[0].rotation.z = -TAU * h / 12.0
		q[1].rotation.z = -TAU * fposmod(h, 1.0)

# ---- the statue ----
func _make_statue() -> Array:
	var st := _begin()
	_box(st, Vector3(0, 0.1, 0), Vector3(1.75, 0.2, 1.75), MARBLE[1])
	_box(st, Vector3(0, 0.27, 0), Vector3(1.4, 0.14, 1.4), MARBLE[0])
	_box(st, Vector3(0, 0.72, 0), Vector3(1.1, 0.8, 1.1), MARBLE[2])
	for x: float in [-0.55, 0.55]: for z: float in [-0.55, 0.55]: _box(st, Vector3(x, 0.72, z), Vector3(0.14, 0.8, 0.14), MARBLE[0])
	_box(st, Vector3(0, 1.17, 0), Vector3(1.4, 0.12, 1.4), MARBLE[0])
	for q: Vector3 in [Vector3(0, 0.74, 0.56), Vector3(0.56, 0.74, 0)]: _box(st, q, Vector3(0.52 if q.x == 0 else 0.03, 0.26, 0.52 if q.z == 0 else 0.03), GOLD)
	var n := _stand(_places().statue, SEEN)
	_place(st.commit(), n, main.mat)
	st = _begin()
	call("_" + {"rome": "wolf", "paris": "rooster", "cairo": "cat", "kyoto": "fox", "gastein": "ibex", "berlin": "bear", "shanghai": "dragon"}.get(Game.city, "wolf"), st)
	var gold := _place(st.commit(), n, _golden(0.45))
	gold.position.y = 1.23
	gold.scale = Vector3.ONE * 1.25
	gold.rotation.y = 0.9 if Game.city in ["rome", "gastein"] else 0.55      # rather from the side
	glitters = n
	return [n]

func _golden(much: float) -> ShaderMaterial:
	var m := _paint(main.mat.shader)
	m.set_shader_parameter("shine", much)
	return m

## A dragon that winds upwards, its head over its own coils
func _dragon(st: SurfaceTool) -> void:
	var last := Vector3.ZERO
	for i in 27:
		var t := i / 26.0
		var a := t * 11.0
		var r := lerpf(0.34, 0.12, t) + 0.12 * maxf(0.0, t - 0.8) * 5.0
		var p := Vector3(cos(a) * r, 0.08 + t * 1.02, sin(a) * r)
		var fat := 0.035 + 0.075 * sin(PI * minf(1.0, t * 0.8 + 0.12))
		if i: _bar(st, last, p, fat, fat, GOLD)
		if i % 2 == 0: _bar(st, p, p + Vector3(cos(a) * 0.05, fat + 0.06, sin(a) * 0.05), 0.03, 0.008, GOLD)
		last = p
	var to := Vector3(0.45, 0.02, 0.9).normalized()
	_ball(st, last + to * 0.08 + Vector3(0, 0.05, 0), Vector3(0.12, 0.1, 0.13), GOLD)
	_bar(st, last + to * 0.1 + Vector3(0, 0.06, 0), last + to * 0.32 + Vector3(0, 0.03, 0), 0.085, 0.055, GOLD)
	_ball(st, last + to * 0.48 + Vector3(0, 0.0, 0), Vector3(0.075, 0.075, 0.075), Color("#fff1c4"))
	var side := to.cross(Vector3.UP)
	for x: float in [-1, 1]:
		_bar(st, last + side * x * 0.07 + Vector3(0, 0.12, 0), last + side * x * 0.13 - to * 0.12 + Vector3(0, 0.3, 0), 0.025, 0.01, GOLD)
		_bar(st, last + to * 0.28 + side * x * 0.04, last + to * 0.26 + side * x * 0.22 + Vector3(0, -0.08, 0), 0.012, 0.005, GOLD)

func _four_legs(st: SurfaceTool, high: float, wide: float, long: float, r: float) -> void:
	for x: float in [-wide, wide]:
		for z: float in [-long, long]:
			_bar(st, Vector3(x, 0.03, z), Vector3(x, high * 0.5, z - 0.03), r * 0.7, r * 0.75, GOLD, 6)
			_bar(st, Vector3(x, high * 0.5, z - 0.03), Vector3(x * 0.9, high, z), r * 0.8, r * 1.5, GOLD, 6)
			_ball(st, Vector3(x, 0.035, z + 0.03), Vector3(r, 0.035, r * 1.5), GOLD)

func _wolf(st: SurfaceTool) -> void:
	_four_legs(st, 0.42, 0.12, 0.33, 0.045)
	_ball(st, Vector3(0, 0.52, -0.08), Vector3(0.16, 0.16, 0.42), GOLD)
	_ball(st, Vector3(0, 0.55, 0.24), Vector3(0.19, 0.22, 0.23), GOLD)
	_bar(st, Vector3(0, 0.6, 0.3), Vector3(0, 0.86, 0.52), 0.17, 0.11, GOLD)
	_ball(st, Vector3(0, 0.9, 0.56), Vector3(0.12, 0.11, 0.14), GOLD)
	_bar(st, Vector3(0, 0.88, 0.62), Vector3(0, 0.83, 0.83), 0.075, 0.04, GOLD)
	for x: float in [-0.075, 0.075]: _bar(st, Vector3(x, 0.96, 0.5), Vector3(x * 1.2, 1.13, 0.48), 0.05, 0.0, GOLD, 4)
	_bar(st, Vector3(0, 0.56, -0.46), Vector3(0, 0.36, -0.66), 0.04, 0.065, GOLD)
	_bar(st, Vector3(0, 0.36, -0.66), Vector3(0, 0.16, -0.7), 0.065, 0.0, GOLD)

## Upright, its arms in the air, as on the arms of the city
func _bear(st: SurfaceTool) -> void:
	_ball(st, Vector3(0, 0.56, 0), Vector3(0.21, 0.32, 0.19), GOLD)
	_ball(st, Vector3(0, 0.44, 0.04), Vector3(0.2, 0.2, 0.19), GOLD)
	_ball(st, Vector3(0, 1.0, 0.03), Vector3(0.16, 0.15, 0.15), GOLD)
	_bar(st, Vector3(0, 0.98, 0.12), Vector3(0, 0.95, 0.27), 0.085, 0.06, GOLD)
	_ball(st, Vector3(0, 0.98, 0.28), Vector3(0.035, 0.03, 0.025), Color("#3a2a20"))
	for x: float in [-1, 1]:
		_ball(st, Vector3(x * 0.12, 1.12, 0.01), Vector3(0.05, 0.055, 0.035), GOLD)
		_bar(st, Vector3(x * 0.12, 0.36, 0.02), Vector3(x * 0.16, 0.05, 0.03), 0.11, 0.085, GOLD)
		_ball(st, Vector3(x * 0.17, 0.045, 0.09), Vector3(0.085, 0.045, 0.13), GOLD)
		_bar(st, Vector3(x * 0.15, 0.76, 0.02), Vector3(x * 0.34, 0.88, 0.08), 0.085, 0.07, GOLD)
		_bar(st, Vector3(x * 0.34, 0.88, 0.08), Vector3(x * 0.4, 1.12, 0.12), 0.07, 0.06, GOLD)
		_ball(st, Vector3(x * 0.4, 1.15, 0.13), Vector3(0.07, 0.075, 0.06), GOLD)
	_ball(st, Vector3(0, 0.4, -0.2), Vector3(0.05, 0.05, 0.05), GOLD)

func _ibex(st: SurfaceTool) -> void:
	_four_legs(st, 0.42, 0.12, 0.27, 0.042)
	_ball(st, Vector3(0, 0.54, -0.04), Vector3(0.18, 0.18, 0.4), GOLD)
	_bar(st, Vector3(0, 0.56, 0.24), Vector3(0, 0.88, 0.42), 0.15, 0.09, GOLD)
	_ball(st, Vector3(0, 0.92, 0.46), Vector3(0.09, 0.1, 0.12), GOLD)
	_bar(st, Vector3(0, 0.9, 0.5), Vector3(0, 0.82, 0.68), 0.075, 0.045, GOLD)
	_bar(st, Vector3(0, 0.8, 0.62), Vector3(0, 0.66, 0.6), 0.03, 0.0, GOLD, 5)
	for x: float in [-1, 1]:
		var last := Vector3(x * 0.05, 1.0, 0.45)
		for i in range(1, 6):          # the horns sweep back over its neck
			var a := i * 0.42
			var next := Vector3(x * (0.05 + i * 0.03), 1.0 + sin(a) * 0.42, 0.45 - (1 - cos(a)) * 0.38)
			_bar(st, last, next, 0.06 - i * 0.008, 0.052 - i * 0.008, GOLD, 5)
			last = next
		_bar(st, Vector3(x * 0.07, 0.95, 0.42), Vector3(x * 0.2, 0.95, 0.38), 0.03, 0.0, GOLD, 4)
	_bar(st, Vector3(0, 0.64, -0.4), Vector3(0, 0.68, -0.52), 0.04, 0.0, GOLD, 5)

## Upright on its hind legs' seat, the front ones straight: cat and fox
func _seated(st: SurfaceTool) -> void:
	_ball(st, Vector3(0, 0.2, -0.12), Vector3(0.24, 0.21, 0.27), GOLD)
	_bar(st, Vector3(0, 0.16, -0.08), Vector3(0, 0.68, 0.08), 0.23, 0.12, GOLD, 9)
	for x: float in [-0.085, 0.085]:
		_bar(st, Vector3(x, 0.03, 0.22), Vector3(x, 0.48, 0.1), 0.045, 0.07, GOLD, 6)
		_ball(st, Vector3(x, 0.035, 0.26), Vector3(0.055, 0.04, 0.08), GOLD)
		_ball(st, Vector3(x * 2.3, 0.13, 0.0), Vector3(0.08, 0.13, 0.17), GOLD)

func _cat(st: SurfaceTool) -> void:
	_seated(st)
	_ball(st, Vector3(0, 0.8, 0.12), Vector3(0.135, 0.13, 0.13), GOLD)
	_ball(st, Vector3(0, 0.77, 0.23), Vector3(0.06, 0.045, 0.05), GOLD)
	for x: float in [-0.085, 0.085]: _bar(st, Vector3(x, 0.87, 0.1), Vector3(x * 1.35, 1.12, 0.08), 0.065, 0.0, GOLD, 4)
	_bar(st, Vector3(0, 0.6, 0.06), Vector3(0, 0.65, 0.075), 0.17, 0.15, Color("#1f7f8c"), 9)
	_bar(st, Vector3(0.1, 0.05, -0.36), Vector3(0.3, 0.05, -0.1), 0.045, 0.045, GOLD, 6)
	_bar(st, Vector3(0.3, 0.05, -0.1), Vector3(0.27, 0.05, 0.16), 0.045, 0.03, GOLD, 6)

func _fox(st: SurfaceTool) -> void:
	_seated(st)
	_ball(st, Vector3(0, 0.79, 0.11), Vector3(0.14, 0.115, 0.13), GOLD)
	_bar(st, Vector3(0, 0.77, 0.17), Vector3(0, 0.72, 0.39), 0.085, 0.02, GOLD, 6)
	for x: float in [-0.085, 0.085]: _bar(st, Vector3(x, 0.85, 0.08), Vector3(x * 1.3, 1.1, 0.06), 0.065, 0.0, GOLD, 4)
	_bar(st, Vector3(0, 0.57, 0.05), Vector3(0, 0.63, 0.07), 0.185, 0.165, Color("#c4342d"), 9)      # the red bib of the shrine foxes
	_ball(st, Vector3(0, 0.42, -0.44), Vector3(0.12, 0.34, 0.13), GOLD, Vector3(-0.35, 0, 0))
	_bar(st, Vector3(0, 0.66, -0.5), Vector3(0, 0.98, -0.52), 0.1, 0.0, GOLD, 6)

func _rooster(st: SurfaceTool) -> void:
	for x: float in [-0.08, 0.08]:
		_bar(st, Vector3(x, 0.0, 0.03), Vector3(x, 0.3, 0.0), 0.025, 0.05, GOLD, 5)
		for a: float in [-0.5, 0.0, 0.5]: _bar(st, Vector3(x, 0.03, 0.03), Vector3(x + sin(a) * 0.14, 0.015, 0.03 + cos(a) * 0.14), 0.022, 0.01, GOLD, 4)
	_ball(st, Vector3(0, 0.45, -0.03), Vector3(0.19, 0.2, 0.29), GOLD, Vector3(-0.35, 0, 0))
	_bar(st, Vector3(0, 0.5, 0.1), Vector3(0, 0.88, 0.2), 0.17, 0.075, GOLD, 8)
	_ball(st, Vector3(0, 0.92, 0.22), Vector3(0.085, 0.09, 0.1), GOLD)
	_bar(st, Vector3(0, 0.92, 0.29), Vector3(0, 0.89, 0.41), 0.04, 0.0, GOLD, 5)
	for i in 4: _ball(st, Vector3(0, 1.03 - absf(i - 1.3) * 0.025, 0.29 - i * 0.055), Vector3(0.022, 0.065, 0.04), Color("#c22a2e"))
	_ball(st, Vector3(0, 0.81, 0.3), Vector3(0.025, 0.065, 0.035), Color("#c22a2e"))
	for x: float in [-0.18, 0.18]: _ball(st, Vector3(x, 0.47, -0.06), Vector3(0.05, 0.13, 0.22), GOLD, Vector3(-0.3, 0, 0))
	for i in 7:                        # the tail: long feathers that bend over
		var x := (i - 3) * 0.035
		var a := 0.55 + (i % 3) * 0.28
		var knee := Vector3(x * 1.6, 0.56 + sin(a) * 0.42, -0.24 - cos(a) * 0.3)
		_bar(st, Vector3(x, 0.52, -0.2), knee, 0.06, 0.055, GOLD, 5)
		_bar(st, knee, knee + Vector3(x, -0.12, -0.24), 0.055, 0.0, GOLD, 5)

# ---- the golden car ----
## A small car like the others, painted once and for all. It drives as the scooters do (Traffic.show_kind).
func _make_gold() -> Array:
	var from: Mesh = load("res://models/car_cinque.res")
	var st := _begin()
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else range(v.size())
		for i in range(0, ix.size(), 3):
			var part: Vector2 = a[Mesh.ARRAY_TEX_UV2][ix[i]]
			if part.y > 0.5 and part.y < 2.5: continue           # its lamps for turning: traffic.gd has others for a car with a model of its own
			var n := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]]).normalized()
			for k in 3:
				st.set_color(Color("#ffc420") if part.x > 0.5 else a[Mesh.ARRAY_COLOR][ix[i + k]])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][ix[i + k]])
				st.set_uv2(Vector2.ZERO)
				st.set_normal(n)
				st.add_vertex(v[ix[i + k]])
	var c: Traffic.Car = main.traffic.cars[main.traffic.cars.find_custom(func(q): return q.kind == "gold")]
	c.mesh.mesh = st.commit()
	c.mesh.material_override = _golden(0.16)
	c.mesh.material_override.set_shader_parameter("drives", 1.0)
	return []

var glitters: Node3D                   # the statue
var glitter_in := 0.0
## Gold catches the light now and then.
func _glitter(dt: float) -> void:
	glitter_in -= dt
	if glitter_in > 0 or main.globe.on: return
	glitter_in = 0.45
	const SPARK := ["#ffc629", "#fff3bd"]
	if glitters and Gems.is_up("statue"): main.fx.burst(glitters.position + Vector3(0, 1.3 + randf() * 1.3, 0), 1, SPARK, {"w": 1.1, "d": 1.1, "speed": 0.6, "up": 0.9, "spread": 0.3, "life": 1.2, "size": 0.11, "g": -0.4})
	if not Gems.is_up("gold"): return
	for c in main.traffic.owns: if c.kind == "gold" and c.mesh.visible and c.pos != Vector2.INF:
		if main.shot.has("follow"):
			main.camera.aim.x = c.pos.x; main.camera.aim.z = c.pos.y
			main.camera.now.x = c.pos.x; main.camera.now.z = c.pos.y
		main.fx.burst(Vector3(c.pos.x, Relief.rise(c.pos.x, c.pos.y) + 0.5 + randf() * 0.6, c.pos.y), 1, SPARK, {"w": 1.4, "d": 1.4, "speed": 0.6, "up": 0.9, "spread": 0.3, "life": 1.0, "size": 0.1, "g": -0.4})
