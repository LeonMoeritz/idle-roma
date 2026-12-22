class_name Sunlight extends Node
## Sun and shadows for the simpler OpenGL mode (web builds). There Godot would draw the whole city twice more for a light
## with shadows, in every frame. Instead two pictures are taken from the sun, and the shader looks up in them who stands in
## the light: one of everything that stands still, taken again only when the view or a building changes, and one of what
## moves (cars, people, trains), taken every frame.

const SIZE := 2048           # pixels along a side
const STILL := 2             # layers: what each picture shows. The camera sees neither
const MOVES := 4
const EVERY := 20.0          # seconds after which the still picture is taken again in any case
const REACH := 200.0         # nothing higher than this throws a shadow

static var used := false     # is this the mode that needs it?
var sun: DirectionalLight3D
var eye: Camera3D
var still := SubViewport.new()
var moving := SubViewport.new()
var on := true
var top := 0.0               # how high and how low the city goes
var low := -3.0
var held := Rect2()          # what the still picture shows, in metres as the sun sees it
var stale := true:
	set(v):
		stale = v
		if v: news += 1
var news := 0                # counts how often something in the city has changed
var pause := 1               # the shadows of what moves are taken in every n-th frame
var turn := 0
var told := [Vector3.ZERO, Color(), -1.0]   # what the shaders know about the sun
var place := []              # from where the camera looked last time
var age := 0.0
var twins := {}              # what throws a shadow -> its double, seen by the sun only
var flat := ShaderMaterial.new()
var flat_person := ShaderMaterial.new()
var flat_car := ShaderMaterial.new()

static func _static_init() -> void: used = RenderingServer.get_current_rendering_method() == "gl_compatibility"

## Things that move throw their shadow into the picture that is taken every frame.
static func moves(n: GeometryInstance3D) -> void: n.set_meta("moves", true)

func setup(light: DirectionalLight3D, camera: Camera3D) -> void:
	sun = light
	eye = camera
	if not used: return
	sun.visible = false
	eye.cull_mask &= ~(STILL | MOVES)
	flat.shader = preload("res://shaders/depth.gdshader")
	flat_person.shader = preload("res://shaders/depth_person.gdshader")
	flat_car.shader = preload("res://shaders/depth_car.gdshader")
	for v: SubViewport in [still, moving]:
		v.size = Vector2i(SIZE, SIZE)
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_DISABLED
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.cull_mask = STILL if v == still else MOVES
		c.near = 0.1
		v.add_child(c)
		add_child(v)
		c.current = true
	RenderingServer.global_shader_parameter_set("g_still", still.get_texture())
	RenderingServer.global_shader_parameter_set("g_moving", moving.get_texture())
	for n in get_parent().find_children("*", "GeometryInstance3D", true, false): _sort(n)
	get_tree().node_added.connect(_sort)

## Whatever throws a shadow gets a double that only the sun sees, with a shader that does nothing but tell the depth.
func _sort(n: Node) -> void:
	if not (n is MeshInstance3D or n is MultiMeshInstance3D) or twins.has(n) or n.has_meta("twin"): return
	if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return
	var t: GeometryInstance3D = MultiMeshInstance3D.new() if n is MultiMeshInstance3D else MeshInstance3D.new()
	if n is MultiMeshInstance3D: t.multimesh = n.multimesh
	else: t.mesh = n.mesh
	t.set_meta("twin", true)
	t.custom_aabb = n.custom_aabb
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader: Shader = n.material_override.shader if n.material_override is ShaderMaterial else null
	t.material_override = flat_person if shader == People.SHADER else flat_car if shader == Traffic.SHADER else flat
	t.layers = MOVES if n.has_meta("moves") else STILL
	twins[n] = t
	n.tree_exiting.connect(func(): twins.erase(n))
	n.add_child.call_deferred(t)
	if n.has_meta("moves"): return
	n.visibility_changed.connect(func(): stale = true)
	stale = true
	var box: AABB = n.global_transform * n.get_aabb()
	top = clampf(box.end.y, top, REACH)
	low = clampf(box.position.y, -30, low)

