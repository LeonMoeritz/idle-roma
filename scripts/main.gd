class_name Main extends Node3D
## Builds the city, runs the frame and answers what happens in the game (Game sends the signals).
## The camera is in camera_rig.gd, touch and mouse in map_input.gd, pictures and simulations for checking in dev/.

const SUN := Vector3(-0.46, 1, 0.62)
## What streets, pavements and yards are made of, as tiles of tools/detail.py: 1 cobbles, 2 setts, 3 slabs, 7 sand, 8 asphalt; last: browns with more green than this are rock (Abu Simbel) or iron (Eiffel Tower) instead of wood
const WAYS := {"rome": Vector4(8, 3, 3, 9), "paris": Vector4(8, 3, 7, 0.62), "cairo": Vector4(8, 3, 7, 0.635), "kyoto": Vector4(8, 3, 7, 9), "gastein": Vector4(8, 2, 2, 9), "berlin": Vector4(8, 3, 3, 9), "shanghai": Vector4(8, 3, 3, 9)}
const OLD := {"gastein": Vector3(3, -22, 31)}      # only the mountain town has cobbled streets, and only around its bridge and the waterfall: x, z, how far
const DUST := ["#fff3dc", "#e9cfa2", "#d9bf92"]
const CONFETTI := ["#d92f36", "#ffc629", "#ffffff", "#7d2f86", "#35b89a", "#ff6fa3"]

class Site:
	var id := ""
	var s: Dictionary
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	var desk: MeshInstance3D     # the second ticket desk, and the sign of the fast lane
	var fast: MeshInstance3D
	var line: MeshInstance3D     # ropes and ticket desk of the waiting line, one model per level (tools/queues.py)
	var closed: MeshInstance3D
	var look := -1
	var dark := false            # closed for the night, all lights out ("dark" in the data)
	var pop := 1.0
	var paid_at := 0.0
	var owed := 0.0

var sites := {}
var preview := 0
var selected := ""
var sun := DirectionalLight3D.new()
var env := Environment.new()
var mat := ShaderMaterial.new()
var land := ShaderMaterial.new()      # the same for the ground around the city: a hillside close to the camera must not dissolve like a tower (camera_rig.gd)
var night := Night.new()
var quality := Quality.new()
var sunlight := Sunlight.new()
var hollows := Hollows.new()
var light_show := LightShow.new()
var beams := Beams.new()
var metro := Metro.new()
var firmament := Firmament.new()
var afar := Afar.new()
var rising := Rising.new()
var layers := {}            # city project -> the tiles of the town it adds (tools/tile_models.gd)
var blend := Blend.new()
var plate := Plate.new()
var people := People.new()
var watch := Watch.new()              # the lights on all tourists
var traffic := Traffic.new()
var signals := Signals.new()
var buses := Buses.new()
var fx := Fx.new()
var extras := Extras.new()
var decor := Decor.new()          # what gems buy to look at
var wildlife := Wildlife.new()      # on the mountains around a town, if it has any
var mood := Mood.new()
var weather := Weather.new()
var transit := Transit.new()
var parking := Parking.new()
var halls := Halls.new()         # the town hall and the house of the specialist
var services := Services.new()   # the station of the city service, its vehicle and crew
var globe := Globe.new()
var flying := false
var vip_in := 45.0              # seconds until the next famous guest
var ui := GameUI.new()
var camera := CameraRig.new()
var input := MapInput.new()
var pictures := Pictures.new()   # for checking, see shot
var frame := MeshInstance3D.new()
var clouds: Array[MeshInstance3D] = []
var birds := MultiMesh.new()
var jets := []
var flames := []
var clock := 0.0
var save_in := 5.0
var slope := {"wild": [], "open": [], "first": [], "full": []}   # the mountainside of the ski slope: one shape, wooded, then with patches of snow, then white
var shot := {}            # the words of the command line if a picture or a simulation was asked for, else empty
var loading: Loading      # the loading screen while the city is built

static var load_stats: Dictionary = {}
static var _warmed_for := ""
var _globe_ready := false
var _load_bench := false
var _load_prev := 0
var _load_t0 := 0

func _mark_load(key: String) -> void:
	if not _load_bench: return
	var now_us := Time.get_ticks_usec()
	load_stats[key] = float(now_us - _load_prev) / 1000.0
	_load_prev = now_us

## So much of the city is built. Lets the loading screen draw; pictures for checking are made without one.
func _built(done: float) -> void:
	if loading: await loading.step(done)
	if _load_bench: _load_prev = Time.get_ticks_usec()

