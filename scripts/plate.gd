class_name Plate extends Node
## While the camera stands still, the houses and streets need not be drawn anew for every frame. They are taken once, into
## three pictures of the size of the screen: how they look in the shadow, what the sun adds to that, and how far away
## everything is. From then on a single sheet shows them (BACKDROP in lowpoly.gdshaderinc). It knows the distances, so people
## and cars still pass behind the houses, and it works out the shadows of whatever moves and those of the clouds, as before.
## Trees, grass and water move and are always drawn. As soon as the camera moves, the real city is back in the same frame.
## Only for the simpler OpenGL mode (web builds), like scripts/sunlight.gd.

const DIM := 8               # layers: what each of the three cameras sees ...
const SUN := 16
const DEEP := 32
const TOWN := 64             # ... the real city ...
const LIVE := 128            # ... and what replaces it while the camera stands still
const WAIT := 4              # frames to stand still first; the shadows are up to date by then
const EVERY := 1.0           # seconds after which the pictures are taken again at night, when windows light up and go out
const STEP := 0.004          # as soon as the light has changed by this much (of the brightest it can be), too

static var on := true        # off to compare, and where _compare() finds something wrong
static var finest := false   # with the finest step too: a trial of the developer page, until somebody has seen it on real graphics cards
var eye: Camera3D
var sunlight: Sunlight
var pics: Array[SubViewport] = []
var sheet := MeshInstance3D.new()
var paint := ShaderMaterial.new()
var shown := false
var calm := 0
var place: Array = []:
	set(v):
		place = v
		if v.is_empty():
			_has_place = false
			_place_gen += 1
var _has_place := false
var _place_gen := 0
var _p_xform := Transform3D()
var _p_near := 0.0
var _p_far := 0.0
var _p_size := 0.0
var _p_frustum := Vector2.ZERO
var _p_vp_size := Vector2i.ZERO
var _p_q_step := -1
var _p_q_sharp := -1.0
var _p_msaa := -1
var _p_sun_on := false
var _p_sun_news := -1
var _p_sun_moved := -1
var _p_q_defined := ""
var light: Array[float] = []
var age := 0.0
const FADE := 1.7           # seconds in which the shadows go over to where they are after the sun has moved on
var turned := 0
var before: SubViewport      # what the sun added before its last step
var fade := 1.0
var due: Array[SubViewport] = []   # still to be taken, one in each frame
var town: Array[GeometryInstance3D] = []
var twins := {}              # a piece of the city -> its double, seen by the three cameras only
var live := {}               # a piece of the city -> the part of it that sways or ripples
var mats := {}               # material -> the one of the double
var close := {}            # the same for what stands right in front of the camera and dissolves there
var both := {}
var todo: Array[MeshInstance3D] = []
var checked := -1
const SPOTS := 1200          # so many pixels are compared ...
const WRONG := 0.12          # ... which differ if a colour is this far off ...
const MANY := 0.12           # ... and if so many do, it is not only what moves
var sure := {}               # what has been compared already: dry and wet, by day and by night, in each step of the quality

## Marks a piece of the city that stands still.
static func still(n: Node) -> void: n.set_meta("town", true)

static var _warmed_key := ""

func setup(camera: Camera3D, s: Sunlight, geoms: Array = []) -> void:
	eye = camera
	sunlight = s
	if not Sunlight.used: return
	var nodes: Array = geoms if not geoms.is_empty() else get_parent().find_children("*", "GeometryInstance3D", true, false)
	for n in nodes: if n.has_meta("town"): _add(n)
	eye.cull_mask &= ~(DIM | SUN | DEEP | LIVE | Blend.BELOW | Hollows.TOPS)
	paint.shader = preload("res://shaders/backdrop.gdshader")
	var q := QuadMesh.new()
	sheet.mesh = q
	sheet.material_override = paint
	sheet.layers = LIVE
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	add_child(sheet)
	_warm_up()

