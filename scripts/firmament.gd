class_name Firmament extends Node3D
## The sky behind the city: a dome with the sun, the moon and the stars, and low-poly clouds that drift by. From above nobody sees it, so
## it is only there while the camera lies so flat that the horizon comes into the picture.

const CLOUDS := 26
const DRIFT := 0.0016          # radians a second
const TOP := {"day": Color(0.07, 0.26, 0.66), "night": Color(0.004, 0.008, 0.03), "grey": Color(0.2, 0.25, 0.31)}      # straight up, as light
var dome := MeshInstance3D.new()
var many := MultiMeshInstance3D.new()
var paint := ShaderMaterial.new()
var white := ShaderMaterial.new()
var where: Array[Array] = []       # direction, height, size, turned, model
var told := -1.0
var moved := -9.0

func _ready() -> void:
	paint.shader = preload("res://shaders/firmament.gdshader")
	white.shader = preload("res://shaders/firmament_cloud.gdshader")
	dome.mesh = _dome()
	dome.material_override = paint
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_custom_data = true
	many.multimesh.mesh = load("res://models/cloud0.res")
	many.multimesh.instance_count = CLOUDS
	many.material_override = white
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in CLOUDS:
		var high := dice.randf_range(0.05, 0.16) if i % 3 else dice.randf_range(0.18, 0.42)
		where.append([(i + dice.randf_range(-0.3, 0.3)) / CLOUDS * TAU * 3, high, dice.randf_range(0.7, 1.3) * (0.011 + 0.03 * high), dice.randf_range(-0.5, 0.5) + PI * (i % 2), dice.randf()])
	for n: GeometryInstance3D in [dome, many]:
		n.custom_aabb = AABB(Vector3.ONE * -2, Vector3.ONE * 4)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	visible = false

## From a little under the horizon up; the rows lie closer together where the colours change most.
func _dome() -> ArrayMesh:
	var p := PackedVector3Array()
	var rows := [-0.3, -0.02, 0.0, 0.02, 0.045, 0.08, 0.12, 0.17, 0.23, 0.31, 0.42, 0.6, 0.85, 1.2, PI / 2]
	var at := func(r: int, i: int) -> Vector3: return Vector3(cos(rows[r]) * sin(i / 40.0 * TAU), sin(rows[r]), cos(rows[r]) * cos(i / 40.0 * TAU))
	for r in rows.size() - 1:
		for i in 40:
			for q: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r + 1, i]]: p.append(at.call(q[0], q[1]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Does the upper edge of the picture reach the horizon?
static func in_sight(eye: Camera3D) -> bool:
	var top: float = eye.size / 2 / eye.near
	var ahead := -eye.global_basis.z
	return (ahead + eye.global_basis.y * top).y > -0.03

func update(eye: Camera3D, night: Night, clock: float, off: bool) -> void:
	visible = not off and in_sight(eye)
	if not visible: return
	var size: float = eye.far * 0.985
	if moved != clock:
		global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), eye.global_position)
		moved = clock
	var key: float = night.now[12] * 7.0 + night.aim.x + night.aim.y * 3 + Weather.gloom * 11
	if absf(key - told) > 0.0005: _tell(night, key)
	_drift(clock)

func _tell(night: Night, key: float) -> void:
	told = key
	var dark: float = night.now[12]
	var grey := Weather.gloom
	var day: Color = TOP.day
	var c: Color = day.lerp(TOP.night, dark).lerp(TOP.grey.lerp(TOP.night, dark * 0.85), grey)
	var h := Game.hour()
	var dusk := (exp(-pow((h - Night.RISE - 0.6) * 1.1, 2)) + exp(-pow((h - Night.SET + 0.5) * 0.9, 2))) * (1 - grey)
	c = c.lerp(Color(0.16, 0.13, 0.34), 0.5 * minf(dusk, 1))
	var orb: Vector3 = night.aim
	if h > Night.RISE and h < Night.SET: orb.y *= lerpf(1.0, 0.25, minf(dusk, 1))      # the light stays higher than the sun, so that shadows do not run through the whole town
	orb = orb.normalized()
	var light: Color = night.sun.light_color
	for q: Array in [["above", c], ["low", Color(1.0, 0.36, 0.12)], ["orb_light", light]]: paint.set_shader_parameter(q[0], Vector3(q[1].r, q[1].g, q[1].b))
	paint.set_shader_parameter("glows", 0.85 * minf(dusk, 1))
	paint.set_shader_parameter("orb", orb)
	paint.set_shader_parameter("moon", smoothstep(0.4, 0.6, dark))
	paint.set_shader_parameter("clear", 1 - smoothstep(0.1, 0.5, grey))
	paint.set_shader_parameter("stars", smoothstep(0.55, 0.95, dark) * (1 - smoothstep(0.1, 0.5, grey)))
	var lit := Color(1, 0.99, 0.97).lerp(Color(1.0, 0.72, 0.52), minf(dusk, 1)).lerp(Color(0.3, 0.34, 0.47), dark).lerp(Color(0.62, 0.66, 0.71) * (1 - 0.6 * dark), grey)
	var shade := Color(0.7, 0.77, 0.87).lerp(Color(0.62, 0.46, 0.58), minf(dusk, 1)).lerp(Color(0.12, 0.14, 0.24), dark).lerp(Color(0.44, 0.48, 0.54) * (1 - 0.7 * dark), grey)
	white.set_shader_parameter("lit", Vector3(lit.r, lit.g, lit.b))
	white.set_shader_parameter("shade", Vector3(shade.r, shade.g, shade.b))
	white.set_shader_parameter("orb", night.aim)

func _drift(clock: float) -> void:
	var mm := many.multimesh
	var full := 1 + 0.55 * Weather.gloom
	for i in CLOUDS:
		var q := where[i]
		var side: float = q[0] + clock * DRIFT * (0.7 + 0.6 * q[4])
		var out := Vector3(cos(q[1]) * sin(side), sin(q[1]), cos(q[1]) * cos(side))
		var turn := Basis(Vector3.UP, side + q[3]).scaled(Vector3.ONE * q[2] * full)
		mm.set_instance_transform(i, Transform3D(turn, out * 0.96))
		mm.set_instance_custom_data(i, Color(out.y, 1, 0, 0))
