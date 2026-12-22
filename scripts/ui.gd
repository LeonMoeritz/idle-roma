class_name GameUI extends CanvasLayer
## Counters, labels over the map and the panels. Reads Game, never owns state.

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

var main: Node3D
var root := Control.new()
var labels := Control.new()
var head: Font = preload("res://fonts/LilitaOne-Regular.ttf")   # headings and numbers
var w := {}                        # widgets that change, by name
var tags := {}
var floats: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var sheet: PanelContainer
var mode := ""
var land := ""
var key := ""
var buy := "1"
var every := 0.0
var sure := false
var chip := Quality.chip()
var no_card := Quality.no_card(chip)
var show_fps := true    # frame rate top left; can be hidden in the settings
var fps_n := 0
var fps_t := 0.0
var player := AudioStreamPlayer.new()
var muted := false

var title: Title          # the title screen, while it is up
var tutor: Tutorial       # the tutorial, while it runs
var front := CanvasLayer.new()   # for both of them: over all panels
var seen := 1.0           # how solid the labels over the city are; none on the title screen

## Text and buttons as large as the screen of the device needs them.
static func fit(window: Window) -> void:
	var scale := 1.0
	if OS.has_feature("android"): scale = DisplayServer.screen_get_dpi() / 160.0
	elif OS.has_feature("ios") or OS.has_feature("web_ios") or OS.has_feature("web_android"): scale = DisplayServer.screen_get_scale()
	window.content_scale_factor = scale

static func make_theme() -> Theme:
	var small := FontVariation.new()
	small.base_font = preload("res://fonts/Nunito.ttf")
	small.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	var theme := Theme.new()
	theme.default_font = small
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", INK)
	return theme

func _ready() -> void:
	add_child(root)
	front.layer = 5      # the bars have one of their own, see _make_board()
	add_child(front)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = make_theme()
	board.theme = root.theme
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(labels)
	for i in 12:
		var l := label("", 21, Color.WHITE, head)
		l.add_theme_color_override("font_outline_color", Color("#7a3c08"))
		l.add_theme_constant_override("outline_size", 8)
		var pic := icon("cash", 28)
		var r := row(4, [pic, l])
		r.visible = false
		_hang(r)
		floats.append({"node": r, "label": l, "pic": pic, "t": 9.0, "at": Vector3.ZERO})
	for i in 2:
		var l := label("", 14)
		var b := panel(Color.WHITE, 12, 11, 5, [l])
		b.visible = false
		_hang(b)
		bubbles.append({"node": b, "label": l, "next": 5.0 + i * 12, "p": null})
	for id in Game.sites: _make_tag(id)
	for t in Game.data.get("transit", []): _make_hub(t)
	_make_top()
	add_child(player)
	muted = Game.w.muted
	Game.lang_changed.connect(_apply_lang)
	get_window().size_changed.connect(_layout)
	_layout()

# ---- title screen and tutorial ----
func open_title() -> void:
	bars = 0.0
	seen = 0.0
	main.title_view(true)
	title = Title.new()
	title.ui = self
	title.play.connect(_leave_title)
	front.add_child(title)

func _leave_title() -> void:
	title = null
	Game.started = true
	Game.w.seen = true
	sound("stage")
	main.title_view(false)
	if Game.away > 0: show_panel("away")
	Game.save()

## The tutorial starts as soon as nothing else is open, and goes on where it was left.
func _teach(dt: float) -> void:
	if tutor and tutor.gone: tutor = null
	if tutor: tutor.update(dt)
	elif Game.w.tutorial >= 0 and not title and mode == "" and not main.globe.on and not main.flying and (main.shot.is_empty() or main.shot.has("tutorial")):
		tutor = Tutorial.new()
		tutor.ui = self
		tutor.main = main
		front.add_child(tutor)

# ---- building blocks ----
func style(color: Color, radius := 14, x := 0, y := 0, edge := Color.TRANSPARENT, edge_h := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = x; s.content_margin_right = x; s.content_margin_top = y; s.content_margin_bottom = y
	if edge_h:
		s.border_color = edge
		s.border_width_bottom = edge_h
	return s

func label(t: String, size := 15, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font: l.add_theme_font_override("font", font)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func icon(n: String, size := 24) -> TextureRect:
	return picture("res://icons/%s.svg" % n, Vector2(size, size))

func picture(path: String, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _fill(box: Container, kids: Array) -> Container:
	for k in kids: box.add_child(k)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

func row(gap: int, kids: Array) -> Container:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return _fill(h, kids)

func column(gap: int, kids: Array) -> Container:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", gap)
	return _fill(v, kids)

func panel(color: Color, radius: int, x: int, y: int, kids: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, radius, x, y))
	for k in kids: p.add_child(k)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

func cash(n: String, size := 18, color := INK) -> Container:
	var l := label("", size, color, head)
	w[n] = l
	return row(5, [icon("cash", size + 8), l])

## A button with anything on it.
func press(content: Control, height: int, color: Color, edge: Color, action: Callable, radius := 16, pad := 14) -> Button:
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
	_fill(m, [content])
	b.add_child(m)
	b.pressed.connect(func(): if Time.get_ticks_msec() > sheet_block: action.call())   # not at the end of a swipe
	return b

# ---- top of the screen ----
## One bar: money, gems and settings, and below them the state of the city. On a wide screen it is a single line.
func _toggle(m: String) -> void:
	sound("tap")
	close_world()
	if mode == m: close()
	else: show_panel(m)

func _stripe(size: Vector2) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.13)
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## A part of the bar that opens a panel.
func _part(content: Control, height: int, m: String) -> PanelContainer:
	var p := panel(Color.TRANSPARENT, 12, 6, 0, [content])
	p.custom_minimum_size.y = height
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_toggle.bind(m))
	p.add_child(b)
	return p

func _fact(n: String, pic: TextureRect, m: String) -> Control:
	w[n] = label("", 17, Color.WHITE, head)
	var r := row(6, [pic, w[n]])
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	return wide(_part(r, 34, m))

func _make_top() -> void:
	w.rate = label("", 14, Color("#ffdf8e"))
	w.rate.clip_text = true
	var money := cash("coins", 22, Color.WHITE)
	money.add_child(wide(w.rate))
	w.gems = label("", 20, Color.WHITE, head)
	var cog := icon("gear", 30)
	cog.modulate = Color(1.35, 1.35, 1.35)
	var gear := _part(cog, 42, "settings")
	w.split = _stripe(Vector2(1, 22))   # between the city and the gems, on one line only
	w.sun = icon("sun", 24)
	w.facts = row(0, [_fact("time", w.sun, "list"), _stripe(Vector2(1, 18)), _fact("interest_l", icon("star", 21), "interest"), _stripe(Vector2(1, 18)), _fact("tourists_l", icon("person", 21), "stats")])
	w.season_i = icon("winter", 22)
	w.season_l = label("", 15, Color.WHITE, head)
	var line := Control.new()   # how much of the season has passed
	line.custom_minimum_size.y = 3
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func():
		line.draw_rect(Rect2(Vector2.ZERO, line.size), Color(1, 1, 1, 0.22))
		line.draw_rect(Rect2(Vector2.ZERO, line.size * Vector2(fmod(Game.year, 1.0), 1)), Color.WHITE))
	w.season_bar = line
	var both := row(5, [w.season_i, w.season_l])
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	w.season = panel(Color("#4a86c5"), 11, 8, 2, [column(1, [both, line])])
	w.season.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.season.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.facts.add_child(w.season)
	w.facts.move_child(w.season, 1)
	w.first = row(4, [wide(_part(money, 42, "stats")), w.split, _part(row(6, [icon("gem", 27), w.gems]), 42, "goals"), _stripe(Vector2(1, 22)), gear])
	w.line = _stripe(Vector2(0, 1))
	w.lines = column(2, [w.first, w.line, w.facts])
	w.top = panel(Color(NIGHT, 0.96), 20, 6, 3, [w.lines])
	w.top.mouse_filter = Control.MOUSE_FILTER_STOP
	w.fps_l = label("", 13, Color.WHITE)
	w.fps = panel(Color(NIGHT, 0.85), 10, 8, 3, [w.fps_l])
	w.fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.party_t = label("", 17, BROWN, head)
	w.party = panel(GOLD, 18, 9, 4, [row(5, [icon("festa", 26), w.party_t])])
	for n in ["top", "party", "fps"]: board.add_child(w[n])
	_make_dock()

# ---- bottom bar ----
const DOCK := [["list", "temple", "Sights"], ["projects", "crane", "Build"], ["world", "globe", "World"], ["festa", "festa", "Festa"], ["goals", "goals", "Goals"]]
var tab := "projects"   # Build: projects or transit
var dock := {}

func _dock_text(id: String, fallback: String) -> String:
	return Game.t("dock_" + id) if Game.lang == "de" else fallback

func _apply_lang() -> void:
	for q in DOCK:
		if dock.has(q[0]): dock[q[0]].label.text = _dock_text(q[0], q[2])
	if sheet: render()
	if main.globe.on: _refresh_world()

func _make_dock() -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in DOCK:
		var pic := picture("res://icons/%s_s.svg" % q[1], Vector2(58, 58))
		var tag_l := label(_dock_text(q[0], q[2]), 13, Color.WHITE)
		var tag := panel(NIGHT, 9, 9, 1, [tag_l])
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var c := column(-5, [pic, tag])
		c.alignment = BoxContainer.ALIGNMENT_END
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		var b := Button.new()
		for s in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(78, 82)
		b.add_child(c)
		var n := label("", 15, Color.WHITE, head)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var badge := PanelContainer.new()
		var bs := style(RED, 12, 6, 0)
		bs.border_color = Color.WHITE
		bs.set_border_width_all(2)
		badge.add_theme_stylebox_override("panel", bs)
		badge.custom_minimum_size = Vector2(24, 24)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(n)
		badge.visible = false
		b.add_child(badge)
		b.pressed.connect(func():
			sound("tap")
			if q[0] == "world":
				if main.globe.on: close_world()
				else: open_world()
				return
			close_world()
			if mode == q[0]: close()
			else: show_panel(q[0]))
		bar.add_child(b)
		dock[q[0]] = {"button": b, "tag": tag, "label": tag_l, "badge": badge, "n": n, "pic": pic, "name": q[2]}
	w.dock = bar
	board.add_child(bar)
	_make_board()

