class_name Ropeway extends MultiMeshInstance3D
## The cable car of Hong Kong: cabins at even distances on a rope that goes round (extras.ropeway, made by tools/ropeway.py).

const SPEED := 2.6
const APART := 13.0
var pts := PackedVector3Array()
var cum := PackedFloat32Array()
var length := 0.0
var gone := 0.0

func setup(material: Material) -> void:
	pts.clear()
	cum.clear()
	length = 0
	multimesh = null
	visible = false
	for p: Array in Game.data.extras.get("ropeway", []): pts.append(Vector3(p[0], p[1], p[2]))
	if pts.is_empty() or not Game.has_res("rope_cabin"): return
	pts.append(pts[0])
	var box := AABB(pts[0], Vector3.ZERO)
	for i in pts.size():
		if i > 0: length += pts[i].distance_to(pts[i - 1])
		cum.append(length)
		box = box.expand(pts[i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true               # the simpler OpenGL mode reads a missing colour as black
	mm.mesh = Game.res("rope_cabin")
	mm.instance_count = roundi(length / APART)
	for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)
	multimesh = mm
	material_override = material
	custom_aabb = box.grow(4)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # far above the trees, nobody would find it
	Sunlight.moves(self)
	update(0, true)

func update(dt: float, here: bool) -> void:
	visible = here and multimesh != null
	if not visible: return
	gone = fmod(gone + dt * SPEED, length)
	var n := multimesh.instance_count
	for i in n:
		var d := fmod(gone + i * length / n, length)
		var k := clampi(cum.bsearch(d, false) - 1, 0, pts.size() - 2)
		var way := pts[k + 1] - pts[k]
		var ry := atan2(way.x, way.z)
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ry), pts[k].lerp(pts[k + 1], (d - cum[k]) / maxf(0.001, cum[k + 1] - cum[k]))))
