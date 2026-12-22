extends Node3D
## Builds the city, moves the camera, reads touches and runs the frame.

const SUN := Vector3(-0.46, 1, 0.62)
const DUST := ["#fff3dc", "#e9cfa2", "#d9bf92"]
const CONFETTI := ["#d92f36", "#ffc629", "#ffffff", "#7d2f86", "#35b89a", "#ff6fa3"]
const TILT := 0.74
const NEAREST := 34.0    # closer than this the camera would cut into roofs
var tilt := TILT      # flatter from far away where there are mountains to see

class Site:
	var id := ""
	var s: Dictionary
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	var line: MeshInstance3D     # ropes and ticket desk of the waiting line, one model per level (tools/queues.py)
	var closed: MeshInstance3D
	var look := -1
	var pop := 1.0
	var paid_at := 0.0
	var owed := 0.0

var sites := {}
var preview := 0
var selected := ""
var sun := DirectionalLight3D.new()
var env := Environment.new()
var eye := Camera3D.new()
var mat := ShaderMaterial.new()
var night := Night.new()
var quality := Quality.new()
var sunlight := Sunlight.new()
var plate := Plate.new()
var people := People.new()
var traffic := Traffic.new()
var signals := Signals.new()
var buses := Buses.new()
var fx := Fx.new()
var extras := Extras.new()
var mood := Mood.new()
var transit := Transit.new()
var parking := Parking.new()
var globe := Globe.new()
var flying := false
var vip_in := 45.0              # seconds until the next famous guest
var ui := GameUI.new()
var frame := MeshInstance3D.new()
var clouds: Array[MeshInstance3D] = []
var birds := MultiMesh.new()
var jets := []
var flames := []
var clock := 0.0
var save_in := 5.0
var slope := {"wild": [], "open": [], "first": [], "full": []}   # the mountainside of the ski slope: one shape, wooded, then with patches of snow, then white
# camera: where it looks, how far away, turned how far; t... = where it is going
var cam := {"x": 20.0, "z": -20.0, "dist": 96.0, "az": PI / 4, "lift": 0.0, "side": 0.0}
var aim := {"x": 18.0, "z": -21.0, "dist": 68.0, "az": PI / 4, "lift": 0.0, "side": 0.0}
var touches := {}
var moved := 0.0
var shot := {}
var loading: Loading      # the loading screen while the city is built

## So much of the city is built. Lets the loading screen draw; pictures for checking are made without one.
func _built(done: float) -> void:
	if loading: await loading.step(done)

func _ready() -> void:
	set_process(false)               # nothing moves before everything is there
	set_process_unhandled_input(false)
	quality.set_process(false)
	LivePart.forget()
	var pictures := false
	for a in OS.get_cmdline_user_args(): if a.begins_with("shot="): pictures = true
	for a in OS.get_cmdline_user_args(): if a.begins_with("of="): Game._add_test_city(a.substr(3))   # the test city as a copy of another one
	for a in OS.get_cmdline_user_args():   # pictures for checking can be taken in any city
		if a.begins_with("city=") and a.substr(5) != Game.city:
			Game.saving = false
			Game.enter(a.substr(5))
	GameUI.fit(get_window())
	if not pictures:
		loading = Loading.current()
		if not loading: loading = Loading.open()
		get_viewport().disable_3d = true   # behind the loading screen nobody sees the city
		await _built(0.05)
		if Game.data.is_empty():           # the web page has fetched another city
			while not await loading.fetch(Game.city): await loading.sorry()
			Game.enter(Game.city)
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
	var q: Array = Game.data.get("sun", [SUN.x, SUN.y, SUN.z])      # a city can have its own light: "sun" and "sky" in its data
	sun.basis = Basis.looking_at(-Vector3(q[0], q[1], q[2]).normalized())
	add_child(sun)
	eye.far = 700
	eye.projection = Camera3D.PROJECTION_FRUSTUM
	add_child(eye)
	await _build_town()
	for n in [night, people, traffic, signals, fx, extras, mood, transit, parking, globe, quality, sunlight, plate]: add_child(n)
	globe.setup(mat)
	extras.setup(mat)
	mood.setup(mat)
	await _built(0.6)
	_start_camera()
	night.setup(sun, env)
	people.traffic = traffic
	people.buses = buses
	traffic.buses = buses
	traffic.signals = signals
	people.stage_of = stage
	traffic.people = people
	traffic.mat = mat
	var gold := ShaderMaterial.new()   # the famous guest has no label: a shimmer gives him away
	gold.shader = mat.shader
	gold.set_shader_parameter("shine", 1.0)
	people.robe_mat = gold
	people.rose_mat = mat
	people.rose_bought.connect(_on_rose)
	people.blocked = func(x: float, z: float) -> bool: return parking.blocked(x, z) or transit.shut(x, z)
	_read_args()
	quality.setup(sun, sunlight, shot.is_empty())
	if shot.has("crowd") and Game.stress.people != int(shot.crowd):   # crowd=2000: so many tourists, as on the developer page
		Game.stress.people = int(shot.crowd)
		Game.enter(Game.city)
	people.setup()
	await _built(0.68)
	signals.setup()
	if shot.has("load"): for k in Game.data.traffic.counts: if k != "vespa": Game.data.traffic.counts[k] *= float(shot.load)   # load=5: five times the cars
	traffic.setup()
	await _built(0.78)
	buses.setup(people, traffic)
	transit.main = self
	traffic.shut = transit.shut
	transit.setup(mat)
	people.transit_level = transit.level
	parking.traffic = traffic
	parking.people = people
	parking.level = func(id: String) -> int: return 0 if "parking" in shot.get("off", "").split(",") else transit.level(id)
	parking.setup()
	await _built(0.85)
	fx.setup()
	_projects()
	ui.main = self
	add_child(ui)
	for id in Game.sites: refresh(id)
	_relight()
	await _built(0.92)
	people.populate()
	sunlight.setup(sun, eye)
	plate.setup(eye, sunlight)
	Game.upgraded.connect(_on_upgrade)
	Game.stage_reached.connect(_on_grow)
	Game.unlocked.connect(_on_grow)
	Game.hired.connect(func(_id): ui.sound("up"))
	Game.lined.connect(_on_lined)
	Game.paid.connect(_on_paid)
	Game.built.connect(_on_built)
	Game.transit_built.connect(_on_transit)
	Game.festa_started.connect(_on_festa)
	Game.tossed.connect(_on_tossed)
	Game.collected.connect(_on_collected)
	_open()

## Everything is built: raise the curtain. The first pictures take longest, so they are drawn behind it.
func _open() -> void:
	get_viewport().disable_3d = false
	set_process(true)
	if not Game.started and (shot.is_empty() or shot.has("title")): ui.open_title()
	elif Game.away > 0: ui.show_panel("away")
	if loading:
		await _built(0.96)
		var specks := Quality.warm_up(self)
		for i in 3: await get_tree().process_frame
		specks.queue_free()
		if Game.started: ui.sound("stage")   # a browser allows no sound before the first tap
		loading.finish()
	set_process_unhandled_input(true)
	quality.set_process(true)
	quality.wait(3.0)

