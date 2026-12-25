extends SceneTree
## Headless integration test verifying core gameplay invariants without touching user://save.json.
## Run: godot --headless --path . --script res://tests/gameplay_invariant_test.gd

const SAVE_PATH: String = "user://save.json"
const MAX_WALL_SEC: float = 240.0

var _started: bool = false
var _elapsed: float = 0.0
var _checks: int = 0
var _failures: Array[String] = []
var _game: Node = null

var _economy: GDScript = null
var _hotel: GDScript = null
var _happiness: GDScript = null
var _city_service: GDScript = null
var _policies: GDScript = null
var _town_hall: GDScript = null
var _specialist: GDScript = null
var _items: GDScript = null
var _rooftop_bar: GDScript = null
var _discovery: GDScript = null
var _simulation: GDScript = null

var _sig_unlocked: Array[String] = []
var _sig_upgraded: Array[String] = []
var _sig_stage: Array[String] = []
var _sig_hired: Array[String] = []
var _sig_lined: Array[String] = []
var _sig_paid: Array[Array] = []
var _sig_built: Array[String] = []
var _sig_transit_built: Array[String] = []
var _sig_tossed: Array[Array] = []
var _sig_collected: Array[Array] = []
var _sig_hotel_built: int = 0
var _sig_service_built: int = 0
var _sig_policy_changed: Array[String] = []
var _sig_entered: Array[String] = []
var _sig_lang_changed: int = 0
var _sig_festa_started: int = 0
var _sig_connected: bool = false

var _save_existed_before: bool = false
var _save_bytes_before: PackedByteArray = PackedByteArray()


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > MAX_WALL_SEC:
		_fail("watchdog timeout after %.1f s" % MAX_WALL_SEC)
		_finish()
		return false
	if not _started and root.has_node("Game"):
		_started = true
		_run.call_deferred()
	return false


