class_name Quality extends Node
## How fine the picture is. "auto" starts with the best one and gives up a step whenever the device is too slow for it:
## first the smooth edges (by far the most expensive part), then the soft edges of the shadows, sharpness last.
## If that does not help, because it is not the graphics card that is slow, it takes the steps back
## and lets everybody in the city take fewer turns instead (Glide.calm). The shadows always stay.
## Phones and tablets have many small pixels and little power: they begin without smooth edges, with fewer pixels, and may go one step further.
## It measures twice: while the camera moves, and while it stands still, which is far less work (scripts/plate.gd). The
## sharpness is the same for both: with every change of it Godot makes its buffers anew, and the first picture after that is black.

const STEPS := [   # smooth edges, sharpness, shadows with simpler edges (web builds only), shadows of what moves in every n-th frame
	[Viewport.MSAA_4X, 1.0, false, 1],
	[Viewport.MSAA_DISABLED, 1.0, false, 1],
	[Viewport.MSAA_DISABLED, 1.0, true, 2],
	[Viewport.MSAA_DISABLED, 0.75, true, 2],
	[Viewport.MSAA_DISABLED, 0.5, true, 2],
	[Viewport.MSAA_DISABLED, 1.0, true, 0]]      # "low": every pixel, but no effects at all, see _build()
const LOW := 5
const PIXELS := 2.2e6    # a phone has twice as many, too small to tell apart: the city is drawn with this many at most (signs and numbers with all), except with "high"
const PIXELS_PHONE := 1.5e6    # the same for phones and tablets; web/boot/shaders.js knows these numbers
const PIXELS_LOW := 3.7e6      # with "low" the picture stays sharp: a pixel costs hardly anything there ...
const PIXELS_LOW_PHONE := 2.6e6
const DENSE := 4e6             # a screen with so many pixels needs only half as many samples for smooth edges
const FEWEST := 5e5      # and there never fewer than this, whatever the step
const FIXED := {"high": 0, "medium": 2, "low": LOW}
const NO_CARD := 2       # when the processor has to draw: straight to this one, and no further (a smaller picture hardly saves it anything)
const LAST := 3          # "auto" never gets coarser than this
const LAST_PHONE := 4    # ... but on a phone that is still below POOR there
const POOR := 30.0
const FIRST_PHONE := 1   # where "auto" begins on a phone
const KEEP_PHONE := 2    # and what it keeps of the steps that did not help: only the sharpness comes back
const SLOW := 52.0       # frames per second that are not enough
const SLOW_SAVING := 26.0      # ... where the screen itself only shows 30 (an iPhone that saves power): no step helps against that
const HELPS := 1.08      # a step down that makes it less than this much faster does not help
const TRIES := 2         # steps to try before giving up ...
const CALM := 1.7        # how much longer everybody waits for the next turn when the processor is slow
const AGAIN := 300.0     # ... for so many seconds
const DAY := 86400.0
const CRAWL := 12.0      # ... and so few that there is no point in waiting
static var step := 0     # outlives the change of city
const CITY := [preload("res://shaders/lowpoly.gdshader"), preload("res://shaders/near.gdshader"), preload("res://shaders/veil.gdshader"), preload("res://shaders/tinted.gdshader"), preload("res://shaders/car.gdshader"), preload("res://shaders/tree.gdshader"), preload("res://shaders/tree_near.gdshader"), preload("res://shaders/tree_veil.gdshader"), preload("res://shaders/water.gdshader"), preload("res://shaders/cascade.gdshader")]
const PLATE := [preload("res://shaders/plate.gdshader"), preload("res://shaders/plate_tinted.gdshader"), preload("res://shaders/backdrop.gdshader")]
const LATER := [preload("res://shaders/fx.gdshader"), preload("res://shaders/person.gdshader"), preload("res://shaders/ticket.gdshader"), preload("res://shaders/halo.gdshader"), preload("res://shaders/signal.gdshader"), preload("res://shaders/beam.gdshader"), preload("res://shaders/headlight.gdshader"),
	preload("res://shaders/mist.gdshader"), preload("res://shaders/spray.gdshader"), preload("res://shaders/snow.gdshader"), preload("res://shaders/depth.gdshader"), preload("res://shaders/depth_car.gdshader"), preload("res://shaders/depth_person.gdshader"), preload("res://shaders/pet.gdshader"), preload("res://shaders/depth_pet.gdshader"), preload("res://shaders/rain.gdshader"), preload("res://shaders/searchlight.gdshader"), preload("res://shaders/sparkle.gdshader"),
	preload("res://shaders/firework.gdshader"), preload("res://shaders/dusk.gdshader"), preload("res://shaders/watch.gdshader"), preload("res://shaders/shine.gdshader"),
	 preload("res://shaders/firmament.gdshader"), preload("res://shaders/firmament_cloud.gdshader"), preload("res://shaders/afar.gdshader")]
