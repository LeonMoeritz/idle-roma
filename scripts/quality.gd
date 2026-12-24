class_name Quality extends Node
## How fine the picture is. "auto" starts with the best one and gives up a step whenever the device is too slow for it:
## first the smooth edges (by far the most expensive part), then the soft edges of the shadows, sharpness last.
## If that does not help, because it is not the graphics card that is slow, it takes the steps back
## and lets everybody in the city take fewer turns instead (Glide.calm). The shadows always stay.
## It measures twice: while the camera moves, and while it stands still, which is far less work (scripts/plate.gd). The
## sharpness is the same for both: with every change of it Godot makes its buffers anew, and the first picture after that is black.

const STEPS := [   # smooth edges, sharpness, shadows with simpler edges (web builds only), shadows of what moves in every n-th frame
	[Viewport.MSAA_4X, 1.0, false, 1],
	[Viewport.MSAA_DISABLED, 1.0, false, 1],
	[Viewport.MSAA_DISABLED, 1.0, true, 2],
	[Viewport.MSAA_DISABLED, 0.75, true, 2],
	[Viewport.MSAA_DISABLED, 0.5, true, 2]]
const PIXELS := 2.2e6    # a phone has twice as many, too small to tell apart: the city is drawn with this many at most (signs and numbers with all), except with "high"
const FIXED := {"high": 0, "medium": 2, "low": 4}
const NO_CARD := 2       # when the processor has to draw: straight to this one, and no further (a smaller picture hardly saves it anything)
const LAST := 3          # "auto" never gets coarser than this
const SLOW := 52.0       # frames per second that are not enough
const HELPS := 1.08      # a step down that makes it less than this much faster does not help
const TRIES := 2         # steps to try before giving up ...
const CALM := 1.7        # how much longer everybody waits for the next turn when the processor is slow
const AGAIN := 300.0     # ... for so many seconds
const DAY := 86400.0
const CRAWL := 12.0      # ... and so few that there is no point in waiting
static var step := 0     # outlives the change of city
const CITY := [preload("res://shaders/lowpoly.gdshader"), preload("res://shaders/tinted.gdshader"), preload("res://shaders/car.gdshader"), preload("res://shaders/tree.gdshader"), preload("res://shaders/water.gdshader"), preload("res://shaders/cascade.gdshader")]
const PLATE := [preload("res://shaders/plate.gdshader"), preload("res://shaders/plate_tinted.gdshader"), preload("res://shaders/backdrop.gdshader")]
const LATER := [preload("res://shaders/fx.gdshader"), preload("res://shaders/person.gdshader"), preload("res://shaders/ticket.gdshader"), preload("res://shaders/halo.gdshader"), preload("res://shaders/beam.gdshader"),
	preload("res://shaders/mist.gdshader"), preload("res://shaders/spray.gdshader"), preload("res://shaders/snow.gdshader"), preload("res://shaders/depth.gdshader"), preload("res://shaders/depth_car.gdshader"), preload("res://shaders/depth_person.gdshader"), preload("res://shaders/pet.gdshader"), preload("res://shaders/depth_pet.gdshader"), preload("res://shaders/rain.gdshader"), preload("res://shaders/puddle.gdshader"), preload("res://shaders/searchlight.gdshader"), preload("res://shaders/sparkle.gdshader"),
	preload("res://shaders/bulb.gdshader"), preload("res://shaders/lantern.gdshader"), preload("res://shaders/firework.gdshader")]
static var defined := "" # what these are built with now
static var full := []    # their code as it is in the files
var night := false
var lame := false        # no graphics card at work
var sun: DirectionalLight3D
var sunlight: Sunlight
var auto := true         # off for test pictures
var covered := false     # the globe is on screen and needs no shadows
static var sharp := 1.0   # how sharp the city is drawn (1 = every pixel of the screen)
var rests := false       # is the city only a picture right now?
var last := 0.0
var gap := 0.0
var since := 0.0         # when it starts to measure
var frames := [0, 0]     # while the camera moves, and while it rests ...
var took := [0.0, 0.0]   # ... and how long they took
var bad := [0, 0]
var kind := 0            # which of the two it was that was too slow
var from := -1           # the step it was on before it began to look for a faster one ...
var was := 0.0           # ... and how fast it was there

func setup(s: DirectionalLight3D, l: Sunlight, allowed: bool) -> void:
	sun = s
	sunlight = l
	auto = allowed
	lame = no_card(chip())
	get_window().size_changed.connect(_sharpen)
	choose(Game.w.get("quality", "auto"), false)
	limit()

## No more than 60 pictures a second, which saves battery and heat, unless the player wants as many as the screen can show.
## The web page counts them itself, see head_include in export_presets.cfg.
static func limit() -> void:
	var free: bool = Game.w.get("uncapped", false)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.uncapped=%s" % free, true)
	else: Engine.max_fps = 0 if free else 60

func choose(q: String, restart := true) -> void:
	Game.w.quality = q
	from = -1
	if restart:
		Game.w.erase("step_at")
		Glide.calm = 1.0
	if FIXED.has(q):
		step = FIXED[q]
		Glide.calm = CALM if q == "low" else 1.0
	elif restart: step = 0
	elif auto and Game.now() - float(Game.w.get("step_at", 0.0)) < DAY:   # what it found out last time
		step = clampi(int(Game.w.get("step", 0)), 0, LAST)
		Glide.calm = CALM if Game.w.get("calm", false) else 1.0
	if auto and not FIXED.has(q) and lame:
		step = NO_CARD
		Glide.calm = CALM
	apply()