## The bars look the same in nearly every picture, but the graphics card had to be told all about them each time.
## So they are drawn into a picture of their own, only when something on them may have changed, and the screen shows that picture.
## Taps still go to the buttons: they stay in the tree where they are, only their drawing goes elsewhere.
var board := Control.new()
var board_vp := SubViewport.new()
var board_pic := Control.new()
var board_new := 2       # for how many pictures more it has to be drawn; twice, because containers may need a second go
func _make_board() -> void:
	board_vp.transparent_bg = true
	board_vp.disable_3d = true
	board_vp.gui_disable_input = true
	board_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(board_vp)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	board_pic.material = m
	board_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_pic.draw.connect(func():
		var to := get_window().get_final_transform()
		for part in [["top", "party", "fps"], ["dock"]]:
			var r := Rect2()
			for n in part:
				if w[n].visible: r = r.merge(w[n].get_rect()) if r.has_area() else w[n].get_rect()
			if not r.has_area(): continue
			r = (to * r.grow(10)).intersection(Rect2(Vector2.ZERO, board_vp.size))
			r = Rect2(r.position.floor(), r.size.ceil())
			board_pic.draw_texture_rect_region(board_vp.get_texture(), to.affine_inverse() * r, r))
	root.add_child(board_pic)
	var layer := CanvasLayer.new()
	layer.layer = 2     # taps reach it before the labels and the globe
	layer.custom_viewport = board_vp
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(board)
	add_child(layer)
	_watch(board)

## Whatever is drawn anew, moved, shown or hidden on the bars: they need a new picture.
func _watch(n: Node) -> void:
	if n is Control and not n.draw.is_connected(_board_changed):
		n.draw.connect(_board_changed)
		n.item_rect_changed.connect(_board_changed)
		n.visibility_changed.connect(_board_changed)
		n.child_entered_tree.connect(_watch)
	for c in n.get_children(): _watch(c)

func _board_changed() -> void: board_new = maxi(board_new, 1)

func _draw_board() -> void:
	if board_new <= 0: return
	board_new -= 1
	var s := get_window().size
	if board_vp.size != s: board_vp.size = s
	board_vp.global_canvas_transform = get_window().get_final_transform()
	board_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	board_pic.queue_redraw()

func _inset() -> Rect2:   # what the notch and the home bar leave free
	var full := Vector2(DisplayServer.window_get_size())
	var r := Rect2(Vector2.ZERO, full)
	if OS.has_feature("mobile") or OS.has_feature("web_ios"): r = Rect2(DisplayServer.get_display_safe_area())
	var k := get_window().content_scale_factor
	return Rect2(r.position / k, r.size / k)

func _layout() -> void:
	var a := _inset()
	var top := maxf(10, a.position.y)
	var bar_w := minf(a.size.x - 16, 480)
	var one := a.size.x >= 700   # everything fits on one line
	if one != (w.facts.get_parent() == w.first):
		w.facts.reparent(w.first if one else w.lines)
		if one: w.first.move_child(w.facts, 1)
		w.facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.facts.size_flags_stretch_ratio = 1.5
	if one: bar_w = 440.0 if main.globe.on else 660.0
	w.facts.visible = not main.globe.on
	w.line.visible = not one and not main.globe.on
	w.split.visible = one and not main.globe.on
	w.top.custom_minimum_size.x = bar_w
	w.top.reset_size()
	w.top.position = Vector2(a.position.x + (a.size.x - bar_w) / 2, top)
	var under: float = top + w.top.size.y + 8
	w.party.position = Vector2(w.top.position.x, under)
	# frame rate top left; under the bar where a phone leaves no room beside it
	w.fps.position = Vector2(a.position.x + 10, top if w.top.position.x > a.position.x + 120 else under)
	if w.party.visible and w.fps.position.y == under: w.fps.position.y = under + w.party.size.y + 6
	var s: Vector2 = main.size()
	var narrow := s.x < 900
	var low := maxf(8, s.y - a.end.y)   # room the home bar needs
	# bottom bar: buttons share a phone's width, and on a wide screen it stays clear of the side panel
	var bw := minf(96, (s.x - 12) / DOCK.size()) if s.x < 560 else 78.0
	for m in dock: dock[m].button.custom_minimum_size.x = bw
	var bar: HBoxContainer = w.dock
	bar.add_theme_constant_override("separation", 0 if s.x < 560 else int(clampf(s.x * 0.04, 8, 26)))
	bar.reset_size()
	var room := s.x - (430.0 if sheet and not narrow else 0.0)
	bar.position = Vector2((room - bar.size.x) / 2, s.y - low - bar.size.y)
	for m in dock: dock[m].badge.position = Vector2(bw / 2 + 14, -4)
	board_new = 2
	if not sheet: return
	var wdt := minf(460, s.x - 20) if narrow else 410.0
	var tall := minf(s.y * 0.6, 560) if narrow else s.y - 90
	var alone := mode == "settings"   # the bars are gone: the panel stands in the middle and may use their room
	if alone: tall = minf(a.size.y - 24, 720)
	var body: ScrollContainer = w.scroll
	sheet.custom_minimum_size = Vector2(wdt, 0)
	body.custom_minimum_size = Vector2(wdt - 15, minf(w.body.get_combined_minimum_size().y, tall - 76))
	sheet.reset_size()
	sheet.size.x = wdt
	sheet.position = Vector2((s.x - sheet.size.x) / 2, bar.position.y - 4 - sheet.size.y) if narrow else Vector2(s.x - sheet.size.x - 18, s.y - sheet.size.y - 18)
	if alone: sheet.position = a.position + (a.size - sheet.size) / 2
	w.scroll.scroll_vertical = roundi(sheet_pos)
	# centre the attraction in what the panel leaves free
	main.aim.side = 0.0 if narrow or alone else 212.0
	main.aim.lift = maxf(0, (s.y / 2 - (80 + sheet.position.y) / 2) / s.y * 2 * tan(main.fov() / 2) / sin(main.tilt)) if narrow and not alone else 0.0

# ---- labels over the attractions ----
func _make_tag(id: String) -> void:
	var pie := Control.new()
	pie.custom_minimum_size = Vector2(26, 26)
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pie.draw.connect(func():
		var c := Vector2(13, 13)
		pie.draw_circle(c, 13, Color("#2a121d"), true, -1, true)
		pie.draw_circle(c, 10, Color("#6b5060"), true, -1, true)
		var p: float = minf(1.0, float(main.people.shown(id)) / maxi(1, Game.tourism.cap_of(id)))
		if p > 0.01:
			var pts := PackedVector2Array([c])
			for i in 25: pts.append(c + Vector2.from_angle(-PI / 2 + TAU * p * i / 24) * 10)
			pie.draw_colored_polygon(pts, GOLD))
	var n := label("", 16, Color.WHITE, head)
	var who := icon("person", 18)
	var up := icon("up", 22)
	var r := row(5, [pie, who, n, up])
	var stars: Array[TextureRect] = []
	for i in 5: stars.append(icon("star", 13))
	var line := row(1, stars)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): tap_site(id))
	var p := panel(NIGHT, 17, 8, 4, [column(0, [r, line])])
	p.add_child(b)
	_hang(p)
	tags[id] = {"node": p, "pie": pie, "who": who, "n": n, "up": up, "stars": stars, "line": line, "state": ""}

## The labels of the station and the airport: what it is, then its price or its stars.
var hubs := {}
func _make_hub(t: Dictionary) -> void:
	var n := label("", 16, Color.WHITE, head)
	var lock := icon("lock", 18)
	var up := icon("up", 22)
	var stars: Array[TextureRect] = []
	for i in 5: stars.append(icon("star", 13))
	var line := row(1, stars)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := row(5, [icon(t.kind, 26), lock, n, up])
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): open_transit(t.id))
	var p := panel(NIGHT, 17, 8, 4, [column(0, [top, line])])
	p.add_child(b)
	_hang(p)
	hubs[t.id] = {"node": p, "lock": lock, "n": n, "up": up, "stars": stars, "line": line, "state": "", "d": t}

func _refresh_hub(id: String) -> void:
	var h: Dictionary = hubs[id]
	var l := Game.transit_level(id)
	var can: bool = l < Game.TRANSIT_MAX and Game.coins >= Game.transit_cost(id)
	var state := str(l) + str(can)
	if h.state == state: return
	h.state = state
	h.lock.visible = l == 0
	h.n.visible = l == 0
	h.n.text = Game.fmt(Game.transit_cost(id))
	h.n.add_theme_color_override("font_color", Color("#6b2f05") if can else Color.WHITE)
	h.up.visible = l > 0 and can
	h.line.visible = l > 0
	for i in 5: h.stars[i].modulate = Color.WHITE if i < l - 1 else Color(1, 1, 1, 0.22)
	h.node.add_theme_stylebox_override("panel", style(GOLD if l == 0 and can else NIGHT, 17, 8, 4))

func _refresh_tag(id: String) -> void:
	var t: Dictionary = tags[id]
	var lv := Game.lv(id)
	var s: Dictionary = Game.site(id)
	var can: bool = Game.coins >= (Game.cost(id) if lv else float(s.unlock))
	var coins := Game.is_fountain(id) and lv > 0 and not Game.guides.has(id)   # the counter shows the coins in the water
	var state := ("can" if can else "locked") if not lv else "closed" if not Game.is_open(id) else "coins" if coins else "open"
	t.pie.visible = lv > 0 and not Game.is_fountain(id)
	t.up.visible = lv > 0 and can
	t.n.text = Game.fmt(s.unlock) if not lv else Game.clock_text(s.hours[0]) if state == "closed" else Game.fmt(Game.pot(id)) if coins else "%d/%d" % [main.people.shown(id), Game.tourism.cap_of(id)]
	var st := Game.site_stars(id)
	t.line.visible = lv > 0
	state += str(st)
	if t.state == state: return
	t.state = state
	for i in 5: t.stars[i].modulate = Color.WHITE if i < st else Color(1, 1, 1, 0.22)
	state = state.left(-1)
	t.who.texture = load("res://icons/%s.svg" % {"can": "lock", "locked": "lock", "open": "person", "closed": "moon", "coins": "cash"}[state])
	t.n.add_theme_color_override("font_color", Color("#6b2f05") if state == "can" else Color.WHITE)
	t.node.add_theme_stylebox_override("panel", style(GOLD if state == "can" else Color("#2b2a52e6") if state == "closed" else NIGHT, 17, 8, 4))

## A number rising from the map: bank notes, or gems when kind is "gem".
func float_text(at: Vector3, t: String, kind := "") -> void:
	var f: Dictionary = floats.reduce(func(a, b): return b if b.t > a.t else a)
	f.at = at
	f.t = 0.0
	f.label.text = t
	if f.has("pic"): f.pic.texture = load("res://icons/%s.svg" % ("gem" if kind == "gem" else "cash"))

## A sight was tapped. At a fountain that tap also scoops the coins out of the water.
func tap_site(id: String) -> void:
	if Game.is_fountain(id) and Game.lv(id) and not Game.guides.has(id): Game.collect(id)
	if land != id: open(id)

