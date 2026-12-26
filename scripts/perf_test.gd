class_name PerfTest extends CanvasLayer
## What costs how much on this very device? The camera travels over the whole city while one part of it after the other is left out for a second or two:
## what the picture gets faster by then is what the part costs. Meanwhile the scripts are timed one by one (lap(), called in main.gd). At the end stands a
## list with the dearest part on top, what to do about it, and a text to copy. Started on the developer page.
## In the browser the page itself takes the time (window.perf in export_presets.cfg): after each frame it waits until the
## graphics card is really done, so the numbers are not rounded to the beat of the screen.

const SETTLE := 14           # frames before counting starts: shadows and pictures of the city are up to date by then
const FRAMES := 50
const SECONDS := 3.0         # no longer than this for one line
const WHOLE := "Everything, camera moves"
## A part, what to do if it costs much
const PARTS := {
	"Smooth edges": "Fewer samples, or smooth the edges afterwards.",
	"Every second pixel": "Each pixel is dear: simpler surfaces, less that is drawn over one another, a lower sharpness.",
	"Shadows": "Fewer things that throw one, and draw them anew less often.",
	"Shadows of what moves": "Draw them anew in every second frame only.",
	"Fine surfaces, reflections, glass": "Work out less per pixel, most of all far away.",
	"Houses and street furniture": "Coarser models far away, and leave out what is hidden.",
	"Ground and streets": "Fewer textures per pixel.",
	"Trees": "Coarser trees far away.",
	"Water": "Simpler water far away.",
	"People": "Simpler people far away, fewer turns.",
	"Cars": "Simpler cars far away, fewer turns.",
	"Light of lamps and beams": "Smaller halos that cover one another less.",
	"Sky, haze and blur": "Work it out at half the size.",
	"Stations, airport, metro, projects": "Join their parts, coarser models far away.",
	"Weather, birds, smoke, decorations": "Fewer specks.",
	"Numbers and buttons": "Draw them anew only when something changes.",
	"Everything 3D": ""}
const CLOSE := "Close up, camera moves"
const REST := "Camera rests"
const NOTHING := 1.5         # percent of a frame below which a part is lost in the noise

static var on := false
static var laps := {}        # system -> microseconds
static var _at := 0

## The scripts of main.gd say here what they have just done; without a name the clock starts.
static func lap(what := "") -> void:
	if not on: return
	var t := Time.get_ticks_usec()
	if what: laps[what] = int(laps.get(what, 0)) + t - _at
	_at = t

var main: Main
var steps: Array[String] = []
var k := -1
var n := 0
var since := 0.0
var last := 0.0
var ms: Array[float] = []
var busy: Array[float] = []
var drawn: Array[float] = []
var corners: Array[float] = []
var rows := {}               # step -> its numbers, see _measured()
var script_ms := {}          # system -> milliseconds per frame while the camera moves
var was := {}
var hidden := []             # [node, layers] of the part that is left out
var box := PanelContainer.new()
var text := Label.new()

func _init(m: Main) -> void:
	main = m
	layer = 100
	process_priority = -10       # before the camera is placed

func _ready() -> void:
	var all := Control.new()     # nothing below can be touched meanwhile
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(all)
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.13, 0.08, 0.14, 0.94)
	look.set_corner_radius_all(14)
	look.set_content_margin_all(14)
	box.add_theme_stylebox_override("panel", look)
	box.position = Vector2(10, 10)
	text.add_theme_font_size_override("font_size", 14)
	box.add_child(text)
	all.add_child(box)
	steps.append(WHOLE)
	for p: String in PARTS:
		if main.shot.get("perf") == "quick" and p != "Everything 3D": continue
		if p == "Shadows of what moves" and (not Sunlight.used or not main.sunlight.pause): continue
		if p == "Smooth edges" and main.get_viewport().msaa_3d == Viewport.MSAA_DISABLED or p == "Fine surfaces, reflections, glass" and Quality.STEPS[Quality.step][2]: continue      # off already
		steps.append(p)
	steps.append_array([WHOLE + " ", CLOSE, REST])      # (everything once more: the device may have got warm meanwhile)
	was = {"aim": main.camera.aim.duplicate(), "auto": main.quality.auto, "msaa": main.get_viewport().msaa_3d, "scale": main.get_viewport().scaling_3d_scale, "plate": Plate.on, "pause": main.sunlight.pause}
	main.quality.auto = false
	if OS.has_feature("web"): JavaScriptBridge.eval("window.perf={all:[],own:[]}", true)
	else: _free(true)
	_next()

