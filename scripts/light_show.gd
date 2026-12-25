class_name LightShow extends MultiMeshInstance3D
## Shanghai in the evening: beams of light from the roofs of the towers (extras.towers in data/shanghai.json), while CityRule.show() lasts.
## Every third one also turns slowly through any other night (custom.w).
## One strip each, moved by shaders/beam.gdshader alone: two triangles a beam, and nothing at all to do at other hours or in other cities.

const EACH := 1          # beams of a spotlight
const FADE := 0.4        # so quickly the show comes and goes, per second
var _level := 0.0
var allowed := true      # not before the project that puts them up

func setup() -> void:
	var list: Array = Game.data.extras.get("towers", []); _level = -1.0; visible = false
	if list.is_empty(): multimesh = null; return
	if material_override == null:
		material_override = ShaderMaterial.new(); material_override.shader = preload("res://shaders/beam.gdshader")
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	var strip := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = strip; mm.instance_count = list.size() * EACH
	for i in mm.instance_count:
		var q: Array = list[i / EACH]; var c := Color(q[3]).srgb_to_linear()
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(q[0], q[1], q[2]))); mm.set_instance_color(i, c)
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod((i % EACH) * 0.5 + (i / EACH) * 0.13, 1.0), 20.0 + 6.0 * fposmod(i * 0.37, 1.0), 1.0 if i % 3 == 0 else 0.0))
	multimesh = mm

func update(dt: float, here: bool) -> void:
	if multimesh == null: return
	here = here and allowed
	var aim := 1.0 if CityRule.show() else 0.0; _level = aim if _level < 0 else move_toward(_level, aim, dt * FADE); visible = here and (_level > 0.0 or Night.dark > 0.0)
	if visible: material_override.set_shader_parameter("level", _level)