## The main station or the airport was tapped: its place in the building list, with the camera on it.
func open_transit(id: String) -> void:
	sound("tap")
	tab = "projects" if Game.transit_info(id).kind == "falls" else "transit"
	main.focus_transit(id)
	show_panel("projects")

## Godot draws every Control on whole pixels. What moves with the city hangs on one of these, which takes the rest of the way (_put).
func _hang(node: Control) -> void:
	var hook := Node2D.new()
	hook.add_child(node)
	labels.add_child(hook)

func _put(node: Control, at: Vector3, anchor: Vector2) -> bool:
	var ok: bool = not main.eye.is_position_behind(at)
	var p: Vector2 = main.eye.unproject_position(at)
	var s: Vector2 = main.size()
	ok = ok and p.x > -80 and p.x < s.x + 80 and p.y > -40 and p.y < s.y + 60
	node.visible = ok
	node.reset_size()
	# Moving with the city it may stand between two pixels: rounded, it would tremble against the houses. At rest it is sharp.
	var to := p - node.size * anchor
	var k := get_window().content_scale_factor
	if not main.cam_moved: to = (to * k).round() / k
	node.position = to.floor()
	node.get_parent().position = to - to.floor()
	return ok

## No label half hidden behind the top bar.
func _below_bar(node: Control) -> bool:
	node.visible = not w.top.get_rect().intersects(node.get_rect())
	return node.visible

const FADE := Vector2(118, 138)
## Zoomed far out, the labels and pop-ups over the city fade away.
func update(dt: float) -> void:
	_sheet_glide(dt)
	_fade_bars(dt)
	seen = move_toward(seen, 0.0 if title else 1.0, dt * 2)
	labels.modulate.a = (1 - smoothstep(FADE.x, FADE.y, main.cam.dist)) * seen
	labels.visible = labels.modulate.a > 0.01 and not main.globe.on
	every -= dt
	if every < 0:
		every = 0.2
		rounds += 1
		refresh(rounds % 5 == 0)
		tidy = true
	if main.cam_moved or tidy: _place_labels()
	tidy = false
	for f in floats:
		f.t += dt
		if f.t > 1.3:
			f.node.visible = false
			continue
		_put(f.node, f.at + Vector3.UP * f.t * 2.2, Vector2(0.5, 0.5))
		f.node.visible = f.node.visible and labels.modulate.a > 0
		f.node.modulate.a = (1.3 - f.t) / 0.4 if f.t > 0.9 else 1.0
	_talk(dt)
	_world_frame()
	_teach(dt)
	_draw_board()

var tidy := true     # do the labels have to be put in their places again?
func _place_labels() -> void:
	for id in tags:
		var s: Dictionary = Game.site(id)
		if _put(tags[id].node, Vector3(s.x, main.height(id) + 0.6, s.z), Vector2(0.5, 1.1)) and _below_bar(tags[id].node): tags[id].pie.queue_redraw()
	for id in hubs:
		if _put(hubs[id].node, Vector3(hubs[id].d.cx, main.transit.height(id) + 0.6, hubs[id].d.cz), Vector2(0.5, 1.1)): _below_bar(hubs[id].node)

## Speech bubbles: a few a minute, and only where nothing else is written.
func _talk(dt: float) -> void:
	for b in bubbles:
		b.next -= dt
		if b.p and (b.next <= 0 or b.p.state == "gone"):
			b.p = null
			b.node.visible = false
			b.next = 14 + randf() * 14
		if not b.p and b.next <= 0:
			b.next = 1.0
			if main.cam.dist > 95: continue
			var s: Vector2 = main.size()
			var taken := []
			for id in tags: taken.append(tags[id].node.get_rect().grow_individual(90, 40, 90, 40))
			for id in hubs: taken.append(hubs[id].node.get_rect().grow_individual(90, 40, 90, 40))
			for o in bubbles: if o.p: taken.append(o.node.get_rect().grow_individual(110, 60, 110, 60))
			var who: Array = main.people.list.filter(func(q):
				if q.kind != "" or q.state not in ["look", "queue", "guide"]: return false
				var at: Vector2 = main.eye.unproject_position(q.pos + Vector3.UP * 1.75 * q.size)
				return at.x > s.x * 0.15 and at.x < s.x * 0.8 and at.y > s.y * 0.2 and at.y < s.y * 0.7 and not taken.any(func(r): return r.has_point(at)))
			if who.is_empty(): continue
			b.p = who.pick_random()
			b.next = 3.2
			var lines: Array = Game.bubble_lines("roses" if b.p.state == "guide" and Game.sells(b.p.place.id) else "guides" if b.p.state == "guide" else "queue" if b.p.state == "queue" else "tourists")
			b.label.text = lines.pick_random()
		if b.p: _put(b.node, b.p.pos + Vector3.UP * 1.75 * b.p.size, Vector2(0.5, 1.3))

## Somebody in the street was tapped: who are they?
func ask(p: People.Person) -> void:
	var text := Game.t("I live here.")
	if p.trip:
		var t: Tourism.Tourist = p.trip
		var next := Game.t("Now I am going home.") if t.state == "leave" else Game.t("I am waiting for %s.") % Game.site_name(t.goal) if t.state == "queue" else Game.t("I am visiting %s.") % Game.site_name(t.goal) if t.state in ["visit", "out"] else Game.t("My next stop: %s.") % Game.site_name(t.goal)
		text = Game.t("Tourist") + ": " + next + ("\n" + (Game.t("1 sight so far") if t.done.size() == 1 else Game.t("%d sights so far") % t.done.size()) if t.done else "")
	for b in bubbles:
		b.p = null
		b.node.visible = false
		b.next = 6.0
	var b: Dictionary = bubbles[0]
	b.p = p
	b.next = 4.0
	b.label.text = text
	sound("tap")

# ---- panels ----
func open(id: String) -> void:
	sound("tap")
	land = id
	main.select(id)
	main.focus(id)
	show_panel("land")

func close() -> void:
	sheet_of = ""
	sheet_touch = -1
	sheet_mouse = false
	mode = ""
	land = ""
	main.select("")
	if sheet: sheet.queue_free()
	sheet = null
	main.aim.side = 0.0
	main.aim.lift = 0.0
	_layout.call_deferred()

func show_panel(m: String) -> void:
	if m != "land":
		land = ""
		main.select("")
	mode = m
	sure = false
	render()

func _key() -> String:
	var s := Game.s
	var k: String = mode + tab + str([s.levels.size(), s.projects.size(), s.quests.size(), s.transit.values(), roundi(Game.interest())])
	return k + (land + str(Game.stage(land)) + str(Game.guides.has(land)) + str(Game.tourism.line_level(land)) if land else "")

func render() -> void:
	key = _key()
	prices = []
	if sheet: sheet.queue_free()
	var x := press(label("×", 30, Color.WHITE, head), 40, Color.TRANSPARENT, Color.TRANSPARENT, close, 0, 12)
	x.custom_minimum_size.x = 44
	var title: String = {"land": Game.site_name(land) if land else "", "settings": Game.t("Settings"), "away": Game.t("Welcome back"), "list": Game.t("Sights"), "projects": Game.t("Build"), "festa": Game.t("Festa"), "goals": Game.t("Goals"), "interest": Game.t("Public interest"), "stats": Game.t("Statistics")}[mode]
	var bar := PanelContainer.new()
	var st := style(RED, 0, 16, 2, RED2, 4)
	st.corner_radius_top_left = 15; st.corner_radius_top_right = 15
	bar.add_theme_stylebox_override("panel", st)
	bar.add_child(row(4, [wide(label(title, 25, Color.WHITE, head)), x]))
	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 7)
	for s in ["top", "bottom"]: body.add_theme_constant_override("margin_" + s, 4)
	body.add_child(call("_p_" + mode))
	wide(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	scroll.add_child(body)
	var sb := scroll.get_v_scroll_bar()   # thin, round and clear of the edge of the panel
	var rail := StyleBoxEmpty.new()
	rail.content_margin_left = 3; rail.content_margin_right = 3
	sb.add_theme_stylebox_override("scroll", rail)
	for q in [["grabber", "#d9bd8c"], ["grabber_highlight", "#cfae78"], ["grabber_pressed", "#c29d62"]]: sb.add_theme_stylebox_override(q[0], style(Color(q[1]), 3))
	sb.scrolling.connect(func(): sheet_pos = sb.value; sheet_vel = 0.0; sheet_goal = -1.0)
	var now := mode + land + tab + page
	if now != sheet_of:   # another panel starts at the top, the same one stays where it was
		sheet_of = now
		sheet_pos = 0.0
	sheet_vel = 0.0
	sheet_goal = -1.0
	var framed := MarginContainer.new()
	framed.add_theme_constant_override("margin_right", 7)
	framed.add_theme_constant_override("margin_bottom", 8)
	framed.add_theme_constant_override("margin_top", 8)
	framed.add_child(scroll)
	w.scroll = scroll
	w.body = body
	sheet = PanelContainer.new()
	var box := style(PAPER, 20, 4, 4)
	box.border_color = Color.WHITE
	box.set_border_width_all(4)
	box.shadow_color = Color("#43202f3d")
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 5)
	sheet.add_theme_stylebox_override("panel", box)
	sheet.add_child(column(0, [bar, framed]))
	root.add_child(sheet)
	refresh()
	_layout.call_deferred()
	if not get_tree().process_frame.is_connected(_layout):
		get_tree().process_frame.connect(_layout, CONNECT_ONE_SHOT)   # again once wrapped text knows its height