## Build the city anew, for a stress test (Game.stress).
func rebuild() -> void:
	if flying: return
	flying = true
	var veil := Loading.open(Game.city, true)
	await veil.covered()
	Game.enter(Game.city)
	Game.away = 0
	get_tree().reload_current_scene()

## Erase everything and begin again with the title screen.
func start_over() -> void:
	if flying: return
	flying = true
	var veil := Loading.open("", true)
	await veil.covered()
	if await veil.fetch("rome"): Game.reset()
	else: await veil.sorry()     # nothing is erased
	get_tree().reload_current_scene()

func mesh(model: String, parent: Node3D = self, cast := true, material: Material = mat) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Game.res(model)
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

## A MultiMesh per square of the map, so the squares out of sight are not drawn (Godot culls whole MultiMeshes).
const TILE := 64.0
func _tiled(m: Mesh, xforms: Array, extra: Array, material: Material, cast: bool) -> Array:
	var cells := {}
	var made := []
	for i in xforms.size():
		var k := Vector2i(floori(xforms[i].origin.x / TILE), floori(xforms[i].origin.z / TILE))
		if not cells.has(k): cells[k] = []
		cells[k].append(i)
	for k in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not extra.is_empty()
		mm.use_colors = not extra.is_empty()   # the simpler OpenGL mode reads a missing colour as black
		mm.mesh = m
		mm.instance_count = cells[k].size()
		for n in mm.instance_count:
			var i: int = cells[k][n]
			mm.set_instance_transform(n, xforms[i])
			if not extra.is_empty():
				mm.set_instance_custom_data(n, extra[i])
				mm.set_instance_color(n, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		made.append(node)
	return made

func _build_town() -> void:
	# The still city in squares (tools/tile_models.gd): only what the camera or the sun can see is drawn.
	var town_at := "res://models/%s/town.scn" % Game.files()
	if ResourceLoader.exists(town_at):
		var town: Node3D = load(town_at).instantiate()
		for t: MeshInstance3D in town.get_children():   # each tile keeps its own shadow setting
			t.material_override = mat
			Plate.still(t)
		add_child(town)
	else:
		for q in Game.data.statics:
			if Game.res(q.name).get_surface_count(): Plate.still(mesh(q.name, self, q.cast))
	River.build(self)
	await _built(0.2)
	# Around the centre lies the rest of the city: simple houses that dissolve into the haze (see tools/outskirts.py).
	RenderingServer.global_shader_parameter_set("g_edge", load("res://textures/%s_edge.png" % Game.files()))
	if not ResourceLoader.exists(town_at): Plate.still(mesh("around_ground", self, false))   # else it is among the squares
	if Game.data.has("slope"):
		slope.wild.append(mesh("slope_wild", self, false))
		slope.first.append(mesh("slope_first", self, false))
		slope.full.append(mesh("slope_open", self, false))
		for k in slope: for n in slope[k]: Plate.still(n)
	var tinted := ShaderMaterial.new()
	tinted.shader = preload("res://shaders/tinted.gdshader")
	var roofs: Array = Game.data.around.roofs.map(func(c): return Color(c).srgb_to_linear())
	for name in Game.data.around.houses:
		var q: Array = Game.data.around.houses[name]
		var xforms := []
		var tints := []
		for i in q.size() / 7:
			var o := i * 7
			xforms.append(Transform3D(Basis(Vector3.UP, q[o + 2]) * Basis.from_scale(Vector3(q[o + 3], q[o + 5], q[o + 4])), Vector3(q[o], -0.12, q[o + 1])))
			tints.append(roofs[int(q[o + 6])])
		for n in _tiled(Game.res(name), xforms, tints, tinted, not name.begins_with("around_far")): Plate.still(n)
	await _built(0.35)
	# a sheet under it all, so that the haze never ends
	var sheet := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(3000, 3000)
	sheet.mesh = flat
	sheet.position.y = -4
	sheet.material_override = mat
	Plate.still(sheet)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var leafy := ShaderMaterial.new()   # the same shader, but every tree gets its own green
	leafy.shader = preload("res://shaders/tree.gdshader")
	for q in Game.data.trees:
		var xforms := []
		for i in q.at.size() / 16:
			var a: Array = q.at.slice(i * 16, i * 16 + 16)
			xforms.append(Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10])), Vector3(a[12], a[13], a[14])))
		var made := _tiled(Game.res(q.name), xforms, [], mat if q.name.begins_with("around_low") else leafy, not q.name.begins_with("around_low"))   # grass and flowers throw no shadow
		if q.has("when"): slope[q.when].append_array(made)
	await _built(0.48)
	for i in Game.data.clouds.size(): clouds.append(mesh("cloud%d" % i, self, false))
	birds.transform_format = MultiMesh.TRANSFORM_3D
	birds.use_colors = true   # the simpler OpenGL mode reads a missing colour as black
	birds.mesh = Game.res("bird")
	birds.instance_count = 9
	for i in 9: birds.set_instance_color(i, Color.WHITE)
	var flock := MultiMeshInstance3D.new()
	flock.multimesh = birds
	flock.material_override = mat
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.custom_aabb = AABB(Vector3(-300, 0, -300), Vector3(600, 60, 600))
	add_child(flock)
	for id in Game.data.sites:
		var v := Site.new()
		v.id = id
		v.s = Game.site(id)
		v.mat.shader = mat.shader
		v.node.position = Vector3(v.s.x, 0, v.s.z)
		v.node.rotation.y = v.s.ry
		add_child(v.node)
		v.body.material_override = v.mat
		Plate.still(v.body)
		v.node.add_child(v.body)
		sites[id] = v
		if not v.s.full:
			v.body.mesh = load("res://models/%s_0.res" % id)
			continue
		if Game.has_queue(id): v.line = mesh(id + "_line0")
		if v.s.has("hours"): v.closed = mesh(id + "_closed", v.node)
		for n in [v.line, v.closed]: if n: Plate.still(n)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.material_override = mat
	frame.visible = false
	add_child(frame)

# ---- attractions ----
func stage(id: String) -> int: return preview if preview else Game.stage(id)

func refresh(id: String) -> bool:
	var v: Site = sites[id]
	var s := stage(id)
	if v.look == s: return false
	v.look = s
	v.body.mesh = Game.res("%s_%d" % [id, s])
	sunlight.stale = true
	extras.set_spin(id, v.node, v.s.stages[s], s)
	if id == Game.data.get("slope", ""):   # a wild, wooded mountainside until the first run opens
		for n: Node3D in slope.wild: n.visible = s == 0
		for n: Node3D in slope.open: n.visible = s > 0
		for n: Node3D in slope.first: n.visible = s == 1
		for n: Node3D in slope.full: n.visible = s > 1
	if v.line: v.line.visible = s > 0
	show_line(id)
	_collect_jets()
	return true

## The waiting line as long as its level makes it.
func show_line(id: String) -> void:
	var v: Site = sites[id]
	if not v.line: return
	v.line.mesh = Game.res("%s_line%d" % [id, Tourism.LINE_MAX if preview == 5 else Game.tourism.line_level(id)])
	sunlight.stale = true

