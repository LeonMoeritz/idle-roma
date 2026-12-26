class_name Night extends Node3D
## Day and night: sun, sky light and haze follow the clock. After dark the lamps shine through a light map,
## a picture of the town seen from above that every surface looks up.

const POWER := [0.0, 0.2, 0.29, 0.37, 0.44, 0.52]
var sun: DirectionalLight3D
var env: Environment
var night := 0.0
static var dark := 0.0      # how dark it is: 0 = day, 1 = night
var now := []                # the light in numbers, for plate.gd: the last one says whether windows are lit
var _last_up := Vector3(INF, INF, INF)
var _last_down := Vector3(INF, INF, INF)
var _last_haze := Vector3(INF, INF, INF)
var _last_night := -1.0
var _last_win := -1.0
var aim := Vector3.UP         # where sun or moon stand now; scripts/sunlight.gd follows in small steps
var power := Vector3.ONE     # how strong the sun is, compared with the light in the shadow
var base: Image
var img: Image
var tex: ImageTexture
var patches := {}
var moved := Vector2i.ZERO      # where the middle of the town lies in the picture of the light
const HALO_TILE := 64.0
var halos := Node3D.new()
var _halo_mesh := QuadMesh.new()
var _halo_mat := ShaderMaterial.new()
var _halo_tiles: Dictionary[Vector2i, MultiMeshInstance3D] = {}
var more: Array = []                 # glows of what a player has put up (scripts/decor_rome.gd), as in Game.data.halos

func setup(s: DirectionalLight3D, e: Environment) -> void:
	sun = s; env = e
	var L: Dictionary = Game.data.lamps
	var wide: Array = L.get("wide", [L.x0, L.z0, 0, 0])      # with the streets around the middle (tools/wide_lamps.gd)
	moved = Vector2i(int(wide[2]), int(wide[3]))
	base = Game.res("lamps_wide" if L.has("wide") else "lamps"); img = base.duplicate(); tex = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_set("g_lamps", tex)
	RenderingServer.global_shader_parameter_set("g_box", Vector4(wide[0], wide[1], 1.0 / (base.get_width() * L.S), 1.0 / (base.get_height() * L.S)))
	_halo_mat.shader = preload("res://shaders/halo.gdshader")
	halos.visible = night > 0.02
	add_child(halos)

