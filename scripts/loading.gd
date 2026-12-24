class_name Loading extends CanvasLayer
## The loading screen: when the game starts, on the way to another city and when starting over.
## On the way to a city it is a flight through the clouds (skies.gd), else a short film of all cities, cut from scenes of the game (tools/title_film.py makes it).
## It belongs to Game, not to the scene, so it stays up while the scene is built again. main.gd reports how far it is.
## In the web version the page itself (web/shell.html) shows the film, from the download until the city stands: a browser plays it smoothly
## while the game is busy building. This here only tells the page how far it is. Everywhere else it is played here; keep both looking the same.

const INK := Color("#2f4147")            # the words on a pale sky
const PAPER := Color("#f7f2e6")          # the words and the bar on what is dark
const SHADE := Color("#1d2a26")
const FILM := Vector2(16, 9)
signal parted                  # the clouds open: the city comes into sight

const SHORTEST := 900          # milliseconds; less would only be a flash
const JOURNEY := 2300          # the same among the clouds: time to read where it goes
const DOWNLOAD := 0.7          # so much of the bar the web page has filled already, see web/shell.html
const TIPS := ["Every star a sight earns brings more tourists to town.", "Tap a tourist to hear where they are going.",
	"Hire guides: their tours run twice as fast.", "Longer waiting lines sell tickets faster.",
	"Look for a golden shimmer: a famous guest leaves a big tip.", "Your sights keep earning while you are away.",
	"Some sights close at night. The busiest hours are in the afternoon.", "Tourists come in the morning and go home in the evening. Only hotel guests stay overnight.", "Stars in one city raise the income in all the others."]
static var first := true       # nothing has been loaded yet since the game was opened

const PLANE := [[24, 2], [27, 5], [28, 12], [28, 18], [44, 29], [44, 34], [28, 29], [28, 38], [34, 43], [34, 46], [24, 43], [14, 46], [14, 43], [20, 38], [20, 29], [4, 34], [4, 29], [20, 18], [20, 12], [21, 5]]      # seen from above
var head: Font = preload("res://fonts/LilitaOne-Regular.ttf")
var veil := ColorRect.new()
var ink := INK                 # of the words above the world
var skies: Skies               # on the way to a city, else null
var film: VideoStreamPlayer     # not in the web version
var logo: BoxContainer          # the name of the game
var bar := Control.new()
var under: Label               # what the game or the city is about
var note: Label                # a line for what was earned
var column := VBoxContainer.new()
var foot := VBoxContainer.new()
var from := 0.0
var goal := 0.0
var filled := 0.0
var since := 0
var going := false

## The one that is up, or null.
static func current() -> Loading: return Game.get_node_or_null("Loading")

## Bring it up: the city's name on the way there, else the name of the game. At once, or fading in: then wait for `covered()`.
static func open(c := "", fade := false) -> Loading:
	var l := Loading.new()
	l.name = "Loading"
	l.layer = 50
	l._build(c)
	Game.add_child(l)
	if paged() and not c: l._tell("show")
	if fade and l.skies: l.skies.enter()
	elif l.skies: l.skies.at = 0.0
	elif fade:
		l.veil.modulate.a = 0
		l.veil.create_tween().tween_property(l.veil, "modulate:a", 1.0, 0.3)
	return l

## Does the web page show the film?
static func paged() -> bool: return OS.has_feature("web")

## Tell the page something, see touristTycoonLoading in web/shell.html.
func _tell(what: String, with: Variant = null) -> void:
	if paged() and not skies: JavaScriptBridge.eval("window.touristTycoonLoading && touristTycoonLoading.%s(%s)" % [what, "" if with == null else JSON.stringify(with)], true)

func covered() -> void: await get_tree().create_timer(Skies.INTO + 0.05 if skies else 0.38).timeout

