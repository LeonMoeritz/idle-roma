class_name Sunlight extends Node
## Sun and shadows for the simpler OpenGL mode (web builds). There Godot would draw the whole city twice more for a light
## with shadows, in every frame. Instead two pictures are taken from the sun, and the shader looks up in them who stands in
## the light: one of everything that stands still, taken again only when the view or a building changes, and one of what
## moves (cars, people, trains), taken every frame.
## The still one shows the whole city around the view, which is as much work as the picture on the screen. Taken in one go it made
## the game stutter whenever the camera travelled. So it is taken in four quarters, one per frame, a little before it is
## needed, and put together when all are there.

const SIZE := 2048           # pixels along a side
const STILL := 2             # layers: what each picture shows. The camera sees neither
const MOVES := 4
const EVERY := 20.0          # seconds after which the still picture is taken again in any case
const AHEAD := 8.0           # start on the next still picture when the view will have left the old one in so many frames
const REACH := 200.0         # nothing higher than this throws a shadow
const SHRINK := 1.35         # shrink oversized held shadow rect (> 1.15 * 1.1 = 1.265 to prevent oscillation)

static var COPY := CanvasItemMaterial.new()
static var used := false     # is this the mode that needs it?
var sun: DirectionalLight3D
var eye: Camera3D
var still := SubViewport.new()
var moving := SubViewport.new()
var parts: Array[SubViewport] = []   # the four quarters of the next still picture
var next := {}               # what the next one shows: rect, basis, at, depth; empty = none is under way
var step := 0                # how many of its quarters have been taken
var seen_was := Rect2()      # the view in the last frame, as the sun sees it
var pace: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]   # and how far its two corners move per frame
var on := true
var top := 0.0               # how high and how low the city goes
var low := -3.0
var held := Rect2()          # what the still picture shows, in metres as the sun sees it
var stale := true:
	set(v):
		if v and not stale: news += 1
		stale = v
var news := 0                # counts how often something in the city has changed
var _vis_state := {}         # caster -> last observed is_visible_in_tree()
var pause := 1               # the shadows of what moves are taken in every n-th frame
var turn := 0
var alone := false          # nothing that moves throws a shadow (pause = 0)
var _told_z := Vector3.ZERO
var _told_color := Color()
var _told_energy := -1.0
var _has_place := false
var _p_xform := Transform3D()
var _p_size := 0.0
var _p_frustum := Vector2.ZERO
var _p_vp_size := Vector2.ZERO
var _p_far := 0.0
var _p_top := 0.0
var _p_low := 0.0
var age := 0.0
var aim := Vector3.ZERO      # where the sun should stand by now (scripts/night.gd). It gets there with the next still picture
var calm := false            # the camera rests, and the last step has been faded over (scripts/plate.gd): time for another small one
var turned := 0              # counts these steps
var moved := 0               # counts how often the still picture shows another part of the city
var twins := {}              # what throws a shadow -> its double, seen by the sun only
var flat := ShaderMaterial.new()
var flat_trees := {}         # mesh of a tree -> the same shader, told where its crown begins
var flat_house := ShaderMaterial.new()
var flat_person := ShaderMaterial.new()
var flat_car := ShaderMaterial.new()
var flat_pet := ShaderMaterial.new()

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
	flat_house.shader = preload("res://shaders/depth_house.gdshader")
	flat_person.shader = preload("res://shaders/depth_person.gdshader")
	flat_pet.shader = preload("res://shaders/depth_pet.gdshader")
	flat_car.shader = preload("res://shaders/depth_car.gdshader")
	for v: SubViewport in [still, moving]:
		v.size = Vector2i(SIZE, SIZE)
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_DISABLED
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		add_child(v)
	_camera(moving, MOVES)
	still.disable_3d = true
	for i in 4:
		var v := SubViewport.new()
		v.size = Vector2i(SIZE, SIZE) / 2
		v.transparent_bg = true
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		still.add_child(v)         # so that it is taken before they are put together
		_camera(v, STILL)
		parts.append(v)
		var t := TextureRect.new()
		t.texture = v.get_texture()
		t.position = Vector2(i % 2, i / 2) * SIZE / 2
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.material = COPY
		still.add_child(t)
	RenderingServer.global_shader_parameter_set("g_still", still.get_texture())
	RenderingServer.global_shader_parameter_set("g_moving", moving.get_texture())
	if sun != null: Glide.set_sun(sun.global_basis.z.y)
	for n in get_parent().find_children("*", "GeometryInstance3D", true, false): _sort(n)
	get_tree().node_added.connect(_sort)

func _camera(v: SubViewport, layer: int) -> void:
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.cull_mask = layer
	c.near = 0.1
	v.add_child(c)
	c.current = true