func _p_away() -> Control:
	var t := label(Game.t("The ticket booths kept working at half pace while you were away."), 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var c := cash("earned", 30, Color("#7d2f86"))
	w.earned.text = "+" + Game.fmt(Game.away)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	return column(10, [t, c, press(label(Game.t("Back to %s") % Game.city_name(), 21, BROWN, head), 56, GOLD, GOLD2, close)])

func _p_land() -> Control:
	var s: Dictionary = Game.site(land)
	var st := Game.stage(land)
	var fact := label(Game.site_fact(land), 14, SOFT)
	fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not st:
		var price := cash("price", 23, BROWN)
		w.price.text = Game.fmt(s.unlock)
		w.unlock = press(row(8, [wide(label(Game.t("Open this attraction"), 21, BROWN, head)), price]), 56, GOLD, GOLD2, func(): Game.unlock(land))
		return column(9, [fact, w.unlock])
	w.lv = label("", 21, INK, head)
	w.bar = ProgressBar.new()
	w.bar.show_percentage = false
	w.bar.custom_minimum_size = Vector2(0, 14)
	w.bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.bar.step = 0.001
	w.bar.max_value = 1
	w.bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	w.bar.add_theme_stylebox_override("fill", style(GOLD, 7, 0, 0, GOLD2, 4))
	w.goal = label("", 14, SOFT)
	w.tour = label("", 18, INK, head)
	var stats := row(6, [])
	var fountain := Game.is_fountain(land)
	for q in [[Game.t("Per coin" if fountain else "Per tourist"), cash("per", 18)], [Game.t("Coin every" if fountain else "Tour time"), w.tour], [Game.t("Per second"), cash("ps", 18)]]:
		var c := panel(SAND, 11, 9, 4, [column(0, [label(q[0], 13, SOFT), q[1]])])
		c.size_flags_stretch_ratio = 1
		c.custom_minimum_size.x = 100
		stats.add_child(wide(c))
	w.crowd_l = label("", 14, INK)
	w.crowd_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.oh_icon = icon("sun", 22)
	w.oh = label("", 14, SOFT)
	w.next = label("", 21, BROWN, head)
	w.gain = label("", 14, BROWN)
	w.buy = press(row(8, [wide(column(-3, [w.next, w.gain])), cash("cost", 23, BROWN)]), 58, GOLD, GOLD2, func():
		Game.upgrade(land, buy)
		refresh())
	w.pstars = []
	for i in 5: w.pstars.append(icon("star", 24))
	w.pnext = label("", 14, SOFT)
	var kids := [row(12, [w.lv, wide(w.bar)]), w.goal, row(2, w.pstars + [Control.new(), w.pnext]), stats, row(7, [_dark(icon("person", 22)), wide(w.crowd_l)]), row(7, [w.oh_icon, w.oh]), _segments([["1", Game.t("x1")], ["10", Game.t("x10")], ["max", Game.t("Max")]], buy, func(v):
		buy = v
		sound("tap")
		render()), w.buy]
	if fountain and not Game.guides.has(land):
		w.potn = label("", 13, SOFT)
		w.collect = press(row(8, [icon("cash", 34), wide(column(-3, [label(Game.t("Collect the coins"), 17, BROWN, head), w.potn])), cash("pot", 20, BROWN)]), 56, GOLD, GOLD2, func(): Game.collect(land))
		kids.insert(3, w.collect)
	if Game.has_queue(land):
		var l := Game.tourism.line_level(land)
		w.line_l = _wrap("", 14, INK)
		var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), head) if l >= Tourism.LINE_MAX else _mini("line_c", Game.line_cost(land), func(): Game.upgrade_line(land); refresh())
		var pips: Array = []
		for i in Tourism.LINE_MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 7, 3, []))
		kids.append(panel(SAND, 14, 11, 8, [column(3, [row(10, [icon("ticket", 34), _middle(column(4, [_named(Game.t("Waiting line")), row(3, pips)])), _middle(right, false)]), w.line_l])]))
	if Game.guides.has(land):
		kids.append(row(10, [icon("rose" if Game.sells(land) else "guide", 36), _wrap(Game.t("%s collects the coins for you." if fountain else "%s sells roses in front of the steps. Each rose brings 1 gem." if Game.sells(land) else "%s leads the tours here. Twice the speed.") % s.guideName, 14, INK)]))
	else:
		w.hire = press(row(8, [icon("rose" if Game.sells(land) else "guide", 36), wide(column(-3, [label(Game.t("Hire %s") % s.guideName, 15), label(Game.t("Collects the coins for you" if fountain else "Sells roses, 1 gem each" if Game.sells(land) else "Tours run twice as fast"), 13, SOFT)])), cash("guide", 18)]), 50, Color("#f6dfb4"), Color("#f6dfb4"), func(): Game.hire(land))
		w.guide.text = Game.fmt(s.guide)
		kids.append(w.hire)
	return column(8, kids)

func _segments(list: Array, on: String, pick: Callable) -> Control:
	var r := row(4, [])
	for q in list:
		var l := label(q[1], 14, RED2 if q[0] == on else INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var c := Color.WHITE if q[0] == on else Color("#ecd5aa")
		var b := press(wide(l), 36, c, c, pick.bind(q[0]), 10, 2)
		b.size_flags_stretch_ratio = 1
		r.add_child(wide(b))
	return panel(Color("#ecd5aa"), 14, 4, 4, [r])

func _line(t: String, action: Callable, color := Color("#f6dfb4")) -> Button: return press(label(t, 15), 46, color, color, action)

## Which graphics chip draws the city, and what to do if there is none at work.
func _chip() -> Label:
	var l := label(Game.t("Graphics chip: %s") % chip, 13, RED2 if no_card else SOFT)
	if no_card: l.text += "\n" + Game.t("Your graphics card is not in use. Turn on hardware acceleration in the settings of the browser and restart it.")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## A line with a switch on its right.
func _switch(t: String, on: bool, action: Callable) -> Button:
	var knob := Control.new()
	knob.custom_minimum_size = Vector2(46, 26)
	knob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	knob.draw.connect(func():
		var c := Color("#5fae4a") if on else Color("#c9b48c")
		for x: float in [13.0, 33.0]: knob.draw_circle(Vector2(x, 13), 13, c, true, -1, true)
		knob.draw_rect(Rect2(13, 0, 20, 26), c)
		knob.draw_circle(Vector2(33 if on else 13, 13), 10, Color.WHITE, true, -1, true))
	return press(row(8, [wide(label(t, 16)), knob]), 48, SAND, SAND, action, 14, 14)

## A line that leads somewhere or does something at once.
func _go(t: String, action: Callable, sign := "›") -> Button:
	var s := label(sign, 22, SOFT, head)
	return press(row(8, [wide(label(t, 16)), s]), 48, SAND, SAND, action, 14, 14)

func _group(t: String, kids: Array) -> Control:
	var c := column(6, [])
	if t: c.add_child(label(t, 17, RED2, head))
	for k in kids: c.add_child(k)
	return c

var page := "game"         # which page of the settings is open: game or dev
## The developer page is there while the game is being made: in Godot and on the test page, but not in the app of a store.
func _dev() -> bool: return OS.is_debug_build() or OS.has_feature("web")

func _p_settings() -> Control:
	if not _dev(): return _settings_game()
	return column(12, [_segments([["game", Game.t("Game")], ["dev", Game.t("Developer")]], page, func(v):
		page = v
		sure = false
		sound("tap")
		render()), _settings_dev() if page == "dev" else _settings_game()])

func _settings_game() -> Control:
	var last := _line(Game.t("Tap again to erase all progress" if sure else "Start over"), func():
		if not sure:
			sure = true
			render()
			return
		main.start_over(), Color("#fbd6c9"))
	return column(16, [
		_group(Game.t("Language"), [_segments([["en", "English"], ["de", "Deutsch"]], Game.lang, func(v):
			sound("tap")
			Game.set_lang(v))]),
		_group(Game.t("Sound"), [_switch(Game.t("Sounds"), not muted, func(): muted = not muted; Game.w.muted = muted; sound("tap"); render())]),
		_group(Game.t("Graphics"), [_segments([["auto", Game.t("Automatic")], ["high", Game.t("High")], ["medium", Game.t("Medium")], ["low", Game.t("Low")]], Game.w.get("quality", "auto"), func(v):
			main.quality.choose(v)
			sound("tap")
			render()), _wrap(Game.t("Lower runs faster and saves battery."))]),
		_group(Game.t("Your city"), [_go(Game.t("Tourist statistics"), func(): sound("tap"); show_panel("stats"))]),
		_group(Game.t("Controls"), [_wrap(Game.t("Drag to move, pinch to zoom, twist two fingers to turn the map." if DisplayServer.is_touchscreen_available() else "Drag to move, scroll to zoom. Turn the map with a right-click drag, or Q and E."), 14)]),
		_group(Game.t("Progress"), [_go(Game.t("Show the tutorial again"), func():
			sound("tap")
			Game.w.tutorial = 0
			close()), last])])

func _settings_dev() -> Control:
	var look := [_segments([["6", Game.t("Dawn")], ["12", Game.t("Noon")], ["18.3", Game.t("Sunset")], ["21", Game.t("Evening")], ["1", Game.t("Night")]], "", func(v):
		Game.day = float(v) * 30
		sound("tap"))]
	if Game.has_seasons():
		var names := []
		for i in 4: names.append([str(i), Game.t(Game.SEASONS[i])])
		look.append(_segments(names, str(int(Game.year)), func(v):
			Game.year = int(v) + 0.02
			sound("tap")
			render()))
	var streets := []
	if Game.testing(): streets.append(_switch(Game.t("Traffic lights"), Game.has_project("signals"), func(): main.switch_lights(); sound("tap"); render()))
	if Game.files() == "gastein": streets.append(_go(Game.t("Send the racing cyclists"), func():
		main.traffic.send_racers()
		sound("tap"), "+"))
	var kids := [_group(Game.t("Speed"), [_switch(Game.t("Show frame rate"), show_fps, func(): show_fps = not show_fps; sound("tap"); render()), _chip()]),
		_group(Game.t("Time and season" if Game.has_seasons() else "Time of day"), look),
		_group(Game.t("Show all sights at a stage"), [_segments([["0", Game.t("Off")], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]], str(main.preview), func(v):
			main.set_preview(int(v))
			render())])]
	if not streets.is_empty(): kids.append(_group(Game.t("Streets"), streets))
	kids.append(_group(Game.t("Cheats"), [
		_go(Game.t("Add an hour of income"), func():
			Game.earn(maxf(1000, Game.income_in(Game.city) * 3600))
			sound("coin"), "+"),
		_go(Game.t("Add 50 gems"), func():
			Game.w.gems += 50
			sound("vip"), "+"),
		_switch(Game.t("Every city is open"), Game.w.openAll, func():
			Game.w.openAll = not Game.w.openAll
			sound("vip")
			render())]))
	return column(16, kids)

func _p_list() -> Control:
	var rows := column(8, [])
	for id in Game.sites:
		var s: Dictionary = Game.site(id)
		var lv := Game.lv(id)
		var pic := picture("res://icons/%s_%s_%d.png" % [Game.files(), id, maxi(1, Game.stage(id))], Vector2(64, 52))
		if not lv: pic.modulate.a = 0.55
		var info := _wrap("")
		w["ll_" + id] = info
		var right: Control
		if lv: right = column(-4, [cash("lr_" + id, 18), label(Game.t("per second"), 12, SOFT)])
		else:
			right = cash("lu_" + id, 18)
			w["lu_" + id].text = Game.fmt(s.unlock)
		rows.add_child(press(row(10, [pic, wide(column(-2, [_named(Game.site_name(id)), info])), right]), 76, SAND, SAND, open.bind(id), 14, 8))
	return rows

func _wrap(t: String, size := 13, color := SOFT, font: Font = null) -> Label:
	var l := label(t, size, color, font) if font else label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return wide(l)

