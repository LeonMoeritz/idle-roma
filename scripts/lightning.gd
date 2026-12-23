class_name Lightning extends Node3D
## A flash of lightning: a jagged bolt into the highest ground nearby, the whole picture lights up, and the thunder follows
## a moment later. When there is one is up to weather.gd.

signal thunder
const LASTS := 0.55          # seconds a bolt can be seen
const BRIGHT := 0.3          # how much light it adds to the picture: gentle, and never more than two flickers in a row
var age := LASTS
var rolls := -1.0            # seconds until the thunder is heard, below 0 = none is on its way
var held := false            # for pictures: it stays at its brightest
var bolt := MeshInstance3D.new()
var layer := CanvasLayer.new()
var glare := ColorRect.new()

func _init() -> void:
	bolt.mesh = ArrayMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#f4f0ff")
	bolt.material_override = glow
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.visible = false
	add_child(bolt)
	layer.layer = 0              # over the city, under the menus
	layer.visible = false
	add_child(layer)
	glare.set_anchors_preset(Control.PRESET_FULL_RECT)
	glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glare.material = add
	layer.add_child(glare)

## Somewhere around the middle of the picture, or a little behind it
func strike(focus: Vector3, dist: float, eye: Basis) -> void:
	var side := Vector3(eye.x.x, 0, eye.x.z).normalized()
	var away := Vector3(side.z, 0, -side.x)
	var at := Vector3(0, -INF, 0)
	for i in 6:
		var p := focus + side * dist * randf_range(-0.22, 0.22) + away * dist * randf_range(-0.05, 0.2)
		p.y = Relief.rise(p.x, p.z)
		if p.y > at.y: at = p
	_draw_bolt(at, side, dist)
	age = 0.0
	rolls = randf_range(0.4, 2.2)

func _draw_bolt(at: Vector3, side: Vector3, dist: float) -> void:
	var tri := PackedVector3Array()
	var way: Array[Vector3] = [at]
	var step := dist * 0.05
	for i in 16: way.append(way[-1] + Vector3.UP * step + side * step * randf_range(-0.75, 0.75))
	_ribbon(tri, way, side, dist * 0.0012, dist * 0.004)
	for k: int in [5, 9]:        # two branches that end in the air
		var twig: Array[Vector3] = [way[k]]
		var to := -1.0 if randf() < 0.5 else 1.0
		for i in 4: twig.append(twig[-1] + Vector3.DOWN * step * 0.6 + side * step * to * randf_range(0.2, 1.0))
		_ribbon(tri, twig, side, dist * 0.0018, dist * 0.0005)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = tri
	bolt.mesh.clear_surfaces()
	bolt.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## Seen from both sides
func _ribbon(tri: PackedVector3Array, way: Array[Vector3], side: Vector3, from: float, to: float) -> void:
	for i in way.size() - 1:
		var u := side * lerpf(from, to, float(i) / way.size())
		var v := side * lerpf(from, to, float(i + 1) / way.size())
		var a := way[i]
		var b := way[i + 1]
		tri.append_array([a - u, a + u, b + v, a - u, b + v, b - v, a - u, b + v, a + u, a - u, b - v, b + v])

func tick(dt: float) -> void:
	if not held: age += dt
	if rolls >= 0:
		rolls -= dt
		if rolls < 0: thunder.emit()

func update(on: bool) -> void:
	var light := 0.0
	if on and age < LASTS: light = maxf(exp(-age * 9), 0.7 * exp(-(age - 0.2) * 9) if age > 0.2 else 0.0)
	bolt.visible = light > 0.12
	layer.visible = light > 0.01
	glare.color = Color(0.86, 0.88, 1.0, light * BRIGHT)
