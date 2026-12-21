class_name Fx extends Node3D
## Confetti, dust, water jets and flames.

const BITS := 420
const DROPS := 320
const FLAMES := 96
var bits: MultiMesh
var drops: MultiMesh
var fire: MultiMesh
var ps: Array = []
var slot := 0
var last_drops := 0
var last_fire := 0

func setup() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 0.35)
	var ball := SphereMesh.new()
	ball.radius = 1; ball.height = 2; ball.radial_segments = 6; ball.rings = 2
	bits = _make(box, BITS, 0.25)
	drops = _make(ball, DROPS, 0.35)
	fire = _make(ball, FLAMES, 1.0)
	ps.resize(BITS)
	for i in DROPS: drops.set_instance_custom_data(i, Color("#dff6ff").srgb_to_linear())

func _make(shape: PrimitiveMesh, n: int, glow: float) -> MultiMesh:
	var v := shape.get_mesh_arrays()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in v[Mesh.ARRAY_INDEX]:
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(0, glow))
		st.set_uv2(Vector2(1, 0))
		st.set_normal(v[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(v[Mesh.ARRAY_VERTEX][i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = st.commit()
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	for i in n: _off(mm, i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 120, 400))
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = preload("res://shaders/tinted.gdshader")
	add_child(node)
	return mm

func _off(mm: MultiMesh, i: int) -> void:
	mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))

## o may hold: w, d (area), h, speed, spread, up, g, drag, life, size, puff
## One bit thrown so that it lands on a spot after sec seconds: a coin into a fountain.
func throw(from: Vector3, to: Vector3, color: String, sec: float, size := 0.14) -> void:
	var g := 9.0
	ps[slot] = {"p": from, "v": (to - from) / sec + Vector3(0, 0.5 * g * sec, 0), "g": g, "drag": 0.0, "puff": false, "t": 0.0, "r": randf() * 6, "life": sec, "size": size}
	bits.set_instance_custom_data(slot, Color(color).srgb_to_linear())
	slot = (slot + 1) % BITS

func burst(from: Vector3, n: int, colors: Array, o := {}) -> void:
	for i in n:
		var a := randf() * TAU
		var sp: float = o.get("speed", 5.0) * (0.4 + randf() * 0.8)
		var side: float = sp * o.get("spread", 0.6)
		var w: float = o.get("w", 0.0)
		var d: float = o.get("d", w)
		ps[slot] = {
			"p": from + Vector3((randf() - 0.5) * w, randf() * o.get("h", 0.5), (randf() - 0.5) * d),
			"v": Vector3(cos(a) * side, o.get("up", 1.0) * sp, sin(a) * side),
			"g": o.get("g", 9.0), "drag": o.get("drag", 0.0), "puff": o.get("puff", false), "t": 0.0, "r": randf() * 6,
			"life": o.get("life", 1.6) * (0.7 + randf() * 0.6), "size": o.get("size", 0.24) * (0.6 + randf() * 0.8)}
		bits.set_instance_custom_data(slot, Color(colors[i % colors.size()]).srgb_to_linear())
		slot = (slot + 1) % BITS

func update(t: float, dt: float, jets: Array, flames: Array) -> void:
	var top := 0   # only the part of each list in use is sent to the graphics card
	for i in BITS:
		if ps[i] == null: continue
		var p: Dictionary = ps[i]
		p.t += dt
		if p.t > p.life:
			ps[i] = null
			_off(bits, i)
			continue
		top = i + 1
		var v: Vector3 = p.v
		var k := exp(-p.drag * dt)
		v = Vector3(v.x * k, v.y - p.g * dt, v.z * k)
		if p.drag > 0 and v.y < -2.2: v.y = -2.2
		var q: Vector3 = p.p + v * dt
		if q.y < 0.15:
			q.y = 0.15
			v = Vector3(v.x * 0.8, 0, v.z * 0.8)
		p.p = q
		p.v = v
		var f: float = p.t / p.life
		var s: float = p.size * (0.5 + f * 2) * (1 - f) * 1.8 if p.puff else p.size * minf(1, (1 - f) * 3)
		bits.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(p.r + p.t * 6, p.r * 2 + p.t * 5, p.t * 4)).scaled(Vector3.ONE * s), q))
	var n := 0
	for j in jets:
		var T: float = j[7] if j.size() > 7 else 2 * sqrt(2 * j[5] / 9) * 1.25   # a fire hose says how long its water flies
		var vy := sqrt(18.0 * j[5])
		for i in int(j[6]):
			if n >= DROPS: break
			var u := fmod(t / T + i / float(j[6]), 1.0) * T
			var a := i * 2.4
			var s := 0.11 + 0.06 * (u / T)
			drops.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, s * 1.3, s)),
				Vector3(j[0] + (j[3] + cos(a) * 0.35) * u, maxf(0.3, j[1] + vy * u - 4.5 * u * u), j[2] + (j[4] + sin(a) * 0.35) * u)))
			n += 1
	for i in range(n, last_drops): _off(drops, i)
	last_drops = n
	bits.visible_instance_count = top
	drops.visible_instance_count = n
	n = 0
	for q in flames:
		for i in 4:
			if n >= FLAMES: break
			var u := fmod(t * 1.5 + i * 0.25 + absf(q[0]), 1.0)
			var s: float = 0.21 * (1 - u) * (0.8 + sin(t * 20 + i) * 0.2) * (q[3] if q.size() > 3 else 1.0)   # a burning house has bigger flames
			fire.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, s * 1.4, s)), Vector3(q[0] + sin(t * 8 + i * 2) * 0.08, q[1] + u * 0.9 * (q[3] if q.size() > 3 else 1.0), q[2])))
			fire.set_instance_custom_data(n, Color("#ffd23c" if u < 0.4 else "#ff9320" if u < 0.7 else "#f2512b").srgb_to_linear())
			n += 1
	for i in range(n, last_fire): _off(fire, i)
	last_fire = n
	fire.visible_instance_count = n
