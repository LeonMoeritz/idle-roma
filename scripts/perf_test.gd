class_name PerfTest extends CanvasLayer
## What costs how much on this very device? The camera travels over the whole city while one thing after the other is left
## out, for a second or two each. At the end stands a table to take a picture of. Started on the developer page.
## In the browser the page itself takes the time (window.perf in export_presets.cfg): after each frame it waits until the
## graphics card is really done, so the numbers are not rounded to the beat of the screen.

const SETTLE := 14           # frames before counting starts: shadows and pictures of the city are up to date by then
const FRAMES := 60
const SECONDS := 3.5         # no longer than this for one line
const STEPS := ["Everything, camera moves", "without smooth edges", "at half the resolution", "without shadows", "without people and cars", "without the city", "without numbers and buttons", "without anything 3D", "Close up, camera moves", "Camera rests"]

var main: Main
var k := -1
var n := 0
var since := 0.0
var last := 0.0
var ms: Array[float] = []
var busy: Array[float] = []
var rows := []
var was := {}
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
	look.bg_color = Color(0.13, 0.08, 0.14, 0.92)
	look.set_corner_radius_all(14)
	look.set_content_margin_all(16)
	box.add_theme_stylebox_override("panel", look)
	box.position = Vector2(12, 12)
	text.add_theme_font_size_override("font_size", 14)
	box.add_child(text)
	all.add_child(box)
	was = {"aim": main.camera.aim.duplicate(), "auto": main.quality.auto, "msaa": main.get_viewport().msaa_3d, "scale": main.get_viewport().scaling_3d_scale, "plate": Plate.on}
	main.quality.auto = false
	if OS.has_feature("web"): JavaScriptBridge.eval("window.perf={all:[],own:[]}", true)
	_next()

func _set_part(name: String, there: bool) -> void:
	var vp := main.get_viewport()
	match name:
		"without smooth edges": vp.msaa_3d = was.msaa if there else Viewport.MSAA_DISABLED
		"at half the resolution": vp.scaling_3d_scale = was.scale * (1.0 if there else 0.5)
		"without shadows": main.sunlight.on = there
		"without people and cars": for q in [main.people, main.traffic]: q.visible = there
		"without the city":
			if there: main.camera.eye.cull_mask |= Plate.TOWN
			else: main.camera.eye.cull_mask &= ~Plate.TOWN
		"without numbers and buttons": main.ui.visible = there
		"without anything 3D": vp.disable_3d = not there

func _next() -> void:
	if k >= 0: _set_part(STEPS[k], true)
	k += 1
	n = 0
	ms.clear()
	busy.clear()
	since = 0.0
	if k == STEPS.size():
		_report()
		return
	Plate.on = STEPS[k] == "Camera rests"   # else it might show the picture of the city
	_set_part(STEPS[k], false)
	text.text = "%s %d/%d" % [Game.t("Speed test"), k + 1, STEPS.size()]

func _process(_dt: float) -> void:
	if k >= STEPS.size(): return
	var now := Time.get_ticks_usec() / 1e6
	var gap := now - last
	last = now
	n += 1
	var rests: bool = STEPS[k] == "Camera rests"
	main.camera.aim.dist = 60.0 if STEPS[k].begins_with("Close") else maxf(225, Game.data.map.a * 2.3)
	main.camera.aim.x = was.aim.x * 0.3 + (0.0 if rests else 25.0 * sin(n * 0.03))
	main.camera.aim.z = was.aim.z * 0.3
	main.camera.aim.az = was.aim.az + (0.0 if rests else 0.15 * sin(n * 0.017))
	for q in main.camera.aim: main.camera.now[q] = main.camera.aim[q]
	if n < SETTLE or rests and not main.plate.shown and n < 90 and Sunlight.used:
		if OS.has_feature("web"): JavaScriptBridge.eval("window.perf.all.length=window.perf.own.length=0", true)
		return
	since += gap
	ms.append(gap * 1000)
	if ms.size() < FRAMES and since < SECONDS: return
	if OS.has_feature("web"):
		var got = JavaScriptBridge.eval("window.perf.all.join()+';'+window.perf.own.join()", true)
		if got is String and got.count(";") == 1 and got.length() > 3:
			ms.assign(Array(got.get_slice(";", 0).split_floats(",")))
			busy.assign(Array(got.get_slice(";", 1).split_floats(",")))
	ms.sort()
	busy.sort()
	rows.append([STEPS[k], ms[ms.size() / 2], ms[int(ms.size() * 0.95)], busy[busy.size() / 2] if busy.size() else 0.0])
	_next()

func _report() -> void:
	Plate.on = was.plate
	for q in was.aim: main.camera.aim[q] = was.aim[q]
	main.quality.auto = was.auto
	main.quality.apply()
	var beat = 0.0
	if OS.has_feature("web"):
		beat = JavaScriptBridge.eval("window.beat||0", true)
		JavaScriptBridge.eval("window.perf=null", true)
	var s := main.get_window().size
	text.queue_free()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	for h in [Game.t("milliseconds per frame"), Game.t("usual"), Game.t("slow"), Game.t("processor")]: _cell(grid, h, Color("#ffc629"))
	for r in rows:
		_cell(grid, Game.t(r[0]), Color.WHITE)
		_cell(grid, "%.1f" % r[1], Color("#7be495") if r[1] < 16.7 else Color("#ff8a7a"))
		_cell(grid, "%.1f" % r[2], Color("#7be495") if r[2] < 16.7 else Color("#ff8a7a"))
		_cell(grid, "%.1f" % r[3], Color.WHITE)
		print("speed test: %-32s %.1f %.1f %.1f" % [r[0], r[1], r[2], r[3]])
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 12)
	head.text = "%s\n%d × %d, %d Hz, %s %d" % [Quality.chip(), s.x, s.y, roundi(1000.0 / beat) if beat else 0, Game.t("step"), Quality.step]
	col.add_child(head)
	col.add_child(grid)
	var b := Button.new()
	b.text = Game.t("Close")
	b.pressed.connect(queue_free)
	col.add_child(b)
	box.add_child(col)

func _cell(g: Container, t: String, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_size_override("font_size", 13)
	g.add_child(l)
