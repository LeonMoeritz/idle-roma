class_name Quality extends Node
## How fine the picture is. "auto" starts with the best one and gives up a step whenever the device is too slow for it:
## first the smooth edges (by far the most expensive part), then the light of every single pixel, sharpness last.
## The shadows always stay.

const STEPS := [   # smooth edges, sharpness, light per corner instead of per pixel (LITE in lowpoly.gdshaderinc, web builds only)
	[Viewport.MSAA_4X, 1.0, false],
	[Viewport.MSAA_DISABLED, 1.0, false],
	[Viewport.MSAA_DISABLED, 1.0, true],
	[Viewport.MSAA_DISABLED, 0.75, true],
	[Viewport.MSAA_DISABLED, 0.5, true]]
const FIXED := {"high": 0, "medium": 2, "low": 4}
const NO_CARD := 2       # when the processor has to draw: straight to this one, and no further (a smaller picture hardly saves it anything)
const LAST := 3          # "auto" never gets coarser than this
const PAINT := [preload("res://shaders/lowpoly.gdshader"), preload("res://shaders/tinted.gdshader"), preload("res://shaders/tree.gdshader"), preload("res://shaders/person.gdshader")]
const SLOW := 28.0       # frames per second that are not enough
const CRAWL := 12.0      # ... and so few that there is no point in waiting
static var step := 0     # outlives the change of city
static var defined := "" # what the shaders are built with now
static var full := []    # their code as it is in the files
var night := false
var seasons := false     # does this city have any?
var lame := false        # no graphics card at work
var sun: DirectionalLight3D
var sunlight: Sunlight
var auto := true         # off for test pictures
var covered := false     # the globe is on screen and needs no shadows
var last := 0.0
var gap := 0.0
var frames := 0
var since := 0.0
var bad := 0

func setup(s: DirectionalLight3D, l: Sunlight, allowed: bool) -> void:
	sun = s
	sunlight = l
	auto = allowed
	lame = no_card(chip())
	choose(Game.w.get("quality", "auto"), false)

func choose(q: String, restart := true) -> void:
	Game.w.quality = q
	if FIXED.has(q): step = FIXED[q]
	elif restart: step = 0
	if auto and not FIXED.has(q) and lame: step = NO_CARD
	apply()

func apply() -> void:
	var vp := get_viewport()
	vp.msaa_3d = STEPS[step][0]
	vp.scaling_3d_scale = STEPS[step][1]
	sun.shadow_enabled = not covered
	_build()
	sunlight.on = sun.shadow_enabled
	_again(3.0)

func wait(sec: float) -> void: _again(sec)

## Count afresh, but not before the city has settled.
func _again(wait: float) -> void:
	frames = 0
	bad = 0
	since = Time.get_ticks_usec() / 1e6 + wait

## The shaders for slow devices leave out what is not needed right now: street lights by day, snow and leaves where there are no seasons.
func _build() -> void:
	var want := ""
	if Sunlight.used and STEPS[step][2]: want = "#define LITE\n" + ("#define NIGHT\n" if night else "") + ("#define SEASON\n" if seasons else "")
	if want == defined: return
	if full.is_empty(): for s: Shader in PAINT: full.append(s.code)
	defined = want
	for i in PAINT.size(): PAINT[i].code = full[i].replace("#include", want + "#include")

func set_night(on: bool) -> void:
	if on == night: return
	night = on
	_build()

func set_seasons(on: bool) -> void:
	if on == seasons: return
	seasons = on
	_build()

func cover(on: bool) -> void:
	covered = on
	apply()

func _notification(what: int) -> void:   # a tab in the background hardly draws: that says nothing about the device
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: _again(2.0)

func _process(_dt: float) -> void:
	if not auto or step >= (NO_CARD if lame else LAST) or Game.w.get("quality", "auto") != "auto": return
	var now := Time.get_ticks_usec() / 1e6
	var before := gap
	gap = now - last
	last = now
	if gap > 1.0 and before < 0.5: _again(1.0)   # one long pause between quick frames: the tab was away
	if now < since: return
	frames += 1
	if now - since < 2.0 or frames < 4: return
	var fps := frames / (now - since)
	frames = 0
	since = now
	bad = bad + 1 if fps < SLOW else 0
	if fps >= CRAWL and bad < 2: return
	step += 1
	apply()

## The graphics chip that really draws. A browser only tells its name on request.
static func chip() -> String:
	if OS.has_feature("web"):
		var n = JavaScriptBridge.eval("(function(){try{var g=document.querySelector('canvas').getContext('webgl2'),e=g.getExtension('WEBGL_debug_renderer_info');return g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER)}catch(x){return ''}})()", true)
		if n: return str(n)
	return RenderingServer.get_video_adapter_name()

## Does the processor do all the drawing, because no graphics card is in use?
static func no_card(name: String) -> bool:
	for k in ["swiftshader", "llvmpipe", "softpipe", "basic render", "software"]:
		if k in name.to_lower(): return true
	return false
