extends SceneTree
## Load-time and transition benchmark harness for tourist-tycoon.
## Headless CPU/I/O/JSON/setup breakdown:
##   godot --headless --path . --script res://tests/load_benchmark.gd -- loadbench=1 cities=rome,paris,shanghai,gastein transition=rome:paris json=1 liveparts=1
## Single true-cold-start city:
##   godot --headless --path . --script res://tests/load_benchmark.gd -- loadbench=1 cities=rome
## Compatibility GL run (measures real Quality.warm_up(), Plate._warm_up(), Sunlight/Hollows/Blend initial bakes, Loading.finish() hold):
##   xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/load_benchmark.gd -- loadbench=1 cities=rome quality=high warm=1

const MAX_WALL_SEC: float = 360.0

var _started: bool = false
var _elapsed: float = 0.0
var _game: Node = null

var _cities: PackedStringArray = PackedStringArray(["rome", "paris", "shanghai", "gastein"])
var _transition: String = ""
var _quality: String = ""
var _warm: int = 0
var _do_json: int = 0
var _do_liveparts: int = 0
var _do_micro: int = 0
var _do_globe: int = 0
var _loadbench: int = 0
var _is_headless: bool = false
var _main_script: Script = null
var _gl_draw_times: PackedFloat64Array = PackedFloat64Array()
var _last_draw_us: int = 0
var _record_draws: bool = false


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > MAX_WALL_SEC:
		printerr("LOAD_BENCH TIMEOUT after %.1f s" % MAX_WALL_SEC)
		quit(1)
		return false
	if not _started and root.has_node("Game"):
		_started = true
		_run.call_deferred()
	return false


func _parse_args() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.split("=", true, 1)
		if parts.size() != 2:
			continue
		var k: String = parts[0]
		var v: String = parts[1]
		match k:
			"cities":
				if v.is_empty():
					_cities = PackedStringArray()
				else:
					_cities = v.split(",", false)
			"transition": _transition = v
			"quality": _quality = v
			"warm": _warm = int(v)
			"json": _do_json = int(v)
			"liveparts": _do_liveparts = int(v)
			"micro": _do_micro = int(v)
			"globe": _do_globe = int(v)
			"loadbench": _loadbench = int(v)


func _on_post_draw() -> void:
	if not _record_draws:
		return
	var now_us: int = Time.get_ticks_usec()
	if _last_draw_us > 0:
		_gl_draw_times.append(float(now_us - _last_draw_us) / 1000.0)
	_last_draw_us = now_us


func _kv(section: String, data: Dictionary) -> void:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("LOAD_KV")
	parts.append("section=%s" % section)
	for k: Variant in data:
		var val: Variant = data[k]
		if val is float:
			parts.append("%s=%.3f" % [str(k), val])
		else:
			parts.append("%s=%s" % [str(k), str(val)])
	print(" ".join(parts))


func _reset_stats() -> void:
	if _main_script != null:
		var st: Dictionary = _main_script.get("load_stats")
		if st != null:
			st.clear()


func _get_stats() -> Dictionary:
	if _main_script == null:
		return {}
	var st: Variant = _main_script.get("load_stats")
	if st is Dictionary:
		return (st as Dictionary).duplicate(true)
	return {}


