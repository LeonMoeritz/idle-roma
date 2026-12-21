extends Node3D
## Model viewer, only for working on the game: open viewer/viewer.tscn in Godot and press F6 (run this scene).
## Shows every model in its real colours and light. It is not part of the exported game and never touches a save.
## Drag = turn, right drag = move, wheel = zoom, arrow keys = other look or model, space = turn by itself.

const GROUPS := ["Sights", "Stations and projects", "Everything else"]
const TIMES := [["Day", 11.0], ["Evening", 18.4], ["Night", 22.5]]
const ALIAS := {"static": "Town part", "around": "Outside the town", "car": "Car", "station": "Old station"}

var mat := ShaderMaterial.new()
var body := MeshInstance3D.new()
var turn := Node3D.new()          # everything that belongs to the model
var flow := Node3D.new()
var floor_mesh := MeshInstance3D.new()
var extras := Extras.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var night := Night.new()
var eye := Camera3D.new()
var list := ItemList.new()
var city_box := OptionButton.new()
var group_box := OptionButton.new()
var time_box := OptionButton.new()
var looks := HBoxContainer.new()
var info := Label.new()

var items: Array = []             # {name, meshes: [file, ...], labels: [...], id, kind}
var item := 0
var look := 0
var mid := Vector3.ZERO
var az := 0.6
var tilt := 0.55
var dist := 40.0
var spin := true
var time := 0.0
var dark := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGB8))   # no street lamps here

func _ready() -> void:
	Game.saving = false
	mat.shader = preload("res://shaders/lowpoly.gdshader")
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	eye.fov = 32
	eye.far = 3000
	add_child(eye)
	extras.mat = mat
	add_child(turn)
	turn.add_child(body)
	turn.add_child(flow)
	body.material_override = mat
	add_child(floor_mesh)
	night.sun = sun
	night.env = env
	night.halos = MultiMeshInstance3D.new()
	night.add_child(night.halos)
	add_child(night)
	_build_ui()
	var start: String = Game.city
	for a in OS.get_cmdline_user_args():
		if a.begins_with("city="): start = a.substr(5)
	_pick_city(Game.cities.keys().find(start))
	for a in OS.get_cmdline_user_args():      # for pictures: city=, model=, look=, time=, shot=file
		if a.begins_with("group="): _pick_group(int(a.substr(6)))
		if a.begins_with("model="): _pick(_find(a.substr(6)))
		if a.begins_with("time="): _pick_time(int(a.substr(5)))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("look="): _show(int(a.substr(5)))
		if a.begins_with("shot="):
			spin = false
			for i in 8: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(5))
			get_tree().quit()

# ---- the panel on the left ----
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := PanelContainer.new()
	root.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	root.custom_minimum_size.x = 250
	layer.add_child(root)
	var pad := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]: pad.add_theme_constant_override("margin_" + s, 12)
	root.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)
	for c in Game.cities: city_box.add_item(Game.cities[c].name)
	for g in GROUPS: group_box.add_item(g)
	for t in TIMES: time_box.add_item(t[0])
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for c: Control in [city_box, group_box, list, time_box]:
		c.focus_mode = Control.FOCUS_NONE      # the arrow keys belong to the model
		box.add_child(c)
	info.add_theme_font_size_override("font_size", 13)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	looks.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	looks.grow_horizontal = Control.GROW_DIRECTION_BOTH
	looks.grow_vertical = Control.GROW_DIRECTION_BEGIN
	looks.offset_left = 125      # the middle of the free part of the picture
	looks.offset_right = 125
	looks.offset_top = -20
	looks.offset_bottom = -20
	layer.add_child(looks)
	city_box.item_selected.connect(_pick_city)
	group_box.item_selected.connect(_pick_group)
	time_box.item_selected.connect(_pick_time)
	list.item_selected.connect(_pick)

func _pick_city(i: int) -> void:
	i = maxi(i, 0)
	city_box.select(i)
	var c: String = Game.cities.keys()[i]
	if c != Game.city: Game.enter(c)
	Game.saving = false
	var q: Array = Game.data.get("sun", [-0.46, 1.0, 0.62])
	sun.basis = Basis.looking_at(-Vector3(q[0], q[1], q[2]).normalized())
	_pick_time(maxi(time_box.selected, 0))
	_pick_group(maxi(group_box.selected, 0))

