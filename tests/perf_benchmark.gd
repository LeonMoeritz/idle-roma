extends SceneTree
## Reusable performance benchmark harness for tourist-tycoon.
## Headless CPU/memory/node run:
##   godot --headless --path . --script res://tests/perf_benchmark.gd -- city=paris full=1 crowd=900 frames=120 warmup=30
## Compatibility GL run (with real draw calls/objects/primitives):
##   xvfb-run -a godot --rendering-method gl_compatibility --path . --script res://tests/perf_benchmark.gd -- city=paris full=1 crowd=900 quality=high frames=60 warmup=15

const MAX_WALL_SEC: float = 300.0

var _started: bool = false
var _elapsed: float = 0.0
var _game: Node = null

var _city: String = "paris"
var _full: int = 0
var _crowd: int = 0
var _load_mult: float = 1.0
var _has_load: bool = false
var _frames: int = 120
var _warmup: int = 30
var _rain: float = 0.0
var _hour: float = -1.0
var _quality: String = ""
var _noplate: int = 0
var _micro_steps: int = 60
var _noload: int = 0


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > MAX_WALL_SEC:
		printerr("BENCHMARK TIMEOUT after %.1f s" % MAX_WALL_SEC)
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
			"city": _city = v
			"full": _full = int(v)
			"crowd": _crowd = int(v)
			"load":
				_load_mult = float(v)
				_has_load = true
			"frames": _frames = maxi(1, int(v))
			"warmup": _warmup = maxi(0, int(v))
			"rain": _rain = float(v)
			"hour": _hour = float(v)
			"quality": _quality = v
			"noplate": _noplate = int(v)
			"micro": _micro_steps = maxi(0, int(v))
			"noload": _noload = int(v)


func _wait_for_main_ready() -> Node:
	var skip_loading: bool = (DisplayServer.get_name() == "headless") or (_noload != 0)
	var deadline: int = Time.get_ticks_msec() + 180000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var cur: Node = current_scene
		if cur != null and cur.scene_file_path == "res://main.tscn" and skip_loading:
			var active_loading: Node = cur.get("loading") as Node
			if active_loading != null:
				# Headless Dummy never emits frame_post_draw; noload=1 skips warm_up on slow software GL.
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
	printerr("BENCHMARK ERROR: timed out waiting for Main scene")
	return null