const BOTH := [preload("res://shaders/lowpoly.gdshader"), preload("res://shaders/near.gdshader"), preload("res://shaders/veil.gdshader"), preload("res://shaders/depth.gdshader")]      # used for single things and for many of a kind ...
const ALONE := [preload("res://shaders/water.gdshader"), preload("res://shaders/searchlight.gdshader"), preload("res://shaders/dusk.gdshader")]       # ... only for single ones; all others only for many
const SPECKS := 1 << 19  # the layer in which they are drawn once, see warm_up()
static var defined := "" # what these are built with now
static var full := []    # their code as it is in the files
var night := false
static var lame := false        # no graphics card at work
static var phone := false       # a phone or a tablet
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
	phone = phone or handheld()
	if allowed and not Game.w.has("quality") and OS.has_feature("web") and JavaScriptBridge.eval("localStorage.getItem('touristTycoonLow')", true) == "1": Game.w.quality = "low"      # tools/shader_list.js asks for it like this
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
		step = LOW if phone and int(Game.w.get("step", 0)) == LOW else clampi(int(Game.w.get("step", 0)), 0, _last())
		Glide.calm = CALM if Game.w.get("calm", false) else 1.0
	if phone and not FIXED.has(q): step = maxi(step, FIRST_PHONE)
	if auto and not FIXED.has(q) and lame:
		step = NO_CARD
		Glide.calm = CALM
	if auto and OS.has_feature("web"): JavaScriptBridge.eval("try{localStorage.setItem('touristTycoonLow','%d')}catch(e){}" % int(step == LOW), true)      # web/boot/shaders.js has to know before the game starts
	apply()

## Parts of the town are left out as soon as they are smaller than so many pixels (tools/small_parts.gd): on "high" nothing one could see
const SMALL := [0.5, 1.5, 3.0, 3.0, 3.0, 4.0]

func apply() -> void:
	var vp := get_viewport()
	_sharpen()
	vp.mesh_lod_threshold = SMALL[step]
	sunlight.pause = 0 if step == LOW else 2 if Glide.calm > 1 else STEPS[step][3]
	sun.shadow_enabled = not covered
	RenderingServer.global_shader_parameter_set("g_lite", 1.0 if STEPS[step][2] else 0.0)
	_build()
	sunlight.on = sun.shadow_enabled
	_again(3.0)

func wait(sec: float) -> void: _again(sec)

func _sharpen() -> void:
	var s := get_window().size
	var limit_: float = INF if Game.w.get("quality", "auto") == "high" else (PIXELS_LOW_PHONE if phone else PIXELS_LOW) if step == LOW else PIXELS_PHONE if phone else PIXELS
	var most := minf(1, sqrt(limit_ / maxf(1, s.x * s.y)))
	sharp = most * STEPS[step][1]
	if phone: sharp = maxf(sharp, minf(most, sqrt(FEWEST / maxf(1, s.x * s.y))))
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if STEPS[step][0] == Viewport.MSAA_4X and s.x * s.y * sharp * sharp > DENSE else STEPS[step][0]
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
## so long that the game would stop for a moment, and a graphics card skips what does not apply anyway. But "low" is chosen by hand and stays:
## there the shaders have no effects in them at all, always the same ones, so that the web page can order them in advance.
func _build() -> void:
	var want := "#define LITE\n#define NIGHT\n#define SEASON\n" if step == LOW and Sunlight.used else "#define LITE\n" + ("#define NIGHT\n" if night else "") + ("#define SEASON\n" if Game.data.id != "cairo" else "") if lame and Sunlight.used and STEPS[step][2] else ""
	if want == defined: return
	if full.is_empty(): for s: Shader in CITY + PLATE: full.append(s.code)
	defined = want
	for i in full.size(): (CITY + PLATE)[i].code = full[i].replace("#include", want + "#include")

## The web page has ordered the shader programs already (web/boot/shaders.js): the graphics card works on them by itself. Until they are ready
## nothing of the city is drawn, for that would wait for them and hold up everything.
static func programs(tree: SceneTree) -> void:
	var page: JavaScriptObject = JavaScriptBridge.get_interface("touristTycoonShaders") if OS.has_feature("web") else null
	var until := Time.get_ticks_msec() + 60000
	while page and int(page.left()) > 0 and Time.get_ticks_msec() < until: await tree.process_frame

