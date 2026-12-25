class_name Afar extends MeshInstance3D
## The far end of the town goes soft when the camera lies flat and close: what is near stands out. Only in the fine steps of quality.gd;
## elsewhere the haze alone does it. Off, it costs nothing.

const NEAREST := 70.0          # a camera further off than this looks at the whole town: all of it is sharp

func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://shaders/afar.gdshader")
	material_override.render_priority = -100
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	visible = false

func update(eye: Camera3D, dist: float, fine: bool) -> void:
	visible = fine and dist < NEAREST and Firmament.in_sight(eye)
	if not visible: return
	material_override.set_shader_parameter("from", dist * 1.5 + 14)
	material_override.set_shader_parameter("to", dist * 2.6 + 70)
	material_override.set_shader_parameter("most", 1.7 * (1 - smoothstep(NEAREST * 0.7, NEAREST, dist)))
