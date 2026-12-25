class_name Loading extends CanvasLayer
## The loading screen: when the game starts, on the way to another city and when starting over.
## On the way to a city it is a flight through the clouds (skies.gd), else a valley with sights of all cities (textures/title.webp, made by tools/title_art.gd).
## It belongs to Game, not to the scene, so it stays up while the scene is built again. main.gd reports how far it is.
## The page of the web version (web/shell.html) looks the same, so download and start feel like one.

const SKY := [Color("#a3bac4"), Color("#d6deda"), Color("#e9e6da")]      # above, at SKY_MID, and where the world begins: that of the haze in the picture
const SKY_MID := 0.4
const INK := Color("#2f4147")            # the words on the pale sky
const PAPER := Color("#f7f2e6")          # the words and the bar on what is dark
const SHADE := Color("#1d2a26")
const ART := Vector2(1600, 780)          # the picture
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

const PLANE := [[24, 2], [27, 5], [28, 12], [28, 18], [44, 29], [44, 34], [28, 29], [28, 38], [34, 43], [34, 46], [24, 43], [14, 46], [14, 43], [20, 38], [20, 29], [4, 34], [4, 29], [20, 18], [20, 12], [21, 5]]      # seen from above
var head: Font = preload("res://fonts/LilitaOne-Regular.ttf")
var veil := ColorRect.new()
var sky := Control.new()
var ink := INK                 # of the words above the world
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
		if skies.night: ink = PAPER
		veil.add_child(skies)
	else:
		sky.set_anchors_preset(Control.PRESET_FULL_RECT)
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.draw.connect(_draw_sky)
		veil.add_child(sky)
		art.texture = load("res://textures/title.webp")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.add_child(art)
		var dark := Control.new()       # so the words at the bottom can be read
		dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.draw.connect(func(): _fade(dark, dark.size.y * 0.66, dark.size.y, Color(SHADE, 0), Color(SHADE, 0.72)))
		veil.add_child(dark)
	var title: Control
	if c: title = _label(Texts.city_name(c), 60, ink, head)
	else:
		logo = make_logo(INK)
		title = logo
	note = _label("", 17, ink, head)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	under = _label(Texts.city_tagline(c) if c else Game.t("Restore the famous sights of the world"), 17, Color(ink, 0.85))
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.alignment = BoxContainer.ALIGNMENT_CENTER if c else BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 4)
	for n in [title, under, note]: column.add_child(n)
	veil.add_child(column)
	bar.custom_minimum_size.y = 18 if c else 6
	bar.draw.connect(_draw_way if c else _draw_bar)
	var tip := _label(Game.t(TIPS.pick_random()), 15, INK if c else PAPER)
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

func _draw_sky() -> void:
	var s := veil.size
	_fade(sky, 0, s.y * SKY_MID, SKY[0], SKY[1])
	_fade(sky, s.y * SKY_MID, s.y, SKY[1], SKY[2])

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
	if least > 0.0: t.tween_interval(least)
	if skies:
		t.tween_callback(func():
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE      # the city can be touched already
			parted.emit()
			skies.leave().tween_callback(queue_free))
		return
	t.tween_property(veil, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)