## Work out the light again after attractions have changed: looks = { id: stage }
## Only the patches of the light map that really change are added up again: that is slow, pixel by pixel.
func refresh(looks: Dictionary, mats: Dictionary, cafes := false, transit := {}, dark := {}, layers := []) -> void:
	var list: Array = Game.data.halos + more; var rects: Array[Rect2i] = []
	if cafes:   # tables under fairy lights, once the cafe project is built
		_swap("_cafes", Game.data.cafes.patch, "lamps_cafes", rects); list.append_array(Game.data.cafes.halos)
	else: _swap("_cafes", [], "", rects)
	for id: String in Game.data.get("layers", {}):       # what the projects of the streets light up
		if id not in layers: _swap("_" + id, [], "", rects); continue
		_swap("_" + id, Game.data.layers[id].patch, "lamps_" + id, rects); list.append_array(Game.data.layers[id].halos)
	if Game.data.has("park"): _swap("_park", Game.data.park.patch, "lamps_park", rects); list.append_array(Game.data.park.halos)
	else: _swap("_park", [], "", rects)
	for id in looks:
		var s: int = looks[id]; var st: Dictionary = Game.site(id).stages[s]; var m: ShaderMaterial = mats[id]
		if s == 0 or dark.get(id, false): m.set_shader_parameter("flood", Vector4(0, 0, 0, 1)); _swap(id, [], "", rects); continue
		var c: Color = Color(Game.site(id).glow).srgb_to_linear() * float(POWER[s]); m.set_shader_parameter("flood", Vector4(c.r, c.g, c.b, maxf(5.0, st.h * 0.55)))
		_swap(id, st.patch, "lamps_%s_%d" % [id, s], rects); list.append_array(st.halos)
	for t in Game.data.get("transit", []):   # the lamps of the station and the airport
		if not transit.has(t.id): continue
		var s: int = transit[t.id] + 1; var k: Dictionary = t.looks[s]
		if k.halos.is_empty(): _swap(t.id, [], "", rects); continue
		_swap(t.id, k.patch, "lamps_%s_%d" % [t.id, s], rects); list.append_array(k.halos)
	var done: Array[Rect2i] = []
	for r in rects:
		if done.has(r): continue
		done.append(r)
		var over := []   # only the patches that reach into this rectangle
		for id in patches:
			if patches[id].r.intersects(r): over.append(patches[id])
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := base.get_pixel(x, y); var p := Vector2i(x, y)
				for q in over:
					if q.r.has_point(p): c += q.img.get_pixelv(p - q.r.position)
				img.set_pixel(x, y, Color(minf(c.r, 2), minf(c.g, 2), minf(c.b, 2)))
	tex.update(img)
	var cells: Dictionary = {}
	for h: Array in list:
		var pos := Relief.up(Vector3(h[0], h[1], h[2]))
		var key := Vector2i(floori(pos.x / HALO_TILE), floori(pos.z / HALO_TILE))
		if not cells.has(key): cells[key] = []
		cells[key].append([pos, h])
	var stale_keys: Array[Vector2i] = []
	for key: Vector2i in _halo_tiles:
		if not cells.has(key): stale_keys.append(key)
	for key: Vector2i in stale_keys:
		var old_node: MultiMeshInstance3D = _halo_tiles[key]
		halos.remove_child(old_node)
		old_node.queue_free()
		_halo_tiles.erase(key)
	for key: Vector2i in cells:
		var entries: Array = cells[key]
		var node: MultiMeshInstance3D = _halo_tiles.get(key)
		if node == null:
			node = MultiMeshInstance3D.new()
			var new_mm := MultiMesh.new()
			new_mm.transform_format = MultiMesh.TRANSFORM_3D
			new_mm.use_custom_data = true
			new_mm.use_colors = true
			new_mm.mesh = _halo_mesh
			node.multimesh = new_mm
			node.material_override = _halo_mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halos.add_child(node)
			_halo_tiles[key] = node
		var mm: MultiMesh = node.multimesh
		mm.instance_count = entries.size()
		var box := AABB()
		for i in entries.size():
			var pos: Vector3 = entries[i][0]
			var h: Array = entries[i][1]
			var w := float(h[6])
			var firefly := w < 0.68
			var r := w * 0.5 + (1.15 if firefly else 0.0)
			var gy := Ground.at(pos.x, pos.z)
			var y_dn := r + maxf(0.0, -gy) + (0.45 if firefly else 0.0)
			var y_up := r + maxf(0.0, gy) + (0.5 if firefly else 0.1)
			var pt_box := AABB(pos - Vector3(r, y_dn, r), Vector3(r * 2.0, y_dn + y_up, r * 2.0))
			box = pt_box if i == 0 else box.merge(pt_box)
			mm.set_instance_transform(i, Transform3D(Basis(), pos))
			mm.set_instance_custom_data(i, Color(h[3], h[4], h[5], w))
			mm.set_instance_color(i, Color.WHITE)
		node.custom_aabb = box

## Put the light patch `name` (empty = none) at `at` for `id`; the rectangles whose light changes go into `rects`.
func _swap(id: String, at: Array, name: String, rects: Array[Rect2i]) -> void:
	var old = patches.get(id)
	if old and old.name == name: return   # the same light as before: nothing to add up again
	if old: rects.append(old.r); patches.erase(id)
	if name == "": return
	var light: Image = Game.res(name)
	# The size is that of the picture: a release build reads past its end without a word, and that is coloured squares all over the street.
	var r := Rect2i(Vector2i(int(at[0]), int(at[1])) + moved, light.get_size())
	if r.size != Vector2i(int(at[2]), int(at[3])): push_error("lamp light %s does not fit: %s in the data, %s in the picture" % [name, at, r.size])
	patches[id] = {"r": r, "img": light, "name": name}; rects.append(r)

func _mix(a: Array, b: Array, t: float) -> Color: return Color(a[0], a[1], a[2]).lerp(Color(b[0], b[1], b[2]), t)
func _vec(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)

# ---- the way of the sun ----
const RISE := 5.3            # hours at which sun and moon change places. Hardly anything throws a shadow then
const SET := 20.3
const WIDE := 82.0           # degrees from due south, at sunrise and at sunset
const LOW := 23.0            # how high it stands then
const LOW_IN := {"shanghai": 48.0}      # among towers, or the shadow of one lies over half of the town for a while ...
const WIDE_IN := {"shanghai": 28.0}     # ... and sweeps over whole streets within seconds: a day lasts twelve minutes
const MOON := 48.0           # the moon goes a shorter way, as far to either side of south, and stays high