func _collect_jets() -> void:
	jets = transit.sprays()
	flames = []
	for k in Game.sites:
		var st: Dictionary = Game.site(k).stages[maxi(0, sites[k].look)]
		jets.append_array(st.jets)
		flames.append_array(st.flames)

func _relight() -> void:
	var looks := {}
	var mats := {}
	for id in Game.sites:
		looks[id] = sites[id].look
		mats[id] = sites[id].mat
	var lit := {}
	for id in transit.places: lit[id] = transit.places[id].look - 1
	night.refresh(looks, mats, Game.has_project("lights") or preview == 5, lit)

func set_preview(s: int) -> void:
	preview = s
	_projects()
	transit.refresh()
	for id in Game.sites:
		if refresh(id): sites[id].pop = 0
	people.clear_all()
	_relight()

## Where the camera looks when a city opens.
func _start_camera() -> void:
	var st = Game.data.city.get("start")
	var first: Dictionary = Game.site(Game.sites[0])
	var p := Vector2(st[0], st[1]) if st else Vector2(first.x, first.z + 5)
	aim.x = p.x; aim.z = p.y; aim.dist = 68.0
	cam.x = p.x; cam.z = p.y; cam.dist = 96.0

## What city projects add to the streets.
func _projects() -> void:
	extras.refresh()
	for k in ["vespa", "bus"]: traffic.show_kind(k, _has(k))
	buses.on = _has("bus")
	signals.show_all(_has("signals"))
	traffic.roads.lights(_has("signals"))

## Only in the test city: compare lights with signs.
func switch_lights() -> void:
	if Game.s.projects.has("signals"): Game.s.projects.erase("signals")
	else: Game.s.projects.signals = 1
	_projects()

func _has(id: String) -> bool: return Game.has_project(id) or preview == 5 and id not in shot.get("off", "").split(",")

## The station, the airport or the car park has opened or won a star.
func _on_transit(id: String) -> void:
	ui.sound("stage")
	if not transit.places.has(id): return
	transit.refresh(id)
	_collect_jets()
	_relight()
	focus_transit(id)
	var d: Dictionary = Game.transit_info(id)
	fx.burst(Vector3(d.cx, 0.3, d.cz), 110, DUST, {"w": 20.0, "d": 20.0, "speed": 2.8, "life": 1.0, "size": 0.5, "g": 0.4, "puff": true, "up": 0.6})
	fx.burst(Vector3(d.cx, transit.height(id) * 0.6, d.cz), 150, CONFETTI, {"w": 16.0, "d": 16.0, "speed": 11.0, "spread": 0.45, "life": 3.0, "size": 0.32, "drag": 1.1, "g": 8.0})

func focus_transit(id: String) -> void:
	var d: Dictionary = Game.transit_info(id)
	look(d.cx, d.cz, 95.0 if tall() else 75.0)

## The famous guest has been greeted: a big tip and three gems.
func greet_vip() -> void:
	var p := people.vip
	if not p or p.state == "gone": return
	var c := Game.vip_reward()
	ui.float_text(p.pos + Vector3(0, 2, 0), "+" + Game.fmt(c))
	fx.burst(p.pos + Vector3(0, 1.2, 0), 40, ["#ffc629", "#fff3bd", "#7d2f86"], {"speed": 5.0})
	ui.sound("vip")
	p.state = "gone"
	vip_in = 70 + randf() * 60

## A visitor at the water throws a coin in.
func _on_tossed(id: String, _c: float) -> void:
	var p := people.tosser(id)
	if not p: return
	var h: People.Place = people.places[id]
	var to := Vector3(h.s.lookAt[0], 0.55, h.s.lookAt[1])
	to += Vector3(randf() - 0.5, 0, randf() - 0.5) * 2.2
	people.face(p, h)
	p.cheer = 0.5
	var sec := 0.55 + Vector2(to.x - p.pos.x, to.z - p.pos.z).length() * 0.06
	fx.throw(p.pos + Vector3(0, 1.25 * p.size, 0), to, "#ffc629", sec)
	get_tree().create_timer(sec).timeout.connect(func(): fx.burst(to, 7, ["#ffffff", "#bfe9ff", "#8fd3f5"], {"speed": 1.6, "up": 1.4, "spread": 0.5, "life": 0.55, "size": 0.12}))

## Matteo hands over a rose: it flies from his hand to the visitor, and a gem comes in.
func _on_rose(seller: People.Person, buyer: People.Person) -> void:
	await get_tree().create_timer(0.7).timeout
	if not is_instance_valid(people) or seller.state == "gone" or buyer.state == "gone": return
	fx.throw(seller.pos + Vector3(0, 1.15, 0), buyer.pos + Vector3(0, 0.95 * buyer.size, 0), "#e0213a", 0.45, 0.2)
	await get_tree().create_timer(0.45).timeout
	people.give_rose(buyer)
	Game.sell_rose()
	ui.float_text(seller.pos + Vector3(0, 2.2, 0), "+1", "gem")

## The coins are scooped out of the water.
func _on_collected(id: String, c: float) -> void:
	var s: Dictionary = Game.site(id)
	ui.float_text(Vector3(s.x, height(id) * 0.75, s.z), "+" + Game.fmt(c))
	ui.sound("coin")
	fx.burst(Vector3(s.lookAt[0], 0.6, s.lookAt[1]), 30, ["#ffc629", "#ffe27a", "#e2950f", "#ffffff"], {"w": 2.0, "speed": 6.0, "up": 1.3, "spread": 0.35, "life": 1.1, "size": 0.2})

## Street party: confetti over every open attraction.
func _on_festa() -> void:
	ui.sound("stage")
	for id in Game.sites:
		var s: Dictionary = Game.site(id)
		if stage(id): fx.burst(Vector3(s.x, 4, s.z), 40, CONFETTI, {"w": s.w, "d": s.d, "speed": 9.0, "life": 2.6, "drag": 1.0, "size": 0.3})

## The title screen looks at the city from further away and circles slowly around it, then the camera comes down.
func title_view(on: bool) -> void:
	if on:
		aim.dist = 150.0 if tall() else 120.0
		cam.dist = aim.dist
		return
	aim.az = cam.az + angle_difference(cam.az, PI / 4)
	aim.dist = 68.0
	limit()

## Glide the camera to a spot of the city.
func look(x: float, z: float, dist: float) -> void:
	aim.x = x
	aim.z = z
	aim.dist = dist
	limit()

# ---- the world ----
func open_world() -> void:
	if globe.on: return
	touches.clear()
	quality.cover(true)   # no shadows on the globe
	globe.show_globe(Game.city)

func close_world() -> void:
	if not globe.on or flying: return
	touches.clear()
	globe.hide_globe()
	eye.current = true
	quality.cover(false)   # shadows again, if the device can afford them

## Fly over the globe, draw the curtain, and build the other city behind it.
func travel(c: String) -> void:
	if flying or c == Game.city or not Game.is_open_city(c): return
	flying = true
	ui.sound("fly")
	Game.ask_city(c)             # the flight is time to download
	globe.fly(Game.city, c, 2.4)
	await globe.landed
	var veil := Loading.open(c, true)
	await veil.covered()
	if not await veil.fetch(c):  # stay where we are
		await veil.sorry()
		get_tree().reload_current_scene()
		return
	Game.travel(c)
	if Game.away > 0: veil.note.text = Game.t("+%s bank notes while you were away") % Game.fmt(Game.away)
	Game.away = 0
	get_tree().reload_current_scene()

