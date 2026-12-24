class_name Loading extends CanvasLayer
## The loading screen: when the game starts, on the way to another city and when starting over.
## On the way to a city it is a flight through the clouds (skies.gd), else a valley with sights of all cities (textures/title.webp, made by tools/title_art.gd).
## It belongs to Game, not to the scene, so it stays up while the scene is built again. main.gd reports how far it is.
## The page of the web version (web/shell.html) looks the same, so download and start feel like one.

const SKY := [Color("#2f86de"), Color("#8fd3f7"), Color("#fff1cc")]      # above, at SKY_MID, and where the world begins
const SKY_MID := 0.5
const NAVY := Color("#173a6b")
const SHADE := Color("#0c3524")
const ART := Vector2(1600, 780)          # the picture
const GOLD := Color("#ffc629")
signal parted                  # the clouds open: the city comes into sight

const SHORTEST := 900          # milliseconds; less would only be a flash
const JOURNEY := 2300          # the same among the clouds: time to read where it goes
const DOWNLOAD := 0.7          # so much of the bar the web page has filled already, see web/shell.html
const TIPS := ["Every star a sight earns brings more tourists to town.", "Tap a tourist to hear where they are going.",
	"Hire guides: their tours run twice as fast.", "Longer waiting lines sell tickets faster.",
	"Look for a golden shimmer: a famous guest leaves a big tip.", "Your sights keep earning while you are away.",
	"Some sights close at night. The busiest hours are in the afternoon.", "Tourists come in the morning and go home in the evening. Only hotel guests stay overnight.", "Stars in one city raise the income in all the others."]
static var page := true        # the web page still shows its own loading screen
static var first := true       # nothing has been loaded yet since the game was opened

const PLANE := preload("res://icons/plane.svg")
var head: Font = preload("res://fonts/LilitaOne-Regular.ttf")
var veil := ColorRect.new()
var rays := Control.new()
var skies: Skies               # on the way to a city, else null
var art := TextureRect.new()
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
	veil.color = Color.TRANSPARENT if c else SKY[1]
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.theme = UiKit.make_theme()
	add_child(veil)
	if c:
		skies = Skies.new(c)
		veil.add_child(skies)
	else:
		rays.set_anchors_preset(Control.PRESET_FULL_RECT)
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rays.draw.connect(_draw_sky)
		veil.add_child(rays)
		art.texture = load("res://textures/title.webp")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.add_child(art)
		var dark := Control.new()       # so the words at the bottom can be read
		dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.draw.connect(func(): _fade(dark, dark.size.y * 0.7, dark.size.y, Color(SHADE, 0), Color(SHADE, 0.8)))
		veil.add_child(dark)
	var title: Control
	if c: title = _label(Texts.city_name(c), 64, Color.WHITE, head)
	else:
		logo = make_logo()
		title = logo
	note = _label("", 17, Color.WHITE, head)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	under = _label(Texts.city_tagline(c) if c else Game.t("Restore the famous sights of the world"), 18, Color.WHITE)
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if c:
		for l: Label in [title, under, note]:
			l.add_theme_color_override("font_color", Color.WHITE)
			l.add_theme_color_override("font_outline_color", Color(skies.above.darkened(0.35), 0.55))
			l.add_theme_constant_override("outline_size", 14 if l == title else 7)
	else:
		for l: Label in [under, note]: _edge(l, NAVY, 7)
	column.alignment = BoxContainer.ALIGNMENT_CENTER if c else BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 4)
	for n in [title, under, note]: column.add_child(n)
	veil.add_child(column)
	bar.custom_minimum_size.y = 18 if c else 22
	bar.draw.connect(_draw_way if c else _draw_bar)
	var tip := _label(Game.t(TIPS.pick_random()), 15, Color.WHITE)
	if c: tip.add_theme_color_override("font_color", UiKit.INK)
	else: _edge(tip, SHADE, 6)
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

func _edge(l: Label, color: Color, size: int) -> void:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)

