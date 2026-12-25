class_name UiKit extends RefCounted
## The building blocks of every menu: colours, labels, rows, buttons. They know nothing about the game.
## Panels inherit from here and write `row(...)`; everybody else writes `UiKit.row(...)`.

const INK := Color("#3b1d2a")
const NIGHT := Color("#43202fe6")
const RED := Color("#cf2b34")
const RED2 := Color("#a81f2d")
const GOLD := Color("#ffc629")
const GOLD2 := Color("#e2950f")
const PAPER := Color("#fff8ea")
const SAND := Color("#fbe7c0")
const SOFT := Color("#8a6a62")
const BROWN := Color("#5a2806")
const GREEN := Color("#2c8a4c")      # better, or done
const HEAD: Font = preload("res://fonts/LilitaOne-Regular.ttf")   # headings and numbers

static var blocked_until := 0       # buttons do nothing before this moment (Time.get_ticks_msec): the touch was a swipe

static func make_theme() -> Theme:
	var small := FontVariation.new()
	small.base_font = preload("res://fonts/Nunito.ttf")
	small.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	var theme := Theme.new()
	theme.default_font = small
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", INK)
	return theme

# ---- text and pictures ----
static func style(color: Color, radius := 14, x := 0, y := 0, edge := Color.TRANSPARENT, edge_h := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = x; s.content_margin_right = x; s.content_margin_top = y; s.content_margin_bottom = y
	if edge_h:
		s.border_color = edge
		s.border_width_bottom = edge_h
	return s

static func label(t: String, size := 15, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font: l.add_theme_font_override("font", font)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func paragraph(t: String, size := 13, color := SOFT, font: Font = null) -> Label:
	var l := label(t, size, color, font) if font else label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return wide(l)

static func named(title: String) -> Label: return paragraph(title, 17, INK, HEAD)

static func icon(n: String, size := 24) -> TextureRect:
	return picture(icon_file(n), Vector2(size, size))

## Something that opens later: its picture grey, with a small lock on it. The lock is there from the start and shown by set_lock().
static func add_lock(t: TextureRect) -> TextureRect:
	var side := t.custom_minimum_size.x
	var lock := icon("lock", roundi(side * 0.52))
	lock.name = "Lock"
	lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lock.position += Vector2(side * 0.2, side * 0.16)
	t.add_child(lock)
	set_lock(t, false)
	return t

static func set_lock(t: TextureRect, on: bool) -> void:
	t.get_node("Lock").visible = on
	t.self_modulate = Color(0.5, 0.45, 0.5, 0.85) if on else Color.WHITE

static var _tex: Dictionary[String, Texture2D] = {}
static var _cash_files: Dictionary[String, String] = {}

## Cached Texture2D lookup for icons and hero pictures.
static func tex(path: String) -> Texture2D:
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = load(path) as Texture2D
	if t != null:
		_tex[path] = t
	return t

## Every city has its own bank note, for its money is only good there: "cash" is that of the city on screen, or of the one named.
## icons/cash.svg is Rome's, and that of a city without one.
static func icon_file(n: String, city := Game.city) -> String:
	if n != "cash":
		return "res://icons/%s.svg" % n
	if not _cash_files.has(city):
		var own := "res://icons/cash_%s.svg" % city
		_cash_files[city] = own if ResourceLoader.exists(own) else "res://icons/cash.svg"
	return _cash_files[city]

static func picture(path: String, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(path)
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## The white icons of the dark top bar on light paper.
static func dark(t: TextureRect) -> TextureRect:
	t.modulate = SOFT
	return t

## An amount of money. Its label is kept in `widgets` under this name, so that it can be changed later.
static func cash(widgets: Dictionary, name: String, size := 18, color := INK) -> Container:
	var l := label("", size, color, HEAD)
	widgets[name] = l
	return row(5, [icon("cash", size + 8), l])

## From the number now to the next one. Drawn, for the fonts have no arrow.
static func arrow() -> Control:
	var a := Control.new()
	a.custom_minimum_size = Vector2(7, 10)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func(): a.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(7, 5), Vector2(0, 10)]), SOFT))
	return middle(a, false)

## 0.12 as "+12%", -0.35 as "-35%".
static func percent(x: float) -> String: return "%+d%%" % roundi(x * 100)

# ---- boxes ----
static func fill(box: Container, kids: Array) -> Container:
	for k in kids: box.add_child(k)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

static func row(gap: int, kids: Array) -> Container:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return fill(h, kids)

static func column(gap: int, kids: Array) -> Container:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", gap)
	return fill(v, kids)

## A row that goes on below where a phone is too narrow for it.
static func flow(gap: int, kids: Array, line_gap := 1) -> Container:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", line_gap)
	return fill(f, kids)

static func panel(color: Color, radius: int, x: int, y: int, kids: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, radius, x, y))
	for k in kids: p.add_child(k)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func middle(c: Control, stretch := true) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return wide(c) if stretch else c

static func group(t: String, kids: Array) -> Control:
	var c := column(6, [])
	if t: c.add_child(paragraph(t, 17, RED2, HEAD))      # on two lines if it has to
	for k in kids: c.add_child(k)
	return c

