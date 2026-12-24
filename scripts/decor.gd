class_name Decor extends Node3D
## The decorations a player buys with gems (scripts/game/gems.gd). Nothing of them is in the models: they hang on the street lamps and
## in the trees every city has, so a city that is built anew keeps them. Each is only made when it is first put up.
## Pictures: decor=all or decor=flowers,lights; rocket=1: fireworks at any hour.

const HOURS := [21.0, 23.0]            # when the fireworks are
const EVERY := 1.1                     # seconds between two rockets
const SHELLS := 6                      # so many of them in the air at once
const SPARKS := 72
const LANTERNS := 46
const BULBS := 11                      # in each tree
const TREES := 260                     # with lights, at most
const LEAF := [Color("#4f8f3a"), Color("#3f7d34")]
## Two colours of the banners, then those of the flowers
const LOOKS := {
	"rome": ["#9c1f33", "#f2b632", "#e8476a", "#fff3e2", "#f2a03c"],
	"paris": ["#2b4a9b", "#f4efe4", "#d94f7d", "#fff3e2", "#8f63b8"],
	"cairo": ["#12806f", "#f0c04a", "#e23f6d", "#f58a3c", "#fff3e2"],
	"kyoto": ["#c4342d", "#f7efe0", "#f3a5c0", "#ffffff", "#e26a93"],
	"gastein": ["#c22f38", "#f7f3ea", "#d8303f", "#ffffff", "#e8476a"]}
const BULB := ["#ffcf7a", "#ffcf7a", "#ff8f6a", "#ffd9a0", "#9fd0ff"]
const BURSTS := ["#ff5a4a", "#ffc94a", "#7ad0ff", "#8dff9a", "#ff8ad0", "#fff0c8"]

var main: Main
var parts := {}                        # decoration -> its nodes
var shells: Array[ShaderMaterial] = []
var turn := 0
var rocket_in := 0.0
var salute := 0                        # rockets still to come whatever the hour is, just after they were bought
var asked: PackedStringArray           # for pictures

func setup() -> void:
	asked = main.shot.get("decor", "").split(",", false)
	refresh()
	Game.decorated.connect(func(_id): refresh())

func is_up(id: String) -> bool: return Gems.is_up(id) or id in asked or "all" in asked

func refresh() -> void:
	for q in Gems.DECOR:
		var up := is_up(q.id)
		if up and not parts.has(q.id): parts[q.id] = call("_make_" + q.id)
		for n: Node3D in parts.get(q.id, []): n.visible = up
	main.sunlight.stale = true

## Where to look when something new is there, for the camera.
func spots(id: String) -> Array:
	match id:
		"flowers": return _posts(0).map(func(p): return Vector3(p.x, 0, p.z))
		"banners": return _posts(1).map(func(p): return Vector3(p.x, 0, p.z))
		"lights": return _trees().map(func(q): return Vector3(q[1].origin.x, 0, q[1].origin.z))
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, behind: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.dot((a + b + c) / 3 - behind) < 0:
		var t := b
		b = c; c = t; n = -n
	for v: Vector3 in [a, b, c]:
		st.set_color(color)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		st.set_normal(n)
		st.add_vertex(v)

func _box(st: SurfaceTool, c: Vector3, size: Vector3, color: Color) -> void:
	for axis in 3: for side: float in [-0.5, 0.5]:
		var n := Vector3.ZERO; n[axis] = side
		var u := Vector3.ZERO; u[(axis + 1) % 3] = 0.5
		var v := Vector3.ZERO; v[(axis + 2) % 3] = 0.5
		_tri(st, c + (n + u + v) * size, c + (n - u + v) * size, c + (n - u - v) * size, c, color)
		_tri(st, c + (n + u + v) * size, c + (n - u - v) * size, c + (n + u - v) * size, c, color)

## A cloth on an arm, away from the street: buses pass close by.
func _make_banners() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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

