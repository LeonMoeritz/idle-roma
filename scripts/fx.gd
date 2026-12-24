class_name Fx extends Node3D
## Confetti, dust, water jets and flames. A script only says how each bit is thrown; the graphics card works out where it
## is (FX in lowpoly.gdshaderinc). The twelve numbers of the transform carry the message, not a place:
##   confetti: basis.x = from, basis.y = speed, basis.z = (weight, drag, start time), origin = (seconds it lives, less than 0 for dust, size, turn)
##   drops: basis.x = from, basis.y = speed, basis.z = (seconds in the air, which part of that it is ahead, how much lower than the street it may fall)
##   flames: basis.x = from, basis.y = (number, size, 0)
## custom = colour, and which of the three it is.

const BITS := 420
const DROPS := 320
const FLAMES := 96
var bits: MultiMesh
var drops: MultiMesh
var fire: MultiMesh
var slot := 0
var now := 0.0
var over := 0.0          # when the last bit of confetti is gone
var shown := [[], []]    # the jets and flames the graphics card knows

func setup() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 0.35)
	var ball := SphereMesh.new()
	ball.radius = 1; ball.height = 2; ball.radial_segments = 6; ball.rings = 2
	bits = _make(box, BITS, 0.25)
	drops = _make(ball, DROPS, 0.35)
	fire = _make(ball, FLAMES, 1.0)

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
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 120, 400))
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = preload("res://shaders/fx.gdshader")
	add_child(node)
	return mm

## One bit thrown so that it lands on a spot after sec seconds: a coin into a fountain.
func throw(from: Vector3, to: Vector3, color: String, sec: float, size := 0.14) -> void:
	_put(from, (to - from) / sec + Vector3(0, 4.5 * sec, 0), 9.0, 0.0, sec, size, color)

## o may hold: w, d (area), h, speed, spread, up, g, drag, life, size, puff
func burst(from: Vector3, n: int, colors: Array, o := {}) -> void:
	for i in n:
		var a := randf() * TAU
		var sp: float = o.get("speed", 5.0) * (0.4 + randf() * 0.8)
		var side: float = sp * o.get("spread", 0.6)
		var w: float = o.get("w", 0.0)
		var d: float = o.get("d", w)
		_put(from + Vector3((randf() - 0.5) * w, randf() * o.get("h", 0.5), (randf() - 0.5) * d), Vector3(cos(a) * side, o.get("up", 1.0) * sp, sin(a) * side),
			o.get("g", 9.0), o.get("drag", 0.0), o.get("life", 1.6) * (0.7 + randf() * 0.6) * (-1 if o.get("puff", false) else 1), o.get("size", 0.24) * (0.6 + randf() * 0.8), colors[i % colors.size()])

func _put(from: Vector3, v: Vector3, g: float, drag: float, life: float, size: float, color: String) -> void:
	if now > over: slot = 0
	bits.set_instance_transform(slot, Transform3D(from, v, Vector3(g, drag, now), Vector3(life, size, randf() * 6)))
	bits.set_instance_custom_data(slot, _tone(color, 0))
	bits.visible_instance_count = maxi(slot + 1, bits.visible_instance_count)
	slot = (slot + 1) % BITS
	over = maxf(over, now + absf(life))

func _tone(color: String, kind: int) -> Color:
	var c := Color(color).srgb_to_linear()
	c.a = kind
	return c

func update(t: float, jets: Array, flames: Array) -> void:
	now = t
	if now > over and bits.visible_instance_count: bits.visible_instance_count = 0
	if not (is_same(jets, shown[0]) and is_same(flames, shown[1])): _light_up(jets, flames)

## The fountains and fires have changed.
func _light_up(jets: Array, flames: Array) -> void:
	shown = [jets, flames]
	var n := 0
	for j in jets:
		var T: float = j[7] if j.size() > 7 else 2 * sqrt(2 * j[5] / 9) * 1.25   # a fire hose says how long its water flies
		for i in int(j[6]):
			if n >= DROPS: break
			var a := i * 2.4
			drops.set_instance_transform(n, Transform3D(Vector3(j[0], j[1], j[2]), Vector3(j[3] + cos(a) * 0.35, sqrt(18.0 * j[5]), j[4] + sin(a) * 0.35), Vector3(T, i / float(j[6]), j[8] if j.size() > 8 else 0.0), Vector3.ZERO))
			drops.set_instance_custom_data(n, _tone("#dff6ff", 1))
			n += 1
	drops.visible_instance_count = n
	n = 0
	for q in flames:
		for i in 4:
			if n >= FLAMES: break
			fire.set_instance_transform(n, Transform3D(Vector3(q[0], q[1], q[2]), Vector3(i, q[3] if q.size() > 3 else 1.0, 0), Vector3.ZERO, Vector3.ZERO))   # a burning house has bigger flames
			fire.set_instance_custom_data(n, _tone("#ffd23c", 2))
			n += 1
	fire.visible_instance_count = n