func update(dt: float) -> void:
	if not used: return
	if sun.global_basis.z != told[0] or sun.light_color != told[1] or sun.light_energy != told[2]:
		told = [sun.global_basis.z, sun.light_color, sun.light_energy]
		RenderingServer.global_shader_parameter_set("g_sun", sun.global_basis.z)
		var c := sun.light_color.srgb_to_linear() * sun.light_energy
		RenderingServer.global_shader_parameter_set("g_sun_color", Vector3(c.r, c.g, c.b))
		place = []
	turn += 1
	if on and (turn % pause == 0 or stale): moving.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not on:
		RenderingServer.global_shader_parameter_set("g_shadow", Vector4.ZERO)
		stale = true
		place = []
		return
	age += dt
	var here := [eye.global_transform, eye.size, eye.frustum_offset, eye.get_viewport().get_visible_rect().size, sun.directional_shadow_max_distance, top, low]
	if here == place and not stale and age <= EVERY: return
	place = here
	var far := sun.directional_shadow_max_distance
	var want := _seen(far)
	var side := maxf(want.size.x, want.size.y)
	if stale or age > EVERY or not held.encloses(want) or held.size.x > side * 1.7: _take(want, side)
	RenderingServer.global_shader_parameter_set("g_shadow", Vector4(SIZE, held.size.x / SIZE * 1.2, 0.05 / (2 * _depth()), far))

func _depth() -> float: return held.size.x * 1.5 + REACH

## The part of the city in the picture, up to where shadows end, as the sun sees it.
func _seen(far: float) -> Rect2:
	var b := sun.global_basis
	var s := eye.get_viewport().get_visible_rect().size
	var r := Rect2()
	for i in 4:
		var p := Vector2(s.x * (i % 2), s.y * (i / 2))
		var from := eye.project_ray_origin(p)
		var dir := eye.project_ray_normal(p)
		var end := far / maxf(0.01, dir.dot(-eye.global_basis.z))
		var a := 0.0
		if dir.y < -0.001:
			a = clampf((top - from.y) / dir.y, 0, end)
			end = minf(end, (low - from.y) / dir.y)
		for t: float in [a, end]:
			var q := from + dir * t
			var u := Vector2(q.dot(b.x), q.dot(b.y))
			r = Rect2(u, Vector2.ZERO) if i == 0 and t == a else r.expand(u)
	return r.grow(0.5)

## A new picture of what stands still, a little larger than needed, so that small steps of the camera do not call for another.
func _take(want: Rect2, side: float) -> void:
	for n in twins: if n is MeshInstance3D and twins[n].mesh != n.mesh: twins[n].mesh = n.mesh   # a building has grown
	if not held.encloses(want) or held.size.x > side * 1.7:
		side = pow(1.1, ceilf(log(side * 1.15) / log(1.1)))
		var step := side / SIZE      # whole pixels: the edges of the shadows stay where they are
		held = Rect2((want.get_center() / step).round() * step - Vector2.ONE * side / 2, Vector2.ONE * side)
	var b := sun.global_basis
	var mid := held.get_center()
	var at := b.x * mid.x + b.y * mid.y
	at -= b.z * at.y / b.z.y         # on the ground
	var d := _depth()
	var place := Transform3D(b, at + b.z * d)
	for v: SubViewport in [still, moving]:
		var c: Camera3D = v.get_child(0)
		c.global_transform = place
		c.size = held.size.x
		c.far = 2 * d
	var w := 1.0 / held.size.x
	var m := Basis(b.x * w, -b.y * w, -b.z / (2 * d)).transposed()   # its rows are x, y and how deep
	RenderingServer.global_shader_parameter_set("g_sun_map", Projection(Transform3D(m, Vector3(0.5, 0.5, 0.5) - m * at)))
	still.render_target_update_mode = SubViewport.UPDATE_ONCE
	moving.render_target_update_mode = SubViewport.UPDATE_ONCE
	stale = false
	age = 0.0
