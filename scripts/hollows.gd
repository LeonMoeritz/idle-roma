class_name Hollows extends Node
## Soft shade where little of the sky gets to: at the foot of the houses, in narrow lanes, around chimneys and under trees.
## One picture from above tells how high everything is. From that a second one is worked out: how much of the sky each spot
## sees, and how high that spot lies. Every surface looks itself up in there (`hollow` in lowpoly.gdshaderinc), so all that
## is new in a city gets its shade without being told. Both pictures are taken only when a building has changed.
## Only for the simpler OpenGL mode (web builds), like scripts/sunlight.gd.

const SIZE := 2048           # pixels along the longer side
const ROUND := 40.0          # metres around the centre that belong to it
const TOP := 64.0            # nothing higher than this counts: the picture has 256 steps for it
const TOPS := 512            # the layer of Plate's doubles that the camera for the colours sees
const COLOURS := 1024        # pixels along the longer side of that picture
const WAIT := 0.4            # seconds without a change before it is taken again
const COOLDOWN := 1.0        # minimum gap between finished non-initial bakes

var sunlight: Sunlight
var above := SubViewport.new()
var shade := SubViewport.new()
var tops := SubViewport.new()   # the town from above in its own colours, for what water and wet streets mirror (shaders/finish.gdshaderinc)
var sheet := ColorRect.new()
var box := Rect2()
var seen := -1               # Sunlight.news the last time it was looked at ...
var had := -1                # ... and when it was taken
var calm := 0.0
var _cool := 0.0
var step := 0
var hurry := false          # nobody sees the city yet: take it again at once

func setup(s: Sunlight, geoms: Array = []) -> void:
	sunlight = s
	RenderingServer.global_shader_parameter_set("g_hollow_box", Vector4.ZERO)
	if not Sunlight.used: return
	var L: Dictionary = Game.data.lamps
	box = Rect2(L.x0, L.z0, L.w * L.S, L.h * L.S).grow(ROUND)
	var size := Vector2i(box.size / maxf(box.size.x, box.size.y) * SIZE)
	for v: SubViewport in [above, shade]:
		v.size = size
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		add_child(v)
	above.transparent_bg = true
	shade.transparent_bg = true      # its fourth channel is in use, too
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.cull_mask = Sunlight.STILL
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = box.size.y
	c.near = 0.1
	c.far = TOP + 20
	above.add_child(c)
	c.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(box.get_center().x, TOP, box.get_center().y))
	c.current = true
	tops.size = size * COLOURS / SIZE
	tops.positional_shadow_atlas_size = 0
	tops.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tops.gui_disable_input = true
	add_child(tops)
	var e := c.duplicate()
	e.cull_mask = TOPS
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("#4d7a3a")
	tops.add_child(e)
	e.global_transform = c.global_transform
	e.current = true
	RenderingServer.global_shader_parameter_set("g_tops", tops.get_texture())
	var flat := ShaderMaterial.new()
	flat.shader = preload("res://shaders/plate.gdshader")
	var nodes: Array = geoms if not geoms.is_empty() else get_parent().find_children("*", "GeometryInstance3D", true, false)
	for n in nodes:      # Plate has doubles of all that stands still, but trees sway
		if not (n.material_override is ShaderMaterial and n.material_override.shader in CameraRig.TREES): continue
		var t: GeometryInstance3D = MultiMeshInstance3D.new() if n is MultiMeshInstance3D else MeshInstance3D.new()
		if n is MultiMeshInstance3D: t.multimesh = n.multimesh
		else: t.mesh = n.mesh
		t.material_override = flat
		t.custom_aabb = n.custom_aabb
		t.layers = TOPS
		t.set_meta("twin", true)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(t)
	shade.disable_3d = true
	sheet.size = size
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = preload("res://shaders/hollows.gdshader")
	sheet.material.set_shader_parameter("above", above.get_texture())
	sheet.material.set_shader_parameter("top", TOP)
	sheet.material.set_shader_parameter("far", c.far)
	sheet.material.set_shader_parameter("metre", size.x / box.size.x)
	shade.add_child(sheet)
	RenderingServer.global_shader_parameter_set("g_hollow", shade.get_texture())

## Is there nothing left to be taken?
func done() -> bool: return not Sunlight.used or step == 0 and had == sunlight.news and not sunlight.stale and sunlight.next.is_empty()

func update(dt: float) -> void:
	if not Sunlight.used: return
	_cool = maxf(0.0, _cool - dt)
	if step == 1:
		shade.render_target_update_mode = SubViewport.UPDATE_ONCE
		step = 2
	elif step == 2:
		RenderingServer.global_shader_parameter_set("g_hollow_box", Vector4(box.position.x, box.position.y, 1.0 / box.size.x, 1.0 / box.size.y))
		if had >= 0:
			sunlight.news += 1      # whoever keeps pictures of the city needs new ones
			_cool = COOLDOWN
		had = sunlight.news
		seen = had
		step = 0
	if sunlight.stale or seen != sunlight.news:
		seen = sunlight.news
		calm = 0.0
	calm += dt
	if step == 0 and had != sunlight.news and (had < 0 or hurry or (calm > WAIT and _cool <= 0.0 and sunlight.next.is_empty())):
		above.render_target_update_mode = SubViewport.UPDATE_ONCE
		tops.render_target_update_mode = SubViewport.UPDATE_ONCE
		step = 1