## A shader is built when it is drawn for the first time, and that stops the game: when the camera came to rest, at dusk, with the
## first confetti. So the loading screen has everything drawn once behind it, each as a speck, and the city only after that.
## Only a few at a time: if a page stands still for five seconds, browsers ask whether to close it.
static func warm_up(town: Node, eye: Camera3D) -> void:
	var tree := town.get_tree()
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.001
	var many := MultiMesh.new()          # drawn in great numbers they are built once more
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = speck
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D())   # it starts out as nothing but zeros, and is not drawn then
	var all := []        # material, as one of many?
	for s: Shader in CITY + LATER:       # those in PLATE are done by plate.gd
		if not Sunlight.used and s.resource_path.get_file().begins_with("depth"): continue   # only for the shadows of the OpenGL mode, elsewhere they cannot be built
		var m := ShaderMaterial.new()
		m.shader = s
		if s in ALONE + BOTH: all.append([m, false])
		if not s in ALONE: all.append([m, true])
	var known := []
	for n: GeometryInstance3D in town.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override is BaseMaterial3D and not known.has(n.material_override):
			known.append(n.material_override)
			all.append([n.material_override, n is MultiMeshInstance3D])
	var box := Node3D.new()
	town.add_child(box)
	var sees := eye.cull_mask
	eye.cull_mask = SPECKS
	var some := 1        # so many at a time
	while not all.is_empty():
		for i in mini(some, all.size()):
			var a: Array = all.pop_front()
			var q: GeometryInstance3D = MultiMeshInstance3D.new() if a[1] else MeshInstance3D.new()
			if a[1]: q.multimesh = many
			else: q.mesh = speck
			q.material_override = a[0]
			q.layers = SPECKS
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)   # never out of sight
			box.add_child(q)
		var from := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		var took := Time.get_ticks_msec() - from
		some = some * 4 if took < 60 else maxi(1, some / 2)
		await tree.process_frame
		for q in box.get_children(): q.queue_free()
	box.queue_free()
	eye.cull_mask = sees

func set_night(on: bool) -> void:
	if on == night: return
	night = on
	_build()

func cover(on: bool) -> void:
	covered = on
	apply()

func _notification(what: int) -> void:   # a tab in the background hardly draws: that says nothing about the device
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: _again(2.0)

## The last step "auto" may take.
static func _last() -> int: return NO_CARD if lame else LAST_PHONE if phone else LAST

## So few pictures are too slow. The page has measured the beat of the screen before the game began (head_include in export_presets.cfg).
static func _slow() -> float:
	var beat = JavaScriptBridge.eval("window.beat||0", true) if phone and OS.has_feature("web") else 0
	return SLOW_SAVING if beat != null and beat > 25 else SLOW

func _process(_dt: float) -> void:
	if not auto or step >= _last() and from < 0 and not (phone and step < LOW and Game.w.get("step", 0) != LOW) or Game.w.get("quality", "auto") != "auto": return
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
	bad[k] = bad[k] + 1 if fps < _slow() else 0
	if bad[k] == 0 and from >= 0:             # fast enough now
		from = -1
		_remember()
	if fps >= CRAWL and bad[k] < 2 or bad[k] == 0: return
	if from >= 0:
		if fps > was * HELPS: from = -1       # better, but not enough yet: go on from here
		elif step - from >= TRIES or step >= _last():
			step = maxi(from, KEEP_PHONE) if phone else from
			from = -1
			Glide.calm = CALM
			apply()
			_remember()
			_again(AGAIN)
			return
	if step >= _last() and phone and from < 0 and fps < POOR and Game.w.get("step", 0) != LOW:      # too slow even so: next time it starts without any effects. Not now, for the new shaders would stop the game
		Game.w.step = LOW
		Game.w.step_at = Game.now()
		return
	if step >= _last() or step >= LAST and fps >= POOR: return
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

## A phone or a tablet? An iPad calls itself a Mac, but a Mac has no screen to touch. web/boot/shaders.js asks the same.
static func handheld() -> bool:
	if OS.has_feature("web"): return JavaScriptBridge.eval("/iPhone|iPad|iPod|Android/.test(navigator.userAgent)||/Macintosh/.test(navigator.userAgent)&&navigator.maxTouchPoints>1", true) == 1      # a yes comes back as the number 1
	return OS.has_feature("mobile")

## Does the processor do all the drawing, because no graphics card is in use?
static func no_card(name: String) -> bool:
	for k in ["swiftshader", "llvmpipe", "softpipe", "basic render", "software"]:
		if k in name.to_lower(): return true
	return false
