class_name Watch extends Node3D
## Shows the player where the tourists are: the city goes dark, and each of them shines with a golden outline. Behind a house the outline
## is filled, so they are seen through it. Whoever is inside a sight or a bus is not drawn, and locals stay dark.
## Switched on and off with the button `watch` (ui.gd). Costs nothing while it is off.

const DARK := 0.55           # so dark the city gets
const FADE := 4.0            # 1 / seconds

var on := false
var solid := 0.0
var bodies := MultiMesh.new()
var shapes: Glide            # the same messages as in people.gd, of the tourists alone
var paints: Array[ShaderMaterial] = []
var _last_solid := -1.0

## clothes = the material of all people
func setup(clothes: ShaderMaterial, most: int) -> void:
	visible = false
	_last_solid = -1.0
	var dusk := MeshInstance3D.new()
	dusk.mesh = QuadMesh.new()
	dusk.mesh.size = Vector2(2, 2)
	bodies.transform_format = MultiMesh.TRANSFORM_3D
	bodies.use_custom_data = true
	bodies.use_colors = true      # the simpler OpenGL mode reads a missing colour as black
	bodies.mesh = load("res://models/person.res")
	Far.add(bodies, "res://models/person.res")
	bodies.instance_count = most
	for i in most: bodies.set_instance_color(i, Color.WHITE)
	shapes = Glide.new(bodies)
	var nodes: Array[GeometryInstance3D] = [dusk]
	for i in 2:
		nodes.append(MultiMeshInstance3D.new())
		nodes[-1].multimesh = bodies
	var shaders: Array[Shader] = [preload("res://shaders/dusk.gdshader"), preload("res://shaders/watch.gdshader"), preload("res://shaders/shine.gdshader")]
	for i in 3:
		var m := ShaderMaterial.new() if i < 2 else clothes.duplicate() as ShaderMaterial
		m.shader = shaders[i]
		m.render_priority = 7 + i      # over the hearts and the pies of the ticket desks, one after the other
		paints.append(m)
		nodes[i].material_override = m
		nodes[i].custom_aabb = AABB(Vector3(-1000, -100, -1000), Vector3(2000, 400, 2000))
		nodes[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodes[i])

## there = the city is on the screen, not the globe
func update(dt: float, people: People, there: bool) -> void:
	solid = move_toward(solid, 1.0 if on else 0.0, dt * FADE)
	var was := visible
	visible = solid > 0 and there
	if not visible:
		if was:
			shapes.clear()
			_last_solid = -1.0
		return
	if solid != _last_solid:
		_last_solid = solid
		paints[0].set_shader_parameter("solid", solid * DARK)
		paints[1].set_shader_parameter("solid", solid)
		paints[2].set_shader_parameter("solid", solid)
	var i := shapes.who.size() - 1
	while i >= 0:
		var p: People.Person = shapes.who[i]
		if not p.trip or not people.shapes.place.has(p): shapes.take(p)
		i -= 1
	for t in Game.tourism.all:
		var p: People.Person = t.body
		if not p or not people.shapes.place.has(p): continue
		var n: int = shapes.place.get(p, -1)
		if n < 0 or shapes.at[n] != p.msg or shapes.looks[n] != p.looks: shapes.put(p, p.msg, p.looks)