func _assert_true(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fail(label)


func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	_checks += 1
	if actual != expected:
		_fail("%s (expected=%d actual=%d)" % [label, expected, actual])


func _assert_approx(actual: float, expected: float, eps: float, label: String) -> void:
	_checks += 1
	if absf(actual - expected) > eps:
		_fail("%s (expected=%.4f actual=%.4f eps=%.4f)" % [label, expected, actual, eps])


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("FAIL: ", msg)


func _on_unlocked(id: String) -> void:
	_sig_unlocked.append(id)

func _on_upgraded(id: String) -> void:
	_sig_upgraded.append(id)

func _on_stage(id: String) -> void:
	_sig_stage.append(id)

func _on_hired(id: String) -> void:
	_sig_hired.append(id)

func _on_lined(id: String) -> void:
	_sig_lined.append(id)

func _on_paid(id: String, coins: float) -> void:
	_sig_paid.append([id, coins])

func _on_built(id: String) -> void:
	_sig_built.append(id)

func _on_transit_built(id: String) -> void:
	_sig_transit_built.append(id)

func _on_tossed(id: String, coins: float) -> void:
	_sig_tossed.append([id, coins])

func _on_collected(id: String, coins: float) -> void:
	_sig_collected.append([id, coins])

func _on_hotel_built() -> void:
	_sig_hotel_built += 1

func _on_service_built() -> void:
	_sig_service_built += 1

func _on_policy_changed(id: String) -> void:
	_sig_policy_changed.append(id)

func _on_entered(city_id: String) -> void:
	_sig_entered.append(city_id)

func _on_lang_changed() -> void:
	_sig_lang_changed += 1

func _on_festa_started() -> void:
	_sig_festa_started += 1


func _connect_signals() -> void:
	_game.unlocked.connect(_on_unlocked)
	_game.upgraded.connect(_on_upgraded)
	_game.stage_reached.connect(_on_stage)
	_game.hired.connect(_on_hired)
	_game.lined.connect(_on_lined)
	_game.paid.connect(_on_paid)
	_game.built.connect(_on_built)
	_game.transit_built.connect(_on_transit_built)
	_game.tossed.connect(_on_tossed)
	_game.collected.connect(_on_collected)
	_game.hotel_built.connect(_on_hotel_built)
	_game.service_built.connect(_on_service_built)
	_game.policy_changed.connect(_on_policy_changed)
	_game.entered.connect(_on_entered)
	_game.lang_changed.connect(_on_lang_changed)
	_game.festa_started.connect(_on_festa_started)
	_sig_connected = true


func _disconnect_signals() -> void:
	if not _sig_connected or _game == null:
		return
	_game.unlocked.disconnect(_on_unlocked)
	_game.upgraded.disconnect(_on_upgraded)
	_game.stage_reached.disconnect(_on_stage)
	_game.hired.disconnect(_on_hired)
	_game.lined.disconnect(_on_lined)
	_game.paid.disconnect(_on_paid)
	_game.built.disconnect(_on_built)
	_game.transit_built.disconnect(_on_transit_built)
	_game.tossed.disconnect(_on_tossed)
	_game.collected.disconnect(_on_collected)
	_game.hotel_built.disconnect(_on_hotel_built)
	_game.service_built.disconnect(_on_service_built)
	_game.policy_changed.disconnect(_on_policy_changed)
	_game.entered.disconnect(_on_entered)
	_game.lang_changed.disconnect(_on_lang_changed)
	_game.festa_started.disconnect(_on_festa_started)
	_sig_connected = false


func _load_scripts() -> bool:
	# Loaded dynamically after autoload registration to avoid Godot --script pre-autoload compile errors.
	_economy = load("res://scripts/game/economy.gd") as GDScript
	_hotel = load("res://scripts/game/hotel.gd") as GDScript
	_happiness = load("res://scripts/game/happiness.gd") as GDScript
	_city_service = load("res://scripts/game/city_service.gd") as GDScript
	_policies = load("res://scripts/game/policies.gd") as GDScript
	_town_hall = load("res://scripts/game/town_hall.gd") as GDScript
	_specialist = load("res://scripts/game/specialist.gd") as GDScript
	_items = load("res://scripts/game/items.gd") as GDScript
	_rooftop_bar = load("res://scripts/game/rooftop_bar.gd") as GDScript
	_discovery = load("res://scripts/game/discovery.gd") as GDScript
	_simulation = load("res://scripts/dev/simulation.gd") as GDScript
	return (
		_economy != null
		and _hotel != null
		and _happiness != null
		and _city_service != null
		and _policies != null
		and _town_hall != null
		and _specialist != null
		and _items != null
		and _rooftop_bar != null
		and _discovery != null
		and _simulation != null
	)


func _wait_for_main_ready() -> Node:
	var is_headless: bool = (DisplayServer.get_name() == "headless")
	var deadline: int = Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var cur: Node = current_scene
		if cur != null and cur.scene_file_path == "res://main.tscn" and is_headless:
			var active_loading: Node = cur.get("loading") as Node
			if active_loading != null:
				# Headless Dummy renderer never emits frame_post_draw, so Quality.warm_up() would hang.
				cur.set("loading", null)
				active_loading.queue_free()
		var loading_node: Node = _game.get_node_or_null("Loading")
		var going_node: Node = _game.get_node_or_null("Going")
		if (
			cur != null
			and cur.scene_file_path == "res://main.tscn"
			and cur.is_processing()
			and loading_node == null
			and going_node == null
		):
			return cur
	_fail("timed out waiting for Main scene to finish loading")
	return null


func _run() -> void:
	_game = root.get_node("Game")
	_game.saving = false
	_assert_true(_game.saving == false, "Game.saving must be disabled before test mutations")
	_save_existed_before = FileAccess.file_exists(SAVE_PATH)
	if _save_existed_before:
		_save_bytes_before = FileAccess.get_file_as_bytes(SAVE_PATH)

	_assert_true(_load_scripts(), "dynamic script loading succeeded")
	if _economy == null or _hotel == null or _happiness == null or _city_service == null or _policies == null or _simulation == null:
		_finish()
		return

	seed(7)
	var fresh: Dictionary = _game.fresh_world()
	fresh["seen"] = true
	fresh["lang"] = "en"
	fresh["openAll"] = true
	_game.w = fresh
	_game.started = true
	_game.full = false
	_game.stress = {"people": 0, "cars": 1, "rush": false, "rain": false}
	_connect_signals()

	# 1. Load Rome in main.tscn
	_game.enter("rome")
	_game.day = 12.0 * float(_game.data["day"]["hour"])
	var err: Error = change_scene_to_file("res://main.tscn")
	_assert_eq_int(int(err), int(OK), "change_scene_to_file(res://main.tscn) returns OK")
	var main: Node = await _wait_for_main_ready()
	if main == null:
		_finish()
		return
	var people: Node = main.get("people") as Node
	var traffic: Node = main.get("traffic") as Node
	var ui: Node = main.get("ui") as Node
	var sites_map: Dictionary = main.get("sites") as Dictionary
	var game_sites: Array = _game.sites
	var hotel_exists: bool = bool(_hotel.call("exists"))
	_assert_true(_sig_entered.has("rome"), "entered signal emitted for rome")
	var expected_sites: int = game_sites.size() + (1 if hotel_exists else 0)
	_assert_eq_int(sites_map.size(), expected_sites, "main.sites contains all city sights and hotel")
	_assert_true((people.get("ok") as PackedByteArray).size() > 0, "walking map grid initialized")
	_assert_true(bool(_economy.call("is_fountain", "trevi")), "trevi is recognized as fountain")
	_assert_true(not bool(_economy.call("has_queue", "trevi")), "trevi has no queue")
	_assert_true(bool(_economy.call("has_queue", "pantheon")), "pantheon has a queue")
	print("CHECK 1 ok: city load (rome, %d sites, %d people)" % [sites_map.size(), (people.get("list") as Array).size()])

	# 2. Fountain toss/collect + Economy earn/spend (before hiring keeper on trevi)
	var base_coins: float = float(_game.coins)
	_economy.call("earn", 500.0)
	_assert_approx(float(_game.coins), base_coins + 500.0, 0.01, "Economy.earn adds coins")
	var spent_ok: bool = bool(_economy.call("spend", 100.0))
	_assert_true(spent_ok, "Economy.spend succeeds with sufficient coins")
	_assert_approx(float(_game.coins), base_coins + 400.0, 0.01, "Economy.spend deducts coins")
	var spent_fail: bool = bool(_economy.call("spend", 1e18))
	_assert_true(not spent_fail, "Economy.spend fails when insufficient coins")

	var pot_before: float = float(_economy.call("pot", "trevi"))
	_economy.call("take", "trevi", 25.0)
	var pot_cap: float = float(_economy.call("pot_cap", "trevi"))
	_assert_approx(float(_economy.call("pot", "trevi")), minf(pot_cap, pot_before + 25.0), 0.01, "fountain take fills pot before keeper")
	_assert_true(_sig_tossed.size() == 1 and str(_sig_tossed[0][0]) == "trevi", "tossed signal fired for trevi")
	var coins_before_collect: float = float(_game.coins)
	var collected: float = float(_economy.call("collect", "trevi"))
	_assert_approx(collected, 25.0, 0.01, "Economy.collect returns tossed coins")
	_assert_approx(float(_economy.call("pot", "trevi")), 0.0, 0.01, "fountain pot empties after collect")
	_assert_approx(float(_game.coins), coins_before_collect + 25.0, 0.01, "Economy.collect credits coins")
	_assert_true(_sig_collected.size() == 1 and str(_sig_collected[0][0]) == "trevi", "collected signal fired for trevi")

	# 3. Sight unlock, upgrades (1x, 10x, max), keeper/hire, queue upgrades, 2nd desk, fast lane
	_game.coins = 1e12
	var c_before_unlock: float = float(_game.coins)
	var unlock_cost: float = float(_game.site("pantheon")["unlock"])
	_assert_true(bool(_economy.call("unlock", "pantheon")), "unlock pantheon succeeds")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), 1, "pantheon level is 1 after unlock")
	_assert_approx(float(_game.coins), c_before_unlock - unlock_cost, 1.0, "unlock deducted exact unlock cost")
	_assert_true(_sig_unlocked.has("pantheon"), "unlocked signal fired for pantheon")

	# 1x upgrade
	var c_up1: float = float(_economy.call("cost", "pantheon", 1))
	var before_up1: float = float(_game.coins)
	_assert_true(bool(_economy.call("upgrade", "pantheon", "1")), "upgrade pantheon 1x succeeds")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), 2, "pantheon level is 2 after 1x upgrade")
	_assert_approx(float(_game.coins), before_up1 - c_up1, 1.0, "1x upgrade deducted exact cost")
	_assert_true(_sig_upgraded.has("pantheon"), "upgraded signal fired for pantheon")

	# 10x upgrade (crosses stage level 10 -> stage_reached must emit)
	var stage_before: int = int(_economy.call("stage", "pantheon"))
	var c_up10: float = float(_economy.call("cost", "pantheon", 10))
	var before_up10: float = float(_game.coins)
	_assert_true(bool(_economy.call("upgrade", "pantheon", "10")), "upgrade pantheon 10x succeeds")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), 12, "pantheon level is 12 after 10x upgrade")
	_assert_true(int(_economy.call("stage", "pantheon")) > stage_before, "pantheon visual stage advanced")
	_assert_approx(float(_game.coins), before_up10 - c_up10, 1.0, "10x upgrade deducted exact cost")
	_assert_true(_sig_stage.has("pantheon"), "stage_reached signal fired for pantheon")

	# x10 with money for three only: it buys those three
	_game.coins = float(_economy.call("cost", "pantheon", 3)) + 0.5
	var lv_before_few: int = int(_economy.call("lv", "pantheon"))
	_assert_true(bool(_economy.call("upgrade", "pantheon", "10")), "upgrade pantheon x10 succeeds with bounded coins")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), lv_before_few + 3, "x10 bought exact affordable count (3)")
	var next_cost: float = float(_economy.call("cost", "pantheon", 1))
	_assert_true(float(_game.coins) >= 0.0 and float(_game.coins) < next_cost, "x10 left coins non-negative and below next cost")

	# up to the next star: all of it or nothing
	var lv_before_star: int = int(_economy.call("lv", "pantheon"))
	var star_level: int = int(_economy.call("next_star", lv_before_star))
	var star_cost: float = float(_economy.call("cost", "pantheon", star_level - lv_before_star))
	_game.coins = star_cost - 1.0
	_assert_true(not bool(_economy.call("upgrade", "pantheon", "star")), "star upgrade refused with too little money")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), lv_before_star, "refused star upgrade changed no level")
	_game.coins = star_cost
	_assert_true(bool(_economy.call("upgrade", "pantheon", "star")), "star upgrade succeeds with exact money")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), star_level, "star upgrade reached the next star")

	# Hire keeper on trevi (now Economy.take pays directly instead of pot)
	_game.coins = 1e12
	_assert_true(bool(_economy.call("hire", "trevi")), "hire keeper for trevi succeeds")
	_assert_true(_sig_hired.has("trevi"), "hired signal fired for trevi")
	var paid_coins_before: float = float(_game.coins)
	_economy.call("take", "trevi", 40.0)
	_assert_approx(float(_game.coins), paid_coins_before + 40.0, 0.01, "fountain take pays directly after hiring keeper")
	_assert_true(_sig_paid.size() >= 1, "paid signal fired on take with keeper")

	# Queue line upgrades (x3) -> 2nd ticket desk -> fast lane
	for expected_line: int in [1, 2, 3]:
		var lc: float = float(_economy.call("line_cost", "pantheon"))
		var cb: float = float(_game.coins)
		_assert_true(bool(_economy.call("upgrade_line", "pantheon")), "upgrade_line pantheon -> %d succeeds" % expected_line)
		_assert_eq_int(int(_game.s["lines"].get("pantheon", 0)), expected_line, "line level matches %d" % expected_line)
		_assert_approx(float(_game.coins), cb - lc, 1.0, "line upgrade deducted cost")
	_assert_true(_sig_lined.has("pantheon"), "lined signal fired for pantheon")

	var desk_cost: float = float(_economy.call("desk_cost", "pantheon"))
	var c_before_desk: float = float(_game.coins)
	_assert_true(bool(_economy.call("second_desk", "pantheon")), "second_desk pantheon succeeds at line 3")
	_assert_true(bool(_economy.call("has_desk", "pantheon")), "has_desk pantheon is true")
	_assert_approx(float(_game.coins), c_before_desk - desk_cost, 1.0, "second_desk deducted exact cost")

	var fast_cost_val: float = float(_economy.call("fast_cost", "pantheon"))
	var c_before_fast: float = float(_game.coins)
	_assert_true(bool(_economy.call("fast_lane", "pantheon")), "fast_lane pantheon succeeds")
	_assert_true(bool(_economy.call("has_fast", "pantheon")), "has_fast pantheon is true")
	_assert_approx(float(_game.coins), c_before_fast - fast_cost_val, 1.0, "fast_lane deducted exact cost")

	# 4. Project build, bus improve, transit build, hotel improve, city service, policy, festa
	var gelato_info: Dictionary = _economy.call("project", "gelato") as Dictionary
	var proj_cost: float = float(gelato_info["cost"])
	var c_before_proj: float = float(_game.coins)
	_assert_true(bool(_economy.call("build", "gelato")), "build project gelato succeeds")
	_assert_true(bool(_economy.call("has_project", "gelato")), "has_project gelato is true")
	_assert_approx(float(_game.coins), c_before_proj - proj_cost, 1.0, "project build deducted exact cost")
	_assert_true(_sig_built.has("gelato"), "built signal fired for gelato")

	_assert_true(bool(_economy.call("improve_bus")), "improve_bus succeeds")
	_assert_eq_int(int(_economy.call("bus_level")), 1, "bus level is 1")
	_assert_true(_sig_built.has("bus"), "built signal fired for bus")

	var tr_cost: float = float(_economy.call("transit_cost", "termini"))
	var c_before_tr: float = float(_game.coins)
	_assert_true(bool(_economy.call("build_transit", "termini")), "build_transit termini succeeds")
	_assert_eq_int(int(_economy.call("transit_level", "termini")), 1, "termini level is 1")
	_assert_approx(float(_game.coins), c_before_tr - tr_cost, 1.0, "transit build deducted exact cost")
	_assert_true(_sig_transit_built.has("termini"), "transit_built signal fired for termini")

	_assert_true(bool(_hotel.call("exists")), "rome hotel exists")
	var h_cost: float = float(_hotel.call("cost"))
	var c_before_h: float = float(_game.coins)
	_assert_true(bool(_hotel.call("improve")), "Hotel.improve succeeds")
	_assert_eq_int(int(_hotel.call("level")), 1, "hotel level is 1")
	_assert_true(int(_hotel.call("beds")) > 0, "hotel has beds at level 1")
	_assert_approx(float(_game.coins), c_before_h - h_cost, 1.0, "hotel improve deducted exact cost")
	_assert_true(_sig_hotel_built == 1, "hotel_built signal fired")

	_assert_true(bool(_city_service.call("exists")), "rome city service exists")
	_assert_true(bool(_city_service.call("improve")), "CityService.improve succeeds")
	_assert_eq_int(int(_city_service.call("level")), 1, "city service level is 1")
	_assert_true(_sig_service_built == 1, "service_built signal fired")

	_assert_true(bool(_policies.call("improve", "water")), "Policies.improve(water) succeeds")
	_assert_eq_int(int(_policies.call("level", "water")), 1, "policy water level is 1")
	_assert_true(bool(_policies.call("is_on", "water")), "policy water auto-activated")
	_assert_true(_sig_policy_changed.has("water"), "policy_changed signal fired")

	_assert_true(bool(_economy.call("start_festa")), "start_festa succeeds with starting gems")
	_assert_eq_int(_sig_festa_started, 1, "festa_started signal fired")

	# Income / rate / happiness invariants
	_assert_true(float(_economy.call("rate", "pantheon")) > 0.0, "Economy.rate(pantheon) > 0")
	_assert_true(float(_economy.call("income_in", "rome")) > 0.0, "Economy.income_in(rome) > 0")
	_assert_true(float(_economy.call("per_day", "rome")) >= 0.0, "Economy.per_day(rome) >= 0")
	var mood_val: float = float(_happiness.call("mood"))
	_assert_true(mood_val >= 0.0 and mood_val <= 1.0, "Happiness.mood within [0, 1]")
	print("CHECK 2-4 ok: economy, upgrades, queue/desk/fast, project, transit, hotel, service, policy, festa")

	# 4b. Upstream systems smoke checks (Discovery, TownHall, Items, Specialist, RooftopBar)
	_discovery.call("everything")
	_assert_true(bool(_discovery.call("knows", "hall")), "Discovery.knows(hall) after Discovery.everything()")
	_assert_true(bool(_discovery.call("knows", "interest")), "Discovery.knows(interest) after Discovery.everything()")
	_assert_eq_int(int(_town_hall.call("level")), 1, "TownHall starts at level 1")
	_assert_eq_int(int(_town_hall.call("policy_places")), 1, "TownHall level 1 has 1 policy place")
	_assert_approx(float(_town_hall.call("effect", "spend")), 0.94, 0.001, "TownHall.effect(spend) reflects active water policy")
	_assert_true(bool(_town_hall.call("improve")), "TownHall.improve() succeeds")
	_assert_eq_int(int(_town_hall.call("level")), 2, "TownHall reached level 2")
	_assert_eq_int(int(_town_hall.call("policy_places")), 2, "TownHall level 2 has 2 policy places")

	var rome_things: Array = _items.call("things_of", "rome") as Array
	_assert_true(not rome_things.is_empty(), "Items.things_of(rome) is non-empty")
	var sample_item_id: String = str((rome_things[0] as Dictionary)["id"])
	_items.call("give", sample_item_id)
	_assert_true(bool(_items.call("has", sample_item_id)), "Items.has(sample_item) after give")
	_assert_true(bool(_items.call("place", sample_item_id)), "Items.place(sample_item) succeeds")
	_assert_true(sample_item_id in (_items.call("placed", "rome") as Array), "placed item listed in Rome town hall")
	_assert_true(bool(_items.call("take_out", sample_item_id)), "Items.take_out(sample_item) succeeds")

	var spec_info: Dictionary = _specialist.call("info", "rome") as Dictionary
	_assert_true(not spec_info.is_empty(), "Specialist.info(rome) is non-empty")
	_assert_eq_int(int(_specialist.call("level", "rome")), 0, "Specialist starts at level 0")
	_assert_true(bool(_specialist.call("improve")), "Specialist.improve() succeeds")
	_assert_eq_int(int(_specialist.call("level", "rome")), 1, "Specialist reached level 1")
	_assert_true(bool(_specialist.call("idle", "rome")), "Specialist is idle before start")
	_assert_true(bool(_specialist.call("start", 0)), "Specialist.start(0) succeeds")
	_assert_true(bool(_specialist.call("away", "rome")), "Specialist is away after start")
	_specialist.call("call_off")
	_assert_true(not bool(_specialist.call("away", "rome")), "Specialist no longer away after call_off")

	var bar_data: Dictionary = _game.data.get("bar", {}) as Dictionary
	_assert_true(not bar_data.is_empty(), "Rome data.bar is present")
	_assert_true(bool(_rooftop_bar.call("is_open", 21.0)), "RooftopBar is open at 21:00")
	_assert_true(not bool(_rooftop_bar.call("is_open", 12.0)), "RooftopBar is closed at 12:00")
	_assert_true((_rooftop_bar.get("SPOTS") as Array).size() > 0, "RooftopBar.SPOTS non-empty")

	# 5. Pathfinding, roam, folk & Tourism checks
	_assert_true(bool(people.call("has_way", "x:trevi", "t:pantheon")), "has_way x:trevi -> t:pantheon")
	var path_tp: PackedVector4Array = people.call("way", "x:trevi", "t:pantheon") as PackedVector4Array
	_assert_true(path_tp.size() >= 2, "people.way(x:trevi, t:pantheon) returns >= 2 waypoints")
	for wp: Vector4 in path_tp:
		_assert_true(is_finite(wp.x) and is_finite(wp.y) and is_finite(wp.z), "waypoint coordinates are finite")
	var path_empty: PackedVector4Array = people.call("way", "x:no_such", "t:nowhere") as PackedVector4Array
	_assert_eq_int(path_empty.size(), 0, "people.way returns empty for unknown endpoints")
	var roam_data: Dictionary = _game.data.get("roam", {}) as Dictionary
	var roam_cells: Array = roam_data.get("cells", []) as Array
	_assert_true(not roam_cells.is_empty(), "Rome data.roam cells loaded")
	var r_idx: int = int(roam_cells[0])
	var r_gw: int = int(people.get("gw"))
	var r_gs: float = float(people.get("gs"))
	var r_gx: float = float(people.get("gx"))
	var r_gz: float = float(people.get("gz"))
	var r_pt: Vector2 = Vector2(r_gx + (float(r_idx % r_gw) + 0.5) * r_gs, r_gz + (float(r_idx / r_gw) + 0.5) * r_gs)
	_assert_true(bool(people.call("dry_spot", r_pt)), "roam cell is walkable dry_spot")
	people.call("show_folk", func(_id: String) -> bool: return true)
	_assert_eq_int((people.get("folk") as Array).size(), (people.get("all_folk") as Array).size(), "people.show_folk shows all folk when all layers active")
	people.call("show_folk", Callable(main, "_has"))
	var tourism: RefCounted = _game.tourism as RefCounted
	_assert_true(int(tourism.call("city_cap")) > 0, "tourism city_cap > 0")
	_assert_true(int(tourism.call("cap_of", "pantheon", int(_economy.call("lv", "pantheon")))) > 0, "tourism cap_of > 0")
	_assert_true(int(tourism.call("crowd")) > 0, "tourism crowd > 0")

	# 6. Full subsystem simulation via Simulation.run() (30 s at 0.05 s = 600 steps)
	var sim: RefCounted = _simulation.new() as RefCounted
	sim.set("main", main)
	sim.call("run", 600)
	var faults: Array = sim.get("faults") as Array
	_assert_true(faults.is_empty(), "Simulation.run(600) produced zero faults: %s" % str(faults))
	_assert_eq_int(int(traffic.get("gave_up")), 0, "traffic.gave_up == 0")
	var people_list: Array = people.get("list") as Array
	_assert_true(people_list.size() > 0, "people spawned after simulation")
	_assert_true(int(tourism.call("in_city")) > 0, "tourists in city after simulation")

	# Rate a tourist to verify Happiness.rate()
	var tour_all: Array = tourism.get("all") as Array
	if not tour_all.is_empty():
		var sample_t: RefCounted = tour_all[0] as RefCounted
		_happiness.call("rate", sample_t)
		_assert_true(bool(sample_t.get("rated")), "Happiness.rate marked tourist rated")
		var post_mood: float = float(_happiness.call("mood"))
		_assert_true(post_mood >= 0.0 and post_mood <= 1.0, "Happiness.mood remains in [0, 1] after rating")

	# Verify UI panel & language toggle signals
	ui.call("open", "pantheon")
	ui.call("refresh", true)
	_game.set_lang("de")
	_game.set_lang("en")
	_assert_eq_int(_sig_lang_changed, 2, "lang_changed fired twice on de->en toggle")
	print("CHECK 5-6 ok: pathfinding (%d wps), simulation (0 faults, %d people, %d tourists)" % [
		path_tp.size(), people_list.size(), int(tourism.call("in_city"))
	])

	# Let pending fountain coin splash timer (sec ~ 0.6-1.2s) finish before scene reload
	await create_timer(1.6).timeout

	# 7. Clean city switch / reload_current_scene() check (rome -> paris -> rome)
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_game.enter("paris", true)
	var reload_err: Error = reload_current_scene()
	_assert_eq_int(int(reload_err), int(OK), "reload_current_scene() to paris returns OK")
	var paris_main: Node = await _wait_for_main_ready()
	if paris_main == null:
		_finish()
		return
	var paris_sites: Dictionary = paris_main.get("sites") as Dictionary
	var paris_people: Node = paris_main.get("people") as Node
	_assert_true(_sig_entered.has("paris"), "entered signal emitted for paris")
	_assert_true(paris_sites.has("eiffel"), "paris loaded eiffel sight")
	_assert_true(bool(paris_people.call("has_way", "x:moulin", "t:arc")), "paris has_way x:moulin -> t:arc")
	var psim: RefCounted = _simulation.new() as RefCounted
	psim.set("main", paris_main)
	psim.call("run", 120)
	var pfaults: Array = psim.get("faults") as Array
	_assert_true(pfaults.is_empty(), "paris Simulation.run(120) zero faults: %s" % str(pfaults))

	_game.enter("rome", true)
	var reload_err2: Error = reload_current_scene()
	_assert_eq_int(int(reload_err2), int(OK), "reload_current_scene() back to rome returns OK")
	var rome_main: Node = await _wait_for_main_ready()
	if rome_main == null:
		_finish()
		return
	var rome_sites: Dictionary = rome_main.get("sites") as Dictionary
	_assert_true(rome_sites.has("pantheon"), "rome reloaded pantheon sight")
	_assert_eq_int(int(_economy.call("lv", "pantheon")), 25, "pantheon level persisted in memory across city switch")
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("CHECK 7 ok: reload rome->paris->rome (orphans before=%d after=%d)" % [orphans_before, orphans_after])

	# 8. Verify user://save.json was untouched
	var save_existed_after: bool = FileAccess.file_exists(SAVE_PATH)
	_assert_true(save_existed_after == _save_existed_before, "user://save.json existence unchanged")
	if _save_existed_before and save_existed_after:
		_assert_true(FileAccess.get_file_as_bytes(SAVE_PATH) == _save_bytes_before, "user://save.json bytes unchanged")
	print("CHECK 8 ok: save file untouched (existed=%s)" % str(save_existed_after))

	_finish()


func _finish() -> void:
	_disconnect_signals()
	if _failures.is_empty():
		print("INVARIANT_TEST PASS: %d checks, 0 failures" % _checks)
		quit(0)
	else:
		printerr("INVARIANT_TEST FAIL: %d/%d checks failed" % [_failures.size(), _checks])
		for f: String in _failures:
			printerr("  - ", f)
		quit(1)
