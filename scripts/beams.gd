class_name Beams extends Node
## Sunbeams, and the light in the mist: how much of the way from the eye down through the air lies in the sun. To work that out for every
## pixel of the city, and again for each house behind the first, cost more than everything else on the screen. The air has no fine edges, so it is done
## once, in a small picture (shaders/beams.gdshader), that knows it for four heights above the ground. The shaders of the city only look it up
## (finish.gdshaderinc). It is taken anew when the camera moves, and now and then while it rests, for the beams drift slowly.

const HIGH := 200            # rows of the picture
const REST := 6              # frames between two pictures while nothing moves

var eye: Camera3D
var pic := SubViewport.new()
var paint := ShaderMaterial.new()
var place := []
var wait := 0

func setup(camera: Camera3D) -> void:
	eye = camera
	if not Sunlight.used: return
	pic.disable_3d = true
	pic.transparent_bg = true
	pic.gui_disable_input = true
	pic.render_target_update_mode = SubViewport.UPDATE_DISABLED
	paint.shader = preload("res://shaders/beams.gdshader")
	var sheet := ColorRect.new()
	sheet.material = paint
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.add_child(sheet)
	add_child(pic)
	RenderingServer.global_shader_parameter_set("g_beams", pic.get_texture())

func update() -> void:
	if not Sunlight.used or not Look.shafts or Quality.STEPS[Quality.step][2]: return
	var screen := eye.get_viewport().get_visible_rect().size
	var here := [eye.global_transform, eye.size, eye.frustum_offset, screen]
	wait -= 1
	if here == place and wait > 0: return
	place = here
	wait = REST
	var wide := clampi(roundi(HIGH * screen.x / screen.y), 64, 512)
	if pic.size != Vector2i(wide * 2, HIGH): pic.size = Vector2i(wide * 2, HIGH)      # left: the beams, right: the light in the mist
	# the corner at the top left, and the ways along the picture and down, all at the near plane
	var b := eye.global_basis
	var tall := eye.size
	var side := tall * screen.x / screen.y
	paint.set_shader_parameter("eye", eye.global_position)
	paint.set_shader_parameter("corner", -b.z * eye.near + b.x * (eye.frustum_offset.x - side / 2) + b.y * (eye.frustum_offset.y + tall / 2))
	paint.set_shader_parameter("right", b.x * side)
	paint.set_shader_parameter("down", -b.y * tall)
	pic.render_target_update_mode = SubViewport.UPDATE_ONCE