func _build(c: String) -> void:
	since = Time.get_ticks_msec()
	if first and paged(): from = DOWNLOAD
	first = false
	filled = from
	goal = from
	veil.color = Color.TRANSPARENT if c else SHADE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.theme = UiKit.make_theme()
	add_child(veil)
	if c:
		skies = Skies.new(c)
		veil.add_child(skies)
	else:
		if not paged():
			film = VideoStreamPlayer.new()
			film.stream = load("res://textures/title.ogv")
			film.loop = true
			film.expand = true
			film.mouse_filter = Control.MOUSE_FILTER_IGNORE
			veil.clip_contents = true
			veil.add_child(film)
			film.play.call_deferred()
		var dark := Control.new()       # so the words can be read over any scene
		dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.draw.connect(func():
			for q in [[0.0, 0.24, 0.72, 0.56], [0.24, 0.46, 0.56, 0.0], [0.6, 0.82, 0.0, 0.62], [0.82, 1.0, 0.62, 0.75]]:      # from, to, how dark at both
				_fade(dark, dark.size.y * q[0], dark.size.y * q[1], Color(SHADE, q[2]), Color(SHADE, q[3])))
		veil.add_child(dark)
	if not skies or skies.night: ink = PAPER
	var title: Control
	if c: title = _label(Texts.city_name(c), 60, ink, head)
	else:
		logo = make_logo()
		title = logo
	note = _label("", 17, ink, head)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	under = _label(Texts.city_tagline(c) if c else Game.t("Restore the famous sights of the world"), 17, ink)
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.alignment = BoxContainer.ALIGNMENT_CENTER if c else BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 4)
	for n in [title, under, note]: column.add_child(n)
	veil.add_child(column)
	bar.custom_minimum_size.y = 18 if c else 6
	bar.draw.connect(_draw_way if c else _draw_bar)
	var tip := _label(Game.t(TIPS.pick_random()), 15, INK if c else PAPER)
	if not c: _tell("say", tip.text)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tip.custom_minimum_size.y = 44
	foot.add_theme_constant_override("separation", 12 if c else 16)
	for n in [bar, tip]: foot.add_child(n)
	veil.add_child(foot)
	veil.resized.connect(_layout)

func _label(t: String, size: int, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font: l.add_theme_font_override("font", font)
	return l

## The name of the game, also for the title screen (there it stands on a dark sky). fit_logo() gives it its size.
static func make_logo(color := PAPER) -> BoxContainer:
	var b := BoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	for word in ["Tourist", "Tycoon"]:
		var l := UiKit.label(word, 48, color, UiKit.HEAD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
	return b

## On a tall screen one word above the other, else side by side, `gap` letters apart. Returns the size of the letters.
static func fit_logo(b: BoxContainer, s: Vector2, gap := 0.25) -> float:
	var tall := s.y >= s.x
	var size := clampf(s.x * 0.18, 44, 100) if tall else clampf(minf(s.x * 0.08, s.y * 0.13), 38, 96)
	b.vertical = tall
	b.add_theme_constant_override("separation", roundi(size * (-0.24 if tall else gap)))
	for l: Label in b.get_children(): l.add_theme_font_size_override("font_size", roundi(size))
	return size

func _layout() -> void:
	var s := veil.size
	var w := minf(s.x - 48, 380)
	foot.size = Vector2(w, 74)
	foot.position = Vector2((s.x - w) / 2, s.y - 74 - s.y * 0.07)
	column.position = Vector2(24, 8)
	column.size = Vector2(s.x - 48, foot.position.y - 16)
	if skies: return
	fit_logo(logo, s)
	column.position.y = s.y * (0.07 if s.y >= s.x else 0.04)
	if not film: return
	film.size = Vector2(maxf(s.x, s.y * FILM.aspect()), maxf(s.y, s.x / FILM.aspect()))      # fills the screen, what is too much is cut off
	film.position = (s - film.size) / 2

func _fade(on: Control, y0: float, y1: float, above: Color, below: Color) -> void:
	on.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(on.size.x, y0), Vector2(on.size.x, y1), Vector2(0, y1)]), PackedColorArray([above, above, below, below]))