static func item(pic: String, title: String, text: Control, right: Control) -> Control:
	return panel(SAND, 14, 11, 8, [column(3, [row(10, [icon(pic, 36), middle(named(title)), middle(right, false)]), text])])

# ---- buttons ----
## A button with anything on it.
static func press(content: Control, height: int, color: Color, edge: Color, action: Callable, radius := 16, pad := 14) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, height)
	var edge_h := 5 if edge != color else 0
	for s in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(s, style(color, radius, 0, 0, edge, edge_h))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.05), radius, 0, 0, edge, edge_h))
	b.add_theme_stylebox_override("disabled", style(Color("#e4d3b6"), radius, 0, 0, Color("#cdb894"), edge_h))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", pad)
	m.add_theme_constant_override("margin_right", pad)
	m.add_theme_constant_override("margin_bottom", edge_h)
	fill(m, [content])
	b.add_child(m)
	b.pressed.connect(func(): if Time.get_ticks_msec() > blocked_until: action.call())   # not at the end of a swipe
	return b

## Held down, the button goes on doing it, until it is let go, cannot be pressed any more or the finger begins to swipe.
static func hold(b: Button, action: Callable) -> Button:
	var again := Timer.new()
	b.add_child(again)
	var mine := [0]      # what this has set blocked_until to: another value comes from a swipe
	b.button_down.connect(func():
		mine[0] = blocked_until
		again.start(0.45))
	b.button_up.connect(again.stop)
	again.timeout.connect(func():
		if b.disabled or not b.is_pressed() or blocked_until != mine[0]:
			again.stop()
			return
		blocked_until = Time.get_ticks_msec() + 220      # letting go is no further tap
		mine[0] = blocked_until
		again.start(0.13)
		action.call())
	return b

## What stands behind each tab that is not chosen: a little lighter than the strip they are on.
const TAB := Color("#f5e4c3")
## Tabs, or a few values of which one counts. How wide each is comes from the words alone, never from which one is chosen.
static func choice(list: Array, on: String, pick: Callable, height := 36) -> Control:
	var r := row(4, [])
	for q in list:
		var l := label(q[1], 14 if list.size() < 4 else 13, RED2 if q[0] == on else INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var c := Color.WHITE if q[0] == on else TAB
		var b := press(wide(l) if q.size() < 3 else middle(icon(q[2], 18)), height, c, c, pick.bind(q[0]), 10, 2)      # a third entry: a picture instead of the word
		b.size_flags_stretch_ratio = 1.0 if list.size() < 4 else 3.0 + q[1].length()      # four have no room to spare on a phone
		r.add_child(wide(b))
	return panel(Color("#ecd5aa"), 14, 4, 4, [r])

## The red number on a button: so much there is to do. Shown by count().
static func badge(high := 24, letters := 15) -> PanelContainer:
	var n := label("", letters, Color.WHITE, HEAD)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := panel(RED, high / 2, high / 4, 0, [n])
	var s: StyleBoxFlat = b.get_theme_stylebox("panel")
	s.border_color = Color.WHITE
	s.set_border_width_all(2)
	b.custom_minimum_size = Vector2(high, high)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.visible = false
	return b

## news: something new is there, whatever else there is to do.
static func count(b: PanelContainer, n: int, news := false) -> void:
	var show_b: bool = n > 0 or news
	if b.visible != show_b:
		b.visible = show_b
	var txt: String = "!" if news else str(n)
	var l: Label = b.get_child(0) as Label
	if l.text != txt:
		l.text = txt

## Text on one line that ends in "…" where there is no more room.
static func line(l: Label) -> Label:
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	return wide(l)

static func text_button(t: String, action: Callable, color := Color("#f6dfb4")) -> Button: return press(label(t, 15), 46, color, color, action)

## A line that leads somewhere or does something at once.
static func link(t: String, action: Callable, sign := "›") -> Button:
	var s := label(sign, 22, SOFT, HEAD)
	return press(row(8, [wide(label(t, 16)), s]), 48, SAND, SAND, action, 14, 14)

## A line with a switch on its right. Only the switch takes a tap, not the line: as wide as it is drawn, as high as the line.
static func switch(t: String, on: bool, action: Callable) -> Control:
	var knob := Control.new()
	knob.custom_minimum_size = Vector2(46, 26)
	knob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.draw.connect(func():
		var c := Color("#5fae4a") if on else Color("#c9b48c")
		for x: float in [13.0, 33.0]: knob.draw_circle(Vector2(x, 13), 13, c, true, -1, true)
		knob.draw_rect(Rect2(13, 0, 20, 26), c)
		knob.draw_circle(Vector2(33 if on else 13, 13), 10, Color.WHITE, true, -1, true))
	var b := press(knob, 48, Color.TRANSPARENT, Color.TRANSPARENT, action, 0, 0)
	b.custom_minimum_size.x = 46
	return panel(SAND, 14, 14, 0, [row(8, [wide(label(t, 16)), b])])