func _exit_tree() -> void:
	on = false
	if not OS.has_feature("web"): _free(false)

## In the app nothing may hold the pictures back meanwhile, or everything that is quick enough takes as long as one beat of the screen.
static func _free(yes: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if yes else DisplayServer.VSYNC_ENABLED)
	if yes: Engine.max_fps = 0
	else: Quality.limit()

func _set_part(name: String, there: bool) -> void:
	var vp := main.get_viewport()
	match name:
		"Smooth edges": vp.msaa_3d = was.msaa if there else Viewport.MSAA_DISABLED
		"Every second pixel": vp.scaling_3d_scale = was.scale * (1.0 if there else sqrt(0.5))
		"Shadows":
			main.sunlight.on = there
			if not Sunlight.used: main.quality.sun.shadow_enabled = there and not main.quality.covered
		"Shadows of what moves": main.sunlight.pause = was.pause if there else 0
		"Fine surfaces, reflections, glass": RenderingServer.global_shader_parameter_set("g_lite", 0.0 if there else 1.0)
		"Numbers and buttons": main.ui.visible = there
		"Everything 3D": vp.disable_3d = not there
		_: _hide(name, there)

func _hide(part: String, there: bool) -> void:
	for q in hidden: if is_instance_valid(q[0]): q[0].layers = q[1]
	hidden.clear()
	if there or not PARTS.has(part): return
	for v: VisualInstance3D in main.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D or not v.layers or _part_of(v) != part: continue
		hidden.append([v, v.layers])
		v.layers = 0

## Which part of the list a thing belongs to: told by its shader, else by whose it is.
func _part_of(v: VisualInstance3D) -> String:
	if v is not GeometryInstance3D: return ""
	var m: Material = v.material_override
	if not m and v is MeshInstance3D and v.mesh and v.mesh.get_surface_count(): m = v.get_active_material(0)
	var shader := (m as ShaderMaterial).shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader else ""
	match shader:
		"water", "cascade", "spray": return "Water"
		"tree", "tree_near", "tree_veil": return "Trees"
		"halo", "beam", "beams", "searchlight", "headlight", "hollows", "dusk", "watch", "shine": return "Light of lamps and beams"
		"firmament", "firmament_cloud", "afar", "mist", "lens": return "Sky, haze and blur"
		"rain", "snow", "fx", "firework", "sparkle": return "Weather, birds, smoke, decorations"
	if m == main.land: return "Ground and streets"
	var top: Node = v
	while top.get_parent() and top.get_parent() != main: top = top.get_parent()
	if top == main.people: return "People"
	if top == main.traffic: return "Cars"
	if top in [main.transit, main.parking, main.services, main.halls, main.metro]: return "Stations, airport, metro, projects"
	if top in [main.extras, main.decor, main.wildlife, main.mood, main.weather, main.fx]: return "Weather, birds, smoke, decorations"
	return "Houses and street furniture"

func _next() -> void:
	if k >= 0: _set_part(steps[k], true)
	on = false
	k += 1
	n = 0
	for a in [ms, busy, drawn, corners]: a.clear()
	since = 0.0
	if k == steps.size():
		_report()
		return
	Plate.on = steps[k] == REST   # else it might show the picture of the city
	_set_part(steps[k], false)
	text.text = "%s %d/%d\n%s" % [Game.t("Speed test"), k + 1, steps.size(), (Game.t("without: %s") if PARTS.has(steps[k]) else "%s") % Game.t(steps[k].strip_edges())]