## Where the light comes from at hour h. South is +z, the sun rises over +x. `usual` = the light of this city's data: at noon it stands a little higher than that.
static func way(h: float, usual: Vector3) -> Vector3:
	var low: float = LOW_IN.get(Game.city, LOW)
	var wide: float = WIDE_IN.get(Game.city, WIDE)
	var up := low
	var side := 0.0
	var high := rad_to_deg(asin(usual.normalized().y)) + 6
	if h > RISE and h < SET:
		var t := (h - RISE) / (SET - RISE)
		side = lerpf(wide, -wide, t)
		up = lerpf(low, high, pow(sin(t * PI), 0.85))
	else:
		var t := fposmod(h - SET, 24) / (24 - SET + RISE)
		var moon := minf(MOON, wide)
		side = lerpf(moon, -moon, t)
		up = lerpf(high if Game.city in LOW_IN else high - 14, high, sin(t * PI))
	return Vector3(sin(deg_to_rad(side)) * cos(deg_to_rad(up)), sin(deg_to_rad(up)), cos(deg_to_rad(side)) * cos(deg_to_rad(up)))

func update(h := Game.hour(), fixed := false) -> void:
	var u_: Array = Game.data.get("sun", [-0.62, 0.82, 0.6])
	var usual := Vector3(u_[0], u_[1], u_[2]).normalized()
	aim = usual if fixed else way(h, usual)
	var sky: Array = Game.data.sky; var i := 0
	while sky[i + 1].h <= h and i < sky.size() - 2: i += 1
	var a: Dictionary = sky[i]; var b: Dictionary = sky[i + 1]; var u: float = (h - a.h) / (b.h - a.h); var t := u * u * (3 - 2 * u)
	sun.light_color = _mix(a.sun, b.sun, t).linear_to_srgb(); sun.light_energy = lerpf(a.p, b.p, t) / PI
	var gone := 0.0 if fixed else 1 - minf(smoothstep(0.0, 0.7, absf(h - RISE)), smoothstep(0.0, 0.7, absf(h - SET)))      # between sun and moon there is only the sky
	sun.light_energy *= sqrt(usual.y / maxf(aim.y, 0.2)) * (1 - gone)       # a low sun lights the streets less: they stay about as bright as the walls get brighter
	var q := lerpf(a.q, b.q, t) * (1 + 0.12 * gone); night = lerpf(a.n, b.n, t)
	var d: Array = Game.data.haze; var haze := Color(d[0], d[1], d[2]).lerp(_mix(a.haze, b.haze, t), lerpf(a.m, b.m, t))
	var up := _vec(_mix(a.up, b.up, t)) * q
	var down := _vec(_mix(a.down, b.down, t)) * q
	if Weather.gloom > 0:        # under thick clouds there is hardly any sun, and all the light is grey
		var g := Weather.gloom
		var bright := up.dot(Vector3(0.3, 0.5, 0.2))
		sun.light_energy *= 1 - 0.86 * g
		bright *= 1 - 0.3 * Weather.storm      # and darker still in a thunderstorm
		up = up.lerp(Vector3(0.93, 1.0, 1.13) * bright * 1.12, 0.75 * g)
		down = down.lerp(Vector3(0.95, 1.0, 1.06) * bright * 0.62, 0.75 * g)
		haze = haze.lerp(Color(0.52, 0.59, 0.66) * haze.get_luminance(), 0.8 * g)
	if up != _last_up:
		_last_up = up
		RenderingServer.global_shader_parameter_set("g_up", up)
	if down != _last_down:
		_last_down = down
		RenderingServer.global_shader_parameter_set("g_down", down)
	var hv := _vec(haze)
	if hv != _last_haze:
		_last_haze = hv
		RenderingServer.global_shader_parameter_set("g_haze", hv)
	var bg := haze.linear_to_srgb()
	if env.background_color != bg: env.background_color = bg
	if night != _last_night:
		_last_night = night
		RenderingServer.global_shader_parameter_set("g_night", night)
		halos.visible = night > 0.02
	dark = night
	var w: Array = Game.data.windows; i = 0
	while i < w.size() - 2 and w[i + 1][0] <= h: i += 1
	var win := lerpf(w[i][1], w[i + 1][1], (h - w[i][0]) / (w[i + 1][0] - w[i][0]))
	if win != _last_win:
		_last_win = win
		RenderingServer.global_shader_parameter_set("g_win", win)
	var s := _vec(sun.light_color.srgb_to_linear()) * sun.light_energy
	power = s * 0.25 * 0.75 / down.lerp(up, 0.9).clampf(0.001, 100.0) * PI
	if now.size() != 13: now.resize(13)
	now[0] = up.x; now[1] = up.y; now[2] = up.z
	now[3] = down.x; now[4] = down.y; now[5] = down.z
	now[6] = s.x; now[7] = s.y; now[8] = s.z
	now[9] = haze.r; now[10] = haze.g; now[11] = haze.b
	now[12] = night