## A small price button on the right of a row. Its price is checked five times a second.
var prices: Array = []
func _mini(n: String, price: float, action: Callable, gems := false) -> Button:
	var b := press(cash(n, 16, BROWN) if not gems else row(5, [icon("gem", 24), label(n, 16, BROWN, head)]), 42, GOLD, GOLD2, action, 13, 10)
	if not gems: w[n].text = Game.fmt(price)
	b.custom_minimum_size.x = 104
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prices.append([b, price, gems])
	return b

func _item(pic: String, title: String, text: Control, right: Control) -> Control:
	return panel(SAND, 14, 11, 8, [column(3, [row(10, [icon(pic, 36), _middle(_named(title)), _middle(right, false)]), text])])

func _named(title: String) -> Label: return _wrap(title, 17, INK, head)
func _middle(c: Control, stretch := true) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return wide(c) if stretch else c
## The white icons of the dark top bar on light paper.
func _dark(t: TextureRect) -> TextureRect:
	t.modulate = SOFT
	return t

func _p_projects() -> Control:
	var tabs := _segments([["projects", Game.t("Projects")], ["transit", Game.t("Transport")]], tab, func(v):
		tab = v
		sound("tap")
		render())
	var rows := column(8, [tabs])
	if tab == "projects":
		for t in Game.transit_list():
			if t.kind == "falls": rows.add_child(_hub_card(t))
		for p in Game.data.city.projects:
			var done := Game.has_project(p.id)
			var right: Control = label(Game.t("Built"), 16, Color("#35a05a"), head) if done else _mini("pc_" + p.id, p.cost, func(): Game.build(p.id))
			rows.add_child(_item(p.icon, Game.project_name(p), _wrap(Game.t("%s All income x%s.") % [Game.project_text(p), str(p.mult)]), right))
		return rows
	if tab == "transit":
		rows.add_child(_wrap(Game.t("Cars bring the first tourists via the parking garage. Later trains and planes bring even more, up to the number of tourists the city holds.")))
		for t in Game.transit_list():
			if t.kind != "falls": rows.add_child(_hub_card(t))
		return rows
	return rows

## Something with stars that earns no money itself: station, airport, car park, the waterfall.
func _hub_card(t: Dictionary) -> Control:
	var l := Game.transit_level(t.id)
	var full := l >= Game.TRANSIT_MAX
	var gain := roundi(Game.TRANSIT_INTEREST)
	var stars: Array = []
	for i in 5:
		var st := icon("star", 18)
		st.modulate = Color.WHITE if i < l - 1 else Color(0.5, 0.4, 0.35, 0.3)
		stars.append(st)
	var txt := ""
	if t.kind == "falls":
		txt = Game.transit_text(t)
		if l > 1: txt += " " + (Game.t("Now +%d%% public interest.") % ((l - 1) * gain))
		if not full: txt += "\n" + (Game.t("Next star: +%d%% public interest, so more tourists come.") % gain)
	elif t.kind == "parking":
		txt = Game.t("Cars bring the first tourists. Holds %d cars.") % Game.tourism.garage_slots(l)
		if l > 1: txt += " " + (Game.t("Now +%d%% public interest.") % ((l - 1) * gain))
		if not full: txt += "\n" + (Game.t("Next star: %d cars and +%d%% interest.") % [Game.tourism.garage_slots(l + 1), gain])
	else:
		txt = Game.t("Now +%d%% public interest and a stream of tourists.") % (l * gain) if l else Game.transit_text(t)
		if not full: txt += "\n" + (Game.t("Next star: +%d%% more interest, a bigger stream.") if l else Game.t("Opening: +%d%% public interest and a stream of tourists.")) % gain
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), head) if full else _mini("tc_" + t.id, Game.transit_cost(t.id), func(): Game.build_transit(t.id))
	var body := column(3, [row(2, stars), _wrap(txt)] if l else [_wrap(txt)])
	return _item(t.kind, Game.transit_name(t), body, right)

func _p_festa() -> Control:
	var f: Dictionary = Game.data.festa
	var top := panel(SAND, 14, 12, 10, [row(12, [icon("festa", 52), _wrap(Game.t("Throw a street party and every attraction earns double. Parties stack up to %d minutes.") % (f.max / 60), 15, INK)])])
	w.fl = label("", 19, INK, head)
	w.fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := press(row(8, [wide(label(Game.t("Add %d minutes") % (f.seconds / 60), 21, BROWN, head)), icon("gem", 30), label(str(int(f.gems)), 21, BROWN, head)]), 56, GOLD, GOLD2, func(): Game.start_festa())
	w.fb = go
	return column(10, [top, w.fl, go, _wrap(Game.t("Gems come from goals and %s, who strolls through town now and then. Look for a golden shimmer and tap it.") % Game.vip_name())])

func _p_goals() -> Control:
	var list := Game.open_goals()
	if list.is_empty(): return column(8, [_wrap(Game.t("Every goal reached. %s is yours.") % Game.city_name(), 15, INK)])
	var rows := column(8, [])
	for o in list:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		bar.max_value = 1
		bar.step = 0.001
		bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
		bar.add_theme_stylebox_override("fill", style(GOLD, 5))
		w["qb_%d" % o.i] = bar
		w["qt_%d" % o.i] = label("", 13, SOFT)
		var b := _mini(str(int(o.q.gems)), 0, func():
			if Game.claim(o.i):
				sound("vip")
				render(), true)
		w["qc_%d" % o.i] = b
		rows.add_child(panel(SAND, 14, 12, 9, [row(10, [wide(column(4, [_wrap(Game.goal_text(o.q.text), 16, INK), bar, w["qt_%d" % o.i]])), b])]))
	rows.add_child(_wrap(Game.t("%d of %d goals reached") % [Game.s.quests.size(), Game.goals_total()]))
	return rows

func _p_interest() -> Control:
	var p := Game.interest_parts()
	var pct := label("%d%%" % roundi(p.total), 34, INK, head)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100
	bar.value = minf(100.0, p.total)
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	bar.add_theme_stylebox_override("fill", style(GOLD, 7, 0, 0, GOLD2, 4))
	var st_sub := Game.t("%d star × %d%%" if p.stars_count == 1 else "%d stars × %d%%") % [p.stars_count, roundi(Game.STAR_INTEREST)]
	var tr_sub := Game.t("Parking garage, buses, trains and planes push interest and bring more tourists.")
	var rows := [
		row(10, [_dark(icon("person", 38)), wide(column(-2, [label(Game.city_name(), 18, INK, head), _wrap(Game.t("Public interest regulates how many tourists visit the city."), 13, SOFT)])), pct]),
		bar,
		_item("temple", Game.t("Base interest"), _wrap(Game.t("Every city attracts visitors from day one.")), label("%d%%" % roundi(p.base), 18, INK, head)),
		_item("star", Game.t("Star levels"), _wrap(st_sub), label("+%d%%" % roundi(p.stars), 18, Color("#35a05a"), head)),
		_item("bus", Game.t("Public transport"), _wrap(tr_sub), label("+%d%%" % roundi(p.transport), 18, Color("#35a05a") if p.transport > 0 else SOFT, head)),
		_wrap(Game.t("%d tourists in town, room for %d.") % [Game.tourism.in_city(), Game.tourism.city_cap()], 14, INK),
		_line(Game.t("Tourist statistics"), func():
			sound("tap")
			show_panel("stats")),
	]
	return column(8, rows)

# ---- statistics ----
func _meter(name: String, color := GOLD) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = 1
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
	bar.add_theme_stylebox_override("fill", style(color, 5))
	w[name] = bar
	return bar

func _chart(name: String, color: Color) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size = Vector2(0, 64)
	for i in Tourism.KEEP:
		var r := ColorRect.new()
		r.color = color
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		r.custom_minimum_size = Vector2(0, 2)
		box.add_child(r)
	w[name] = box
	return panel(SAND, 14, 10, 8, [box])

func _cell(name: String, caption: String) -> Control:
	var v := label("", 22, INK, head)
	w[name] = v
	return wide(panel(SAND, 14, 10, 8, [column(-2, [v, _wrap(caption, 12, SOFT)])]))

func _p_stats() -> Control:
	var T := Game.tourism
	var rows := column(8, [])
	rows.add_child(row(8, [_cell("st_now", Game.t("Tourists in town")), _cell("st_rate", Game.t("Income per second"))]))
	rows.add_child(row(8, [_cell("st_stay", Game.t("Average stay")), _cell("st_sights", Game.t("Sights per tourist"))]))
	rows.add_child(row(8, [_cell("st_spend", Game.t("Spent per tourist")), _cell("st_total", Game.t("Tourists so far"))]))
	w.st_live = _wrap("", 13, SOFT)
	rows.add_child(w.st_live)
	w.st_tip = _wrap("", 14, INK)
	rows.add_child(panel(Color("#fde9b0"), 14, 12, 9, [w.st_tip]))
	rows.add_child(label(Game.t("Arrivals"), 19, INK, head))
	for m in Tourism.MODES:
		var ic: String = {"car": "parking", "train": "train", "plane": "plane"}[m]
		var name: String = {"car": Game.t("By car"), "train": Game.t("By train"), "plane": Game.t("By plane")}[m]
		w["sa_" + m] = label("", 15, INK, head)
		rows.add_child(panel(SAND, 14, 10, 8, [row(10, [icon(ic, 34), wide(column(3, [row(4, [wide(label(name, 15, INK, head)), w["sa_" + m]]), _meter("sb_" + m, Color("#3d8bea"))]))])]))
	w.st_turn = _wrap("", 13, SOFT)
	rows.add_child(w.st_turn)
	rows.add_child(label(Game.t("Most visited sights"), 19, INK, head))
	var rank_box := column(8, [])
	w.st_rank_box = rank_box
	for id in T.ranking():
		w["sv_" + id] = label("", 14, INK, head)
		w["sx_" + id] = _wrap("", 12, SOFT)
		var card := panel(SAND, 14, 10, 8, [column(3, [row(4, [wide(label(Game.site_name(id), 16, INK, head)), w["sv_" + id]]), _meter("sm_" + id), w["sx_" + id]])])
		w["sr_" + id] = card
		rank_box.add_child(card)
	rows.add_child(rank_box)
	rows.add_child(label(Game.t("Income, last 30 minutes"), 19, INK, head))
	rows.add_child(_chart("ch_inc", Color("#35a05a")))
	rows.add_child(label(Game.t("Tourists in town, last 30 minutes"), 19, INK, head))
	rows.add_child(_chart("ch_tou", Color("#3d8bea")))
	rows.add_child(_wrap(Game.t("Tourists come by car, train and plane, walk from sight to sight and leave. Queues that are too long make them skip a sight. Buses get them through town faster, so more can come.")))
	return rows