func _pick_time(i: int) -> void:
	time_box.select(i)
	night.update(TIMES[i][1])
	RenderingServer.global_shader_parameter_set("g_lamps", dark)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(5000, 6000))
	RenderingServer.global_shader_parameter_set("g_border", 0.0)

func _pick_group(g: int) -> void:
	group_box.select(g)
	items = [_sights, _buildings, _others][g].call()
	list.clear()
	for it in items: list.add_item(it.name)
	_pick(0)

func _find(id: String) -> int:
	for i in items.size():
		if items[i].id == id: return i
	return 0

func _sights() -> Array:
	var out := []
	for id in Game.data.sites:
		var s: Dictionary = Game.site(id)
		if not s.full: continue
		var it := {"name": Game.cities[Game.city].sites[id].name if Game.cities[Game.city].sites.has(id) else id, "id": id, "kind": "site", "meshes": [], "labels": [], "plot": Vector2(s.w, s.d)}
		for k in s.stages.size():
			it.meshes.append("%s_%d" % [id, k])
			it.labels.append("Not opened" if k == 0 else "Look %d" % k)
		out.append(it)
	return out

func _buildings() -> Array:
	var out := []
	for t in Game.data.get("transit", []):
		var it := {"name": t.name, "id": t.id, "kind": "transit", "meshes": [], "labels": [], "plot": Vector2(t.w, t.d)}
		for k in 7:
			it.meshes.append("%s_%s" % [t.id, "site" if k == 0 else str(k - 1)])
			it.labels.append("Not built" if k == 0 else "%d stars" % (k - 1))
		out.append(it)
	for q in [["bus_stops", "Bus stops"], ["lights", "Traffic lights"], ["cafes", "Cafes"], ["gelato", "Carts"]]:
		if Game.has_res(q[0]): out.append({"name": q[1], "id": q[0], "kind": "one", "meshes": [q[0]], "labels": [q[1]], "plot": Vector2.ZERO})
	return out

## Whatever is left: cars, boats, balloons, trees, planes and the parts the town is made of.
func _others() -> Array:
	var seen := {}
	for d in ["res://models/", "res://models/%s/" % Game.city]:
		for f in ResourceLoader.list_directory(d):
			if not f.ends_with(".res"): continue
			var n := f.trim_suffix(".res")
			if n.begins_with("lamps") or n.begins_with("station_") or n in ["edge", "person", "plots", "lights", "cafes", "gelato", "bus_stops"]: continue
			if Game.data.sites.has(n.get_slice("_", 0)) or Game.data.get("transit", []).any(func(t): return t.id == n.get_slice("_", 0)): continue
			var stem := n.rstrip("0123456789")
			if not seen.has(stem): seen[stem] = []
			seen[stem].append(d + f)
	var out := []
	for stem in seen:
		var files: Array = seen[stem]
		files.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
		var it := {"name": _nice(stem), "id": stem, "kind": "one", "meshes": files, "labels": [], "plot": Vector2.ZERO}
		for i in files.size(): it.labels.append(str(i + 1))
		out.append(it)
	out.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	return out

func _nice(stem: String) -> String:
	var p := stem.trim_suffix("_").split("_")
	if ALIAS.has(p[0]): p[0] = ALIAS[p[0]] + (":" if p.size() > 1 else "")
	return " ".join(p).capitalize() if not p[0].contains(":") else " ".join(p)

func _pick(i: int) -> void:
	if items.is_empty(): return
	item = clampi(i, 0, items.size() - 1)
	list.select(item)
	list.ensure_current_is_visible()
	for b in looks.get_children(): b.queue_free()
	var it: Dictionary = items[item]
	var many: bool = it.meshes.size() > 8
	if it.meshes.size() > 1:
		for k in it.meshes.size():
			var b := Button.new()
			b.text = str(k + 1) if many else it.labels[k]
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_show.bind(k))
			looks.add_child(b)
	look = 0
	_show(it.meshes.size() - 1 if it.kind != "one" else 0)
	_frame()