## Building a shader takes a phone up to a second. These are first needed in the middle of the game, so each is drawn once
## while the city is loading, on a tiny picture nobody sees.
func _warm_up() -> void:
	var scale := eye.get_viewport().scaling_3d_scale
	var key := "%s|%.3f" % [Quality.defined, scale]
	if _warmed_key == key: return
	_warmed_key = key
	var plates: Array[Shader] = [preload("res://shaders/plate.gdshader"), preload("res://shaders/plate_tinted.gdshader")]
	var a := _tiny(plates, 1.0)
	var b := _tiny([preload("res://shaders/backdrop.gdshader")], scale)   # Godot builds another one for a picture that is not sharp
	await RenderingServer.frame_post_draw
	a.queue_free()
	b.queue_free()

func _tiny(shaders: Array[Shader], scale: float) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(8, 8)
	v.scaling_3d_scale = scale
	v.own_world_3d = true
	v.positional_shadow_atlas_size = 0
	v.gui_disable_input = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Camera3D.new()
	v.add_child(c)
	for s in shaders:
		var many := MultiMeshInstance3D.new()   # and another one for many of the same
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.use_custom_data = true
		many.multimesh.mesh = QuadMesh.new()
		many.multimesh.instance_count = 1
		many.multimesh.set_instance_transform(0, Transform3D())   # it starts out as nothing but zeros, and is not drawn then
		var one := MeshInstance3D.new()
		one.mesh = many.multimesh.mesh
		for m: GeometryInstance3D in [one, many]:
			m.material_override = ShaderMaterial.new()
			m.material_override.shader = s
			m.position.z = -2
			m.set_meta("twin", true)
			v.add_child(m)
	add_child(v)
	c.current = true
	return v

func _add(n: GeometryInstance3D) -> void:
	var from: ShaderMaterial = n.material_override
	if not mats.has(from):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/plate_tinted.gdshader") if from.shader == preload("res://shaders/tinted.gdshader") else preload("res://shaders/plate.gdshader")
		if from == get_parent().land: m.set_shader_parameter("land", 1.0)
		mats[from] = m
		var c: ShaderMaterial = m.duplicate()
		c.set_shader_parameter("close_", 1.0)
		close[from] = c
	var t: GeometryInstance3D = MultiMeshInstance3D.new() if n is MultiMeshInstance3D else MeshInstance3D.new()
	if n is MultiMeshInstance3D: t.multimesh = n.multimesh
	else: t.mesh = n.mesh
	t.material_override = mats[from]
	both[n] = [t, from]
	t.custom_aabb = n.custom_aabb
	t.extra_cull_margin = n.extra_cull_margin
	t.layers = DIM | SUN | DEEP | Blend.BELOW | Hollows.TOPS
	t.set_meta("twin", true)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(t)
	n.layers = TOWN
	n.visibility_changed.connect(func():
		_has_place = false
		_place_gen += 1
	)
	town.append(n)
	twins[n] = t

func _make_pics() -> void:
	for k: int in [DIM, SUN, DEEP, SUN]:
		var v := SubViewport.new()
		v.positional_shadow_atlas_size = 0
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		var c := Camera3D.new()
		c.cull_mask = k
		if k != DIM:                 # where there is nothing: no sun, and as far away as can be
			c.environment = Environment.new()
			c.environment.background_mode = Environment.BG_COLOR
			c.environment.background_color = Color.BLACK if k == SUN else Color(1, 1, 0)
		v.add_child(c)
		add_child(v)
		c.current = true
		pics.append(v)
	before = pics.pop_back()
	paint.set_shader_parameter("dim_pic", pics[0].get_texture())
	paint.set_shader_parameter("sun_pic", pics[1].get_texture())
	paint.set_shader_parameter("deep_pic", pics[2].get_texture())

func _show(yes: bool) -> void:
	if yes == shown: return
	shown = yes
	eye.cull_mask = eye.cull_mask & ~TOWN | LIVE if yes else eye.cull_mask & ~LIVE | TOWN

func _copy_light(glow: Array) -> void:
	if light.size() != glow.size(): light.resize(glow.size())
	for i in glow.size(): light[i] = float(glow[i])