func _draw_bar() -> void:
	var s := bar.size
	_pill(Rect2(Vector2.ZERO, s), Color(PAPER, 0.3))
	_pill(Rect2(0, 0, maxf(s.y, s.x * filled), s.y), PAPER)

## On a journey: a dotted way with the plane on it.
func _draw_way() -> void:
	var s := bar.size
	var x := lerpf(18, s.x - 18, filled)
	var n := int(s.x / 15)
	for i in n + 1:
		var p := Vector2(lerpf(3, s.x - 3, float(i) / n), s.y / 2)
		if absf(p.x - x) < 24: continue
		bar.draw_circle(p, 2.5 if p.x < x else 2.0, Color(INK, 0.75 if p.x < x else 0.25), true, -1, true)
	var plane := PackedVector2Array()
	for q in PLANE: plane.append(Vector2(x, s.y / 2) + (Vector2(q[0], q[1]) - Vector2(24, 24)).rotated(PI / 2) * 0.62)
	bar.draw_colored_polygon(plane, INK)
	plane.append(plane[0])
	bar.draw_polyline(plane, INK, 1.0, true)

func _pill(r: Rect2, c: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	box.set_corner_radius_all(int(r.size.y / 2))
	bar.draw_style_box(box, r)

func _process(dt: float) -> void:
	filled = move_toward(lerpf(filled, goal, 1 - exp(-dt * 12)), goal, dt * 0.1)
	bar.queue_redraw()
	if not skies: return
	var seen := skies.words()
	column.modulate.a = seen
	foot.modulate.a = seen
	column.position.y = 8 + 18 * (1 - seen) * (1 if skies.at < 0 else -1)

## So much is done (0 to 1). Returns once that has been drawn.
func step(done: float) -> void:
	goal = lerpf(from, 1.0, done)
	filled = maxf(filled, lerpf(filled, goal, 0.6))     # the frames are few and long here: do not wait for the glide
	bar.queue_redraw()
	await get_tree().process_frame
	_tell("step", goal)

## Wait for the files of a city (web only, else they are there already). False if they cannot be had.
func fetch(c: String) -> bool:
	if Game.has_city(c): return true
	Game.ask_city(c)
	var all := lerpf(from, 1.0, DOWNLOAD)
	while true:
		var part := Game.city_part(c)
		if part < 0: return false
		if part >= 1: break
		goal = maxf(goal, lerpf(from, all, part))
		_tell("step", goal)
		await get_tree().process_frame
	from = maxf(goal, all)     # what is built after that fills the rest
	return Game.has_city(c)

## The files did not come: say so for a moment.
func sorry() -> void:
	note.text = Game.t("The city could not be loaded. Please check your connection.")
	_tell("say", note.text)
	if not Game.data.is_empty(): Game.save()     # the next line may open the page anew
	JavaScriptBridge.eval("window.touristTycoonCheck && window.touristTycoonCheck()", true)   # or there is a new version, and the old files are gone
	await get_tree().create_timer(3.0).timeout
	note.text = ""

## Everything is there: fill the bar, then fade away.
func finish() -> void:
	if going: return
	going = true
	goal = 1.0
	_tell("step", 1.0)
	name = "Going"
	var least := ((JOURNEY if skies else SHORTEST) + (700 if note.text else 0) - (Time.get_ticks_msec() - since)) / 1000.0
	var t := create_tween()
	t.tween_interval(maxf(0.2, least))
	if skies:
		t.tween_callback(func():
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE      # the city can be touched already
			parted.emit()
			skies.leave().tween_callback(queue_free))
		return
	t.tween_callback(_tell.bind("done"))
	if paged(): veil.hide.call_deferred()      # the page lies over it until then
	t.tween_property(veil, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)