func _show(k: int) -> void:
	var it: Dictionary = items[item]
	look = clampi(k, 0, it.meshes.size() - 1)
	var file: String = it.meshes[look]
	body.mesh = load(file) if file.begins_with("res://") else Game.res(file)
	var n := 0
	for b in looks.get_children():
		if b.is_queued_for_deletion(): continue
		b.set_pressed_no_signal(n == look)
		n += 1
	for id in extras.spins.keys() + extras.moves.keys(): extras.set_spin(id, turn, {}, 0)
	if it.kind == "site": extras.set_spin(it.id, turn, Game.site(it.id).stages[look], look)
	elif it.kind == "transit":
		for t in Game.data.transit:
			if t.id == it.id and t.has("flow"):      # the stream is described on the map of the city
				flow.transform = Transform3D(Basis(Vector3.UP, t.ry), Vector3(t.x, 0, t.z)).affine_inverse()
				extras.set_spin(it.id, flow, t.flow[look], look)
	var glow := Vector4(0, 0, 0, 1)            # floodlight after dark, as in the game
	if it.kind == "site" and look > 0:
		var c: Color = Color(Game.site(it.id).glow).srgb_to_linear() * float(Night.POWER[look])
		glow = Vector4(c.r, c.g, c.b, maxf(5.0, Game.site(it.id).stages[look].h * 0.55))
	mat.set_shader_parameter("flood", glow)
	var a := body.mesh.get_aabb()
	var tris := 0
	for s in body.mesh.get_surface_count():
		var ix: int = body.mesh.surface_get_array_index_len(s)
		tris += (ix if ix > 0 else body.mesh.surface_get_array_len(s)) / 3
	info.text = "%s\n%d triangles, %.0f x %.0f m, %.0f m high\n\nDrag: turn. Right drag: move.\nWheel: zoom. Space: stop turning.\nLeft / right: other look.\nUp / down: other model." % [file.get_file().trim_suffix(".res"), tris, a.size.x, a.size.z, a.size.y]

## Puts the camera so the whole model is in the picture, and a floor under small models.
func _frame() -> void:
	var a := body.mesh.get_aabb()
	mid = a.get_center()
	dist = maxf(3.0, a.size.length() * 1.7)
	var it: Dictionary = items[item]
	floor_mesh.visible = it.plot != Vector2.ZERO
	if floor_mesh.visible:
		var r: float = it.plot.length() * 0.62
		var disc := SurfaceTool.new()      # a disc in the colours and light of the game
		disc.begin(Mesh.PRIMITIVE_TRIANGLES)
		disc.set_color(Color("#dcc7a0"))
		disc.set_normal(Vector3.UP)
		for i in 48:
			for v in [Vector3.ZERO, Vector3(cos(i * TAU / 48), 0, sin(i * TAU / 48)) * r, Vector3(cos((i + 1) * TAU / 48), 0, sin((i + 1) * TAU / 48)) * r]: disc.add_vertex(v)
		floor_mesh.mesh = disc.commit()
		floor_mesh.material_override = mat
		floor_mesh.position = Vector3(mid.x if it.kind == "transit" else 0.0, minf(-0.03, a.position.y - 0.03) if a.position.y > -1.0 else -0.03, mid.z if it.kind == "transit" else 0.0)

func _process(dt: float) -> void:
	time += dt
	RenderingServer.global_shader_parameter_set("g_time", time)
	if spin: az += dt * 0.25
	for id in extras.spins:
		for q in extras.spins[id]: q[0].rotation.z += dt * q[1]
	for id in extras.moves:
		for q in extras.moves[id]: extras._travel(q, time)
	eye.near = maxf(0.05, dist * 0.02)
	eye.position = mid + Vector3(sin(az) * cos(tilt), sin(tilt), cos(az) * cos(tilt)) * dist
	eye.look_at(mid)
	eye.h_offset = -dist * 0.07      # the panel covers the left side
	sun.directional_shadow_max_distance = dist * 2.5

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			spin = false
			az -= e.relative.x * 0.008
			tilt = clampf(tilt + e.relative.y * 0.006, -0.2, 1.5)
		elif e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			mid -= (eye.basis.x * e.relative.x - eye.basis.y * e.relative.y) * dist * 0.0009
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(1.0, dist * 0.9)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(1500.0, dist * 1.1)
	elif e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_LEFT: _show(look - 1)
			KEY_RIGHT: _show(look + 1)
			KEY_UP: _pick(item - 1)
			KEY_DOWN: _pick(item + 1)
			KEY_SPACE: spin = not spin