## busy = something in the city is growing right now
func update(dt: float, busy: bool, glow: Array) -> void:
	if not Sunlight.used: return
	var vp := eye.get_viewport()
	var xform := eye.global_transform
	var n_near := eye.near
	var n_far := eye.far
	var n_size := eye.size
	var n_frust := eye.frustum_offset
	var n_vp_size: Vector2i = vp.size
	var n_q_step := Quality.step
	var n_q_sharp := Quality.sharp
	var n_msaa: int = vp.msaa_3d
	var n_sun_on := sunlight.on
	var n_sun_news := sunlight.news
	var n_sun_moved := sunlight.moved
	var n_q_defined := Quality.defined
	var same: bool = (
		_has_place
		and xform == _p_xform
		and n_near == _p_near
		and n_far == _p_far
		and n_size == _p_size
		and n_frust == _p_frustum
		and n_vp_size == _p_vp_size
		and n_q_step == _p_q_step
		and n_q_sharp == _p_q_sharp
		and n_msaa == _p_msaa
		and n_sun_on == _p_sun_on
		and n_sun_news == _p_sun_news
		and n_sun_moved == _p_sun_moved
		and n_q_defined == _p_q_defined
	)
	if busy or not on or Quality.step == 0 and not finest or Weather.damp > 0.02 and Quality.step != Quality.LOW or not same:      # the finest step always shows the real city, and so does a wet one: on some graphics cards puddles and mirrored light were missing in the pictures
		_has_place = true
		_place_gen += 1
		_p_xform = xform
		_p_near = n_near
		_p_far = n_far
		_p_size = n_size
		_p_frustum = n_frust
		_p_vp_size = n_vp_size
		_p_q_step = n_q_step
		_p_q_sharp = n_q_sharp
		_p_msaa = n_msaa
		_p_sun_on = n_sun_on
		_p_sun_news = n_sun_news
		_p_sun_moved = n_sun_moved
		_p_q_defined = n_q_defined
		calm = 0
		due.clear()
		_show(false)
		return
	calm += 1
	age += dt
	if turned != sunlight.turned:
		turned = sunlight.turned
		if shown: _turn()
		elif not due.is_empty(): _take(true)
		return
	if calm < WAIT: return
	if not due.is_empty():
		due.pop_front().render_target_update_mode = SubViewport.UPDATE_ONCE
		if due.is_empty():
			if not sure.has(_like()) and (OS.has_feature("web") or OS.has_feature("mobile")): _compare()
			else: _show(true)
		return
	if fade < 1:
		fade = minf(1, fade + dt / FADE)
		paint.set_shader_parameter("fade", fade)
	if not shown:
		if not _ready_to_go(): return
		fade = 1.0
		paint.set_shader_parameter("fade", 1.0)
		_take(true)
		_copy_light(glow)
		return
	var other := glow.size() != light.size()
	if not other:
		for i in glow.size():
			if absf(float(glow[i]) - light[i]) > STEP:
				other = true
				break
	var is_night := not glow.is_empty() and float(glow[-1]) > 0.0
	if other or age > EVERY and is_night:
		_take(is_night)
		_copy_light(glow)

## Graphics cards differ, and one that mixes up the pictures shows a dark or a striped city as soon as the camera rests. So the first times the screen is
## read before and after the change. It takes a moment, but nobody moves the camera right then.
func _compare() -> void:
	sure[_like()] = true
	var tex := eye.get_viewport().get_texture()
	var where := _place_gen
	await RenderingServer.frame_post_draw
	var was := tex.get_image()
	if _place_gen != where: return
	_show(true)
	for i in 2: await RenderingServer.frame_post_draw
	if _place_gen != where or not shown: return
	var part := differ(was, tex.get_image())
	print("resting picture: %d %% differs" % roundi(part * 100))
	if part < MANY: return
	on = false
	push_warning("the resting picture of the city is wrong on this graphics card, it stays off: ", RenderingServer.get_video_adapter_name())

func _like() -> Array: return [Quality.step, Weather.damp > 0.2, Night.dark > 0.5]