func _ready() -> void:
	set_process(false)               # nothing moves before everything is there
	quality.set_process(false)
	LivePart.forget()
	var checking := false
	var args := OS.get_cmdline_user_args()
	var crowd_arg := -1
	for a in args:
		if a.begins_with("shot="): checking = true
		elif a == "loadbench=1": _load_bench = true
		elif a.begins_with("crowd="): crowd_arg = int(a.substr(6))
	if _load_bench:
		_load_t0 = Time.get_ticks_usec()
		_load_prev = _load_t0
	if checking and crowd_arg >= 0: Game.stress.people = crowd_arg
	if "full=1" in args:      # every city can be checked at full load
		Game.full = true
		Game.saving = false
		Game.enter(Game.city)
	for a in args:   # pictures for checking can be taken in any city
		if a.begins_with("city=") and a.substr(5) != Game.city:
			Game.saving = false
			Game.enter(a.substr(5))
	GameUI.fit(get_window())
	_mark_load("init_args_ms")
	if not checking:
		loading = Loading.current()
		if not loading: loading = Loading.open()
		get_viewport().disable_3d = true   # behind the loading screen nobody sees the city
		await _built(0.05)
		if Game.data.is_empty():           # the web page has fetched another city
			while not await loading.fetch(Game.city): await loading.sorry()
			Game.enter(Game.city)
	mat.shader = preload("res://shaders/lowpoly.gdshader")
	land.shader = mat.shader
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
	camera.main = self
	add_child(camera)
	input.main = self
	input.camera = camera
	add_child(input)
	input.set_process_unhandled_input(false)   # only now: a node starts to listen when it is added
	pictures.main = self
	pictures.simulation.main = self
	await _build_town()
	rising.fx = fx
	for n in [firmament, afar, night, light_show, metro, people, watch, traffic, signals, fx, extras, decor, wildlife, mood, weather, transit, parking, services, halls, globe, quality, sunlight, hollows, beams, plate, blend]: add_child(n)
	if _load_bench: load_stats["globe_setup_ms"] = 0.0
	extras.setup(mat)
	wildlife.setup()
	mood.setup(mat)
	_mark_load("sites_side_rest_ms")
	await _built(0.6)
	camera.start()
	var _t_sub := Time.get_ticks_usec() if _load_bench else 0
	night.setup(sun, env)
	if _load_bench: load_stats["night_setup_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
	light_show.setup()
	metro.setup(self)
	people.traffic = traffic
	people.buses = buses
	people.metro = metro
	traffic.buses = buses
	traffic.signals = signals
	people.stage_of = stage
	traffic.people = people
	traffic.mat = ShaderMaterial.new()
	traffic.mat.shader = mat.shader
	traffic.mat.set_shader_parameter("drives", 1.0)
	var gold := ShaderMaterial.new()   # the famous guest has no label: a shimmer gives him away
	gold.shader = mat.shader
	gold.set_shader_parameter("shine", 1.0)
	people.robe_mat = gold
	people.rose_mat = mat
	people.rose_bought.connect(_on_rose)
	people.before_rails = transit.before_rails
	people.blocked = func(x: float, z: float) -> bool: return parking.blocked(x, z) or services.blocked(x, z) or transit.shut(x, z)
	pictures.read_args()
	quality.setup(sun, sunlight, shot.is_empty())
	if not shot.is_empty(): Game.w.lens = shot.get("lens", "off")      # lens=tiny or film
	var lens := Lens.new()
	lens.main = self
	add_child(lens)
	if shot.has("crowd") and Game.stress.people != int(shot.crowd):   # crowd=2000: so many tourists, as on the developer page
		Game.stress.people = int(shot.crowd)
		Game.enter(Game.city)
		_built_up_cache.clear()
	_t_sub = Time.get_ticks_usec() if _load_bench else 0
	people.setup()
	if _load_bench: load_stats["people_setup_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
	watch.setup(people.clothes, people.mm.instance_count)
	weather.setup()
	weather.lightning.thunder.connect(func(): ui.sound("thunder"))
	if people.life:
		people.life.build(mat)
		people.scenes.build(mat)
	_mark_load("night_people_ms")
	await _built(0.68)
	_t_sub = Time.get_ticks_usec() if _load_bench else 0
	signals.setup()
	if _load_bench:
		load_stats["signals_setup_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
		_t_sub = Time.get_ticks_usec()
	if shot.has("load"): for k in Game.data.traffic.counts: if k != "vespa": Game.data.traffic.counts[k] *= float(shot.load)   # load=5: five times the cars
	traffic.setup()
	if _load_bench: load_stats["traffic_setup_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
	_mark_load("signals_traffic_ms")
	await _built(0.78)
	buses.setup(people, traffic)
	metro.open(people)
	transit.main = self
	traffic.shut = transit.shut
	transit.setup(mat)
	people.transit_level = transit.level
	parking.traffic = traffic
	parking.people = people
	parking.level = func(id: String) -> int: return 0 if "parking" in shot.get("off", "").split(",") else transit.level(id)
	parking.setup()
	services.main = self
	services.setup(mat)
	halls.main = self
	halls.setup(mat)
	_mark_load("transit_park_svc_halls_ms")
	await _built(0.85)
	fx.setup()
	decor.main = self
	decor.setup()
	_projects()
	ui.main = self
	_t_sub = Time.get_ticks_usec() if _load_bench else 0
	add_child(ui)
	if _load_bench: load_stats["ui_setup_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
	for id in _built_up(): refresh(id)
	_t_sub = Time.get_ticks_usec() if _load_bench else 0
	_relight()
	if _load_bench: load_stats["relight_ms"] = float(Time.get_ticks_usec() - _t_sub) / 1000.0
	_mark_load("fx_decor_ui_relight_ms")
	await _built(0.92)
	people.populate()
	sunlight.setup(sun, camera.eye)
	var geoms: Array = find_children("*", "GeometryInstance3D", true, false) if Sunlight.used else []
	hollows.setup(sunlight, geoms)
	beams.setup(camera.eye)
	plate.setup(camera.eye, sunlight, geoms)
	blend.setup(plate, hollows.box, not quality.lame or not shot.is_empty())
	Game.upgraded.connect(_on_upgrade)
	Game.stage_reached.connect(_on_grow)
	Game.unlocked.connect(_on_grow)
	Game.hired.connect(func(_id): ui.sound("up"))
	Game.lined.connect(_on_lined)
	Game.paid.connect(_on_paid)
	Game.built.connect(_on_built)
	Game.transit_built.connect(_on_transit)
	Game.festa_started.connect(_on_festa)
	Game.decorated.connect(_on_decorated)
	Game.service_built.connect(_on_service)
	Game.hotel_built.connect(func(): _on_grow(Hotel.id()))
	Game.slept.connect(_on_slept)
	Game.service_called.connect(func(): if not CityService.job.is_empty() and CityService.job.state == "open": ui.sound("vip"))
	Game.service_done.connect(_on_helped)
	Game.wish_made.connect(func(_q): ui.sound("vip"))
	Game.wish_granted.connect(_on_wish)
	Game.found.connect(func(c, _list): if c == Game.city and halls.houses.has("lab"): halls.cheer("lab"))
	Game.hall_built.connect(_on_house.bind("hall"))
	Game.lab_built.connect(_on_house.bind("lab"))
	Game.discovered.connect(func(_id): ui.sound("vip"))
	Game.visitor_came.connect(func(_id): ui.sound("vip"))
	Game.gem_made.connect(func(): if halls.houses.has("hall") and not globe.on and not ui.title: ui.float_text(halls.top("hall"), "+1", "gem"))
	Game.tossed.connect(_on_tossed)
	Game.splurged.connect(func(t, c): if t.body and not globe.on and not ui.title: ui.float_text(t.body.pos + Vector3(0, 2, 0), "+" + Texts.money(c)))
	Game.collected.connect(_on_collected)
	Game.woke.connect(ui.welcome)
	_mark_load("bake_setup_ms")
	if _load_bench:
		var cpu_sum := 0.0
		for k: String in ["init_args_ms", "town_load_ms", "outer_trees_parked_ms", "sites_build_ms", "sites_side_rest_ms", "night_people_ms", "signals_traffic_ms", "transit_park_svc_halls_ms", "fx_decor_ui_relight_ms", "bake_setup_ms"]:
			cpu_sum += float(load_stats.get(k, 0.0))
		load_stats["build_cpu_total_ms"] = cpu_sum
		load_stats["sites_side_ms"] = float(load_stats.get("sites_build_ms", 0.0)) + float(load_stats.get("sites_side_rest_ms", 0.0))
	_open()

## Everything is built: raise the curtain. The first pictures take longest, so they are drawn behind it.
func _open() -> void:
	if loading:
		await _built(0.94)
		var _t_prog := Time.get_ticks_usec() if _load_bench else 0
		await Quality.programs(get_tree())
		if _load_bench: load_stats["programs_ms"] = float(Time.get_ticks_usec() - _t_prog) / 1000.0
		await _built(0.96)
	get_viewport().disable_3d = false   # SPECKS layer needs 3D enabled for warm_up(), while _process stays paused
	if loading:
		var rests := plate.on
		plate.on = false         # it changes what the camera sees, and so does the next line
		var _t_warm := Time.get_ticks_usec() if _load_bench else 0
		var _f_warm := Engine.get_frames_drawn() if _load_bench else 0
		var warm_key := "%s|%d" % [Quality.defined, int(Sunlight.used)]
		if _warmed_for != warm_key:
			await Quality.warm_up(self, camera.eye)
			_warmed_for = warm_key
		if _load_bench:
			load_stats["warm_ms"] = float(Time.get_ticks_usec() - _t_warm) / 1000.0
			load_stats["warm_frames"] = Engine.get_frames_drawn() - _f_warm
		plate.on = rests
		await _built(0.98)
	Game.s.last = Game.now()      # building the city took its time: that is no time away
	set_process(true)
	if not Game.started and (shot.is_empty() or shot.has("title")): ui.open_title()
	elif Game.away > 0: ui.show_panel("away")
	if loading:
		for i in 2: await get_tree().process_frame      # and now the city itself
		if Game.started: ui.sound("stage")   # a browser allows no sound before the first tap
		if loading.skies:       # out of the clouds and down to the streets
			camera.high = 1.0
			loading.parted.connect(func(): camera.sinking = true)
			hollows.hurry = true    # shade and shadows are taken behind the clouds: in the open they would hold up the flight
			var _t_hurry := Time.get_ticks_usec() if _load_bench else 0
			var _f_hurry := Engine.get_frames_drawn() if _load_bench else 0
			var quiet := 0.0
			for i in 60:
				await get_tree().process_frame
				quiet = quiet + get_process_delta_time() if hollows.done() and blend.done() else 0.0
				if quiet > 2 * SLOWLY: break
			hollows.hurry = false
			if _load_bench:
				load_stats["hurry_ms"] = float(Time.get_ticks_usec() - _t_hurry) / 1000.0
				load_stats["hurry_frames"] = Engine.get_frames_drawn() - _f_hurry
		if _load_bench: load_stats["finish_called_us"] = Time.get_ticks_usec()
		loading.finish()
	input.set_process_unhandled_input(true)
	quality.set_process(true)
	quality.wait(3.0)

## So many tourists or cars for a stress test, 0 = the usual (Game.stress). The city goes on meanwhile: they come and go as they always do.
func stress(what: String, many: int) -> void:
	Game.stress[what] = many
	if what == "cars": traffic.fill(many)
	else:
		people.make_room()
		watch.shapes.grow(people.mm.instance_count)

## Build the city anew.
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

## Go on with the save of another device.
func take_over(d: Dictionary) -> void:
	if flying: return
	flying = true
	var c: String = d.city if Game.cities.has(d.city) else "rome"
	var veil := Loading.open(c, true)
	await veil.covered()
	if await veil.fetch(c): Game.take_over(d)
	else: await veil.sorry()     # nothing is changed
	get_tree().reload_current_scene()

func mesh(model: String, parent: Node3D = self, cast := true, material: Material = mat) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load(model) if model.begins_with("res://") else Game.res(model)
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = Ground.top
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
			mm.set_instance_transform(n, Relief.lift(xforms[i]))
			if not extra.is_empty():
				mm.set_instance_custom_data(n, extra[i])
				mm.set_instance_color(n, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Ground.tell(node)
		add_child(node)
		made.append(node)
	return made

## The houses next to the town are of the same kind as those in it (exportOuter() in tools/export.js): eight looks, every other one a floor
## lower. t = place and size of a house that is a metre in every direction.
const TOWERS := [5.6, 6.4, 7.2, 8.6, 15.4, 17.6, 19.8, 21.1, 22.1, 23.4, 27.2, 28.8, 31.2, 32.8, 34.4, 36.8, 8.8, 19.2, 24.8, 30.4]      # as in tools/web/js/estates.js
func _outer(t: Transform3D, homes: Dictionary) -> void:
	var size := t.basis.get_scale()
	var tall := size.y > 4.0
	var i := (homes.size() * 3 + absi(roundi(t.origin.x * 7 + t.origin.z * 11))) % 4 * 2 + int(tall)      # not the same look side by side
	var high := 3.25 if Game.city == "kyoto" else 4.9 if tall else 3.35
	homes.get_or_add(i, []).append(Transform3D(t.basis.orthonormalized() * Basis.from_scale(Vector3(size.x / 6.5, clampf(size.y / high, 0.94, 1.14), size.z / 5.85)), t.origin))

func _build_town() -> void:
	Far.kinds.clear()
	var _t_g := Time.get_ticks_usec() if _load_bench else 0
	Ground.open(Game.city)
	if _load_bench: load_stats["ground_open_ms"] = float(Time.get_ticks_usec() - _t_g) / 1000.0
	# The still city in squares (tools/tile_models.gd): only what the camera or the sun can see is drawn.
	var town_at := "res://models/%s/town.scn" % Game.city
	var has_town := ResourceLoader.exists(town_at)
	if has_town:
		var town: Node3D = load(town_at).instantiate()
		for t: MeshInstance3D in town.get_children():   # each tile keeps its own shadow setting
			t.material_override = land if t.name.begins_with("tg") else mat      # tg...: the ground around the city (tools/tile_models.gd)
			if t.name.begins_with("tp_"): layers.get_or_add(t.name.get_slice("_", 1), []).append(t)
			Ground.tell(t)
			Plate.still(t)
		if Game.data.has("bare") and not Relief.on: Roads.strip(town, Game.data.bare, Game.data.crossings)
		add_child(town)
	else:
		for q in Game.data.statics:
			if not Game.res(q.name).get_surface_count(): continue
			var part := mesh(q.name, self, q.cast)
			Plate.still(part)
			if q.has("project"): layers[q.project] = [part]
	River.build(self)
	if Game.has_res("islands"): Plate.still(mesh("islands", self))      # between the lanes (tools/islands.py)
	if Game.has_res("outer_harbour"): Plate.still(mesh("outer_harbour", self))      # moored along the quays
	_mark_load("town_load_ms")
	await _built(0.2)
	# Around the centre lies the rest of the city: simple houses that dissolve into the haze (see tools/outskirts.py).
	RenderingServer.global_shader_parameter_set("g_detail", load("res://textures/detail.png"))
	RenderingServer.global_shader_parameter_set("g_ways", WAYS.get(Game.city, WAYS.rome))
	RenderingServer.global_shader_parameter_set("g_old", OLD.get(Game.city, Vector3.ZERO))
	RenderingServer.global_shader_parameter_set("g_edge", load("res://textures/%s_edge.png" % Game.city))
	if not has_town: Plate.still(mesh("around_ground", self, false))   # else it is among the squares
	if Game.data.has("slope"):
		slope.wild.append(mesh("slope_wild", self, false))
		slope.first.append(mesh("slope_first", self, false))
		slope.full.append(mesh("slope_open", self, false))
		for k in slope: for n in slope[k]:
			n.position.y = Relief.rise(Game.site(Game.data.slope).x, Game.site(Game.data.slope).z)
			Plate.still(n)
	var tinted := ShaderMaterial.new()
	tinted.shader = preload("res://shaders/tinted.gdshader")
	var roofs: Array = Game.data.around.roofs.map(func(c): return Color(c).srgb_to_linear())
	var homes := {}
	for name in Game.data.around.houses:
		var q: Array = Game.data.around.houses[name]
		var xforms := []
		var tints := []
		for i in q.size() / 7:
			var o := i * 7
			xforms.append(Transform3D(Basis(Vector3.UP, q[o + 2]) * Basis.from_scale(Vector3(q[o + 3], q[o + 5], q[o + 4])), Vector3(q[o], -0.12, q[o + 1])))
			tints.append(roofs[int(q[o + 6]) % roofs.size()])
		if name.begins_with("around_far") or not ResourceLoader.exists("res://models/%s/outer0.res" % Game.city):
			for n in _tiled(Game.res(name), xforms, tints, tinted, not name.begins_with("around_far")): Plate.still(n)
			continue
		for i in xforms.size():
			var t: Transform3D = xforms[i]
			var own := int(q[i * 7 + 6])
			if Game.city != "shanghai": _outer(t, homes)
			else: homes.get_or_add(own, []).append(Transform3D(t.basis.orthonormalized() * Basis.from_scale(Vector3(q[i * 7 + 3] / (6.5 if own < 16 else 5.2), clampf(q[i * 7 + 5] / TOWERS[own], 0.92, 1.1), q[i * 7 + 4] / (5.85 if own < 16 else 3.4))), t.origin))      # tools/towers.py
	for i in homes: for n in _tiled(Game.res("outer%d" % i), homes[i], [], mat, true): Plate.still(n)
	_mark_load("outer_houses_ms")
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
		var a: Array = q.at
		var xforms := []
		for i in a.size() / 16:
			var o := i * 16
			xforms.append(Transform3D(Basis(Vector3(a[o], a[o + 1], a[o + 2]), Vector3(a[o + 4], a[o + 5], a[o + 6]), Vector3(a[o + 8], a[o + 9], a[o + 10])), Vector3(a[o + 12], a[o + 13], a[o + 14])))
		var made := _tiled(Game.res(q.name), xforms, [], mat if q.name.begins_with("around_low") else leafy, not q.name.begins_with("around_low"))   # grass and flowers throw no shadow
		if not q.name.begins_with("around_low"): for n in made: Far.add(n.multimesh, "res://models/%s/%s.res" % [Game.city, q.name], true)
		if q.has("when"): slope[q.when].append_array(made)
	for q in Game.data.get("parked", []):      # cars that nobody drives (tools/parked.py)
		var a: Array = q.at
		var xforms := []
		for i in a.size() / 16:
			var o := i * 16
			xforms.append(Transform3D(Basis(Vector3(a[o], a[o + 1], a[o + 2]), Vector3(a[o + 4], a[o + 5], a[o + 6]), Vector3(a[o + 8], a[o + 9], a[o + 10])), Vector3(a[o + 12], a[o + 13], a[o + 14])))
		for n in _tiled(load(Traffic.vehicle(q.car if q.car == "bus" else "car_" + q.car)), xforms, q.paint.map(func(c): return Color(Color(c).srgb_to_linear(), 0)), tinted, true):
			Plate.still(n)
			if q.car != "bus": Far.add(n.multimesh, Traffic.vehicle("car_" + q.car))
	_mark_load("trees_parked_ms")
	if _load_bench: load_stats["outer_trees_parked_ms"] = float(load_stats.get("outer_houses_ms", 0.0)) + float(load_stats.get("trees_parked_ms", 0.0))
	await _built(0.48)
	for i in Game.data.clouds.size(): clouds.append(mesh("res://models/cloud%d.res" % (i % 3), self, false))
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
	for id in Game.data.sites.keys() + _hotel():
		var v := Site.new()
		v.id = id
		v.s = Game.site(id)
		v.mat.shader = mat.shader
		v.node.position = Relief.up(Vector3(v.s.x, 0, v.s.z))
		v.node.rotation.y = v.s.ry
		add_child(v.node)
		v.body.material_override = v.mat
		Plate.still(v.body)
		v.body.transform = v.node.transform      # beside the node, which wobbles: the shader does that for the building
		add_child(v.body)
		sites[id] = v
		if not v.s.full:
			v.body.mesh = load("res://models/%s_0.res" % id)
			continue
		if id == Hotel.id(): continue      # no tickets, no line
		if Economy.has_queue(id): v.line = mesh(id + "_line0")
		if v.s.has("hours"): v.closed = mesh(id + "_closed", v.body)
		if Game.has_res(id + "_desk"): v.desk = mesh(id + "_desk")
		if Game.has_res(id + "_fast"): v.fast = mesh(id + "_fast")
		for n in [v.line, v.desk, v.fast]: if n: n.position.y = v.node.position.y
		for n in [v.line, v.closed, v.desk, v.fast]: if n: Plate.still(n)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.material_override = mat
	frame.visible = false
	add_child(frame)
	_mark_load("sites_build_ms")

# ---- attractions ----
func stage(id: String) -> int: return preview if preview else Hotel.level() if id == Hotel.id() else Economy.stage(id)

## The hotel is drawn like a sight, though it is none: what counts for both goes through these.
func _hotel() -> Array: return [Hotel.id()] if Hotel.exists() else []
var _built_up_cache: Array[String] = []
var _built_up_city := ""
var _built_up_count := -1
var _plate_power := Vector3(INF, INF, INF)
var _plate_glow: Array[float] = []
func _built_up() -> Array[String]:
	var count: int = Game.sites.size()
	if _built_up_cache.is_empty() or _built_up_city != Game.city or _built_up_count != count:
		_built_up_cache.clear()
		for id: String in Game.sites: _built_up_cache.append(id)
		if Hotel.exists(): _built_up_cache.append(Hotel.id())
		_built_up_city = Game.city
		_built_up_count = count
	return _built_up_cache

func refresh(id: String) -> bool:
	var v: Site = sites[id]
	var s := stage(id)
	if v.look == s: return false
	v.look = s
	v.body.mesh = Game.res("%s_%d%s" % [id, s, "_dark" if v.dark and s else ""])
	sunlight.stale = true
	extras.set_spin(id, v.node, v.s.stages[s], s)
	if v.dark: extras.rest(id, true)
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
	if v.desk: v.desk.visible = v.look > 0 and (Economy.has_desk(id) or preview == 5)
	if v.fast: v.fast.visible = v.look > 0 and (Economy.has_fast(id) or preview == 5)
	sunlight.stale = true

func _collect_jets() -> void:
	jets = transit.sprays()
	flames = []
	for k in _built_up():
		var st: Dictionary = Game.site(k).stages[maxi(0, sites[k].look)]
		if sites[k].dark: continue
		jets.append_array(st.jets)
		flames.append_array(st.flames)
	jets.append_array(River.sprays())

func _relight() -> void:
	var looks := {}
	var mats := {}
	for id in _built_up():
		looks[id] = sites[id].look
		mats[id] = sites[id].mat
	var dark := {}
	for id in _built_up(): dark[id] = sites[id].dark
	var lit := {}
	for id in transit.places: lit[id] = transit.places[id].look - 1
	night.refresh(looks, mats, Economy.has_project("lights") or preview == 5, lit, dark, layers.keys().filter(_has))

## Sights that are closed at night and really go dark then.
func _lights_out() -> void:
	for id in Game.sites:
		var v: Site = sites[id]
		var on: bool = v.s.get("dark", false) and not Game.is_open(id)
		if on == v.dark: continue
		v.dark = on
		v.look = -1
		refresh(id)
		_relight()

func set_preview(s: int) -> void:
	preview = s
	_projects()
	transit.refresh()
	services.refresh()
	halls.refresh()
	for id in _built_up():
		if refresh(id): sites[id].pop = 0
	people.clear_all()
	_relight()

## What city projects add to the streets.
func _projects() -> void:
	extras.refresh()
	for id: String in layers: for n: MeshInstance3D in layers[id]: n.visible = _has(id)
	people.show_folk(_has)
	light_show.allowed = not layers.has("neon") or _has("neon")
	for k in ["vespa", "bus"]: traffic.show_kind(k, _has(k))
	buses.on = _has("bus")
	metro.bought = _has("metro")
	metro.run(Metro.TRAINS if metro.bought else 1)
	signals.show_all(_has("signals"))
	traffic.roads.lights(_has("signals"))

func _has(id: String) -> bool: return Economy.has_project(id) or preview == 5 and id not in shot.get("off", "").split(",")

## The station, the airport or the car park has opened or won a star.
func _on_transit(id: String) -> void:
	ui.sound("stage")
	if not transit.places.has(id): return
	transit.refresh(id)
	_collect_jets()
	_relight()
	camera.focus_transit(id)
	var d: Dictionary = Economy.transit_info(id)
	fx.burst(Vector3(d.cx, 0.3, d.cz), 110, DUST, {"w": 20.0, "d": 20.0, "speed": 2.8, "life": 1.0, "size": 0.5, "g": 0.4, "puff": true, "up": 0.6})
	fx.burst(Vector3(d.cx, transit.height(id) * 0.6, d.cz), 150, CONFETTI, {"w": 16.0, "d": 16.0, "speed": 11.0, "spread": 0.45, "life": 3.0, "size": 0.32, "drag": 1.1, "g": 8.0})

## The town hall or the house of the specialist has a new level.
func _on_house(n: String) -> void:
	ui.sound("stage")
	halls.grown(n)

## The city service has opened or got better.
func _on_service() -> void:
	ui.sound("stage")
	services.refresh()
	var at := services.tr.origin
	camera.look(at.x, at.z, 60.0 if camera.tall() else 46.0)
	fx.burst(at + Vector3(0, 0.3, 0), 90, DUST, {"w": 9.0, "d": 7.0, "speed": 2.4, "life": 1.0, "size": 0.45, "g": 0.4, "puff": true, "up": 0.6})
	fx.burst(at + Vector3(0, 3, 0), 90, CONFETTI, {"w": 7.0, "d": 5.0, "speed": 8.0, "spread": 0.45, "life": 2.6, "size": 0.28, "drag": 1.1, "g": 8.0})

## The crew has helped: gems, or a sight everybody wants to see now.
func _on_helped(id: String, choice: String) -> void:
	var s: Dictionary = Game.site(id)
	var at := Vector3(s.x, height(id) * 0.75, s.z)
	ui.float_text(at, "+%d" % CityService.reward() if choice != "rush" else "x2", "gem" if choice != "rush" else "")
	ui.sound("stage")
	fx.burst(at, 60, ["#5fd0ff", "#b8ecff", "#ffffff"] if choice != "rush" else ["#ffc629", "#ffe27a", "#ffffff"], {"w": s.w * 0.6, "d": s.d * 0.6, "speed": 7.0, "spread": 0.5, "life": 2.0, "size": 0.26, "drag": 1.0, "g": 6.0})
	people.cheer(id, 4)

## The concierge has seen to a wish.
func _on_wish(q: Dictionary, thanks: String) -> void:
	ui.sound("stage")
	var p: People.Person = q.t.body
	if not p or p.hidden or globe.on or ui.title: return
	ui.float_text(p.pos + Vector3(0, 2, 0), thanks, Concierge.GIVES[q.guest])
	fx.burst(p.pos + Vector3(0, 1.2, 0), 30, ["#ffc629", "#ffe27a", "#ffffff"], {"w": 0.8, "d": 0.8, "speed": 3.0, "spread": 0.5, "life": 1.5, "size": 0.16, "g": 3.0})

## The famous guest has been greeted: a big tip and three gems.
func greet_vip() -> void:
	var p := people.vip
	if not p or p.state == "gone": return
	var c := Economy.vip_reward()
	ui.float_text(p.pos + Vector3(0, 2, 0), "+" + Texts.money(c))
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
	fx.throw(p.pos + Vector3(0, 0.9 * p.size, 0), to, "#ffc629", sec)
	get_tree().create_timer(sec).timeout.connect(func(): fx.burst(to, 7, ["#ffffff", "#bfe9ff", "#8fd3f5"], {"speed": 1.6, "up": 1.4, "spread": 0.5, "life": 0.55, "size": 0.12}))

## Matteo hands over a rose: it flies from his hand to the visitor, and a gem comes in.
func _on_rose(seller: People.Person, buyer: People.Person) -> void:
	await get_tree().create_timer(0.7).timeout
	if not is_instance_valid(people) or seller.state == "gone" or buyer.state == "gone": return
	fx.throw(seller.pos + Vector3(0, 0.85, 0), buyer.pos + Vector3(0, 0.7 * buyer.size, 0), "#e0213a", 0.45, 0.2)
	await get_tree().create_timer(0.45).timeout
	people.give_rose(buyer)
	Economy.sell_rose()
	ui.float_text(seller.pos + Vector3(0, 2.2, 0), "+1", "gem")

## The coins are scooped out of the water.
func _on_collected(id: String, c: float) -> void:
	var s: Dictionary = Game.site(id)
	ui.float_text(Vector3(s.x, height(id) * 0.75, s.z), "+" + Texts.money(c))
	ui.sound("coin")
	fx.burst(Vector3(s.lookAt[0], 0.6, s.lookAt[1]), 30, ["#ffc629", "#ffe27a", "#e2950f", "#ffffff"], {"w": 2.0, "speed": 6.0, "up": 1.3, "spread": 0.35, "life": 1.1, "size": 0.2})

## Street party: confetti over every open attraction.
func _on_festa() -> void:
	ui.sound("stage")
	for id in Game.sites:
		var s: Dictionary = Game.site(id)
		if stage(id): fx.burst(Vector3(s.x, 4, s.z), 40, CONFETTI, {"w": s.w, "d": s.d, "speed": 9.0, "life": 2.6, "drag": 1.0, "size": 0.3})

# ---- the world ----
func ensure_globe() -> void:
	if _globe_ready: return
	_globe_ready = true
	globe.setup(mat)

func _exit_tree() -> void:
	if not _globe_ready and is_instance_valid(globe):
		globe.ball.free()
		globe.eye.free()

func open_world() -> void:
	if globe.on: return
	ensure_globe()
	input.touches.clear()
	quality.cover(true)   # no shadows on the globe
	globe.show_globe(Game.city)

func close_world() -> void:
	if not globe.on or flying: return
	input.touches.clear()
	globe.hide_globe()
	camera.eye.current = true
	quality.cover(false)   # shadows again, if the device can afford them

## Fly over the globe and into the clouds, and build the other city behind it.
func travel(c: String) -> void:
	if flying or c == Game.city or not Economy.is_open_city(c): return
	flying = true
	ui.sound("fly")
	Game.ask_city(c)             # the flight is time to download
	ui.world.leave()
	globe.fly(Game.city, c, 2.4)
	await globe.arriving
	var veil := Loading.open(c, true)
	await veil.covered()
	if not await veil.fetch(c):  # stay where we are
		await veil.sorry()
		get_tree().reload_current_scene()
		return
	Game.travel(c)
	if Game.away > 0: veil.note.text = Game.t("+%s bank notes while you were away") % Texts.fmt(Game.away)
	Game.away = 0
	get_tree().reload_current_scene()

func _on_built(id: String) -> void:
	_projects()
	_relight()
	ui.sound("stage")
	var spots := _added(id)
	camera.visit(spots, 24.0 if id == "vespa" else 0.0)
	if spots.is_empty() or id in ["vespa", "boats", "balloon"]: return
	rising.start(layers.get(id, extras.groups[id].get_children() if extras.groups.has(id) else []), spots, Vector3(camera.aim.x, 0, camera.aim.z))

## A decoration is up: show it. Fireworks begin with a salute, whatever the hour is.
func _on_decorated(id: String) -> void:
	_relight()
	if not Gems.is_up(id): return
	if id == "fireworks": decor.salute = 5
	camera.visit(decor.spots(id))

## Where the things of a city project are, y: how high above the ground.
func _added(id: String) -> Array:
	var flat := func(x: float, z: float) -> Vector3: return Vector3(x, 0, z)
	match id:
		"gelato": return Game.data.life.carts.map(func(q): return flat.call(q[0], q[1]))
		"lights": return Game.data.cafes.halos.map(func(q): return flat.call(q[0], q[2]))
		"signals": return signals.posts.map(func(q): return flat.call(q[3][0].x, q[3][0].z))
		"vespa": return traffic.cars.filter(func(c): return c.kind == "vespa" and not c.segs.is_empty()).map(func(c):      # a little ahead of them, they are quick
			var p := traffic.at(c.segs[c.si], minf(c.d + 8, c.segs[c.si].length))
			return flat.call(p.x, p.y))
		"bus": return buses.stops.map(func(q): return flat.call(q.stand.x, q.stand.y))
		"metro": return metro.places()
		"boats": return extras.sailing(clock + 3).map(func(p): return flat.call(p.x, p.z))      # the camera gets there first, then they pass by
		"balloon": return Game.data.extras.balloons.map(func(q): return Vector3(q.x, maxf(0, q.y - Relief.around(q.x, q.z) - Ground.at(q.x, q.z)), q.z))
	if layers.has(id): return Game.data.layers[id].spots.map(func(q): return flat.call(q[0], q[1]))
	return []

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
	camera.focus(id)
	ui.sound("stage")
	if preview: return
	var v: Site = sites[id]
	refresh(id)
	_relight()
	if id != Hotel.id(): people.reseat(id)
	v.pop = -0.6
	fx.burst(Vector3(v.s.x, 0.3, v.s.z), 110, DUST, {"w": v.s.w, "d": v.s.d, "speed": 2.8, "life": 1.0, "size": 0.5, "g": 0.4, "puff": true, "up": 0.6})
	fx.burst(Vector3(v.s.x, height(id) * 0.6, v.s.z), 150, CONFETTI, {"w": v.s.w * 0.7, "d": v.s.d * 0.7, "speed": 11.0, "spread": 0.45, "life": 3.0, "size": 0.32, "drag": 1.1, "g": 8.0})
	people.cheer(id, 4)

func _on_paid(id: String, c: float) -> void:
	var v: Site = sites[id]
	v.owed += c
	if clock - v.paid_at < 0.9: return
	v.paid_at = clock
	ui.float_text(Vector3(v.s.x, height(id) * 0.75, v.s.z), "+" + Texts.money(v.owed))
	v.owed = 0
	if selected == id: ui.sound("coin")

## Somebody has gone to bed in the hotel and paid for the night.
func _on_slept(c: float) -> void:
	var v: Site = sites[Hotel.id()]
	v.owed += c
	if clock - v.paid_at < 0.9: return
	v.paid_at = clock
	ui.float_text(Vector3(v.s.x, height(v.id) * 0.75, v.s.z), "+" + Texts.money(v.owed))
	v.owed = 0

func height(id: String) -> float: return Game.site(id).stages[maxi(0, sites[id].look)].h

## How far away the hotel is in this direction, INF if it is not there.
func hotel_at(from: Vector3, dir: Vector3) -> float:
	var v: Site = sites[Hotel.id()]
	var inv := v.node.global_transform.translated(Vector3.UP * Ground.at(v.s.x, v.s.z)).affine_inverse()
	var hit = AABB(Vector3(-v.s.w / 2, 0, -v.s.d / 2), Vector3(v.s.w, maxf(3, height(v.id)), v.s.d)).intersects_ray(inv * from, inv.basis * dir)
	return INF if hit == null else (hit as Vector3).distance_to(inv * from)

func select(id: String) -> void:
	selected = id
	frame.visible = id != ""
	if id == "": return
	var v: Site = sites[id]
	frame.mesh = Game.res(id + "_frame")
	frame.position = Vector3(v.s.x, 0.1, v.s.z)
	frame.rotation.y = v.s.ry

# ---- every frame ----
## How wide and how high a building is while it wobbles after an upgrade (0 to 1) or grows out of the ground (from -0.6 to 0).
static func wobble(pop: float) -> Vector2:
	var p := maxf(0, pop)
	var w := sin(p * PI * 3) * (1 - p) * 0.12
	return Vector2(1 - w * 0.5, (1 + w) * (0.05 + (pop + 0.6) / 0.6 * 0.95 if pop < 0 else 1.0))

const SLOWLY := 0.1      # seconds between two looks at what changes slowly: the light, the season, closing times
var slow_in := 0.0
var was_globe := false
func _process(real: float) -> void:
	PerfTest.lap()
	var dt := minf(real, 0.05)
	clock += dt
	RenderingServer.global_shader_parameter_set("g_time", clock)
	Game.wake()
	if shot.is_empty() and (Game.w.seen or not ui.title): Game.tick(minf(real, 60))   # a new game does not begin before its title screen is left
	PerfTest.lap("economy and guests")
	if ui.title: camera.aim.az += dt * 0.05
	slow_in -= real
	if slow_in <= 0 or was_globe != globe.on:
		slow_in = SLOWLY
		was_globe = globe.on
		RenderingServer.global_shader_parameter_set("g_border", 0.0 if globe.on else 1.0)
		Ground.lift(not globe.on)
		_lights_out()
		for id in Game.sites: if sites[id].closed: sites[id].closed.visible = sites[id].look > 0 and not Game.is_open(id)
		if globe.on: night.update(12, true)
		else: night.update()
		quality.set_night(night.night > 0)
		if not globe.on: Look.update(Game.hour(), night.night, sun)
	rising.update(dt)
	if rising.busy(): sunlight.stale = true
	var growing := rising.busy()
	for id in _built_up():
		var v: Site = sites[id]
		if v.pop >= 1: continue
		growing = true
		v.pop = minf(1, v.pop + dt * 2.2)
		var w := wobble(v.pop)
		v.node.scale = Vector3(w.x, w.y, w.x)
		v.mat.set_shader_parameter("squash", Vector4(w.x, w.y, 0, 0))
	PerfTest.lap("light of the day")
	people.facing = camera.eye.global_basis
	people.solid = 0.0 if globe.on else 1 - smoothstep(ui.FADE_SMALL.x, ui.FADE_SMALL.y, camera.now.dist)
	people.update(clock, dt)
	watch.update(dt, people, not globe.on)
	PerfTest.lap("people on their way")
	signals.update(dt)
	buses.update(dt)
	traffic.update(clock, dt, night.night)
	PerfTest.lap("traffic, lights, buses")
	weather.tick(dt)
	transit.update(dt)
	parking.update(dt)
	services.update(dt)
	halls.update(dt)
	services.show_legs(clock)
	if not people.vip:
		vip_in -= dt
		if vip_in <= 0:
			people.spawn_vip()
			vip_in = 90
			if people.vip and not globe.on and not ui.title: ui.sound("vip")
	PerfTest.lap("stations, airport, car park, service")
	fx.update(clock, jets, flames)
	wildlife.update(clock)
	extras.update(clock, dt, camera.now.dist, camera.eye.position, stage)
	decor.update(clock, dt)
	mood.update(clock, Vector3(camera.now.x, 0, camera.now.z), camera.now.dist, camera.eye.position, night.night, not globe.on)
	weather.update(Vector3(camera.now.x, 0, camera.now.z), camera.now.dist, not globe.on)
	PerfTest.lap("animals, smoke, weather")
	firmament.update(camera.eye, night, clock, globe.on)
	afar.update(camera.eye, camera.now.dist, quality.step <= 2 and not globe.on)
	_gleam(dt)
	if frame.visible: frame.position.y = Relief.rise(frame.position.x, frame.position.z) + 0.16 + sin(clock * 3) * 0.05
	camera.place(dt)
	_fly()
	if globe.on:
		globe.update(real)
		env.background_color = Globe.SKY
		RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 1000))
	if mood.turned: sunlight.news += 1
	PerfTest.lap("sky and camera")
	sunlight.aim = night.aim
	sunlight.calm = plate.ready_to_turn()
	sunlight.update(dt)
	hollows.update(dt)
	if not globe.on: beams.update()
	Far.update(camera.now.dist)
	PerfTest.lap("shadows and light")
	light_show.update(dt, not globe.on)
	metro.update(dt, not globe.on)
	blend.update()
	PerfTest.lap("light show and metro")
	if night.power != _plate_power:
		_plate_power = night.power
		plate.paint.set_shader_parameter("power", _plate_power)
	plate.update(dt, flying or growing or transit.growing or camera.high > 0, _fill_plate_glow())
	quality.rests = plate.shown
	PerfTest.lap("picture of the resting city")
	ui.update(dt)
	PerfTest.lap("numbers and buttons")
	camera.moved = false
	save_in -= dt
	if save_in < 0:
		save_in = 5
		Game.save()
	if not shot.is_empty(): pictures.frame()

func _fill_plate_glow() -> Array[float]:
	var s_arr: Array = mood.season
	var n_arr: Array = night.now
	var total: int = s_arr.size() + 1 + n_arr.size()
	if _plate_glow.size() != total: _plate_glow.resize(total)
	var idx := 0
	for i in s_arr.size():
		_plate_glow[idx] = float(s_arr[i])
		idx += 1
	_plate_glow[idx] = Weather.damp
	idx += 1
	for i in n_arr.size():
		_plate_glow[idx] = float(n_arr[i])
		idx += 1
	return _plate_glow

## A sight with all five stars shimmers with gold.
var gleam_in := 0.0
func _gleam(dt: float) -> void:
	gleam_in -= dt
	if gleam_in > 0: return
	gleam_in = 0.35
	if people.vip and people.vip.state != "gone":
		fx.burst(people.vip.pos + Vector3(0, 0.4 + randf() * 1.6, 0), 2, ["#ffc629", "#fff3bd"], {"w": 0.9, "d": 0.9, "speed": 0.7, "up": 0.9, "spread": 0.3, "life": 1.1, "size": 0.11, "g": -0.5})
	for t in SpecialGuests.in_town():
		if t.body and not t.body.hidden and Glide.sees(t.body.pos): fx.burst(t.body.pos + Vector3(0, 0.4 + randf() * 1.4, 0), 1, ["#ffc629", "#fff3bd"], {"w": 0.9, "d": 0.9, "speed": 0.7, "up": 0.9, "spread": 0.3, "life": 1.1, "size": 0.1, "g": -0.5})
	for id in Game.sites:
		if Economy.site_stars(id) < 5: continue
		var s: Dictionary = Game.site(id)
		fx.burst(Vector3(s.x, height(id) * (0.3 + randf() * 0.7), s.z), 2, ["#ffc629", "#fff3bd"], {"w": s.w * 0.8, "d": s.d * 0.8, "speed": 1.2, "up": 1.0, "spread": 0.3, "life": 1.4, "size": 0.18, "g": -0.6})

const CLOUD_SHADE := 11.0       # how far the soft shadow of a cloud reaches, for a cloud of size 1
## Anything flying shrinks away before it gets in front of the camera.
func _fly() -> void:
	var m: Dictionary = Game.data.map
	var lift := 38.0 if Game.city == "shanghai" else 0.0      # above the roofs, not in them
	var show := smoothstep(92 + lift, 150 + lift, camera.now.dist)
	var shades: Array[Projection] = [Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO), Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)]
	var slant := Vector2(night.sun.global_basis.z.x, night.sun.global_basis.z.z) / maxf(night.sun.global_basis.z.y, 0.2)
	for i in clouds.size():
		var u: Dictionary = Game.data.clouds[i]
		var p := Vector3(u.x + sin(clock * 0.02 + i) * 14, u.y + lift + sin(clock * 0.3 + i) * 0.5, u.z + cos(clock * 0.017 + i * 2) * 10)
		if i < 8:
			var under := Vector2(p.x, p.z) - slant * p.y
			for k in 4: shades[i / 4][k][i % 4] = [under.x, under.y, p.y - 3 * u.s, 1.0 / pow(u.s * CLOUD_SHADE, 2)][k]
		clouds[i].visible = show > 0.02
		if show <= 0.02: continue
		clouds[i].position = p
		clouds[i].basis = Basis(Vector3.UP, 0.785 + sin(i * 2.4) * 0.3).scaled(Vector3.ONE * u.s * maxf(0.01, show))
	RenderingServer.global_shader_parameter_set("g_clouds_a", shades[0])
	RenderingServer.global_shader_parameter_set("g_clouds_b", shades[1])
	RenderingServer.global_shader_parameter_set("g_slant", slant)
	var up := 0
	var near := false
	for n in birds.instance_count:
		var f := n / 5
		var i := n % 5
		var a := clock * (-0.085 if f else 0.07) + f * 2
		var w := ((i + 1) >> 1) * (1 if i % 2 else -1)
		var b := a - absi(w) * 0.045 * (-1 if f else 1)
		var r := (62 if f else 44) + w * 2.0
		var p := Vector3(m.x + cos(b) * r * 1.2, Relief.rise(0, 0) + 17 + f * 4 + sin(clock * 0.7 + i) * 0.5, sin(b) * r)
		if i == 0: near = Glide.sees(p)        # one for the whole flock, they keep close together
		if not near: continue
		var s: float = 0.8 * maxf(0.001, smoothstep(0.33, 0.56, p.distance_to(camera.eye.position) / camera.now.dist))
		birds.set_instance_transform(up, Transform3D(Basis(Vector3.UP, -b + (PI if f else 0.0)) * Basis.from_scale(Vector3(s, s * _wings(clock + i * 1.7), s)), p))
		up += 1
	birds.visible_instance_count = up

## How high a bird holds its wings: some beats, then it glides for a while. Never exactly level, a model has no thickness then.
func _wings(t: float) -> float:
	var beats := smoothstep(-0.3, 0.3, sin(t * 0.9))
	var y := lerpf(0.4, 0.25 + 0.75 * sin(t * 9.0), beats)
	return y if absf(y) > 0.05 else 0.05

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: Game.save()