func apply() -> void:
	var vp := get_viewport()
	vp.msaa_3d = STEPS[step][0]
	_sharpen()
	sunlight.pause = 2 if Glide.calm > 1 else STEPS[step][3]
	sun.shadow_enabled = not covered
	RenderingServer.global_shader_parameter_set("g_lite", 1.0 if STEPS[step][2] else 0.0)
	_build()
	sunlight.on = sun.shadow_enabled
	_again(3.0)

func wait(sec: float) -> void: _again(sec)

func _sharpen() -> void:
	var s := get_window().size
	var most := 1.0 if Game.w.get("quality", "auto") == "high" else minf(1, sqrt(PIXELS / maxf(1, s.x * s.y)))
	sharp = most * STEPS[step][1]
	var vp := get_viewport()
	if is_equal_approx(vp.scaling_3d_scale, sharp): return
	vp.scaling_3d_scale = sharp
	if Sunlight.used and Engine.get_frames_drawn() > 0: _skip.call_deferred()

## Draws the black picture that follows a change of sharpness right away, so that the next one covers it before anybody sees it.
func _skip() -> void: RenderingServer.force_draw(false)

func _remember() -> void:
	Game.w.step = step
	Game.w.calm = Glide.calm > 1
	Game.w.step_at = Game.now()

## Count afresh, but not before the city has settled.
func _again(wait: float) -> void:
	frames = [0, 0]
	took = [0.0, 0.0]
	bad = [0, 0]
	since = Time.get_ticks_usec() / 1e6 + wait

## Where the processor does the drawing, the shaders leave out what is not needed right now. Nowhere else: building them takes a phone
## so long that the game would stop for a moment, and a graphics card skips what does not apply anyway.
func _build() -> void:
	var want := "#define LITE\n" + ("#define NIGHT\n" if night else "") + ("#define SEASON\n" if Game.has_seasons() else "") if lame and Sunlight.used and STEPS[step][2] else ""
	if want == defined: return
	if full.is_empty(): for s: Shader in CITY + PLATE: full.append(s.code)
	defined = want
	for i in full.size(): (CITY + PLATE)[i].code = full[i].replace("#include", want + "#include")

## A shader is built when it is drawn for the first time, and that stops the game: when the camera came to rest, at dusk, with the
## first confetti. So the loading screen has everything drawn once behind it, each as a speck. Remove what this returns afterwards.
static func warm_up(town: Node) -> Node3D:
	var box := Node3D.new()
	var all := []
	for s: Shader in CITY + LATER:       # those in PLATE are done by plate.gd
		if not Sunlight.used and s.resource_path.get_file().begins_with("depth"): continue   # only for the shadows of the OpenGL mode, elsewhere they cannot be built
		var m := ShaderMaterial.new()
		m.shader = s
		all.append(m)
	for n: GeometryInstance3D in town.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override is BaseMaterial3D and not all.has(n.material_override): all.append(n.material_override)
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.001
	var many := MultiMesh.new()          # drawn in great numbers they are built once more
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = speck
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D())   # it starts out as nothing but zeros, and is not drawn then
	for m: Material in all:
		for k in 2:
			var q: GeometryInstance3D = MultiMeshInstance3D.new() if k else MeshInstance3D.new()
			if k: q.multimesh = many
			else: q.mesh = speck
			q.material_override = m
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)   # never out of sight
			box.add_child(q)
	town.add_child(box)
	return box

func set_night(on: bool) -> void:
	if on == night: return
	night = on
	_build()

func cover(on: bool) -> void:
	covered = on
	apply()

func _notification(what: int) -> void:   # a tab in the background hardly draws: that says nothing about the device
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: _again(2.0)

func _process(_dt: float) -> void:
	if not auto or step >= (NO_CARD if lame else LAST) and from < 0 or Game.w.get("quality", "auto") != "auto": return
	var now := Time.get_ticks_usec() / 1e6
	var before := gap
	gap = now - last
	last = now
	if gap > 1.0 and before < 0.5: _again(1.0)   # one long pause between quick frames: the tab was away
	if now < since: return
	var k := int(rests)
	frames[k] += 1
	took[k] += gap
	if took[k] < 1.0 + k or frames[k] < 4: return   # the camera seldom moves for long
	var fps: float = frames[k] / took[k]
	frames[k] = 0
	took[k] = 0.0
	if from >= 0 and k != kind: return        # still busy with the other one
	bad[k] = bad[k] + 1 if fps < SLOW else 0
	if bad[k] == 0 and from >= 0:             # fast enough now
		from = -1
		_remember()
	if fps >= CRAWL and bad[k] < 2 or bad[k] == 0: return
	if from >= 0:
		if fps > was * HELPS: from = -1       # better, but not enough yet: go on from here
		elif step - from >= TRIES or step >= (NO_CARD if lame else LAST):
			step = from
			from = -1
			Glide.calm = CALM
			apply()
			_remember()
			_again(AGAIN)
			return
	if step >= (NO_CARD if lame else LAST): return
	if from < 0:
		from = step
		was = fps
		kind = k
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