## How much of two pictures differs: 0 to 1
static func differ(a: Image, b: Image) -> float:
	if a == null or b == null or a.is_empty() or a.get_size() != b.get_size(): return 0.0
	var n := 0
	for i in SPOTS:
		var p := Vector2i(int(fposmod(i * 0.754877666, 1.0) * a.get_width()), int(fposmod(i * 0.569840291, 1.0) * a.get_height()))
		var c := a.get_pixelv(p) - b.get_pixelv(p)
		if maxf(absf(c.r), maxf(absf(c.g), absf(c.b))) > WRONG: n += 1
	return float(n) / SPOTS

## The sun has moved on: the new shadows are taken into a second picture, and the first one fades into it.
func _turn() -> void:
	var v := before
	before = pics[1]
	pics[1] = v
	paint.set_shader_parameter("sun_pic", v.get_texture())
	paint.set_shader_parameter("sun_was", before.get_texture())
	fade = 0.0
	paint.set_shader_parameter("fade", 0.0)
	due.erase(before)
	due.append(v)
	if _set_up(v): due.append(v)

func ready_to_turn() -> bool: return shown and fade >= 1 and due.is_empty()

func _size() -> Vector2i:
	return Vector2i(Vector2(eye.get_viewport().size) * Quality.sharp)

func _take(all: bool) -> void:
	if pics.is_empty(): _make_pics()
	due.clear()
	age = 0.0
	for m: ShaderMaterial in mats:
		for its: ShaderMaterial in [mats[m], close[m]]:
			its.set_shader_parameter("flood", m.get_shader_parameter("flood"))
			its.set_shader_parameter("reach", eye.far)
	paint.set_shader_parameter("reach", eye.far)
	var anew := false          # new buffers: the first picture in them can come out black, so it is taken a second time before anybody sees it
	for v in pics:
		if v == pics[2] and not all: continue
		if _set_up(v): anew = true
		due.append(v)
	if anew: due.append_array(due.duplicate())

## The size and the camera of a picture as they are on the screen. true = it has new buffers
func _set_up(v: SubViewport) -> bool:
	var anew := false
	if v.size != _size():
		v.size = _size()
		anew = true
	var smooth := eye.get_viewport().msaa_3d if v != pics[2] else Viewport.MSAA_DISABLED   # distances cannot be blended
	if v.msaa_3d != smooth:
		v.msaa_3d = smooth
		anew = true
	var c: Camera3D = v.get_child(0)
	c.projection = eye.projection
	c.near = eye.near
	c.far = eye.far
	c.size = eye.size
	c.frustum_offset = eye.frustum_offset
	c.global_transform = eye.global_transform
	return anew

# ---- what sways ----
## Trees are not part of the city, but some of its pieces have grass, flags or water in them. A few of them in each frame.
func _ready_to_go() -> bool:
	if checked != sunlight.news:
		checked = sunlight.news
		todo.clear()
		for n in town:
			if n is MeshInstance3D and (twins[n].mesh != n.mesh or not live.has(n)): todo.append(n)
	var until := Time.get_ticks_usec() + 3000
	while not todo.is_empty() and Time.get_ticks_usec() < until:
		var n: MeshInstance3D = todo.pop_back()
		twins[n].mesh = n.mesh
		var m := LivePart.of(n.mesh)
		if not live.has(n): live[n] = null
		if m and not live[n]:
			var t := MeshInstance3D.new()
			t.material_override = n.material_override
			t.layers = LIVE
			t.set_meta("twin", true)
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(t)
			live[n] = t
		if live[n]: live[n].mesh = m
	return todo.is_empty()

## What dissolves in front of the camera (scripts/camera_rig.gd) does so in the pictures too, and nothing else does
func dissolves(n: GeometryInstance3D, yes: bool) -> void:
	var b: Array = both.get(n, [])
	if b.is_empty() or not is_instance_valid(b[0]): return
	var m: ShaderMaterial = (close if yes else mats)[b[1]]
	if b[0].material_override != m: b[0].material_override = m