# ---- in the trees ----
## [model, where it stands] of the trees in town: not of the woods around it, and no bushes.
func _trees() -> Array:
	var m: Dictionary = Game.data.map
	var out := []
	for q in Game.data.trees:
		if q.has("when") or not (q.name == "alley" or q.name.begins_with("tree") or q.name.begins_with("around_tree_spruce") or q.name.begins_with("around_tree_larch")): continue
		for i in range(0, q.at.size(), 16):
			var a: Array = q.at.slice(i, i + 16)
			if absf(a[12] - m.x) > m.a or absf(a[14] - m.z) > m.b: continue
			out.append([q.name, Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10])), Vector3(a[12], a[13], a[14]))])
	if out.size() <= TREES: return out
	var near := {}                     # those nearest to the sights
	for q in out: near[q] = Game.sites.map(func(id): return Vector2(Game.site(id).x - q[1].origin.x, Game.site(id).z - q[1].origin.z).length()).min()
	out.sort_custom(func(a, b): return near[a] < near[b])
	return out.slice(0, TREES)

## Spots on the crown of a tree, as far apart as can be.
func _crown(name: String) -> Array:
	var box: AABB = Game.res(name).get_aabb()
	var all := []
	var mesh: Mesh = Game.res(name)
	for s in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), maxi(1, v.size() / 400)): if v[i].y > box.position.y + box.size.y * 0.42: all.append(v[i])
	if all.is_empty(): return []
	var out := [all[0]]
	while out.size() < BULBS:
		var best := 0.0
		var next = null
		for p in all:
			var d: float = out.map(func(q): return p.distance_squared_to(q)).min()
			if d > best:
				best = d
				next = p
		if next == null: break
		out.append(next)
	var middle := box.get_center()
	return out.map(func(p): return p + Vector3(p.x - middle.x, 0, p.z - middle.z) * 0.05)

func _make_lights() -> Array:
	var crowns := {}
	var at := []
	var tint := []
	for q in _trees():
		if not crowns.has(q[0]): crowns[q[0]] = _crown(q[0])
		for p in crowns[q[0]]:
			at.append(Transform3D(Basis(), q[1] * p))
			var c := Color(BULB[at.size() % BULB.size()]).srgb_to_linear()
			c.a = fposmod(at.size() * 0.61803, 1.0)
			tint.append(c)
	if at.is_empty(): return []
	var dot := QuadMesh.new()
	return main._tiled(dot, at, tint, _paint(preload("res://shaders/bulb.gdshader")), false)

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

## Where each of them goes is in lantern.gdshader.
func _make_lanterns() -> Array:
	var m: Dictionary = Game.data.map
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return [_many(LANTERNS, preload("res://shaders/lantern.gdshader"), func(mm: MultiMesh, i: int):
		var p := Vector3(m.x + rng.randf_range(-0.75, 0.75) * m.a, 0, m.z + rng.randf_range(-0.75, 0.75) * m.b)
		p.y = Ground.on(p).y + 4.0
		mm.set_instance_transform(i, Transform3D(Basis(), p))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.8, 1.2), 0, 0)))]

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
	var back := Vector2(sin(view.az), cos(view.az)) * randf_range(-0.3, 0.02) * far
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

func update(t: float, dt: float, dist: float) -> void:
	if parts.has("lanterns") and is_up("lanterns"):
		for n: MultiMeshInstance3D in parts.lanterns:
			n.visible = main.night.night > 0.02 and not main.globe.on
			n.material_override.set_shader_parameter("dist", dist)
	if parts.has("lights") and is_up("lights"):
		for n: Node3D in parts.lights: n.visible = main.night.night > 0.02
	if shells.is_empty() or not is_up("fireworks") or main.globe.on: return
	rocket_in -= dt
	if rocket_in > 0: return
	var h := Game.hour()
	if salute <= 0 and not main.shot.has("rocket") and (h < HOURS[0] or h >= HOURS[1]): return
	salute -= 1
	rocket_in = EVERY * randf_range(0.5, 1.5)
	_rocket(t)