func _percentile(sorted_vals: PackedFloat64Array, p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx: int = clampi(roundi(p * float(sorted_vals.size() - 1)), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _fmt_render_metric(is_headless: bool, val: float) -> String:
	return "N/A (headless/dummy)" if is_headless else "%.1f" % val


func _run() -> void:
	_parse_args()
	_game = root.get_node("Game")
	_game.saving = false
	Engine.max_fps = 0
	seed(7)

	# Loaded dynamically after autoload registration to avoid Godot --script pre-autoload compile errors.
	var plate_cls: GDScript = load("res://scripts/plate.gd") as GDScript
	var look_cls: GDScript = load("res://scripts/look.gd") as GDScript
	var quality_cls: GDScript = load("res://scripts/quality.gd") as GDScript
	var sunlight_cls: GDScript = load("res://scripts/sunlight.gd") as GDScript
	var weather_cls: GDScript = load("res://scripts/weather.gd") as GDScript
	var far_cls: GDScript = load("res://scripts/far.gd") as GDScript
	if plate_cls == null or look_cls == null or quality_cls == null or sunlight_cls == null or weather_cls == null or far_cls == null:
		printerr("BENCHMARK ERROR: failed to load helper scripts")
		quit(1)
		return

	var display_name: String = DisplayServer.get_name()
	var is_headless: bool = (display_name == "headless")
	var render_method: String = RenderingServer.get_current_rendering_method()
	var adapter_name: String = RenderingServer.get_video_adapter_name()
	if adapter_name.is_empty():
		adapter_name = "none"

	print("=== PERF_BENCHMARK ENV ===")
	print("display_server=%s rendering_method=%s adapter=%s" % [display_name, render_method, adapter_name])
	print("city=%s full=%d crowd=%d load=%.2f frames=%d warmup=%d rain=%.2f hour=%.2f quality=%s noplate=%d micro=%d" % [
		_city, _full, _crowd, _load_mult, _frames, _warmup, _rain, _hour, _quality if not _quality.is_empty() else "auto", _noplate, _micro_steps
	])

	var fresh: Dictionary = _game.fresh_world()
	fresh["seen"] = true
	fresh["lang"] = "en"
	if not _quality.is_empty():
		fresh["quality"] = _quality
	_game.w = fresh
	_game.started = true
	_game.full = (_full != 0)
	_game.stress = {
		"people": _crowd,
		"cars": _load_mult if _has_load else 1.0,
		"rush": false,
		"rain": _rain > 0.0,
	}
	plate_cls.set("on", _noplate == 0)

	_game.enter(_city)
	if _hour >= 0.0:
		_game.day = _hour * float(_game.data["day"]["hour"])

	var err: Error = change_scene_to_file("res://main.tscn")
	if err != OK:
		printerr("BENCHMARK ERROR: change_scene_to_file failed: ", err)
		quit(1)
		return

	var main: Node = await _wait_for_main_ready()
	if main == null:
		quit(1)
		return

	var plate: Node = main.get("plate") as Node
	var quality: Node = main.get("quality") as Node
	var night: Node = main.get("night") as Node
	var sun: Node = main.get("sun") as Node
	var weather: Node = main.get("weather") as Node
	var people: Node = main.get("people") as Node
	var traffic: Node = main.get("traffic") as Node
	var signals: Node = main.get("signals") as Node
	var buses: RefCounted = main.get("buses") as RefCounted
	var transit: Node = main.get("transit") as Node
	var parking: Node = main.get("parking") as Node
	var services: Node = main.get("services") as Node
	var halls: Node = main.get("halls") as Node
	var rising: RefCounted = main.get("rising") as RefCounted
	var fx: Node = main.get("fx") as Node
	var wildlife: Node = main.get("wildlife") as Node
	var extras: Node = main.get("extras") as Node
	var decor: Node = main.get("decor") as Node
	var mood: Node = main.get("mood") as Node
	var firmament: Node = main.get("firmament") as Node
	var afar: Node = main.get("afar") as Node
	var camera: Node = main.get("camera") as Node
	var sunlight: Node = main.get("sunlight") as Node
	var hollows: Node = main.get("hollows") as Node
	var beams: Node = main.get("beams") as Node
	var light_show: Node = main.get("light_show") as Node
	var metro: Node = main.get("metro") as Node
	var blend: Node = main.get("blend") as Node
	var globe: Node = main.get("globe") as Node
	var ui: Node = main.get("ui") as Node

	if _noplate != 0:
		plate.set("on", false)
	if not _quality.is_empty():
		quality.set("auto", false)
		quality_cls.set("lame", false)
		quality.call("choose", _quality, false)
	if _hour >= 0.0:
		_game.day = _hour * float(_game.data["day"]["hour"])
		night.call("update")
		look_cls.call("update", float(_game.hour()), float(night.get("night")), sun)
	if _rain > 0.0:
		weather.set("force", _rain)
		weather.call("begin")
	if _has_load and _full != 0:
		var counts: Dictionary = _game.data["traffic"]["counts"] as Dictionary
		for k: String in counts:
			if k != "vespa":
				counts[k] = float(counts[k]) * _load_mult

	# Quality.setup() calls Quality.limit(), which resets Engine.max_fps to 60 unless uncapped.
	Engine.max_fps = 0

	# Warmup frames (full Main._process loop)
	for _i: int in _warmup:
		await process_frame

	# Measured full-frame loop
	var frame_ms: PackedFloat64Array = PackedFloat64Array()
	frame_ms.resize(_frames)
	var time_proc_ms_sum: float = 0.0
	var time_phys_ms_sum: float = 0.0
	var draw_calls_sum: float = 0.0
	var objects_sum: float = 0.0
	var primitives_sum: float = 0.0
	var vis_calls_sum: float = 0.0
	var vis_prims_sum: float = 0.0
	var shd_calls_sum: float = 0.0
	var shd_prims_sum: float = 0.0
	var mem_peak_bytes: float = 0.0
	var plate_shown_frames: int = 0

	var prev_us: int = Time.get_ticks_usec()
	for i: int in _frames:
		await process_frame
		var now_us: int = Time.get_ticks_usec()
		frame_ms[i] = float(now_us - prev_us) / 1000.0
		prev_us = now_us

		time_proc_ms_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		time_phys_ms_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var mem_now: float = Performance.get_monitor(Performance.MEMORY_STATIC)
		if mem_now > mem_peak_bytes:
			mem_peak_bytes = mem_now
		if bool(plate.get("shown")):
			plate_shown_frames += 1

		if not is_headless:
			draw_calls_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			objects_sum += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			primitives_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			vis_calls_sum += float(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			vis_prims_sum += float(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			shd_calls_sum += float(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			shd_prims_sum += float(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))

	var n_f: float = float(_frames)
	var wall_sum: float = 0.0
	for v: float in frame_ms:
		wall_sum += v
	var wall_avg_ms: float = wall_sum / n_f
	frame_ms.sort()
	var wall_p50_ms: float = _percentile(frame_ms, 0.50)
	var wall_p95_ms: float = _percentile(frame_ms, 0.95)
	var wall_max_ms: float = frame_ms[_frames - 1]
	var fps_engine: float = Engine.get_frames_per_second()
	var fps_implied: float = 1000.0 / wall_avg_ms if wall_avg_ms > 0.0 else 0.0
	var avg_proc_ms: float = time_proc_ms_sum / n_f
	var avg_phys_ms: float = time_phys_ms_sum / n_f
	var avg_draw_calls: float = draw_calls_sum / n_f
	var avg_objects: float = objects_sum / n_f
	var avg_primitives: float = primitives_sum / n_f
	var avg_vis_calls: float = vis_calls_sum / n_f
	var avg_vis_prims: float = vis_prims_sum / n_f
	var avg_shd_calls: float = shd_calls_sum / n_f
	var avg_shd_prims: float = shd_prims_sum / n_f
	var mem_static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var mem_peak_mb: float = mem_peak_bytes / (1024.0 * 1024.0)
	var node_count: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphan_count: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var active_cars: int = 0
	var cars: Array = traffic.get("cars") as Array
	for c_obj: Variant in cars:
		var segs: Array = (c_obj as Object).get("segs") as Array
		if not segs.is_empty():
			active_cars += 1
	var people_count: int = (people.get("list") as Array).size()
	var tourists_count: int = int((_game.tourism as RefCounted).call("in_city"))
	var q_step: int = int(quality_cls.get("step"))
	var q_sharp: float = float(quality_cls.get("sharp"))
	var sun_used: bool = bool(sunlight_cls.get("used"))

	# Isolated deterministic per-subsystem CPU micro-bench (does not affect Phase 1 metrics)
	var people_us: int = 0
	var traffic_us: int = 0
	var transit_us: int = 0
	var env_fx_us: int = 0
	var ui_us: int = 0
	var game_tick_us: int = 0
	var render_helpers_us: int = 0
	var total_micro_us: int = 0

	if _micro_steps > 0:
		main.set_process(false)
		var dt: float = 0.05
		var eye: Camera3D = camera.get("eye") as Camera3D
		var fade_small: Vector2 = ui.get("FADE_SMALL")
		var stage_callable: Callable = Callable(main, "stage")
		for _s: int in _micro_steps:
			var step_start: int = Time.get_ticks_usec()
			var clock: float = float(main.get("clock")) + dt
			main.set("clock", clock)
			RenderingServer.global_shader_parameter_set("g_time", clock)

			var cam_now: Dictionary = camera.get("now") as Dictionary
			var cam_x: float = float(cam_now["x"])
			var cam_z: float = float(cam_now["z"])
			var cam_dist: float = float(cam_now["dist"])
			var cam_pos: Vector3 = Vector3(cam_x, 0.0, cam_z)
			var globe_on: bool = bool(globe.get("on"))
			var night_val: float = float(night.get("night"))

			var t0: int = Time.get_ticks_usec()
			_game.tick(dt)
			var t1: int = Time.get_ticks_usec()

			people.set("facing", eye.global_basis)
			people.set("solid", 0.0 if globe_on else 1.0 - smoothstep(fade_small.x, fade_small.y, cam_dist))
			people.call("update", clock, dt)
			var t2: int = Time.get_ticks_usec()

			signals.call("update", dt)
			buses.call("update", dt)
			traffic.call("update", clock, dt, night_val)
			var t3: int = Time.get_ticks_usec()

			weather.call("tick", dt)
			transit.call("update", dt)
			parking.call("update", dt)
			services.call("update", dt)
			halls.call("update", dt)
			services.call("show_legs", clock)
			var t4: int = Time.get_ticks_usec()

			fx.call("update", clock, main.get("jets"), main.get("flames"))
			wildlife.call("update", clock)
			extras.call("update", clock, dt, cam_dist, eye.position, stage_callable)
			decor.call("update", clock, dt)
			mood.call("update", clock, cam_pos, cam_dist, eye.position, night_val, not globe_on)
			weather.call("update", cam_pos, cam_dist, not globe_on)
			firmament.call("update", eye, night, clock, globe_on)
			afar.call("update", eye, cam_dist, int(quality_cls.get("step")) <= 2 and not globe_on)
			var t5: int = Time.get_ticks_usec()

			rising.call("update", dt)
			var rising_busy: bool = bool(rising.call("busy"))
			if rising_busy:
				sunlight.set("stale", true)
			camera.call("place", dt)
			sunlight.call("update", dt)
			hollows.call("update", dt)
			if not globe_on:
				beams.call("update")
			far_cls.call("update", cam_dist)
			light_show.call("update", dt, not globe_on)
			metro.call("update", dt, not globe_on)
			blend.call("update")
			var mood_season: Array = mood.get("season") as Array
			var damp_arr: Array = [float(weather_cls.get("damp"))]
			var night_now: Array = night.get("now") as Array
			var is_busy: bool = bool(main.get("flying")) or rising_busy or bool(transit.get("growing")) or float(camera.get("high")) > 0.0
			plate.call("update", dt, is_busy, mood_season + damp_arr + night_now)
			var t6: int = Time.get_ticks_usec()

			ui.call("update", dt)
			var t7: int = Time.get_ticks_usec()

			game_tick_us += (t1 - t0)
			people_us += (t2 - t1)
			traffic_us += (t3 - t2)
			transit_us += (t4 - t3)
			env_fx_us += (t5 - t4)
			render_helpers_us += (t6 - t5)
			ui_us += (t7 - t6)
			total_micro_us += (t7 - step_start)
		main.set_process(true)

	var m_div: float = float(maxi(1, _micro_steps))
	var avg_people_us: float = float(people_us) / m_div
	var avg_traffic_us: float = float(traffic_us) / m_div
	var avg_transit_us: float = float(transit_us) / m_div
	var avg_env_fx_us: float = float(env_fx_us) / m_div
	var avg_ui_us: float = float(ui_us) / m_div
	var avg_game_tick_us: float = float(game_tick_us) / m_div
	var avg_render_helpers_us: float = float(render_helpers_us) / m_div
	var avg_micro_total_us: float = float(total_micro_us) / m_div
	var main_rest_us: float = avg_micro_total_us - (avg_people_us + avg_traffic_us + avg_transit_us + avg_env_fx_us + avg_ui_us + avg_game_tick_us + avg_render_helpers_us)

	print("=== PERF_BENCHMARK SUMMARY ===")
	print("Scene state: people=%d tourists=%d active_cars=%d quality_step=%d sharp=%.3f sunlight_used=%s plate_shown=%d/%d" % [
		people_count, tourists_count, active_cars, q_step, q_sharp, str(sun_used), plate_shown_frames, _frames
	])
	print("Wall frame ms: avg=%.3f p50=%.3f p95=%.3f max=%.3f | FPS: engine=%.1f implied=%.1f" % [
		wall_avg_ms, wall_p50_ms, wall_p95_ms, wall_max_ms, fps_engine, fps_implied
	])
	print("Performance monitors: TIME_PROCESS=%.3f ms TIME_PHYSICS_PROCESS=%.3f ms" % [avg_proc_ms, avg_phys_ms])
	print("Render: draw_calls=%s objects=%s primitives=%s" % [
		_fmt_render_metric(is_headless, avg_draw_calls),
		_fmt_render_metric(is_headless, avg_objects),
		_fmt_render_metric(is_headless, avg_primitives),
	])
	if not is_headless:
		print("Viewport detail: visible_calls=%.1f visible_prims=%.1f shadow_calls=%.1f shadow_prims=%.1f" % [
			avg_vis_calls, avg_vis_prims, avg_shd_calls, avg_shd_prims
		])
	print("Memory & nodes: static=%.2f MB peak=%.2f MB nodes=%d orphans=%d" % [
		mem_static_mb, mem_peak_mb, node_count, orphan_count
	])
	if _micro_steps > 0:
		print("Subsystem micro-bench (%d steps, dt=0.05s, us/step): people=%.1f traffic_sig_bus=%.1f transit_park_svc=%.1f env_fx=%.1f render_helpers=%.1f ui=%.1f game_tick=%.1f main_rest=%.1f total=%.1f" % [
			_micro_steps, avg_people_us, avg_traffic_us, avg_transit_us, avg_env_fx_us, avg_render_helpers_us, avg_ui_us, avg_game_tick_us, main_rest_us, avg_micro_total_us
		])

	print("PERF_KV display=%s method=%s city=%s full=%d crowd=%d load=%.2f quality_step=%d sharp=%.3f people=%d tourists=%d cars=%d wall_avg_ms=%.3f wall_p50_ms=%.3f wall_p95_ms=%.3f wall_max_ms=%.3f fps_engine=%.1f fps_implied=%.1f time_process_ms=%.3f time_physics_ms=%.3f draw_calls=%s objects=%s primitives=%s mem_static_mb=%.2f nodes=%d orphans=%d sub_people_us=%.1f sub_traffic_us=%.1f sub_transit_us=%.1f sub_env_fx_us=%.1f sub_render_helpers_us=%.1f sub_ui_us=%.1f sub_game_tick_us=%.1f sub_main_rest_us=%.1f sub_total_us=%.1f" % [
		display_name,
		render_method,
		_city,
		_full,
		_crowd,
		_load_mult,
		q_step,
		q_sharp,
		people_count,
		tourists_count,
		active_cars,
		wall_avg_ms,
		wall_p50_ms,
		wall_p95_ms,
		wall_max_ms,
		fps_engine,
		fps_implied,
		avg_proc_ms,
		avg_phys_ms,
		"N/A" if is_headless else "%.1f" % avg_draw_calls,
		"N/A" if is_headless else "%.1f" % avg_objects,
		"N/A" if is_headless else "%.1f" % avg_primitives,
		mem_static_mb,
		node_count,
		orphan_count,
		avg_people_us,
		avg_traffic_us,
		avg_transit_us,
		avg_env_fx_us,
		avg_render_helpers_us,
		avg_ui_us,
		avg_game_tick_us,
		main_rest_us,
		avg_micro_total_us,
	])

	quit(0)