func _wait_for_city_ready(allow_warm: bool) -> Dictionary:
	var t_start_us: int = Time.get_ticks_usec()
	var skip_loading: bool = _is_headless or not allow_warm
	var saw_finish_at: int = 0
	var finish_freed_us: int = 0
	var deadline: int = Time.get_ticks_msec() + 240000
	var first_ready_us: int = 0
	var main_node: Node = null
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var cur: Node = current_scene
		if cur != null and cur.scene_file_path == "res://main.tscn":
			main_node = cur
			if skip_loading:
				var active_loading: Node = cur.get("loading") as Node
				if active_loading != null:
					cur.set("loading", null)
					active_loading.queue_free()
				var game_loading: Node = _game.get_node_or_null("Loading")
				if game_loading != null:
					game_loading.queue_free()
				var game_going: Node = _game.get_node_or_null("Going")
				if game_going != null:
					game_going.queue_free()
			var st: Dictionary = _get_stats()
			if saw_finish_at == 0 and st.has("finish_called_us"):
				saw_finish_at = int(st["finish_called_us"])
			var loading_node: Node = _game.get_node_or_null("Loading")
			var going_node: Node = _game.get_node_or_null("Going")
			if first_ready_us == 0 and cur.is_processing():
				first_ready_us = Time.get_ticks_usec()
			if cur.is_processing() and loading_node == null and going_node == null:
				finish_freed_us = Time.get_ticks_usec()
				break
	if main_node == null or not main_node.is_processing():
		printerr("LOAD_BENCH ERROR: timed out waiting for main scene")
		return {"ok": false}
	var out: Dictionary = _get_stats()
	out["ok"] = true
	out["wall_to_processing_ms"] = float(first_ready_us - t_start_us) / 1000.0 if first_ready_us > 0 else -1.0
	out["wall_to_clear_ms"] = float(finish_freed_us - t_start_us) / 1000.0
	if allow_warm and not _is_headless and saw_finish_at > 0:
		out["finish_hold_ms"] = float(finish_freed_us - saw_finish_at) / 1000.0
	else:
		out["finish_hold_ms"] = "N/A(headless/no_warm)"
	out["mem_static_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	out["nodes"] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	out["orphans"] = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	return out


func _bench_city(city_name: String, allow_warm: bool, tag: String) -> void:
	_reset_stats()
	var t_enter0: int = Time.get_ticks_usec()
	_game.call("enter", city_name)
	var enter_ms: float = float(Time.get_ticks_usec() - t_enter0) / 1000.0
	_gl_draw_times.clear()
	_last_draw_us = 0
	_record_draws = allow_warm and not _is_headless
	if allow_warm and not _is_headless:
		RenderingServer.frame_post_draw.connect(_on_post_draw)
	var t_scene0: int = Time.get_ticks_usec()
	var err: Error = change_scene_to_file("res://main.tscn")
	if err != OK:
		printerr("LOAD_BENCH ERROR: change_scene_to_file failed: %d" % err)
		return
	var res: Dictionary = await _wait_for_city_ready(allow_warm)
	if allow_warm and not _is_headless and RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		# Capture 4 extra frames after finish to observe any post-finish Sunlight/Hollows/Blend bake cost.
		var t_post0: int = Time.get_ticks_usec()
		for i: int in 4:
			await process_frame
		res["post_clear_4f_ms"] = float(Time.get_ticks_usec() - t_post0) / 1000.0
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
		_record_draws = false
	var total_ms: float = enter_ms + float(Time.get_ticks_usec() - t_scene0) / 1000.0
	res["city"] = city_name
	res["tag"] = tag
	res["mode"] = "gl" if not _is_headless else "headless"
	res["warm"] = 1 if (allow_warm and not _is_headless) else 0
	res["game_enter_ms"] = enter_ms
	res["total_ms"] = total_ms
	if _is_headless or not allow_warm:
		res["warm_ms"] = "N/A(headless/no_warm)"
		res["warm_frames"] = "N/A"
		res["programs_ms"] = "N/A"
	else:
		res["gl_draws_recorded"] = _gl_draw_times.size()
		var sum_ms: float = 0.0
		var max_ms: float = 0.0
		for v: float in _gl_draw_times:
			sum_ms += v
			max_ms = maxf(max_ms, v)
		res["gl_draw_sum_ms"] = sum_ms
		res["gl_draw_max_ms"] = max_ms
	res.erase("finish_called_us")
	_kv("cold_city", res)
	print(
		"CITY=%s (%s) enter=%.1f town=%.1f outer_trees=%.1f sites_side=%.1f globe=%.1f night_people=%.1f signals=%.1f traffic=%.1f transit_halls=%.1f fx_ui_relight=%.1f bake_setup=%.1f warm=%s(%sf) finish_hold=%s total=%.1f mem=%.1fMB nodes=%d orphans=%d"
		% [
			city_name,
			tag,
			float(res.get("game_enter_ms", -1.0)),
			float(res.get("town_load_ms", -1.0)),
			float(res.get("outer_trees_parked_ms", -1.0)),
			float(res.get("sites_side_ms", -1.0)),
			float(res.get("globe_setup_ms", -1.0)),
			float(res.get("night_people_ms", -1.0)),
			float(res.get("signals_setup_ms", -1.0)),
			float(res.get("traffic_setup_ms", -1.0)),
			float(res.get("transit_park_svc_halls_ms", -1.0)),
			float(res.get("fx_decor_ui_relight_ms", -1.0)),
			float(res.get("bake_setup_ms", -1.0)),
			str(res.get("warm_ms", "N/A")),
			str(res.get("warm_frames", "N/A")),
			str(res.get("finish_hold_ms", "N/A")),
			float(res.get("total_ms", -1.0)),
			float(res.get("mem_static_mb", 0.0)),
			int(res.get("nodes", 0)),
			int(res.get("orphans", 0)),
		]
	)


func _bench_transition(pair: String) -> void:
	var parts: PackedStringArray = pair.split(":", false)
	if parts.size() != 2:
		printerr("LOAD_BENCH WARN: invalid transition=%s" % pair)
		return
	var from_c: String = parts[0]
	var to_c: String = parts[1]
	_game.call("enter", from_c)
	change_scene_to_file("res://main.tscn")
	var allow_warm: bool = (_warm != 0) and not _is_headless
	await _wait_for_city_ready(allow_warm)
	for i: int in 2:
		await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mem_before_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var skies_script: Script = load("res://scripts/skies.gd") as Script
	var loading_script: Script = load("res://scripts/loading.gd") as Script
	var t_skies0: int = Time.get_ticks_usec()
	var skies_probe: Control = skies_script.call("new", to_c) as Control
	var skies_build_ms: float = float(Time.get_ticks_usec() - t_skies0) / 1000.0
	skies_probe.queue_free()

	_reset_stats()
	var t_total0: int = Time.get_ticks_usec()
	var veil: Node = null
	if allow_warm:
		veil = loading_script.call("open", to_c, true) as Node
	var t_enter0: int = Time.get_ticks_usec()
	_game.set("saving", false)
	(_game.get("w") as Dictionary)["openAll"] = true
	_game.call("enter", to_c, true)
	var new_enter_ms: float = float(Time.get_ticks_usec() - t_enter0) / 1000.0
	var t_reload0: int = Time.get_ticks_usec()
	var err: Error = reload_current_scene()
	if err != OK:
		printerr("LOAD_BENCH ERROR: reload_current_scene failed: %d" % err)
		return
	var res: Dictionary = await _wait_for_city_ready(allow_warm)
	if veil != null and is_instance_valid(veil):
		veil.queue_free()
	var total_ms: float = float(Time.get_ticks_usec() - t_total0) / 1000.0
	var build_wall_ms: float = float(Time.get_ticks_usec() - t_reload0) / 1000.0
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mem_after_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var tr_data: Dictionary = {
		"from": from_c,
		"to": to_c,
		"mode": "gl" if not _is_headless else "headless",
		"warm": 1 if allow_warm else 0,
		"skies_build_ms": skies_build_ms,
		"new_enter_ms": new_enter_ms,
		"new_build_wall_ms": build_wall_ms,
		"new_build_cpu_ms": float(res.get("build_cpu_total_ms", -1.0)),
		"new_warm_ms": res.get("warm_ms", "N/A"),
		"new_warm_frames": res.get("warm_frames", "N/A"),
		"new_hurry_ms": res.get("hurry_ms", "N/A"),
		"new_hurry_frames": res.get("hurry_frames", "N/A"),
		"loading_wait_ms": res.get("finish_hold_ms", "N/A"),
		"total_transition_ms": total_ms,
		"orphans_before": orphans_before,
		"orphans_after": orphans_after,
		"orphan_delta": orphans_after - orphans_before,
		"mem_before_mb": mem_before_mb,
		"mem_after_mb": mem_after_mb,
		"globe_setup_ms": float(res.get("globe_setup_ms", -1.0)),
		"traffic_setup_ms": float(res.get("traffic_setup_ms", -1.0)),
		"night_setup_ms": float(res.get("night_setup_ms", -1.0)),
		"people_setup_ms": float(res.get("people_setup_ms", -1.0)),
	}
	_kv("transition", tr_data)
	print(
		"TRANSITION %s->%s skies=%.2f enter=%.1f build_wall=%.1f build_cpu=%.1f warm=%s(%sf) hurry=%s(%sf) finish_hold=%s total=%.1f orphans=%d->%d(d=%d)"
		% [
			from_c,
			to_c,
			skies_build_ms,
			new_enter_ms,
			build_wall_ms,
			float(tr_data["new_build_cpu_ms"]),
			str(tr_data["new_warm_ms"]),
			str(tr_data["new_warm_frames"]),
			str(tr_data["new_hurry_ms"]),
			str(tr_data["new_hurry_frames"]),
			str(tr_data["loading_wait_ms"]),
			total_ms,
			orphans_before,
			orphans_after,
			orphans_after - orphans_before,
		]
	)


func _bench_json() -> void:
	var shared: PackedStringArray = PackedStringArray([
		"res://data/world.json",
		"res://data/cities.json",
		"res://data/prices.json",
		"res://data/items.json",
		"res://data/de.json",
		"res://data/roads.json",
		"res://data/halls.json",
		"res://data/decor.json",
		"res://data/trains.json",
	])
	var shared_total_ms: float = 0.0
	for p: String in shared:
		if not FileAccess.file_exists(p):
			continue
		var bytes: int = FileAccess.get_file_as_bytes(p).size()
		var t0: int = Time.get_ticks_usec()
		var txt: String = FileAccess.get_file_as_string(p)
		var parsed: Variant = JSON.parse_string(txt)
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		shared_total_ms += ms
		_kv("json_file", {"path": p, "bytes": bytes, "parse_ms": ms, "ok": parsed != null})
	_kv("json_shared_total", {"parse_ms": shared_total_ms})

	for c: String in _cities:
		var city_ms: float = 0.0
		var city_bytes: int = 0
		for suf: String in ["", "_streets", "_parks", "_hotel", "_roam", "_bar"]:
			var p: String = "res://data/%s%s.json" % [c, suf]
			if not FileAccess.file_exists(p):
				continue
			var bytes: int = FileAccess.get_file_as_bytes(p).size()
			city_bytes += bytes
			var t0: int = Time.get_ticks_usec()
			var txt: String = FileAccess.get_file_as_string(p)
			var parsed: Variant = JSON.parse_string(txt)
			var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			city_ms += ms
			_kv("json_file", {"city": c, "path": p, "bytes": bytes, "parse_ms": ms, "ok": parsed != null})
		_kv("json_city_total", {"city": c, "bytes": city_bytes, "parse_ms": city_ms})


func _bench_micro() -> void:
	var ground_script: Script = load("res://scripts/ground.gd") as Script
	var relief_script: Script = load("res://scripts/relief.gd") as Script
	var skies_script: Script = load("res://scripts/skies.gd") as Script
	for c: String in _cities:
		_game.call("enter", c)
		var floor_path: String = "res://data/%s_floor.bin" % c
		var hills_path: String = "res://data/%s_hills.bin" % c
		var floor_ms: float = 0.0
		var hills_ms: float = 0.0
		var hills_pixels: int = 0
		if FileAccess.file_exists(floor_path):
			var t0: int = Time.get_ticks_usec()
			var raw: PackedByteArray = FileAccess.get_file_as_bytes(floor_path)
			var img: Image = Image.new()
			if img.load_webp_from_buffer(raw.slice(16)) == OK:
				img.convert(Image.FORMAT_RG8)
				img.generate_mipmaps()
			floor_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		if FileAccess.file_exists(hills_path):
			var t1: int = Time.get_ticks_usec()
			var raw_h: PackedByteArray = FileAccess.get_file_as_bytes(hills_path)
			var head: PackedFloat32Array = raw_h.slice(0, 20).to_float32_array()
			var w: int = int(head[0])
			var h: int = int(head[1])
			var img_h: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBAH, raw_h.slice(20))
			hills_pixels = w * h
			var acc: float = 0.0
			for i: int in hills_pixels:
				acc = maxf(acc, img_h.get_pixel(i % w, i / w).r)
			hills_ms = float(Time.get_ticks_usec() - t1) / 1000.0
			if acc < -1e9:
				print(acc)
		var t_open0: int = Time.get_ticks_usec()
		ground_script.call("open", c)
		var ground_open_ms: float = float(Time.get_ticks_usec() - t_open0) / 1000.0
		var relief_ms: float = 0.0
		if c == "gastein":
			var tr0: int = Time.get_ticks_usec()
			relief_script.call("enter")
			relief_ms = float(Time.get_ticks_usec() - tr0) / 1000.0
		var t_sk0: int = Time.get_ticks_usec()
		var sk: Control = skies_script.call("new", c) as Control
		var skies_ms: float = float(Time.get_ticks_usec() - t_sk0) / 1000.0
		sk.queue_free()
		_kv("micro", {
			"city": c,
			"floor_webp_ms": floor_ms,
			"hills_getpixel_ms": hills_ms,
			"hills_pixels": hills_pixels,
			"ground_open_ms": ground_open_ms,
			"relief_enter_ms": relief_ms,
			"skies_new_ms": skies_ms,
		})