func _process(_dt: float) -> void:
	if k >= steps.size(): return
	var now := Time.get_ticks_usec() / 1e6
	var gap := now - last
	last = now
	n += 1
	var rests := steps[k] == REST
	main.camera.aim.dist = 60.0 if steps[k] == CLOSE else main.camera.farthest()
	main.camera.aim.x = was.aim.x * 0.3 + (0.0 if rests else 25.0 * sin(n * 0.03))
	main.camera.aim.z = was.aim.z * 0.3
	main.camera.aim.az = was.aim.az + (0.0 if rests else 0.15 * sin(n * 0.017))
	for q in main.camera.aim: main.camera.now[q] = main.camera.aim[q]
	if n < SETTLE or rests and not main.plate.shown and n < 90 and Sunlight.used:
		if OS.has_feature("web"): JavaScriptBridge.eval("window.perf.all.length=window.perf.own.length=0", true)
		if steps[k] == WHOLE: laps.clear()
		return
	on = steps[k] == WHOLE
	since += gap
	ms.append(gap * 1000)
	busy.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
	drawn.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	corners.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if ms.size() < FRAMES and since < SECONDS: return
	if on: for s in laps: script_ms[s] = laps[s] / 1000.0 / maxi(1, ms.size() - 1)
	rows[steps[k]] = _measured()
	_next()

func _measured() -> Dictionary:
	if OS.has_feature("web"):
		var got = JavaScriptBridge.eval("window.perf.all.join()+';'+window.perf.own.join()", true)
		if got is String and got.count(";") == 1 and got.length() > 3:
			ms.assign(Array(got.get_slice(";", 0).split_floats(",")))
			busy.assign(Array(got.get_slice(";", 1).split_floats(",")))
	for a in [ms, busy, drawn, corners]: a.sort()
	return {"ms": _middle(ms), "slow": ms[int(ms.size() * 0.95)], "own": _middle(busy), "calls": _middle(drawn), "tris": _middle(corners)}

static func _middle(a: Array[float]) -> float: return a[a.size() / 2] if a.size() else 0.0