## Whatever throws a shadow gets a double that only the sun sees, with a shader that does nothing but tell the depth.
func _sort(n: Node) -> void:
	if not (n is MeshInstance3D or n is MultiMeshInstance3D) or twins.has(n) or n.has_meta("twin"): return
	if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return
	var t: GeometryInstance3D = MultiMeshInstance3D.new() if n is MultiMeshInstance3D else MeshInstance3D.new()
	if n is MultiMeshInstance3D: t.multimesh = n.multimesh
	else: t.mesh = n.mesh
	t.set_meta("twin", true)
	t.custom_aabb = n.custom_aabb
	t.extra_cull_margin = n.extra_cull_margin
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader: Shader = n.material_override.shader if n.material_override is ShaderMaterial else null
	t.material_override = flat_person if shader == People.SHADER else flat_car if shader == Traffic.SHADER else flat_pet if shader == Scenes.SHADER else flat_house if shader == preload("res://shaders/tinted.gdshader") else _tree(n.multimesh.mesh) if n is MultiMeshInstance3D and shader == preload("res://shaders/tree.gdshader") else flat
	t.layers = MOVES if n.has_meta("moves") else STILL
	twins[n] = t
	n.tree_exiting.connect(func():
		twins.erase(n)
		_vis_state.erase(n))
	n.add_child.call_deferred(t)
	if n.has_meta("moves"): return
	_vis_state[n] = n.is_visible_in_tree()
	n.visibility_changed.connect(func():
		if not n.is_inside_tree(): return
		var vis_now := (n as Node3D).is_visible_in_tree()
		if _vis_state.get(n, not vis_now) == vis_now: return
		_vis_state[n] = vis_now
		if on and _has_place: stale = true)
	stale = true
	var box: AABB = n.global_transform * n.get_aabb()
	top = clampf(box.end.y, top, REACH)
	low = clampf(box.position.y, -30, low)

## How far the sun may be behind before the still picture is taken anew, in degrees. While the camera travels nothing can be faded over: rarely then.
## But the end of a tower's shadow jumps metres in such a step: smaller ones where there are towers.
func _patience() -> float: return 6.0 if Quality.lame else (0.8 if top > 60 else 2.5) if not calm else 0.7 if Quality.step < 2 else 1.4

func _behind() -> float: return rad_to_deg(aim.angle_to(sun.global_basis.z)) if aim != Vector3.ZERO else 0.0

func _aimed() -> Basis: return Basis.looking_at(-aim) if aim != Vector3.ZERO else sun.global_basis

## Seen from above a tree is as solid as a tower. For mirrored light (scripts/hollows.gd) the picture also tells where the crown begins:
## at the lowest corner far from the trunk, but for the earth around its foot.
func _tree(mesh: Mesh) -> ShaderMaterial:
	if flat_trees.has(mesh): return flat_trees[mesh]
	var m := ShaderMaterial.new()
	m.shader = flat.shader
	var box := mesh.get_aabb()
	var wide := minf(box.size.x, box.size.z) * 0.25
	var crown := box.end.y
	for i in mesh.get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if v.y > box.end.y * 0.12 and v.y < crown and Vector2(v.x, v.z).length() > wide: crown = v.y
	m.set_shader_parameter("crown_from", crown)
	flat_trees[mesh] = m
	return m

func update(dt: float) -> void:
	if not used:
		if _behind() > 0.1: sun.basis = _aimed()
		return
	if _behind() > 12 or held.size.x == 0 and _behind() > 0:      # a new city, or the moon for the sun: all at once
		sun.basis = _aimed()
		next = {}
		held = Rect2()
	_tell()
	turn += 1
	if (pause == 0) != alone:                                     # only what stands still throws a shadow: the other picture is emptied once and left alone
		alone = pause == 0
		(moving.get_child(0) as Camera3D).cull_mask = 0 if alone else MOVES
		moving.render_target_update_mode = SubViewport.UPDATE_ONCE
	if on and not alone and (turn % pause == 0 or stale): moving.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not on:
		RenderingServer.global_shader_parameter_set("g_shadow", Vector4.ZERO)
		stale = true
		_has_place = false
		next = {}
		held = Rect2()
		return
	age += dt
	var xform := eye.global_transform
	var sz := eye.size
	var frust := eye.frustum_offset
	var vp_size := eye.get_viewport().get_visible_rect().size
	var far := sun.directional_shadow_max_distance
	var same := (
		_has_place
		and xform == _p_xform
		and sz == _p_size
		and frust == _p_frustum
		and vp_size == _p_vp_size
		and far == _p_far
		and top == _p_top
		and low == _p_low
	)
	if same: pace.fill(Vector2.ZERO)
	var late := _behind() > _patience()
	if same and not stale and not late and age <= EVERY and next.is_empty(): return
	_has_place = true
	_p_xform = xform
	_p_size = sz
	_p_frustum = frust
	_p_vp_size = vp_size
	_p_far = far
	_p_top = top
	_p_low = low
	var want := _seen(far)
	var side := maxf(want.size.x, want.size.y)
	pace[0] = pace[0].lerp(want.position - seen_was.position, 0.5)
	pace[1] = pace[1].lerp(want.end - seen_was.end, 0.5)
	seen_was = want
	if not held.encloses(want):                                     # too late to take it bit by bit
		if next.is_empty() or next.basis != sun.global_basis or not next.rect.encloses(want): _begin(want, side)
		while step < 4: _quarter()
		_finish()
	elif not next.is_empty():
		if step < 4: _quarter()
		else: _finish()                                             # the last quarter was taken in the frame before
	elif late: _begin(_seen(far, _aimed()), 0, _aimed())
	elif stale or age > EVERY or held.size.x > side * SHRINK or not held.encloses(_soon(want)): _begin(want, side)
	RenderingServer.global_shader_parameter_set("g_shadow", Vector4(SIZE, held.size.x / SIZE * 1.5, 0.05 / (2 * _depth()), far))