## The name of the game, also for the title screen. fit_logo() gives it its size.
static func make_logo() -> BoxContainer:
	var b := BoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in [["Tourist", Color.WHITE], ["Tycoon", GOLD]]:
		var l := UiKit.label(q[0], 48, q[1], UiKit.HEAD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", NAVY)
		l.add_theme_color_override("font_shadow_color", Color(NAVY, 0.45))
		l.add_theme_constant_override("shadow_offset_x", 0)
		b.add_child(l)
	return b

## On a tall screen one word above the other, else side by side, `gap` letters apart. Returns the size of the letters.
static func fit_logo(b: BoxContainer, s: Vector2, gap := 0.25) -> float:
	var tall := s.y >= s.x
	var size := clampf(s.x * 0.2, 48, 110) if tall else clampf(minf(s.x * 0.09, s.y * 0.15), 40, 110)
	b.vertical = tall
	b.add_theme_constant_override("separation", roundi(size * (-0.24 if tall else gap)))
	for l: Label in b.get_children():
		l.add_theme_font_size_override("font_size", roundi(size))
		l.add_theme_constant_override("outline_size", roundi(size * 0.26))
		l.add_theme_constant_override("shadow_outline_size", roundi(size * 0.26))
		l.add_theme_constant_override("shadow_offset_y", roundi(size * 0.07))
	return size

func _layout() -> void:
	var s := veil.size
	var w := minf(s.x - 48, 380)
	foot.size = Vector2(w, 74)
	foot.position = Vector2((s.x - w) / 2, s.y - 74 - s.y * 0.07)
	column.position = Vector2(24, 8)
	column.size = Vector2(s.x - 48, foot.position.y - 16)
	if skies: return
	var low := s.x > s.y and s.y < 500      # a phone on its side: the tower stands between the two words
	var letters := fit_logo(logo, s, 0.9 if low else 0.25)
	under.visible = not low
	column.position.y = s.y * (0.07 if s.y >= s.x else 0.03)
	# the picture fills the width, on a tall screen it is cut off left and right. Where it is wide and low the world sinks below the name
	var wide := maxf(s.x, s.y * 1.272)
	art.size = Vector2(wide, wide * ART.y / ART.x)
	art.position = Vector2((s.x - wide) / 2, maxf(s.y - art.size.y, 0.0 if s.y >= s.x else column.position.y + (0.0 if low else letters * 1.15 + 34) - art.size.y * 0.07))

func _fade(on: Control, y0: float, y1: float, above: Color, below: Color) -> void:
	on.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(on.size.x, y0), Vector2(on.size.x, y1), Vector2(0, y1)]), PackedColorArray([above, above, below, below]))

## The sky, and rays of the sun that turn slowly behind the world.
func _draw_sky() -> void:
	var s := veil.size
	_fade(rays, 0, s.y * SKY_MID, SKY[0], SKY[1])
	_fade(rays, s.y * SKY_MID, s.y, SKY[1], SKY[2])
	var mid := Vector2(s.x / 2, art.position.y + art.size.y * 0.55)
	var far := s.length()
	var none := Color(1, 1, 1, 0)
	for i in 12:
		var a := TAU * i / 12 + (Time.get_ticks_msec() - since) * 0.00006
		rays.draw_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * far, mid + Vector2.from_angle(a + TAU / 24) * far]), PackedColorArray([Color(1, 1, 1, 0.32), none, none]))

func _draw_bar() -> void:
	var s := bar.size
	var x := lerpf(17, s.x - 17, filled)
	_pill(Rect2(Vector2.ZERO, s), Color(SHADE, 0.75))
	_pill(Rect2(4, 4, maxf(s.y - 8, x - 4), s.y - 8), GOLD)
	_draw_plane(Vector2(x, s.y / 2), 17)

## On a journey: a dotted way with the plane on it.
func _draw_way() -> void:
	var s := bar.size
	var x := lerpf(18, s.x - 18, filled)
	var n := int(s.x / 15)
	for i in n + 1:
		var p := Vector2(lerpf(3, s.x - 3, float(i) / n), s.y / 2)
		if absf(p.x - x) < 24: continue
		bar.draw_circle(p, 3.5 if p.x < x else 2.5, UiKit.RED if p.x < x else Color(UiKit.INK, 0.3), true, -1, true)
	_draw_plane(Vector2(x, s.y / 2), 18)

func _draw_plane(at: Vector2, r: float) -> void:
	bar.draw_circle(at, r, UiKit.RED, true, -1, true)
	bar.draw_set_transform(at, PI / 2)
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
		JavaScriptBridge.eval("window.touristTycoonReady && window.touristTycoonReady()", true)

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
	JavaScriptBridge.eval("window.touristTycoonCheck && window.touristTycoonCheck()", true)   # or there is a new version, and the old files are gone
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