func _refresh_stats() -> void:
	var T := Game.tourism
	var st := T.stats()
	w.st_now.text = "%d / %d" % [T.in_city(), T.city_cap()]
	w.st_rate.text = Game.fmt(Game.income_now())
	w.st_stay.text = Game.fmt_time(T.avg_stay()) if int(st.left) else "-"
	w.st_sights.text = "%.1f" % T.avg_sights() if int(st.left) else "-"
	w.st_spend.text = Game.fmt(T.avg_spend()) if int(st.left) else "-"
	w.st_total.text = Game.fmt(float(int(st.left) + T.in_city()))
	var move_mode := Game.t("Bus service active") if Game.has_project("bus") else Game.t("Walking on foot")
	var seen := 0   # the people one can see and count at the sights
	var lined := 0
	for id in Game.sites:
		seen += main.people.shown(id)
		lined += main.people.waiting(id)
	w.st_live.text = Game.t("%d sightseeing · %d in queues · %d moving (%s)") % [seen, lined, maxi(0, T.in_city() - seen - lined), move_mode]
	var arr := 0
	for m in Tourism.MODES: arr += int(st.arrived[m])
	for m in Tourism.MODES:
		var n := int(st.arrived[m])
		w["sb_" + m].value = float(n) / maxf(1.0, arr)
		var extra := ""
		if m == "car": extra = "  (%d/%d P)" % [T.parked, T.garage_slots()]
		elif m == "train" and not Game.transit_level("termini"): extra = "  (-)"
		elif m == "plane" and not Game.transit_level("airport"): extra = "  (-)"
		w["sa_" + m].text = "%s%s" % [Game.fmt(n), extra]
	var tn := 0
	for m in Tourism.MODES: tn += int(st.turned[m])
	w.st_turn.text = Game.t("%d could not come: the town or the garage was full.") % tn
	var ranked := T.ranking()
	var top := 1
	for id in ranked: top = maxi(top, int(st.visits.get(id, 0)))
	for idx in ranked.size():
		var id: String = ranked[idx]
		if not w.has("sm_" + id): continue
		if is_instance_valid(w.get("st_rank_box")) and is_instance_valid(w.get("sr_" + id)):
			w.st_rank_box.move_child(w["sr_" + id], idx)
		var n := int(st.visits.get(id, 0))
		w["sm_" + id].value = float(n) / top
		w["sv_" + id].text = Game.t("%s visits") % Game.fmt(n)
		w["sx_" + id].text = Game.t("%s earned, %d skipped for the queue, %d gave up. Now %d inside, %d waiting.") % [Game.fmt(float(st.income.get(id, 0.0))), int(st.skipped.get(id, 0)), int(st.gave_up.get(id, 0)), main.people.shown(id), main.people.waiting(id)]
	w.st_tip.text = T.advice()
	for q in [["ch_inc", st.hist_inc], ["ch_tou", st.hist_tou]]:
		var vals: Array = q[1]
		var peak := 0.001
		for v in vals: peak = maxf(peak, float(v))
		var box: HBoxContainer = w[q[0]]
		for i in box.get_child_count():
			var k := vals.size() - box.get_child_count() + i
			var v: float = float(vals[k]) if k >= 0 else 0.0
			box.get_child(i).custom_minimum_size.y = 2.0 + 60.0 * v / peak

## Five times a second.
## all = also what hardly ever changes, or is slow to count
var rounds := -1
func refresh(all := true) -> void:
	w.coins.text = Game.fmt(Game.coins)
	w.rate.text = Game.fmt(Game.income_now()) + "/s"
	w.gems.text = str(Game.gems)
	w.fps.visible = show_fps and not title
	var h := Game.hour()
	w.time.text = "%d:%d0" % [int(h), int(fmod(h, 1) * 6)]
	w.sun.texture = load("res://icons/%s.svg" % ("moon" if h < 6 or h >= 19.5 else "sun"))
	var part := int(Game.year) % 4
	if w.get("season_now", -1) != part or w.season_l.text != Game.t(Game.SEASONS[part]):
		w.season_now = part
		w.season_i.texture = load("res://icons/%s.svg" % Game.SEASONS[part].to_lower())
		w.season_l.text = Game.t(Game.SEASONS[part])
		var box: StyleBoxFlat = w.season.get_theme_stylebox("panel").duplicate()
		box.bg_color = Color(["#d9628f", "#3f9a4c", "#c8692a", "#3f7fc4"][part])
		w.season.add_theme_stylebox_override("panel", box)
	var passed := int(fmod(Game.year, 1) * 80)
	if w.get("season_passed", -1) != passed:
		w.season_passed = passed
		w.season_bar.queue_redraw()
	w.interest_l.text = "%d%%" % roundi(Game.interest())
	w.tourists_l.text = "%d/%d" % [Game.tourism.in_city(), Game.tourism.city_cap()]
	if w.facts.visible == main.globe.on: _layout()
	for id in tags: _refresh_tag(id)
	for id in hubs: _refresh_hub(id)
	w.party.visible = Game.w.festa > 0 and not main.globe.on
	w.party_t.text = "2x " + Game.fmt_time(Game.w.festa)
	for m in dock:
		var on: bool = main.globe.on if m == "world" else mode == m and not main.globe.on
		if dock[m].get("on") == on: continue
		dock[m].on = on
		dock[m].tag.add_theme_stylebox_override("panel", style(RED if on else NIGHT, 9, 9, 1))
		dock[m].pic.position.y = -5.0 if on else 0.0
	if all: _refresh_badges()
	if main.globe.on: _refresh_world()
	if not sheet: return
	_refresh_sheet()

func _refresh_badges() -> void:
	var badges := {
		"list": Game.sites.filter(func(id): return not Game.lv(id) and Game.coins >= Game.site(id).unlock).size(),
		"projects": Game.data.city.projects.filter(func(p): return not Game.has_project(p.id) and Game.coins >= p.cost).size() + Game.transit_list().filter(func(t): return Game.transit_level(t.id) < Game.TRANSIT_MAX and Game.coins >= Game.transit_cost(t.id)).size(),
		"world": Game.cities.keys().filter(func(c): return c != Game.TEST and not Game.w.cities.has(c) and Game.is_open_city(c)).size(),
		"goals": Game.open_goals().filter(func(o): return o.done).size()}
	for m in badges:
		dock[m].badge.visible = badges[m] > 0
		dock[m].n.text = str(badges[m])

func _refresh_sheet() -> void:
	if _key() != key:
		render()
		return
	for q in prices:
		if not q[2]: q[0].disabled = Game.coins < q[1]   # gem buttons are goals, checked below
	if mode == "stats": _refresh_stats()
	if mode == "festa":
		var f: Dictionary = Game.data.festa
		w.fl.text = Game.t("Party on for %s") % Game.fmt_time(Game.w.festa) if Game.w.festa > 0 else Game.t("No party right now")
		w.fb.disabled = Game.gems < f.gems or Game.w.festa + f.seconds > f.max + 1
	if mode == "goals":
		for o in Game.open_goals():
			if not w.has("qb_%d" % o.i): continue
			w["qb_%d" % o.i].value = float(o.have) / o.want
			w["qt_%d" % o.i].text = Game.t("%s of %s") % [Game.fmt(o.have), Game.fmt(o.want)]
			w["qc_%d" % o.i].disabled = not o.done
	if mode == "list":
		for id in Game.sites:
			var s: Dictionary = Game.site(id)
			var l := Game.lv(id)
			var st_n := Game.site_stars(id)
			var open_s := Game.t("always open") if not s.has("hours") else Game.t("open until %s") % Game.clock_text(s.hours[1]) if Game.is_open(id) else Game.t("opens at %s") % Game.clock_text(s.hours[0])
			w["ll_" + id].text = Game.t("Not open yet") if not l else Game.t("Level %d, %d star, %s" if st_n == 1 else "Level %d, %d stars, %s") % [l, st_n, open_s]
			if l: w["lr_" + id].text = Game.fmt(Game.tourism.site_rate(id))
		return
	if mode != "land": return
	var lv := Game.lv(land)
	if not lv:
		w.unlock.disabled = Game.coins < Game.site(land).unlock
		return
	var st := Game.stage(land)
	var nx := Game.next_look(lv)
	var from: int = lv / 50 * 50 if lv >= 100 else int(Game.data.stageLevels[st - 1])
	var n := Game.amount(land, buy)
	var c := Game.cost(land, n)
	w.lv.text = Game.t("Level %d") % lv
	var stars := Game.site_stars(land)
	for i in 5: w.pstars[i].modulate = Color.WHITE if i < stars else Color(0.5, 0.4, 0.35, 0.3)
	w.pnext.text = Game.t("  All five stars") if stars >= 5 else Game.t("  Next star at level %d") % Game.next_star(lv)
	if w.has("collect") and is_instance_valid(w.collect) and Game.is_fountain(land) and not Game.guides.has(land):
		w.pot.text = Game.fmt(Game.pot(land))
		w.potn.text = Game.t("The water is full") if Game.pot(land) >= Game.pot_cap(land) * 0.999 else Game.t("Holds up to %s") % Game.fmt(Game.pot_cap(land))
		w.collect.disabled = Game.pot(land) < 1
	w.goal.text = Game.t("x2 income at %d") % nx if lv >= 100 else Game.t("%s at %d, income x%d") % [Game.stage_name(st), nx, Game.data.stageMult[st]]
	w.bar.value = float(lv - from) / (nx - from)
	var T := Game.tourism
	w.per.text = Game.fmt(T.price(land))
	w.tour.text = "%ss" % str(Game.tour_time(land)).trim_suffix(".0")
	w.ps.text = Game.fmt(T.site_rate(land))
	var visits_n := int(T.stats().visits.get(land, 0))
	if Game.has_queue(land):
		w.crowd_l.text = Game.t("%d/%d inside · %d waiting · %s visits") % [main.people.shown(land), T.cap_of(land), main.people.waiting(land), Game.fmt(visits_n)]
	else:
		w.crowd_l.text = Game.t("%d/%d visitors · %s visits") % [main.people.shown(land), T.cap_of(land), Game.fmt(visits_n)]
	var s: Dictionary = Game.site(land)
	var on := Game.is_open(land)
	w.oh.text = Game.t("Open day and night") if not s.has("hours") else Game.t("Open until %s") % Game.clock_text(s.hours[1]) if on else Game.t("Closed, opens at %s") % Game.clock_text(s.hours[0])
	w.oh_icon.texture = load("res://icons/%s.svg" % ("sun" if on else "moon"))
	if w.has("line_l") and is_instance_valid(w.line_l) and Game.has_queue(land):
		var ll := T.line_level(land)
		var now := "%.1f s" % T.ticket_time(land)
		w.line_l.text = Game.t("A ticket takes %s. Room for %d people.") % [now, T.max_queue(land)] if ll >= Tourism.LINE_MAX else Game.t("A ticket takes %s, then %s. Room for %d people, then %d.") % [now, "%.1f s" % T.ticket_time(land, ll + 1), T.max_queue(land), T.max_queue(land, ll + 1)]
	w.next.text = Game.t("Upgrade +%d") % n
	var dp := T.price(land, lv + n) - T.price(land)
	var dc := T.cap_of(land, lv + n) - T.cap_of(land)
	w.gain.text = Game.t("+%s per tourist") % Game.fmt(dp) + (Game.t(", +%d capacity") % dc if dc > 0 else "")
	w.cost.text = Game.fmt(c)
	w.buy.disabled = Game.coins < c
	if not Game.guides.has(land): w.hire.disabled = Game.coins < s.guide