func _bench_liveparts() -> void:
	if current_scene != null:
		current_scene.set_process(false)
	var live_part_script: Script = load("res://scripts/live_part.gd") as Script
	var has_none: bool = ResourceLoader.exists("res://models/rome/live_none.res")
	_game.call("enter", "rome")
	live_part_script.call("forget")
	var town_path: String = "res://models/rome/town.scn"
	var t_load0: int = Time.get_ticks_usec()
	var town: Node3D = (load(town_path) as PackedScene).instantiate() as Node3D
	var load_ms: float = float(Time.get_ticks_usec() - t_load0) / 1000.0
	var count: int = 0
	var with_live: int = 0
	var t0: int = Time.get_ticks_usec()
	for child: Node in town.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			count += 1
			var lp: Mesh = live_part_script.call("of", mi.mesh) as Mesh
			if lp != null:
				with_live += 1
	var lp_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	town.queue_free()
	live_part_script.call("forget")
	_kv("liveparts", {
		"city": "rome",
		"has_live_none_res": has_none,
		"town_load_inst_ms": load_ms,
		"tiles": count,
		"tiles_with_live": with_live,
		"total_livepart_ms": lp_ms,
	})


func _bench_globe() -> void:
	var cur: Node = current_scene
	if cur == null or cur.scene_file_path != "res://main.tscn":
		await _bench_city("rome", false, "globe_probe")
		cur = current_scene
	var t0: int = Time.get_ticks_usec()
	cur.call("open_world")
	var open_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	await process_frame
	var g: Node = cur.get("globe") as Node
	var ok: bool = g != null and bool(g.get("on")) and (g.get("parts") as Array).size() == 4
	cur.call("close_world")
	_kv("globe_probe", {"open_ms": open_ms, "ok": ok})


func _run() -> void:
	_parse_args()
	_is_headless = (DisplayServer.get_name() == "headless")
	_game = root.get_node("Game")
	_game.set("saving", false)
	_main_script = load("res://scripts/main.gd") as Script
	if _quality != "":
		(_game.get("w") as Dictionary)["quality"] = _quality
	if _loadbench == 0 and OS.get_cmdline_user_args().has("loadbench=1"):
		_loadbench = 1
	print("LOAD_BENCH start mode=%s warm=%d cities=%s transition=%s has_live_none_res=%s" % [
		"headless" if _is_headless else "gl",
		_warm,
		",".join(_cities),
		_transition,
		str(ResourceLoader.exists("res://models/rome/live_none.res")),
	])

	var allow_warm: bool = (_warm != 0) and not _is_headless
	for i: int in _cities.size():
		var c: String = _cities[i]
		await _bench_city(c, allow_warm, "cold" if i == 0 else "seq")

	if _transition != "":
		await _bench_transition(_transition)

	if _do_json != 0:
		_bench_json()

	if _do_micro != 0:
		_bench_micro()

	if _do_liveparts != 0:
		_bench_liveparts()

	if _do_globe != 0:
		await _bench_globe()

	print("LOAD_BENCH done")
	quit(0)