func _on_built(_id: String) -> void:
	_projects()
	_relight()
	ui.sound("stage")
	aim.dist = maxf(aim.dist, 110)
	limit()

func _on_lined(id: String) -> void:
	show_line(id)
	var h: Dictionary = Game.site(id)
	fx.burst(Vector3(h.slots[0][0], 0.4, h.slots[0][1]), 26, ["#fff3dc", "#f2d18c", "#ffc629"], {"w": 4.0, "d": 4.0, "speed": 3.0, "life": 0.9, "size": 0.25})
	ui.sound("up")

func _on_upgrade(id: String) -> void:
	var v: Site = sites[id]
	v.pop = 0
	fx.burst(Vector3(v.s.x, 0.4, v.s.z + 1), 12, ["#fff3dc", "#f2d18c", "#ffc629"], {"w": v.s.w * 0.9, "d": v.s.d * 0.9, "speed": 3.0, "life": 0.9, "size": 0.3})
	people.cheer(id, 1)
	ui.sound("up")

## A new look: dust, confetti, happy visitors.
func _on_grow(id: String) -> void:
	focus(id)
	ui.sound("stage")
	if preview: return
	var v: Site = sites[id]
	refresh(id)
	_relight()
	people.reseat(id)
	v.pop = -0.6
	fx.burst(Vector3(v.s.x, 0.3, v.s.z), 110, DUST, {"w": v.s.w, "d": v.s.d, "speed": 2.8, "life": 1.0, "size": 0.5, "g": 0.4, "puff": true, "up": 0.6})
	fx.burst(Vector3(v.s.x, height(id) * 0.6, v.s.z), 150, CONFETTI, {"w": v.s.w * 0.7, "d": v.s.d * 0.7, "speed": 11.0, "spread": 0.45, "life": 3.0, "size": 0.32, "drag": 1.1, "g": 8.0})
	people.cheer(id, 4)

func _on_paid(id: String, c: float) -> void:
	var v: Site = sites[id]
	v.owed += c
	if clock - v.paid_at < 0.9: return
	v.paid_at = clock
	ui.float_text(Vector3(v.s.x, height(id) * 0.75, v.s.z), "+" + Game.fmt(v.owed))
	v.owed = 0
	if selected == id: ui.sound("coin")

func height(id: String) -> float: return Game.site(id).stages[maxi(0, sites[id].look)].h

func select(id: String) -> void:
	selected = id
	frame.visible = id != ""
	if id == "": return
	var v: Site = sites[id]
	frame.mesh = Game.res(id + "_frame")
	frame.position = Vector3(v.s.x, 0.1, v.s.z)
	frame.rotation.y = v.s.ry

# ---- camera ----
func tall() -> bool: return size().x < size().y
func size() -> Vector2: return get_viewport().get_visible_rect().size

func limit() -> void:
	var m: Dictionary = Game.data.map
	var west: float = m.x - m.a + 8
	for id in Game.data.sites: west = minf(west, Game.site(id).get("view", {}).get("x", west + 14) - 14)   # a sight up in the mountains
	aim.x = clampf(aim.x, west, m.x + m.a - 8)
	aim.z = clampf(aim.z, m.z - m.b + 6, m.z + m.b - 6)
	aim.dist = clampf(aim.dist, NEAREST, maxf(225, m.a * 2.3))

func focus(id: String) -> void:
	var v: Site = sites[id]
	var back := maxf(0, height(id) - 10) / 2 / tan(TILT) + (20.0 if v.s.has("mount") else 0.0)
	aim.x = v.s.x - sin(aim.az) * back
	aim.z = v.s.z - cos(aim.az) * back
	aim.dist = minf(aim.dist, (maxf(maxf(v.s.w, v.s.d), height(id) * 1.05) + 14) * (2.1 if tall() else 1.75))
	if v.s.has("mount"): aim.dist = 125.0 if tall() else 105.0   # the whole slope
	elif v.s.has("view"):
		aim.x = v.s.view.x - (12.0 if tall() else 0.0)
		aim.z = v.s.view.z
		aim.dist = float(v.s.view.dist) * (1.2 if tall() else 1.0)
	limit()

func fov() -> float: return deg_to_rad(34 if tall() else 28)

## Would the camera, or the way from it to what it looks at, be inside a mountain or a roof?
func _blocked(t: float) -> bool:
	var r: Dictionary = Game.data.relief
	var n := int(r.n)
	for i in 7:
		var s := 0.4 + i * 0.1
		var far: float = (cos(t) * s + cam.lift) * cam.dist
		var x := clampi(floori((cam.x + sin(cam.az) * far - r.at) / r.S), 0, n - 1)
		var z := clampi(floori((cam.z + cos(cam.az) * far - r.at) / r.S), 0, n - 1)
		var y: float = sin(t) * s * cam.dist
		if y < r.land[z * n + x] + (3.0 + (1 - s) * cam.dist * 0.38 if s > 0.55 else 0.0): return true
		if i == 6 and y < r.tops[z * n + x] + cam.dist * 0.15 + 1.5: return true
	return false

var cam_moved := true        # has the camera moved since the labels were last put in their places? A finger moves it before the frame begins (_snap)
var placed := {}
var placed_how := []
func _place_camera(dt: float) -> void:
	for k in cam: cam[k] = aim[k] if absf(aim[k] - cam[k]) < 0.0005 else cam[k] + (aim[k] - cam[k]) * (1 - exp(-dt * 7))
	# nothing to work out while it stands still
	var how := [size(), flying, globe.on, tilt]
	if cam == placed and how == placed_how: return
	cam_moved = true
	placed = cam.duplicate()
	placed_how = how
	var want := TILT - (0.13 * smoothstep(80, 200, cam.dist) if Game.data.get("valley", false) else 0.0)
	if Game.data.has("relief") and not globe.on:   # look down more steeply where the camera would sink into the mountains
		while want < 1.36 and _blocked(want): want += 0.04
	tilt = want if absf(want - tilt) < 0.0002 else tilt + (want - tilt) * (1 - exp(-dt * (9 if want > tilt else 3)))
	var out := Vector3(sin(cam.az), 0, cos(cam.az))
	var mid: Vector3 = Vector3(cam.x, 0, cam.z) + out * cam.lift * cam.dist
	eye.look_at_from_position(mid + out * cos(tilt) * cam.dist + Vector3.UP * sin(tilt) * cam.dist, mid + Vector3.UP)
	# Depth has limited precision: start it as far out as the zoom allows, or distant surfaces flicker into each other.
	eye.near = cam.dist * lerpf(0.14, 0.2, smoothstep(40, 90, cam.dist))
	eye.size = 2 * eye.near * tan(fov() / 2)
	# Slide the picture sideways so an open side panel never covers the attraction.
	eye.frustum_offset = Vector2(cam.side / size().y * eye.size, 0)
	sun.directional_shadow_max_distance = cam.dist * 1.7
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(cam.dist + 30, cam.dist + 340))
	# Past the end of the haze everything has the haze's colour anyway: nothing there needs drawing.
	eye.far = cam.dist + 360 if not flying else 700.0
	Glide.look(eye, size())