func _tell() -> void:
	var bz := sun.global_basis.z
	var lc := sun.light_color
	var le := sun.light_energy
	if bz != _told_z or lc != _told_color or le != _told_energy:
		if bz != _told_z: Glide.set_sun(bz.y)
		_told_z = bz
		_told_color = lc
		_told_energy = le
		RenderingServer.global_shader_parameter_set("g_sun", bz)
		var c := lc.srgb_to_linear() * le
		RenderingServer.global_shader_parameter_set("g_sun_color", Vector3(c.r, c.g, c.b))
		_has_place = false

func _depth(side := held.size.x) -> float: return side * 1.5 + REACH

## The part of the city in the picture, up to where shadows end, as the sun sees it.
func _seen(far: float, b := sun.global_basis) -> Rect2:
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

## The next picture of what stands still, a little larger than needed, so that small steps of the camera do not call for another.
func _begin(want: Rect2, side: float, b := sun.global_basis) -> void:
	for n in twins: if n is MeshInstance3D and twins[n].mesh != n.mesh: twins[n].mesh = n.mesh   # a building has grown
	var r := held
	var turns := b != sun.global_basis
	if turns: side = maxf(want.size.x, want.size.y)
	if turns or held.size.x > side * SHRINK or not held.encloses(_soon(want)):
		side = pow(1.1, ceilf(log(side * 1.15) / log(1.1)))
		var pixel := side / SIZE     # whole pixels: the edges of the shadows stay where they are
		var room := (Vector2.ONE * side - want.size) * 0.45
		var mid := want.get_center() + ((pace[0] + pace[1]) * 30).clamp(-room, room)   # more room where the camera is heading
		r = Rect2((mid / pixel).round() * pixel - Vector2.ONE * side / 2, Vector2.ONE * side)
	var mid := r.get_center()
	var at := b.x * mid.x + b.y * mid.y
	at -= b.z * at.y / b.z.y         # on the ground
	next = {"rect": r, "basis": b, "at": at, "news": stale}
	step = 0
	stale = false
	age = 0.0

func _soon(want: Rect2) -> Rect2: return want.expand(want.position + pace[0] * AHEAD).expand(want.end + pace[1] * AHEAD)

func _aim(v: SubViewport, shift: Vector2, side: float, d: float) -> void:
	var c: Camera3D = v.get_child(0)
	var b: Basis = next.basis
	c.global_transform = Transform3D(b, next.at + b.x * shift.x + b.y * shift.y + b.z * d)
	c.size = side
	c.far = 2 * d

func _quarter() -> void:
	var side: float = next.rect.size.x
	_aim(parts[step], Vector2(step % 2 - 0.5, 0.5 - step / 2) * side / 2, side / 2, _depth(side))
	parts[step].render_target_update_mode = SubViewport.UPDATE_ONCE
	step += 1

func _finish() -> void:
	if next.basis != sun.global_basis:
		sun.basis = next.basis
		_tell()
		turned += 1
	elif held != next.rect: moved += 1
	held = next.rect
	var d := _depth()
	_aim(moving, Vector2.ZERO, held.size.x, d)
	var b: Basis = next.basis
	var w := 1.0 / held.size.x
	var m := Basis(b.x * w, -b.y * w, -b.z / (2 * d)).transposed()   # its rows are x, y and how deep
	RenderingServer.global_shader_parameter_set("g_sun_map", Projection(Transform3D(m, Vector3(0.5, 0.5, 0.5) - m * next.at)))
	still.render_target_update_mode = SubViewport.UPDATE_ONCE
	moving.render_target_update_mode = SubViewport.UPDATE_ONCE
	if next.news: news += 1          # whoever keeps pictures of the city needs new ones, now with the right shadows
	next = {}