# ---- the result ----
func _report() -> void:
	Plate.on = was.plate
	for q in was.aim: main.camera.aim[q] = was.aim[q]
	main.quality.auto = was.auto
	main.quality.apply()
	var beat = 0.0
	if OS.has_feature("web"):
		beat = JavaScriptBridge.eval("window.beat||0", true)
		JavaScriptBridge.eval("window.perf=null", true)
	var whole := {}      # the mean of the first and the last time
	for q in rows[WHOLE]: whole[q] = (rows[WHOLE][q] + rows[WHOLE + " "][q]) / 2
	var saved := []
	for p: String in steps:
		if PARTS.has(p) and p != "Everything 3D": saved.append([p, whole.ms - rows[p].ms, whole.calls - rows[p].calls, whole.tris - rows[p].tris])
	saved.sort_custom(func(a, b): return a[1] > b[1])
	var t := Game.t
	var facts: Array[String] = ["%s, %s" % [Quality.chip(), "OpenGL" if Sunlight.used else "Vulkan"]]
	if not OS.has_feature("web"):
		var hz := DisplayServer.screen_get_refresh_rate()
		beat = 1000.0 / hz if hz > 0 else 0.0
	var s := main.get_window().size
	facts.append("%d × %d, %d Hz, %s %d, %s %d %%, MSAA %d×" % [s.x, s.y, roundi(1000.0 / beat) if beat else 0, t.call("step"), Quality.step, t.call("sharpness"), roundi(was.scale * 100), [1, 2, 4, 8][clampi(was.msaa, 0, 3)]])
	facts.append(t.call("%s, %d o'clock, %d people, %d cars, %d MB") % [t.call(Game.meta(Game.city).name), int(Game.hour()), main.people.list.size(), main.traffic.driving, roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6)])
	var own: float = whole.own
	var by_card: bool = own < whole.ms * 0.6
	facts.append("")
	facts.append(t.call("%.1f ms per frame (%d FPS), the slowest %.1f ms, processor %.1f ms") % [whole.ms, roundi(1000 / maxf(0.1, whole.ms)), whole.slow, own])
	facts.append(t.call("%d draw calls, %d thousand triangles") % [whole.calls, roundi(whole.tris / 1000)])
	facts.append(t.call("Close up: %.1f ms. Camera rests: %.1f ms. Without anything 3D: %.1f ms.") % [rows[CLOSE].ms, rows[REST].ms, rows["Everything 3D"].ms])
	facts.append(t.call("The graphics card is what holds it up.") if by_card else t.call("The processor is what holds it up."))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_line(col, "\n".join(facts), Color.WHITE, 12)
	var copy: String = "\n".join(facts) + "\n\n" + t.call("What each part costs") + "\n"
	_line(col, t.call("What each part costs"), Color("#ffc629"), 14)
	var grid := _grid(col, 5)
	for h in [t.call("part"), "ms", "%", t.call("calls"), t.call("triangles")]: _cell(grid, h, Color("#ffc629"))
	for r in saved:
		var share: float = r[1] / maxf(0.1, whole.ms) * 100
		var c := Color("#ff8a7a") if share > 20 else Color("#ffd479") if share > 8 else Color.WHITE if share > NOTHING else Color(1, 1, 1, 0.55)
		var cells := [t.call(r[0]), "%.1f" % r[1] if share > NOTHING else "≈ 0", "%d" % roundi(share) if share > NOTHING else "", "%d" % r[2] if r[2] >= 1 else "", "%dk" % roundi(r[3] / 1000) if r[3] >= 500 else ""]
		for q in cells: _cell(grid, q, c)
		copy += " | ".join(cells) + "\n"
	var todo := []
	for r in saved: if todo.size() < 3 and r[1] > whole.ms * 0.05: todo.append("%d. %s: %s" % [todo.size() + 1, t.call(r[0]), t.call(PARTS[r[0]])])
	if todo.size():
		_line(col, t.call("Where to begin"), Color("#ffc629"), 14)
		_line(col, "\n".join(todo), Color.WHITE, 12)
		copy += "\n" + t.call("Where to begin") + "\n" + "\n".join(todo) + "\n"
	_line(col, t.call("Scripts, milliseconds per frame"), Color("#ffc629"), 14)
	copy += "\n" + t.call("Scripts, milliseconds per frame") + "\n"
	grid = _grid(col, 4)
	var names := script_ms.keys()
	names.sort_custom(func(a, b): return script_ms[a] > script_ms[b])
	var sum := 0.0
	for q in names:
		sum += script_ms[q]
		_cell(grid, t.call(q), Color.WHITE)
		_cell(grid, "%.2f" % script_ms[q], Color("#ff8a7a") if script_ms[q] > 3 else Color("#7be495") if script_ms[q] < 1 else Color("#ffd479"))
		copy += "%s | %.2f\n" % [t.call(q), script_ms[q]]
	_cell(grid, t.call("the engine itself"), Color.WHITE)
	_cell(grid, "%.2f" % maxf(0, own - sum), Color.WHITE)
	copy += "%s | %.2f\n" % [t.call("the engine itself"), maxf(0, own - sum)]
	print(copy)
	if main.shot.has("perf"): get_tree().quit()
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	var give := Button.new()
	give.text = t.call("Copy as text")
	give.pressed.connect(func():
		DisplayServer.clipboard_set(copy)
		give.text = t.call("Copied"))
	var b := Button.new()
	b.text = t.call("Close")
	b.pressed.connect(queue_free)
	buttons.add_child(give)
	buttons.add_child(b)
	text.queue_free()
	var room := main.get_viewport().get_visible_rect().size - Vector2(48, 92)
	var roll := ScrollContainer.new()
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.custom_minimum_size = Vector2(minf(560, room.x), minf(760, room.y))
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.add_child(col)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	outer.add_child(roll)
	outer.add_child(buttons)
	box.add_child(outer)

func _line(to: Container, t: String, c: Color, size: int) -> void:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.text = t
	to.add_child(l)

func _grid(to: Container, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 12)
	to.add_child(g)
	return g

func _cell(g: Container, t: String, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_size_override("font_size", 12)
	if g.get_child_count() % (g as GridContainer).columns == 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(l)