# ---- touch and mouse ----
# Everything is measured on the city itself, not in screen pixels, so it feels the same on every screen:
# the spot under a finger stays under that finger.
var pinch := {}        # distance, angle and middle of two fingers at the last step
var twist := 0.0       # turning starts only after a clear twist, so zooming never turns the map by accident
var last_touch := -9999
var down_at := Vector2.ZERO   # where the finger came down

## The point of the city under a spot on the screen.
func ground(p: Vector2) -> Vector3:
	var o := eye.project_ray_origin(p)
	var d := eye.project_ray_normal(p)
	d.y = minf(d.y, -0.05)
	return o + d * ((1.0 - o.y) / d.y)

func pan_from(a: Vector2, b: Vector2) -> void:
	var w := ground(a) - ground(b)
	aim.x += w.x
	aim.z += w.z
	limit()
	_snap()

## While a finger is down the camera follows it at once instead of gliding after it.
func _snap() -> void:
	for k in ["x", "z", "dist", "az"]: cam[k] = aim[k]
	_place_camera(0)

## How far a finger may wobble and still count as a tap.
func _slop() -> float: return maxf(8.0, minf(size().x, size().y) * 0.025)

func _unhandled_input(e: InputEvent) -> void:
	if globe.on:
		_globe_input(e)
		return
	if e is InputEventScreenTouch:
		last_touch = Time.get_ticks_msec()
		if e.pressed:
			if touches.is_empty():
				moved = 0
				down_at = e.position
			touches[e.index] = e.position
		else:
			if touches.size() == 1 and moved < _slop() and not e.canceled: _tap(e.position)
			touches.erase(e.index)
		pinch = {}
		twist = 0
	elif e is InputEventScreenDrag:
		last_touch = Time.get_ticks_msec()
		if not touches.has(e.index): return
		var before: Vector2 = touches[e.index]
		touches[e.index] = e.position
		if touches.size() == 1:
			var was := moved
			moved += before.distance_to(e.position)
			if moved > _slop(): pan_from(down_at if was <= _slop() else before, e.position)   # catch up with the wobble allowed for a tap
			return
		moved = 99
		var f: Array = touches.values()
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var now := {"d": a.distance_to(b), "an": (b - a).angle(), "c": (a + b) / 2}
		if not pinch.is_empty():
			aim.dist *= pinch.d / maxf(1.0, now.d)
			var q := angle_difference(pinch.an, now.an)
			twist += q
			if absf(twist) > 0.25: aim.az += q
			limit()
			_snap()
			pan_from(pinch.c, now.c)
		pinch = now
	elif e is InputEventMouse and (e.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - last_touch < 1000): return   # a browser also sends a mouse copy of every touch
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: moved = 0
			elif moved < 7: _tap(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: aim.dist *= 0.87
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: aim.dist *= 1.15
		limit()
	elif e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT: aim.az -= e.relative.x * 0.008
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			moved += e.relative.length()
			if moved >= 7: pan_from(e.position - e.relative, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: ui.close()
		if e.keycode == KEY_Q: aim.az += PI / 4
		if e.keycode == KEY_E: aim.az -= PI / 4
## Drag turns the globe, two fingers or the wheel bring it closer, a tap picks a city.
func _globe_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		last_touch = Time.get_ticks_msec()
		if e.pressed:
			if touches.is_empty(): moved = 0
			touches[e.index] = e.position
		else:
			if touches.size() == 1 and touches.has(e.index) and moved < _slop() and not e.canceled: ui.world.tap(e.position)
			touches.erase(e.index)
	elif e is InputEventScreenDrag:
		last_touch = Time.get_ticks_msec()
		if not touches.has(e.index): return
		var f: Array = touches.values()
		var was: float = f[0].distance_to(f[1]) if f.size() > 1 else 0.0
		touches[e.index] = e.position
		f = touches.values()
		moved += e.relative.length()
		if f.size() > 1:
			moved = 99
			globe.closer(f[0].distance_to(f[1]) / maxf(1.0, was))
		elif moved > _slop(): globe.drag(e.relative)
	elif e is InputEventMouse and (e.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - last_touch < 1000): return
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: moved = 0
			elif moved < 7: ui.world.tap(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: globe.closer(1.12)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: globe.closer(1 / 1.12)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		moved += e.relative.length()
		if moved >= 7: globe.drag(e.relative)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: ui.world.close()

func _tap(p: Vector2) -> void:
	if ui.tutor:
		ui.tutor.tap(p)
		return
	var from := eye.project_ray_origin(p)
	var dir := eye.project_ray_normal(p)
	var guest := people.vip
	if guest and guest.state != "gone" and eye.unproject_position(guest.pos + Vector3(0, 1.2, 0)).distance_to(p) < 46 * get_window().content_scale_factor:
		greet_vip()
		return
	var gate := transit.place_at(from, dir)
	if gate != "":
		ui.open_transit(gate)
		return
	var best := ""
	var near := INF
	for id in Game.sites:
		var v: Site = sites[id]
		var inv := v.node.global_transform.affine_inverse()
		var hit = AABB(Vector3(-v.s.w / 2, 0, -v.s.d / 2), Vector3(v.s.w, 6, v.s.d)).intersects_ray(inv * from, inv.basis * dir)
		if hit == null and v.s.has("mount"):              # the slope on the mountain belongs to it as well
			for i in 6:
				hit = AABB(Vector3(-15, 1.0 + i * 6, -20.0 - i * 13), Vector3(30, 5, 13)).intersects_ray(inv * from, inv.basis * dir)
				if hit != null: break
		if hit == null and v.s.has("span"):               # so does the bridge between the peaks
			var h: Dictionary = v.s.span
			hit = AABB(Vector3(-h.a - 5, h.y - 4, h.z - 4), Vector3(2 * h.a + 10, 9, 8)).intersects_ray(inv * from, inv.basis * dir)
		if hit != null and (hit as Vector3).distance_to(inv * from) < near:
			near = (hit as Vector3).distance_to(inv * from)
			best = id
	if best == "" or ui.mode == "":      # somebody walking there? They are small, so the nearest within a finger's width
		var who: People.Person = null
		var least := 30.0 * get_window().content_scale_factor * (1.0 if best == "" else 0.6)
		if cam.dist < 60:
			for q in people.list:
				if q.hidden or q.state == "gone" or q.kind not in ["", "local"] or q.state == "guide": continue
				var d := eye.unproject_position(q.pos + Vector3(0, 0.8, 0)).distance_to(p)
				if d < least:
					least = d
					who = q
		if who:
			ui.ask(who)
			return
	if best == "": ui.close()
	else: ui.tap_site(best)

# ---- every frame ----
const SLOWLY := 0.1      # seconds between two looks at what changes slowly: the light, the season, closing times
var slow_in := 0.0
var was_globe := false
func _process(real: float) -> void:
	var dt := minf(real, 0.05)
	clock += dt
	RenderingServer.global_shader_parameter_set("g_time", clock)
	if shot.is_empty() and (Game.w.seen or not ui.title): Game.tick(minf(real, 60))   # a new game does not begin before its title screen is left
	if ui.title: aim.az += dt * 0.05
	slow_in -= real
	if slow_in <= 0 or was_globe != globe.on:
		slow_in = SLOWLY
		was_globe = globe.on
		RenderingServer.global_shader_parameter_set("g_border", 0.0 if globe.on else 1.0)
		for id in Game.sites: if sites[id].closed: sites[id].closed.visible = sites[id].look > 0 and not Game.is_open(id)
		if globe.on: night.update(12)
		else: night.update()
		quality.set_night(night.night > 0)
	for id in Game.sites:
		var v: Site = sites[id]
		if v.pop >= 1: continue
		sunlight.stale = true
		v.pop = minf(1, v.pop + dt * 2.2)
		var p := maxf(0, v.pop)
		var w := sin(p * PI * 3) * (1 - p) * 0.12
		v.node.scale = Vector3(1 - w * 0.5, (1 + w) * (0.05 + (v.pop + 0.6) / 0.6 * 0.95 if v.pop < 0 else 1.0), 1 - w * 0.5)
	people.facing = eye.global_basis
	people.solid = 0.0 if globe.on else 1 - smoothstep(ui.FADE.x, ui.FADE.y, cam.dist)
	people.update(clock, dt)
	signals.update(dt)
	buses.update(dt)
	traffic.update(clock, dt, night.night)
	transit.update(dt)
	parking.update(dt)
	if not people.vip:
		vip_in -= dt
		if vip_in <= 0:
			people.spawn_vip()
			vip_in = 90
	fx.update(clock, jets, flames)
	extras.update(clock, dt, cam.dist, eye.position, stage)
	mood.update(clock, Vector3(cam.x, 0, cam.z), cam.dist, eye.position, night.night, not globe.on)
	_gleam(dt)
	if frame.visible: frame.position.y = 0.16 + sin(clock * 3) * 0.05
	_place_camera(dt)
	_fly()
	if globe.on:
		globe.update(real)
		env.background_color = Globe.SKY
		RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 1000))
	sunlight.update(dt)
	plate.paint.set_shader_parameter("power", night.power)
	plate.update(dt, flying, mood.season + night.now)
	quality.rests = plate.shown
	ui.update(dt)
	cam_moved = false
	save_in -= dt
	if save_in < 0:
		save_in = 5
		Game.save()
	if not shot.is_empty(): _take_shot()

## A sight with all five stars shimmers with gold.
var gleam_in := 0.0
func _gleam(dt: float) -> void:
	gleam_in -= dt
	if gleam_in > 0: return
	gleam_in = 0.35
	if people.vip and people.vip.state != "gone":
		fx.burst(people.vip.pos + Vector3(0, 0.4 + randf() * 1.6, 0), 2, ["#ffc629", "#fff3bd"], {"w": 0.9, "d": 0.9, "speed": 0.7, "up": 0.9, "spread": 0.3, "life": 1.1, "size": 0.11, "g": -0.5})
	for id in Game.sites:
		if Game.site_stars(id) < 5: continue
		var s: Dictionary = Game.site(id)
		fx.burst(Vector3(s.x, height(id) * (0.3 + randf() * 0.7), s.z), 2, ["#ffc629", "#fff3bd"], {"w": s.w * 0.8, "d": s.d * 0.8, "speed": 1.2, "up": 1.0, "spread": 0.3, "life": 1.4, "size": 0.18, "g": -0.6})

## Anything flying shrinks away before it gets in front of the camera.
func _fly() -> void:
	var m: Dictionary = Game.data.map
	var show := smoothstep(92, 150, cam.dist)
	for i in clouds.size():
		var u: Dictionary = Game.data.clouds[i]
		clouds[i].visible = show > 0.02
		if show <= 0.02: continue
		clouds[i].position = Vector3(u.x + sin(clock * 0.02 + i) * 14, u.y + sin(clock * 0.3 + i) * 0.5, u.z + cos(clock * 0.017 + i * 2) * 10)
		clouds[i].basis = Basis(Vector3.UP, -0.785).scaled(Vector3.ONE * u.s * maxf(0.01, show))
	var up := 0
	var near := false
	for n in birds.instance_count:
		var f := n / 5
		var i := n % 5
		var a := clock * (-0.085 if f else 0.07) + f * 2
		var w := ((i + 1) >> 1) * (1 if i % 2 else -1)
		var b := a - absi(w) * 0.045 * (-1 if f else 1)
		var r := (62 if f else 44) + w * 2.0
		var p := Vector3(m.x + cos(b) * r * 1.2, 17 + f * 4 + sin(clock * 0.7 + i) * 0.5, sin(b) * r)
		if i == 0: near = Glide.sees(p)        # one for the whole flock, they keep close together
		if not near: continue
		var s: float = 0.8 * maxf(0.001, smoothstep(0.33, 0.56, p.distance_to(eye.position) / cam.dist))
		birds.set_instance_transform(up, Transform3D(Basis(Vector3.UP, -b + (PI if f else 0.0)) * Basis.from_scale(Vector3(s, s * sin(clock * 8 + i * 1.3), s)), p))
		up += 1
	birds.visible_instance_count = up

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: Game.save()

# ---- pictures for checking: godot --path . -- shot=file.png hour=12 look=4 x=18 z=-21 dist=68 open=trevi run=20 ----
func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		if q.size() == 2: shot[q[0]] = q[1]
	if not shot.has("shot"):
		shot = {}
		return
	Game.saving = false
	seed(7)
	Game.away = 0
	Game.day = float(shot.get("hour", "12")) * 30
	preview = int(shot.get("look", "0"))
	mood.force = float(shot.get("snow", "0"))
	Game.year = float(shot.get("season", "1")) + 0.5
	if shot.has("lang"): Game.w.lang = shot.lang
	mood.tryst = shot.has("pair")
	extras.refresh()
	Game.coins = 1234567
	if shot.has("tutorial"):   # tutorial=6: this step of the tutorial (scripts/tutorial.gd)
		Game.coins = 20
		Game.w.tutorial = int(shot.tutorial)
	if shot.has("transit"):
		for t in Game.data.get("transit", []): Game.s.transit[t.id] = int(shot.transit)
	if shot.has("open"):
		for i in Game.sites.size(): Game.levels[Game.sites[i]] = [30, 26, 12, 10, 8, 5, 3, 1][i]
	if shot.has("lines"):
		for id in Game.sites: if Game.has_queue(id): Game.s.lines[id] = int(shot.lines)
	for k in cam:
		if shot.has(k): aim[k] = float(shot[k])
		cam[k] = aim[k]
	shot.n = 0
	shot.ms = 0.0

func _take_shot() -> void:
	shot.n += 1
	if shot.n == 2:
		if shot.has("buy"):   # projects are paid for as in the game
			Game.coins = 1e12
			for id in shot.buy.split(","): print("built ", id, " ", Game.build(id), ", again ", Game.build(id), ", income x", snappedf(Game.city_mult(), 0.01))
			for k in cam:   # building moves the camera to the new thing: keep the picture that was asked for
				if shot.has(k): aim[k] = float(shot[k]); cam[k] = aim[k]
		if shot.has("stars"):   # stars=parking buys everything it has, one step after the other
			Game.coins = 1e15
			for i in 7: print("bought ", shot.stars, " ", Game.build_transit(shot.stars), ", level ", Game.transit_level(shot.stars), ", look ", transit.places[shot.stars].look, ", income x", snappedf(Game.transit_mult(), 0.01))
		if shot.has("vip"):
			people.spawn_vip()
			vip_in = 999
		if shot.has("hire"): Game.s.guides[shot.hire] = 1
		_simulate(int(float(shot.get("run", "10")) / float(shot.get("step", "0.05"))))   # let the city run for a while first
		if shot.has("rose"):   # until Matteo sells one
			for i in 4000:
				_simulate(1)
				if people.list.any(func(q): return q.buy > 0): break
		if shot.has("park"):   # until a car is on the ramp: park=up or park=down
			_simulate(4000, func(): return parking.guests.any(func(g): return g.state == shot.park and g.s > 5.5))
		if shot.has("vip") and people.vip:
			aim.x = people.vip.pos.x; aim.z = people.vip.pos.z; aim.dist = 36
		if shot.has("bus"):   # look at a bus, best one that is at a stop
			var all := traffic.cars.filter(func(c): return c.loop and c.pos != Vector2.INF)
			all.sort_custom(func(a, b): return a.dwell > b.dwell)
			if not all.is_empty():
				aim.x = all[0].pos.x; aim.z = all[0].pos.y
		if shot.has("check"):
			_check()
			get_tree().quit()
			return
		if DisplayServer.get_name() == "headless":   # nothing is drawn, so there is no picture to take: only the simulation counts
			for fault in faults: printerr("FAILED: ", fault)
			get_tree().quit(0 if faults.is_empty() else 1)
			return
		if shot.has("rich"):   # long numbers, a party and the frame rate: the fullest top bar there is
			Game.s.coins = float(shot.rich)
			Game.w.gems = 1250
			Game.w.festa = 754.0
			Game.tourism.rate_now = float(shot.rich) / 7
			ui.show_fps = true
		if shot.has("open") and Game.sites.has(shot.open): ui.open(shot.open)   # open=1 only raises every sight
		if shot.has("tab"): ui.tab = shot.tab
		if shot.has("page"): ui.page = shot.page
		if shot.has("panel"): ui.show_panel(shot.panel)
		if shot.has("world"):
			ui.world.open()
			if shot.has("pick"): ui.world.pick(shot.pick)
			if shot.has("cities"):
				ui.world.city_list = true
				ui.world.refresh()
		if shot.has("go") and Game.city != shot.go:
			Game.w.openAll = true
			ui.world.open()
			travel(shot.go)
		for k in cam: cam[k] = aim[k]
	if flying: return
	if shot.n == 30: shot.t0 = Time.get_ticks_usec()   # real time: the frame delta stops at 8 physics steps
	if shot.n < 90: return
	shot.ms = (Time.get_ticks_usec() - shot.t0) / 1000.0
	var vp := get_viewport()
	print("drawn: picture %d triangles / %d calls, shadows %d triangles / %d calls" % [vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png(shot.shot)
	print("frame %.2f ms, script %.2f ms, people %d, cars %d, draw calls %d, triangles %d" % [shot.ms / 60, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, people.list.size(),
		traffic.cars.filter(func(c): return not c.segs.is_empty()).size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()

## What must never happen in a simulation, and did. Without a screen the game then ends with exit code 1, see the workflow.
var faults: Array[String] = []

## Runs the city without drawing it and counts everything that should not happen.
func _simulate(steps: int, until := Callable()) -> void:
	var step := float(shot.get("step", "0.05"))   # seconds; step=0.0166 runs like a fast device
	var r := {"trips": 0, "car hits car": 0, "car hits person": 0, "waiting > 20 s": 0, "in": 0, "left": 0, "on road": 0, "train hits": 0, "through a line": 0}
	var was_at := {}
	var cut := {}
	var before := {}
	var stuck := {}
	var jam := {"cars": 0.0, "standing": 0.0, "longest": 0.0, "over 60 s": {}, "n": 0}
	var still := {}   # car -> seconds since it last got anywhere
	var start := Time.get_ticks_usec()
	var busy := 0
	var part := [0, 0, 0]
	for i in steps:
		if until.is_valid() and until.call(): break
		clock += step
		if shot.has("clock"): Game.tick(step)
		else: Game.tourism.tick(step)
		var t0 := Time.get_ticks_usec()
		people.update(clock, step)
		var t1 := Time.get_ticks_usec()
		for q in people.list:
			var now := Vector2(q.pos.x, q.pos.z)
			var bad := "" if q.hidden else _through_line(q, was_at.get(q, now), now)
			was_at[q] = now
			if bad == "": cut.erase(q)
			elif not cut.has(q):
				cut[q] = true
				r["through a line"] += 1
				if shot.has("where"): print("through the line of ", bad, " ", q.state, " ", q.kind, " ", q.pos.snappedf(0.1), " slot ", q.slot)
		signals.update(step)
		buses.update(step)
		traffic.update(clock, step, night.night)
		var t2 := Time.get_ticks_usec()
		transit.update(step)
		parking.update(step)
		part[0] += t1 - t0; part[1] += t2 - t1; part[2] += Time.get_ticks_usec() - t2
		busy += Time.get_ticks_usec() - t0
		if i % 4: continue
		var on := traffic.cars.filter(func(c): return c.pos != Vector2.INF and c.gone == 0)
		jam.n += 1
		for c in traffic.cars:
			if c.segs.is_empty() or c.errand or not c.on:
				still.erase(c)
				continue
			var was: Array = still.get(c, [c.done, 0.0])
			still[c] = [c.done, 0.0] if absf(c.done - was[0]) > 1.0 else [was[0], was[1] + step * 4]
			jam.cars += 1
			if c.v < 0.3: jam.standing += 1
			jam.longest = maxf(jam.longest, still[c][1])
			if still[c][1] > 60: jam["over 60 s"][c] = true
		for c in traffic.cars:
			if before.get(c) == true and c.segs.is_empty(): r.trips += 1
			before[c] = not c.segs.is_empty()
		for c in on:
			if not transit.under_train(c.pos.x, c.pos.y, c.half): continue
			r["train hits"] += 1
			if shot.has("where"): print("train hits ", c.kind, " at ", c.pos, " v ", snappedf(c.v, 0.1), " still ", snappedf(c.still, 0.1), " way ", c.segs[c.si].a, ">", c.segs[c.si].b, " ", c.segs[c.si].node, " d ", snappedf(c.d, 0.1), "/", snappedf(c.segs[c.si].length, 0.1), " lead ", c.lead != null)
		for q in people.list: if not q.hidden and transit.under_train(q.pos.x, q.pos.z, 0.2): r["train hits"] += 1
		for a in on.size():
			for b in a:
				var d: Vector2 = on[a].pos - on[b].pos
				if d.length() < 4:
					var f := Vector2(sin(on[a].ry), cos(on[a].ry))
					if absf(d.dot(f)) < (on[a].half + on[b].half) * 0.85 and absf(d.cross(f)) < 0.95 and cos(on[a].ry - on[b].ry) > 0.8: r["car hits car"] += 1
		for q in people.list:
			if q.pos.y > 0.2 or q.hidden: continue
			for c in on:
				var d := Vector2(q.pos.x, q.pos.z) - (c.pos as Vector2)
				if d.length() > 2: continue
				var f := Vector2(sin(c.ry), cos(c.ry))
				if absf(d.dot(f)) < c.half and absf(d.cross(f)) < 0.6:
					r["car hits person"] += 1
					if shot.has("where"): print("hit by ", c.kind, " from the car park" if c.errand else "", " v ", snappedf(c.v, 0.1), " still ", snappedf(c.still, 0.1), " at ", c.pos, " along ", snappedf(d.dot(f), 0.1), " person ", q.state, " ", q.kind, " ", q.pos.snappedf(0.1), " moving ", q.moving, " crossing ", people.zebra(q.pos.x, q.pos.z), " in turn ", c.segs[c.si].node if not c.segs.is_empty() else "")
			var cell := people.cell(q.pos.x, q.pos.z)
			if q.state in ["walk", "leave", "to_stop", "errand"] and cell >= 0 and people.ok[cell] == 0 and q.leg > q.porch:
				r["on road"] += 1
				if shot.has("where"): print("off by ", _off_by(q.pos), " ", q.state, " ", q.pos.snappedf(0.1), " leg ", q.leg)
			if q.state in ["walk", "leave", "to_stop", "errand"] and not q.moving:
				stuck[q] = stuck.get(q, 0) + 1
				if stuck[q] == 100:
					r["waiting > 20 s"] += 1
					if shot.has("where"): print("stuck ", q.state, " ", q.pos.snappedf(0.1), " held ", q.held, " hidden ", q.hidden)
			else: stuck.erase(q)
	for id in Game.sites: r[id] = [people.shown(id), people.waiting(id)]
	var tour := Game.tourism
	var by := {}
	for q in people.list: by[q.kind + q.state] = by.get(q.kind + q.state, 0) + 1
	print("people: ", by, " in town ", tour.in_city(), " of ", tour.city_cap(), ", visits ", tour.stats().visits, " skipped ", tour.stats().skipped, " gave up ", tour.stats().gave_up, " left ", tour.stats().left, ", sights each %.1f, stay %.0f s" % [tour.avg_sights(), tour.avg_stay()])
	if buses.on: print("bus: got on ", buses.rode, ", got off ", buses.came, ", waiting ", buses.stops.map(func(s): return "%s %d" % [s.id, s.waiting.size()]))
	if not parking.d.is_empty(): print("parking: ", parking.came, " came back, ", parking.guests.map(func(g): return g.state))
	print("traffic: %d arrived, %d gave up, %.0f cars at a time, %.0f %% standing, longest wait %.0f s, %d cars waited over 60 s" % [traffic.arrived, traffic.gave_up, jam.cars / jam.n, 100 * jam.standing / maxf(1, jam.cars), jam.longest, jam["over 60 s"].size()])
	print("simulated ", roundi(steps * step), " s: ", r, " script per frame ", busy / maxi(1, steps), " us (people, traffic, rest: ", part.map(func(v): return v / maxi(1, steps)), "), total ", (Time.get_ticks_usec() - start) / 1000, " ms")
	for kind in ["train hits", "through a line"]:
		if r[kind]: faults.append("%s: %d" % [kind, r[kind]])
	if traffic.gave_up: faults.append("cars that gave up: %d" % traffic.gave_up)

## The sight whose waiting line somebody cut across with this step, or "". Those in line have to stay in their lane.
func _through_line(q: People.Person, a: Vector2, b: Vector2) -> String:
	for id in people.places:
		var s: Array[Vector2] = people.places[id].slots
		if s.is_empty() or s[0].distance_to(b) > 20: continue
		var off := INF
		for i in s.size():
			var c := s[i]
			var d := s[i + 1] if i + 1 < s.size() else Vector2(Game.site(id).tail[0], Game.site(id).tail[1])
			off = minf(off, Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b))
			if i + 1 == s.size(): continue   # anybody may pass the open end
			if absf((b - a).normalized().cross((d - c).normalized())) < 0.3: continue
			var x = Geometry2D.segment_intersects_segment(a, b, c, d)
			# a step round a corner of the lane begins and ends on it, that is no crossing
			if x != null and minf(x.distance_to(c), x.distance_to(d)) > 0.05 and minf(x.distance_to(a), x.distance_to(b)) > 0.01: return id
		if q.state == "queue" and q.place == people.places[id] and off > 0.2: return id
	return ""

## How far a point is from the nearest place where people may walk.
func _off_by(p: Vector3) -> float:
	for r in range(1, 12):
		for k in 24:
			var v := Vector2.from_angle(TAU * k / 24) * r * 0.1
			var c := people.cell(p.x + v.x, p.z + v.y)
			if c >= 0 and people.ok[c] > 0: return r * 0.1
	return 9.0

## check=<file>: every placed thing of the scene as triangles, for tools/scene_check.py (things inside houses, floating, sunk).
func _check() -> void:
	var things := []   # [name, mesh, where]
	for c in get_children():
		if c.name == "Town":
			for t: MeshInstance3D in c.get_children(): things.append(["town " + str(t.name), t.mesh, t.global_transform])
	for id in sites:
		var v: Site = sites[id]
		if v.body.mesh: things.append(["site " + id, v.body.mesh, v.body.global_transform])
	var stack: Array[Node] = [transit, parking, extras, signals, night, traffic]
	for c in get_children(): if c is MeshInstance3D: stack.append(c)
	for id in sites: stack.append(sites[id].node)
	var seen := {}
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if seen.has(n): continue
		seen[n] = 1
		if n is MeshInstance3D and n.mesh and n.is_visible_in_tree() and not (n.get_parent() and n.get_parent().name == "Town"):
			if n in sites.values().map(func(v): return v.body): continue
			things.append([str(n.get_parent().name) + "/" + n.mesh.resource_path.get_file(), n.mesh, n.global_transform])
	for c in get_children():
		if c is MultiMeshInstance3D and c.multimesh.mesh and c.multimesh.mesh.resource_path != "":
			for i in c.multimesh.instance_count: things.append(["%s #%d" % [c.multimesh.mesh.resource_path.get_file(), i], c.multimesh.mesh, c.multimesh.get_instance_transform(i)])
	var f := FileAccess.open(shot.check, FileAccess.WRITE)
	var names := []
	for th in things:
		var m: Mesh = th[1]
		var xf: Transform3D = th[2]
		var out := PackedFloat32Array()
		for si in m.get_surface_count():
			var a := m.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else range(v.size())
			for k in idx:
				var p := xf * v[k]
				out.append(p.x); out.append(p.y); out.append(p.z)
		f.store_32(out.size() / 9)
		f.store_buffer(out.to_byte_array())
		names.append(th[0])
	FileAccess.open(shot.check + ".json", FileAccess.WRITE).store_string(JSON.stringify(names))
	print("dumped ", things.size(), " things")
