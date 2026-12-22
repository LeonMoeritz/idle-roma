class_name CarView extends RefCounted
## Shows the cars and their headlights: tells the graphics card a few times a second where each is going (see glide.gd).

const SHADER := preload("res://shaders/car.gdshader")
const BOX := AABB(Vector3(-400, -10, -400), Vector3(800, 60, 800))

var traffic: Traffic
var shapes := {}                    # kind of car -> Glide
var beams := MultiMesh.new()
var lamps: Glide
var beam_node := MultiMeshInstance3D.new()
var dark := false

func _init(t: Traffic) -> void: traffic = t

## All cars of one kind are drawn at once.
func add_kind(id: String, count: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = load("res://models/car_%s.res" % id)
	mm.instance_count = count
	for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)
	shapes[id] = Glide.new(mm)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = BOX
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = SHADER
	Sunlight.moves(node)
	traffic.add_child(node)

## Headlights are on at night.
func set_dark(on: bool) -> void:
	if dark != on:
		dark = on
		lamps.clear()
	beam_node.visible = dark

## Tell the graphics card where this car will be at its next turn.
func show(c: Car, t: float, dt: float) -> void:
	if c.pos == Vector2.INF: return
	var to := Vector3(c.pos.x, 0.125, c.pos.y)
	var x := c.msg
	var news := not c.told or x.basis.y != to or not is_equal_approx(x.origin.y, c.room)
	if news:
		var sec := clampf(dt, Traffic.TURN, 0.35) * 1.2      # a little longer than it takes, so that no car ever stops in between
		if not c.told: c.msg = Glide.say(to, to, c.ry, c.ry, t, c.room, c.room, sec, c.own)
		else:
			var u := Glide.part(x, t)
			var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
			c.msg = Glide.say(x.basis.x.lerp(x.basis.y, u), to, yaw, yaw + angle_difference(yaw, c.ry), t, lerpf(x.origin.x, x.origin.y, u), c.room, sec, c.own)
		c.told = true
	var seen := Glide.sees(to)
	if c.racers:
		if seen and (news or not c.racers.visible): c.racers.place(c, c.v * dt, t, clampf(dt, Traffic.TURN, 0.35) * 1.2)
		c.racers.visible = seen
	elif not c.mesh:
		var g: Glide = shapes[c.kind]
		if not seen: g.take(c)
		elif news or not g.place.has(c): g.put(c, c.msg, c.tint)
	if not dark: return
	if not seen or c.gone > 0 or c.shown < 0.5 or (c.mesh and not c.mesh.visible): lamps.take(c)
	elif news or not lamps.place.has(c):
		var front := c.size if c.mesh else c.half
		var m := c.msg
		m.origin.x = front - 0.1
		m.origin.y = 0.55 if front < 0.8 or c.racers else 1.0
		lamps.put(c, m)

## It is not in the streets.
func hide(c: Car) -> void:
	c.told = false
	if lamps: lamps.take(c)
	if c.racers: c.racers.visible = false
	elif c.mesh: c.mesh.scale = Vector3.ONE * 0.001
	else: shapes[c.kind].take(c)

## The light of the headlights on the road.
func make_beams() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for q in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			var t: float = q[0] / 5.0
			st.set_uv(Vector2(q[1] * 0.5 + 0.5, t))
			st.add_vertex(Vector3(q[1] * (0.55 + t * 1.15), 0, t * 5.2))
	beams.transform_format = MultiMesh.TRANSFORM_3D
	beams.mesh = st.commit()
	beams.instance_count = traffic.cars.size()
	lamps = Glide.new(beams)
	beam_node.multimesh = beams
	beam_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_node.custom_aabb = BOX
	beam_node.material_override = ShaderMaterial.new()
	beam_node.material_override.shader = preload("res://shaders/beam.gdshader")
	traffic.add_child(beam_node)