# ---- the world ----
var world_box: Control
var pin_tags := {}
var dots: Control         # the cities on the globe
var dot_at := {}          # city -> [where on screen, how solid]
var cards := {}
var card := {}             # the city that was tapped on the globe
var city_list := false     # the list of cities is open

# ---- scrolling in every panel: follows the finger, glides on and comes to rest ----
var sheet_of := ""         # which panel the position belongs to
var sheet_pos := 0.0
var sheet_vel := 0.0
var sheet_goal := -1.0     # where the mouse wheel is taking it
var sheet_touch := -1
var sheet_mouse := false
var sheet_drag := false
var sheet_moved := 0.0
var sheet_t := 0
var sheet_block := 0       # buttons do nothing until then: that touch was a swipe

func _sheet_max() -> float: return maxf(0.0, w.body.get_combined_minimum_size().y - w.scroll.size.y)

func _sheet_hold() -> void:
	sheet_drag = false
	sheet_moved = 0.0
	if absf(sheet_vel) > 60: sheet_block = Time.get_ticks_msec() + 250   # a touch only stops the glide
	sheet_vel = 0.0
	sheet_goal = -1.0
	sheet_t = Time.get_ticks_msec()

func _sheet_move(d: Vector2, slop: float) -> void:
	sheet_moved += d.y
	if not sheet_drag:
		if absf(sheet_moved) < slop or _sheet_max() <= 0: return
		sheet_drag = true
		d.y = sheet_moved - signf(sheet_moved) * slop   # no jump when it starts
	var now := Time.get_ticks_msec()
	sheet_vel = lerpf(sheet_vel, -d.y / maxf(0.008, (now - sheet_t) / 1000.0), 0.4)
	sheet_t = now
	sheet_pos = clampf(sheet_pos - d.y, 0.0, _sheet_max())
	sheet_block = now + 200
	get_viewport().set_input_as_handled()

func _sheet_free() -> void:
	if sheet_drag:
		sheet_block = Time.get_ticks_msec() + 200
		if Time.get_ticks_msec() - sheet_t > 90: sheet_vel = 0.0   # the finger rested before it let go
	sheet_drag = false

func _sheet_input(e: InputEvent) -> void:
	var box: Rect2 = w.scroll.get_global_rect()
	if e is InputEventScreenTouch:
		if e.pressed and sheet_touch < 0 and box.has_point(e.position):
			sheet_touch = e.index
			_sheet_hold()
		elif not e.pressed and e.index == sheet_touch:
			sheet_touch = -1
			_sheet_free()
	elif e is InputEventScreenDrag:
		if e.index == sheet_touch: _sheet_move(e.relative, 8.0)
	elif e is InputEventMouse and (e.device == InputEvent.DEVICE_ID_EMULATION or sheet_touch >= 0): return
	elif e is InputEventMouseButton:
		var wheel: float = {MOUSE_BUTTON_WHEEL_UP: -1.0, MOUSE_BUTTON_WHEEL_DOWN: 1.0}.get(e.button_index, 0.0)
		if wheel and e.pressed and box.has_point(e.position):
			sheet_goal = clampf((sheet_goal if sheet_goal >= 0 else sheet_pos) + wheel * 90, 0.0, _sheet_max())
			sheet_vel = 0.0
			get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and box.has_point(e.position) and not (w.scroll.get_v_scroll_bar() as Control).get_global_rect().has_point(e.position):
				sheet_mouse = true
				_sheet_hold()
			elif not e.pressed and sheet_mouse:
				sheet_mouse = false
				_sheet_free()
	elif e is InputEventMouseMotion and sheet_mouse: _sheet_move(e.relative, 6.0)

func _sheet_glide(dt: float) -> void:
	if not sheet: return
	if sheet_goal >= 0:
		sheet_pos = lerpf(sheet_pos, sheet_goal, 1 - exp(-dt * 14))
		if absf(sheet_goal - sheet_pos) < 0.5:
			sheet_pos = sheet_goal
			sheet_goal = -1.0
	elif not sheet_drag and absf(sheet_vel) > 5:
		sheet_pos += sheet_vel * dt
		sheet_vel *= exp(-dt * 3.2)
		if sheet_pos <= 0 or sheet_pos >= _sheet_max(): sheet_vel = 0.0
	elif not sheet_drag: return
	sheet_pos = clampf(sheet_pos, 0.0, _sheet_max())
	w.scroll.scroll_vertical = roundi(sheet_pos)

## While the settings are open there is nothing else on the screen: the bars fade out and come back afterwards.
var bars := 1.0
func _fade_bars(dt: float) -> void:
	var to := 0.0 if mode == "settings" or title else 1.0
	if bars == to and w.dock.visible == (bars > 0.01 and not main.globe.on): return
	bars = move_toward(bars, to, dt * (6 if Game.started else 2))
	board_new = 2
	for n in ["top", "party", "dock"]: w[n].modulate.a = bars
	w.top.visible = bars > 0.01
	w.dock.visible = bars > 0.01 and not main.globe.on

func _input(e: InputEvent) -> void:
	if sheet and not world_box: _sheet_input(e)

func _style_pin_tag(c: String) -> void:
	if not pin_tags.has(c): return
	var pt: Dictionary = pin_tags[c]
	var sel: bool = c == main.globe.sel
	var open := Game.is_open_city(c)
	pt.small.visible = sel
	pt.name.add_theme_font_size_override("font_size", 13 if sel else 12)
	var st := style(NIGHT if sel else Color.TRANSPARENT, 10, 9 if sel else 5, 3 if sel else 4)   # only the chosen city has a frame, the others are plain names
	pt.node.add_theme_stylebox_override("panel", st)
	pt.name.add_theme_constant_override("outline_size", 0 if sel else 5)
	pt.name.add_theme_color_override("font_outline_color", Color(0.1, 0.16, 0.28, 0.75))
	pt.alpha = 1.0 if open or sel else 0.85
	if sel: pt.node.move_to_front()

func open_world() -> void:
	if main.globe.on: return
	close()
	main.open_world()
	labels.visible = false
	city_list = false
	world_box = Control.new()
	world_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	world_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(world_box)
	root.move_child(world_box, labels.get_index() + 1)   # under the counters
	w.stars = label("", 21, Color.WHITE, head)
	w.how = panel(NIGHT, 16, 12, 3, [row(5, [icon("star", 24), w.stars])])
	world_box.add_child(w.how)
	dots = Control.new()
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	world_box.add_child(dots)
	pin_tags = {}
	cards = {}
	var order: Array = Game.cities.keys()
	order.sort_custom(func(a, b): return Game.meta(a).stars < Game.meta(b).stars)
	var lines := GridContainer.new()
	for s in ["h", "v"]: lines.add_theme_constant_override(s + "_separation", 6)
	for c in order:
		var small := label("", 11, Color("#ffe9c0"))
		var name := label(Game.city_name(c), 14, Color.WHITE, head)
		for l in [name, small]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tag := panel(NIGHT, 12, 8, 2, [column(-2, [name, small])])
		var tb := Button.new()
		tb.flat = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(pick.bind(c))
		tag.add_child(tb)
		world_box.add_child(tag)
		pin_tags[c] = {"node": tag, "name": name, "small": small, "side": 0, "alpha": 1.0}
		# its line in the list: a tap turns the globe there, the button flies there at once
		var title_l := label(Game.city_name(c), 18, INK, head)
		var info := label("", 12, SOFT)
		var go_l := label("", 15, BROWN, head)
		go_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var go := press(wide(go_l), 40, GOLD, GOLD2, func(): main.travel(c), 13, 10)
		go.custom_minimum_size.x = 112
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var back := Button.new()
		back.flat = true
		back.focus_mode = Control.FOCUS_NONE
		back.pressed.connect(pick.bind(c))
		var line := panel(SAND, 14, 8, 5, [])
		line.add_child(back)
		line.add_child(row(8, [picture("res://icons/%s_%s_5.png" % [Game.files(c), Game.meta(c).hero], Vector2(54, 44)), wide(column(-1, [title_l, info])), go]))
		lines.add_child(line)
		cards[c] = {"node": line, "title": title_l, "info": info, "go": go, "go_l": go_l}
	w.lines_grid = lines
	w.list = panel(PAPER, 20, 9, 9, [lines])
	w.list.mouse_filter = Control.MOUSE_FILTER_STOP
	world_box.add_child(w.list)
	# the one city that was tapped
	card = {"pic": picture("res://icons/rome_colosseum_5.png", Vector2(76, 62)), "title": label("", 21, INK, head), "desc": _wrap("", 13), "info": label("", 13, SOFT), "go_l": label("", 18, BROWN, head), "go_c": cash("wc", 16, BROWN)}
	card.go = press(row(6, [wide(card.go_l), card.go_c]), 46, GOLD, GOLD2, func(): main.travel(main.globe.sel), 14, 14)
	card.node = panel(PAPER, 20, 12, 11, [column(7, [row(10, [card.pic, wide(column(1, [card.title, card.desc, card.info]))]), card.go])])
	card.node.mouse_filter = Control.MOUSE_FILTER_STOP
	world_box.add_child(card.node)
	w.back_l = label("", 17, Color.WHITE, head)
	w.cities_l = label("", 17, BROWN, head)
	w.back = press(row(7, [icon("temple", 26), w.back_l]), 48, RED, RED2, close_world, 18, 16)
	w.cities = press(row(7, [icon("globe", 26), w.cities_l]), 48, GOLD, GOLD2, func():
		sound("tap")
		city_list = not city_list
		_refresh_world(), 18, 16)
	for n in ["back", "cities"]: world_box.add_child(w[n])
	pick(Game.city, false)
	_layout()

func close_world() -> void:
	if not main.globe.on or main.flying: return
	sound("tap")
	main.close_world()
	if world_box: world_box.queue_free()
	world_box = null
	labels.visible = true
	_layout()

