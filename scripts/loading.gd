class_name Loading extends CanvasLayer
## The loading screen: when the game starts, on the way to another city and when starting over.
## On the way to a city it is a flight through the clouds (skies.gd), else the red page with the name of the game.
## It belongs to Game, not to the scene, so it stays up while the scene is built again. main.gd reports how far it is.
## The page of the web version (web/shell.html) looks like the red one, so download and start feel like one.

const RED := Color("#cf2b34")
const GOLD := Color("#ffc629")
const CREAM := Color("#ffe9c0")
signal parted                  # the clouds open: the city comes into sight

const SHORTEST := 900          # milliseconds; less would only be a flash
const JOURNEY := 2300          # the same among the clouds: time to read where it goes
const DOWNLOAD := 0.7          # so much of the bar the web page has filled already, see web/shell.html
const TIPS := ["Every star a sight earns brings more tourists to town.", "Tap a tourist to hear where they are going.",
	"Hire guides: their tours run twice as fast.", "Longer waiting lines sell tickets faster.",
	"Look for a golden shimmer: a famous guest leaves a big tip.", "Your sights keep earning while you are away.",
	"Some sights close at night. The busiest hours are in the afternoon.", "Stars in one city raise the income in all the others."]
static var page := true        # the web page still shows its own loading screen
static var first := true       # nothing has been loaded yet since the game was opened

const PLANE := preload("res://icons/plane.svg")
var head: Font = preload("res://fonts/LilitaOne-Regular.ttf")
var veil := ColorRect.new()
var rays := Control.new()
var skies: Skies               # on the way to a city, else null
var pic := TextureRect.new()
var bar := Control.new()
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
	if fade and l.skies: l.skies.enter()
	elif l.skies: l.skies.at = 0.0
	elif fade:
		l.veil.modulate.a = 0
		l.veil.create_tween().tween_property(l.veil, "modulate:a", 1.0, 0.3)
	return l

func covered() -> void: await get_tree().create_timer(Skies.INTO + 0.05 if skies else 0.38).timeout

func _build(c: String) -> void:
	since = Time.get_ticks_msec()
	if first and OS.has_feature("web"): from = DOWNLOAD
	first = false
	filled = from
	goal = from
	veil.color = Color.TRANSPARENT if c else RED
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.theme = UiKit.make_theme()
	add_child(veil)
	if c:
		skies = Skies.new(c)
		veil.add_child(skies)
	else:
		rays.set_anchors_preset(Control.PRESET_FULL_RECT)
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rays.draw.connect(_draw_rays)
		veil.add_child(rays)
		pic.texture = load("res://icons/%s_%s_5.png" % [Game.city, Game.meta().hero])
	pic.visible = not c
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var title := _label(Texts.city_name(c) if c else "Idle World", 64 if c else 54, Color.WHITE, head)
	note = _label("", 17, Color.WHITE, head)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var under := _label(Texts.city_tagline(c) if c else Game.t("Restore the famous sights of the world"), 18, CREAM)
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if c:
		for l: Label in [title, under, note]:
			l.add_theme_color_override("font_color", Color.WHITE)
			l.add_theme_color_override("font_outline_color", Color(skies.above.darkened(0.35), 0.55))
			l.add_theme_constant_override("outline_size", 14 if l == title else 7)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	for n in [pic, title, under, note]: column.add_child(n)
	veil.add_child(column)
	bar.custom_minimum_size.y = 18
	bar.draw.connect(_draw_way if c else _draw_bar)
	var tip := _label(Game.t(TIPS.pick_random()), 15, CREAM)
	if c: tip.add_theme_color_override("font_color", UiKit.INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tip.custom_minimum_size.y = 44
	foot.add_theme_constant_override("separation", 12)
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

func _layout() -> void:
	var s := veil.size
	var w := minf(s.x - 48, 380)
	pic.custom_minimum_size = Vector2(0, clampf(s.y * 0.26, 70, 210))
	foot.size = Vector2(w, 74)
	foot.position = Vector2((s.x - w) / 2, s.y - 74 - s.y * 0.07)
	column.position = Vector2(24, 8)
	column.size = Vector2(s.x - 48, foot.position.y - 16)

func _draw_rays() -> void:
	var mid := column.position + pic.position + pic.size / 2
	var far := veil.size.length()
	for i in 12:
		var a := TAU * i / 12 + Time.get_ticks_msec() * 0.00006
		rays.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * far, mid + Vector2.from_angle(a + TAU / 24) * far]), Color(1, 1, 1, 0.055))

func _draw_bar() -> void:
	var s := bar.size
	_pill(Rect2(Vector2.ZERO, s), Color("#7c1520"))
	_pill(Rect2(3, 3, maxf(s.y - 6, (s.x - 6) * filled), s.y - 6), GOLD)

## On a journey: a dotted way with the plane on it.
func _draw_way() -> void:
	var s := bar.size
	var x := lerpf(18, s.x - 18, filled)
	var n := int(s.x / 15)
	for i in n + 1:
		var p := Vector2(lerpf(3, s.x - 3, float(i) / n), s.y / 2)
		if absf(p.x - x) < 24: continue
		bar.draw_circle(p, 3.5 if p.x < x else 2.5, UiKit.RED if p.x < x else Color(UiKit.INK, 0.3), true, -1, true)
	bar.draw_circle(Vector2(x, s.y / 2), 18, UiKit.RED, true, -1, true)
	bar.draw_set_transform(Vector2(x, s.y / 2), PI / 2)
	bar.draw_texture_rect(PLANE, Rect2(-14, -14, 28, 28), false)
	bar.draw_set_transform(Vector2.ZERO)

func _pill(r: Rect2, c: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	box.set_corner_radius_all(int(r.size.y / 2))
	bar.draw_style_box(box, r)

func _process(dt: float) -> void:
	filled = move_toward(lerpf(filled, goal, 1 - exp(-dt * 12)), goal, dt * 0.1)
	bar.queue_redraw()
	if not skies:
		rays.queue_redraw()
		return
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
	if page and OS.has_feature("web"):       # drawn once: the page can take its own away
		page = false
		JavaScriptBridge.eval("window.idleWorldReady && window.idleWorldReady()", true)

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
		await get_tree().process_frame
	from = maxf(goal, all)     # what is built after that fills the rest
	return Game.has_city(c)

## The files did not come: say so for a moment.
func sorry() -> void:
	note.text = Game.t("The city could not be loaded. Please check your connection.")
	if not Game.data.is_empty(): Game.save()     # the next line may open the page anew
	JavaScriptBridge.eval("window.idleWorldCheck && window.idleWorldCheck()", true)   # or there is a new version, and the old files are gone
	await get_tree().create_timer(3.0).timeout
	note.text = ""

## Everything is there: fill the bar, then fade away.
func finish() -> void:
	if going: return
	going = true
	goal = 1.0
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
	t.tween_property(veil, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)
