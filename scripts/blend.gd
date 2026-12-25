class_name Blend extends Node
## Where two materials of the ground meet (street and pavement, sand and stone, rock and meadow) one goes over into the other, in small facets.
## The models only know their own side of such a line. So the bare ground is taken from above once, every spot in the plain colour of its model
## (BELOW in shaders/lowpoly.gdshaderinc), and shaders/blend.gdshader works out from that how the surroundings of each spot look on average and how much
## of them is something else. mingled() in lowpoly.gdshaderinc reads it: one look per pixel. Kerbs and markings stay as they are, they lie on top.
## Only for the simpler OpenGL mode (web builds), like scripts/sunlight.gd.

const BELOW := 256           # the layer of Plate's doubles that this camera sees
const SIZE := 2048           # pixels along the longer side
const TOP := 120.0
const REACH := 0.6           # metres on both sides of a line in which the two mingle

var plate: Plate
var ground := SubViewport.new()
var around := SubViewport.new()
var box := Rect2()
var had := -1
var step := 0
var with := ""               # Quality.defined when it was taken: the simple shaders of "low" leave this picture empty
var on := false             # not where the processor draws: it would take many seconds

func setup(p: Plate, b: Rect2, able: bool) -> void:
	plate = p
	box = b
	RenderingServer.global_shader_parameter_set("g_blend_box", Vector4.ZERO)
	on = able and Sunlight.used
	if not on: return
	var size := Vector2i(box.size / maxf(box.size.x, box.size.y) * SIZE)
	for v: SubViewport in [ground, around]:
		v.size = size
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		v.transparent_bg = true
		add_child(v)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.cull_mask = BELOW
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = box.size.y
	c.near = 0.1
	c.far = TOP + 20
	ground.add_child(c)
	c.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(box.get_center().x, TOP, box.get_center().y))
	c.current = true
	around.disable_3d = true
	var sheet := ColorRect.new()
	sheet.size = size
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = preload("res://shaders/blend.gdshader")
	sheet.material.set_shader_parameter("ground", ground.get_texture())
	sheet.material.set_shader_parameter("reach", REACH * size.x / box.size.x)
	around.add_child(sheet)
	RenderingServer.global_shader_parameter_set("g_blend", around.get_texture())

func done() -> bool: return not on or had >= 0 and step == 0

func update() -> void:
	if not on: return
	if step == 1:
		around.render_target_update_mode = SubViewport.UPDATE_ONCE
		step = 2
	elif step == 2:
		RenderingServer.global_shader_parameter_set("g_blend_box", Vector4(box.position.x, box.position.y, 1.0 / box.size.x, 1.0 / box.size.y))
		plate.place = []         # its pictures show the ground without this
		step = 0
	elif had < 0 or with != Quality.defined or had != plate.sunlight.news and plate.checked == plate.sunlight.news and plate.todo.is_empty():      # a sight has changed, and its double as well
		had = plate.sunlight.news
		with = Quality.defined
		ground.render_target_update_mode = SubViewport.UPDATE_ONCE
		step = 1