func pick(c: String, tap := true) -> void:
	if main.flying: return
	if tap: sound("tap")
	city_list = false
	main.globe.look(c)
	_refresh_world()

## A tap on the globe itself: the city under the finger, or away with what is open.
func tap_globe(p: Vector2) -> void:
	if main.flying: return
	var c: String = main.globe.city_at(p, 40.0)
	if c != "": pick(c)
	else:
		city_list = false
		main.globe.sel = Game.city
		_refresh_world()

func _city_state(c: String) -> String:
	if not Game.is_open_city(c): return Game.t("Opens at %d stars. You have %d.") % [Game.meta(c).stars, Game.stars()]
	if c == Game.TEST: return Game.t("For testing only")
	var t: String = Game.t("%d of %d stars") % [Game.stars_in(c), Game.meta(c).order.size() * 5]
	if Game.w.cities.has(c): t += Game.t(",  %s per second") % Game.fmt(Game.income_in(c) * (1.0 if c == Game.city else Game.data.offline.rate))
	return t

func _city_button(c: String) -> String:
	var need: int = int(Game.meta(c).stars) - Game.stars()
	return Game.t("You are here") if c == Game.city else Game.t("Travel") if Game.is_open_city(c) else Game.t("%d more star" if need == 1 else "%d more stars") % need

func _refresh_world() -> void:
	if not world_box: return
	var all := Game.stars()
	w.stars.text = "%d %s" % [all, Game.t("star" if all == 1 else "stars")]
	w.back_l.text = Game.t("Back")
	w.cities_l.text = Game.t("Cities")
	for c in cards:
		var q: Dictionary = cards[c]
		q.title.text = Game.city_name(c)
		q.info.text = _city_state(c) if Game.is_open_city(c) else Game.t("Opens at %d stars") % Game.meta(c).stars
		q.go_l.text = _city_button(c)
		q.go.disabled = c == Game.city or not Game.is_open_city(c)
		var been: bool = Game.w.cities.has(c)
		pin_tags[c].name.text = Game.city_name(c)
		pin_tags[c].small.text = Game.t("You are here") if c == Game.city else (Game.t("+%s bank notes") % Game.fmt(Game.waiting_in(c)) if been else Game.t("Full load" if c == Game.TEST else "New city")) if Game.is_open_city(c) else Game.t("Locked")
		_style_pin_tag(c)
	var on: String = main.globe.sel
	w.list.visible = city_list
	card.node.visible = not city_list and on != Game.city
	card.pic.texture = load("res://icons/%s_%s_5.png" % [Game.files(on), Game.meta(on).hero])
	card.title.text = Game.city_name(on)
	card.desc.text = Game.city_text(on)
	card.info.text = _city_state(on)
	card.go_l.text = _city_button(on)
	card.go.disabled = not Game.is_open_city(on)
	card.go_c.visible = Game.is_open_city(on) and Game.waiting_in(on) >= 1
	w.wc.text = "+" + Game.fmt(Game.waiting_in(on))

## Every frame while the globe is open: buttons, card and list in place, and the names over the cities kept apart.
func _world_frame() -> void:
	if not world_box: return
	var s: Vector2 = main.size()
	var a := _inset()
	var how: Control = w.how
	how.reset_size()
	var wide_screen := s.x > s.y * 1.2
	how.position = Vector2(a.position.x + 10, w.fps.position.y + (w.fps.size.y + 6 if w.fps.visible else 0.0)) if wide_screen else Vector2((s.x - how.size.x) / 2, w.top.position.y + w.top.size.y + 7)
	var foot := minf(s.y - 12, a.end.y - 6)
	for n in ["back", "cities"]:
		w[n].custom_minimum_size.x = clampf(s.x * 0.36, 128, 180)
		w[n].reset_size()
	var y: float = foot - w.back.size.y
	var x0 := maxf(12.0, a.position.x + 8)
	var x1 := minf(s.x - 12, a.end.x - 8)
	w.back.position = Vector2(x0, y)
	w.cities.position = Vector2(x1 - w.cities.size.x, y)
	main.globe.side = 0.0
	for box: Control in [card.node, w.list]:
		if not box.visible: continue
		var two: bool = box == w.list and s.y < 520 and s.x > 640
		if box == w.list: w.lines_grid.columns = 2 if two else 1
		var bw := minf(x1 - x0, 720.0 if two else minf(400.0, s.x * 0.4) if wide_screen else 400.0)
		if wide_screen and not two: main.globe.side = minf(bw / 2, s.x * 0.18)
		box.custom_minimum_size.x = bw
		if two: for c in cards: cards[c].node.custom_minimum_size.x = (bw - 24) / 2
		else: for c in cards: cards[c].node.custom_minimum_size.x = 0
		box.size = Vector2(bw, 0)
		# on a wide screen it stands beside the globe
		box.position = Vector2(x1 - bw if wide_screen else (s.x - bw) / 2, y - 10 - box.size.y)
	var hb: float = w.top.position.y + w.top.size.y
	main.globe.lift = s.y / 2 - (hb + (foot if wide_screen else y)) / 2
	main.globe.band = (foot if wide_screen else y) - hb - 12
	# every city is a dot; its name stands beside it, on the first side where nothing is in the way
	dot_at = {}
	var top: float = (hb if wide_screen else how.position.y + how.size.y) + 4
	for c in pin_tags:
		var p: Array = main.globe.spot(c)
		var solid := smoothstep(Globe.FRONT, Globe.FRONT + 0.15, p[1]) if not city_list and not main.flying else 0.0
		if solid > 0 and p[0].y > top + 8 and p[0].y < y - 8: dot_at[c] = [p[0], solid]
		else: pin_tags[c].node.visible = false
	dots.queue_redraw()
	var room := Rect2(maxf(6.0, a.position.x), top, minf(s.x - 6.0, a.end.x) - maxf(6.0, a.position.x), y - 6 - top)
	var order: Array = dot_at.keys()
	order.sort_custom(func(u, v): return u == main.globe.sel and v != main.globe.sel)   # the chosen one first
	var full: Array[Rect2] = []
	for c in order: full.append(Rect2(dot_at[c][0], Vector2.ZERO).grow(9))
	for i in order.size():
		var tag: Dictionary = pin_tags[order[i]]
		var t: Control = tag.node
		var p: Vector2 = dot_at[order[i]][0]
		t.visible = true
		t.modulate.a = dot_at[order[i]][1] * tag.alpha
		t.reset_size()
		var best := INF
		var was: int = tag.side
		for k in 4:
			var side := (was + k) % 4       # where it was before comes first, so names do not jump about
			var r := Rect2(p + [Vector2(11, -t.size.y / 2), Vector2(-11 - t.size.x, -t.size.y / 2), Vector2(-t.size.x / 2, -11 - t.size.y), Vector2(-t.size.x / 2, 11)][side], t.size)
			var bad := r.get_area() - r.intersection(room).get_area()
			for j in full.size(): if j != i: bad += r.intersection(full[j]).get_area()
			if bad < best - 1.0:
				best = bad
				tag.side = side
				t.position = r.position
			if best < 1.0: break
		full.append(Rect2(t.position, t.size))

## Gold: open, pale: still locked, with a slow ring: where you are.
func _draw_dots() -> void:
	for c in dot_at:
		var p: Vector2 = dot_at[c][0]
		var a: float = dot_at[c][1]
		var open := Game.is_open_city(c)
		var r := (7.0 if c == main.globe.sel else 5.0) if open else (6.0 if c == main.globe.sel else 4.0)
		if c == Game.city:
			var u := fmod(main.globe.clock * 0.45, 1.0)
			dots.draw_circle(p, r + 3 + u * 11, Color(1, 0.85, 0.4, 0.45 * (1 - u) * a), true, -1, true)
		dots.draw_circle(p + Vector2(0, 1.5), r + 2.5, Color(0.08, 0.1, 0.2, 0.35 * a), true, -1, true)
		dots.draw_circle(p, r + 2, Color(1, 0.98, 0.93, a * (1.0 if open else 0.75)), true, -1, true)
		dots.draw_circle(p, r, Color(GOLD if open else Color("#7d8aa3"), a), true, -1, true)

# ---- tiny synth ----
const NOTES := {"coin": [[988, 0.0, 0.09], [1319, 0.06, 0.16]], "up": [[523, 0.0, 0.14], [659, 0.05, 0.14], [784, 0.1, 0.14]], "tap": [[620, 0.0, 0.06]],
	"stage": [[392, 0.0, 0.5], [523, 0.12, 0.5], [659, 0.24, 0.5], [784, 0.36, 0.5], [1047, 0.5, 0.5]],
	"fly": [[262, 0.0, 0.5], [330, 0.16, 0.5], [392, 0.32, 0.5], [494, 0.48, 0.5], [587, 0.64, 0.5], [740, 0.8, 0.5]],
	"vip": [[784, 0.0, 0.25], [988, 0.07, 0.25], [1175, 0.14, 0.25], [1568, 0.21, 0.25]]}
var waves := {}
func sound(n: String) -> void:
	if muted or not main.shot.is_empty(): return
	if not waves.has(n):
		var total := 0.0
		for q in NOTES[n]: total = maxf(total, q[1] + q[2])
		var data := PackedByteArray()
		data.resize(int(total * 22050) * 2)
		for i in data.size() / 2:
			var t := i / 22050.0
			var v := 0.0
			for q in NOTES[n]:
				var a: float = t - q[1]
				if a > 0 and a < q[2]: v += asin(sin(TAU * q[0] * a)) / (PI / 2) * minf(1, a * 100) * pow(0.001, a / q[2]) * 0.2
			data.encode_s16(i * 2, int(clampf(v, -1, 1) * 32767))
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = 22050
		s.data = data
		waves[n] = s
	player.stream = waves[n]
	player.play()

## Frame rate, counted over half a second of real time.
func _process(_dt: float) -> void:
	if not show_fps: return
	fps_n += 1
	var now := Time.get_ticks_usec() / 1e6
	if fps_t == 0.0: fps_t = now
	if now - fps_t < 0.5: return
	var ms := (now - fps_t) * 1000.0 / fps_n
	w.fps_l.text = "%d FPS · %.1f ms" % [roundi(1000.0 / ms), ms] + ("\n" + Game.t("no graphics card in use") if no_card and OS.has_feature("web") else "") \
		+ ("\n" + Game.t("%d cars, %d reached their goal, %d got stuck\n%d people") % [main.traffic.cars.filter(func(c): return not c.segs.is_empty()).size(), main.traffic.arrived, main.traffic.gave_up, main.people.list.size()] if Game.testing() else "")
	fps_n = 0
	fps_t = now
