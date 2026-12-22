class_name PeopleView extends RefCounted
## Shows everybody: one model for all, dressed by the shader. A few times a second the graphics card hears where each is
## going (see glide.gd). Also the ticket sales over the first in line.

const SHADER := preload("res://shaders/person.gdshader")
const HATS := ["#f7dfa6", "#ffffff", "#f3b35c", "#e8483f"]
const PACKS := ["#e8483f", "#3d8bea", "#36b08f", "#ffb52e", "#7a5238"]
const EXTRA_HAIR := ["#2a2a33", "#d8d3cf", "#2a2a33"]                                       # 7 Matteo, 8 VIP
const EXTRA_SHIRT := ["#d8372f", "#2f62c9", "#ffffff", "#ff8f2e", "#2a2a33", "#ffffff",     # 14 Matteo
	"#6f6c78", "#857a6e", "#4c586b", "#9a9288", "#5d6a5f", "#735a56"]                         # 16 to 21 the locals
const EXTRA_PANTS := ["#3a3f4a", "#26324a", "#e0343c", "#2f6f4f", "#2a2a33", "#f7cfa8"]     # 10 Matteo, 11 VIP

var people: People
var mm := MultiMesh.new()
var shapes: Glide
var pies := MultiMesh.new()  # the pie charts over whoever is being served
var facing := Basis()        # of the camera
var solid := 1.0             # fades away with the labels when the camera is far out

func _init(p: People) -> void: people = p

func setup(most: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = load("res://models/person.res")
	mm.instance_count = most
	for i in most: mm.set_instance_color(i, Color.WHITE)
	shapes = Glide.new(mm)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("shade", 0.0)
	var L: Dictionary = Game.data.look
	# after the visitors' own colours come those of Matteo and the VIP (see People.dress())
	for q in [["skin", L.SKIN], ["hair", L.HAIR + EXTRA_HAIR], ["shirt", L.SHIRT + EXTRA_SHIRT], ["pants", L.PANTS + EXTRA_PANTS], ["hats", HATS], ["packs", PACKS]]:
		var colors := PackedVector3Array()
		for c in q[1]:
			var k := Color(c).srgb_to_linear()
			colors.append(Vector3(k.r, k.g, k.b))
		m.set_shader_parameter(q[0], colors)
	node.material_override = m
	Sunlight.moves(node)
	people.add_child(node)

## Tell the graphics card where this person will be at the next turn.
func show(p: Person, t: float, dt: float) -> void:
	if p.calm and not p.moving and p.told and p.hop == 0 and not p.hidden and p.grow >= 1 and p.pos == p.was and p.want == p.aim:
		if p.eyed != Glide.looks_new:
			p.eyed = Glide.looks_new
			if not Glide.sees(p.pos): shapes.take(p)
			elif not shapes.place.has(p): shapes.put(p, p.msg, p.looks)
		return
	if p.want != INF: p.ry += angle_difference(p.ry, p.want) * minf(1, dt * 8)
	p.h = p.pos.y if absf(p.pos.y - p.h) > 1.2 else p.h + (p.pos.y - p.h) * minf(1, dt * 14)
	p.show = clampf(p.show + (-dt if p.hidden else dt) * 5, 0, 1)
	var size := p.size * clampf(p.grow, 0, 1) * p.show * 1.12
	var to := Vector3(p.pos.x, p.h + p.hop, p.pos.z)
	var x := p.msg
	var news := not p.told or x.basis.y != to or x.origin.y != size or absf(angle_difference(x.basis.z.y, p.ry)) > 0.01
	if news:
		var sec := clampf(dt, People.TURN, 0.25) * 1.2      # a little longer than it takes, so nobody ever stops in between
		if not p.told: p.msg = Glide.say(to, to, p.ry, p.ry, t, size, size, sec, p.own)
		else:
			var u := Glide.part(x, t)
			var yaw := lerpf(x.basis.z.x, x.basis.z.y, u)
			p.msg = Glide.say(x.basis.x.lerp(x.basis.y, u), to, yaw, yaw + angle_difference(yaw, p.ry), t, lerpf(x.origin.x, x.origin.y, u), size, sec, p.own)
		p.told = true
	p.calm = not news and p.show >= 1 and absf(p.pos.y - p.h) < 0.001 and (p.want == INF or absf(angle_difference(p.ry, p.want)) < 0.01)
	p.was = p.pos
	p.aim = p.want
	p.eyed = Glide.looks_new
	if (size > 0 or news) and Glide.sees(to):
		if news or not shapes.place.has(p): shapes.put(p, p.msg, p.looks)
	else: shapes.take(p)
	if p.robe and p not in people.dressed: people.dressed.append(p)

## Where this person can be seen right now, for things that are carried
func pose(p: Person, t: float) -> Transform3D:
	var x := Glide.pose(p.msg, t)
	var moves := p.moving and p.msg.basis.x.distance_to(p.msg.basis.y) * 1000 / p.msg.origin.z > 0.3
	var gait := t * (8.8 + 3.8 * p.own) + p.own * 40
	var size := x.basis.get_scale().x
	var up := absf(cos(gait)) * 0.07 if moves else sin(t * 2 + p.own * 40) * 0.012
	return Transform3D(x.basis * Basis(Vector3.BACK, sin(gait) * 0.05 if moves else 0.0), x.origin + Vector3.UP * (0.42 + up) * size)

func setup_tickets() -> void:
	pies.transform_format = MultiMesh.TRANSFORM_3D
	pies.use_custom_data = true
	pies.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.95, 0.95)
	pies.mesh = q
	pies.instance_count = people.places.size()
	for i in people.places.size(): pies.set_instance_color(i, Color.WHITE)
	pies.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = pies
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ticket.gdshader")
	m.render_priority = 5
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	people.add_child(node)

## The pie chart shows how far the sale is.
func draw_tickets(t: float) -> void:
	var n := 0
	for id in people.places:
		var part: float = Game.tourism.selling(id)
		if part < 0 or solid <= 0.01 or Game.tourism.spots[id].queue.is_empty(): continue
		var p: Person = Game.tourism.spots[id].queue[0].body
		if not p or not shapes.place.has(p): continue
		pies.set_instance_transform(n, Transform3D(facing, Glide.pose(p.msg, t).origin + Vector3(0, 2.15 * p.size + 0.25, 0)))
		pies.set_instance_custom_data(n, Color(part, solid, 0, 0))
		n += 1
	pies.visible_instance_count = n
