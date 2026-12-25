class_name Watch extends Node3D
## Shows the player where all tourists are: the city goes dark, and each of them gets a light that is seen through houses and never gets
## smaller than a few pixels. A dot is somebody outside, a ring somebody inside a sight, a bus or in bed at the hotel. Locals have none.
## Switched on and off with the button `watch` (ui.gd). Costs nothing while it is off.

const DARK := 0.55           # so dark the city gets
const FADE := 4.0            # 1 / seconds
const SIZE := 0.42           # half the width of a dot in metres, close by

var on := false
var solid := 0.0
var lights := MultiMesh.new()
var dusk := MeshInstance3D.new()

func _ready() -> void:
	visible = false
	var box := AABB(Vector3(-1000, -100, -1000), Vector3(2000, 400, 2000))
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	dusk.mesh = q
	dusk.material_override = _paint(preload("res://shaders/dusk.gdshader"), 7)      # over the hearts and the pies of the ticket desks
	lights.transform_format = MultiMesh.TRANSFORM_3D
	lights.use_custom_data = true
	lights.use_colors = true      # the simpler OpenGL mode reads a missing colour as black
	lights.mesh = QuadMesh.new()
	var node := MultiMeshInstance3D.new()
	node.multimesh = lights
	node.material_override = _paint(preload("res://shaders/watch.gdshader"), 8)
	for n: GeometryInstance3D in [dusk, node]:
		n.custom_aabb = box
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _paint(s: Shader, order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	m.render_priority = order
	return m

## there = the city is on the screen, not the globe
func update(t: float, dt: float, people: People, there: bool) -> void:
	solid = move_toward(solid, 1.0 if on else 0.0, dt * FADE)
	visible = solid > 0 and there
	if not visible: return
	dusk.material_override.set_shader_parameter("solid", solid * DARK)
	var all := Game.tourism.all
	if lights.instance_count < all.size():
		lights.instance_count = all.size() + 64      # this empties it, but all of them are set below
		for i in lights.instance_count: lights.set_instance_color(i, Color.WHITE)
	var n := 0
	var beds := 0
	for who in all:
		var p: People.Person = who.body
		var at: Vector3
		var inside := true
		if p:
			inside = p.hidden
			at = Ground.on(p.pos if inside or not people.shapes.place.has(p) else Glide.pose(p.msg, t).origin) + Vector3.UP * 0.8 * p.size * Glide.SCALE
		elif who.state == "sleep" and Hotel.exists():      # side by side over the hotel, like the seeds of a sunflower
			var far := sqrt(beds) * SIZE * 2
			at = Ground.on(Vector3(Game.data.hotel.x + cos(beds * 2.4) * far, 2.0, Game.data.hotel.z + sin(beds * 2.4) * far))
			beds += 1
		else: continue
		lights.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * SIZE), at))
		lights.set_instance_custom_data(n, Color(solid, 1.0 if inside else 0.0, 0, 0))
		n += 1
	lights.visible_instance_count = n
