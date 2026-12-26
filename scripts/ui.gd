class_name GameUI extends CanvasLayer
## The menus: top bar, bottom bar, labels over the map, and the frame around the open panel. Reads Game, never owns state.
## What is inside the panels is in ui/panels, the menu over the globe in ui/world_menu.gd, the building blocks of all of them in ui/ui_kit.gd.

## mode -> what is in that panel, see ui/ui_panel.gd
const PANELS := {
	"land": preload("res://scripts/ui/panels/sight_panel.gd"),
	"projects": preload("res://scripts/ui/panels/build_panel.gd"),
	"festa": preload("res://scripts/ui/panels/festa_panel.gd"),
	"goals": preload("res://scripts/ui/panels/goals_panel.gd"),
	"staff": preload("res://scripts/ui/panels/staff_panel.gd"),
	"gems": preload("res://scripts/ui/panels/gems_panel.gd"),
	"attract": preload("res://scripts/ui/panels/attract_panel.gd"),
	"interest": preload("res://scripts/ui/panels/interest_panel.gd"),
	"money": preload("res://scripts/ui/panels/money_panel.gd"),
	"climate": preload("res://scripts/ui/panels/climate_panel.gd"),
	"stats": preload("res://scripts/ui/panels/stats_panel.gd"),
	"settings": preload("res://scripts/ui/panels/settings_panel.gd"),
	"away": preload("res://scripts/ui/panels/away_panel.gd"),
	"service": preload("res://scripts/ui/panels/service_panel.gd"),
	"hotel": preload("res://scripts/ui/panels/hotel_panel.gd"),
	"hall": preload("res://scripts/ui/panels/hall_panel.gd"),
	"lab": preload("res://scripts/ui/panels/lab_panel.gd"),
	"sights": preload("res://scripts/ui/panels/sight_figures_panel.gd"),
	"figures": preload("res://scripts/ui/panels/figures_panel.gd"),
	"post": preload("res://scripts/ui/panels/post_panel.gd"),
}
## These have no frame of their own: they are pages of the statistics (figures_panel.gd).
const FIGURES := ["sights", "money", "interest", "gems", "climate", "stats"]

var main: Main
var root := Control.new()
var labels := Control.new()
var w := {}                        # widgets of the bars that change, by name
var world := WorldMenu.new()       # the menu over the globe
var sounds := Sounds.new()
var tags := {}
var floats: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var sheet: PanelContainer          # the open panel with its frame, or null
var current: UiPanel               # what is inside it
var mode := ""                     # which one is open, a key of PANELS
var land := ""                     # the sight it is about
var tab := "sights"                # which page of Build is open: sights, projects, transit, hall or decor
var hall_page := "items"           # and of the town hall: items, policies or album
var item := ""                     # the item whose card is open there, or at the specialist
var staff := ""                    # and whom Staff scrolls to when it opens, "" = nobody
var page := "game"                 # which page of the settings is open: game, graphics, help or dev
var dev := "city"                  # and which one of the developer page: city, progress or speed
var post_page := "letters"         # which page of the post box: letters or reports
var post_city := ""                # whose reports, "" = the city on screen
var mail := ""                     # what is open there: the id of a letter or the number of a day, "" = the list
var figure := "overview"          # and which page of the statistics, a key of PAGES in figures_panel.gd
var key := ""
var buy: String:                   # so many levels at once, see Economy.amount()
	get:
		var b := str(Game.w.get("buy", "1"))
		return b if b in ["1", "10", "star"] else "1"      # there was a "max" until December 2026
	set(v): Game.w.buy = v
var incoming := {}                 # the save of another device, until the player has said yes
var note := ""                     # and what became of the last try
var every := 0.0
var sure := false
var chip := Quality.chip()
var no_card := Quality.no_card(chip)
var show_fps := false   # frame rate top left; can be shown in the settings
var fps_n := 0
var fps_t := 0.0
var title: Title          # the title screen, while it is up
var front := CanvasLayer.new()   # for all of them: over all panels
var seen := 1.0           # how solid the labels over the city are; none on the title screen

## Text and buttons as large as the screen of the device needs them.
## On a computer also as large as the window: a laptop is further from the eyes than a phone. Times the size chosen in the settings.
static func fit(window: Window) -> void:
	var scale := 1.0
	if OS.has_feature("android"): scale = DisplayServer.screen_get_dpi() / 160.0
	elif touch(): scale = DisplayServer.screen_get_scale()
	else:
		var dots := DisplayServer.screen_get_scale()   # a Retina screen has two pixels for one
		var css := Vector2(DisplayServer.window_get_size()) / dots
		scale = dots * clampf(minf(css.x / 1200.0, css.y / 700.0), 1.0, 1.8) * float(SIZES.get(Game.w.get("ui_size", "m"), 1.0))
		scale = minf(scale, dots * maxf(1.0, css.y / 560.0))   # never so large that the panels have no room
	if window.content_scale_factor != scale: window.content_scale_factor = scale

## The choice in the settings, on a computer only.
const SIZES := {"s": 0.85, "m": 1.0, "l": 1.15, "xl": 1.3}

## A phone or a tablet: fingers, not a mouse.
static func touch() -> bool: return OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")

## A computer with a window large enough for the desktop layout: the menus as a rail on the left instead of a bar along the bottom.
func desktop() -> bool:
	var s: Vector2 = main.camera.size()
	return not touch() and s.x >= 900 and s.y >= 520

## The keys 1 to 5 press the buttons of the menu bar, 6 the one with the eye, 7 the post box.
func dock_key(i: int) -> void:
	var b: String = (DOCK + SIDE)[i][0]
	if w.dock.visible and not title and dock[b].button.visible: dock[b].button.pressed.emit()

func _ready() -> void:
	add_child(root)
	front.layer = 5      # the bars have one of their own, see _make_board()
	add_child(front)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.make_theme()
	board.theme = root.theme
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(labels)
	for i in 12:
		var l := UiKit.label("", 21, Color.WHITE, UiKit.HEAD)
		l.add_theme_color_override("font_outline_color", Color("#7a3c08"))
		l.add_theme_constant_override("outline_size", 8)
		var pic := UiKit.icon("cash", 28)
		var r := UiKit.row(4, [pic, l])
		r.visible = false
		_afloat(r)
		floats.append({"node": r, "label": l, "pic": pic, "t": 9.0, "at": Vector3.ZERO})
	for i in 2:
		var l := UiKit.label("", 14)
		var b := UiKit.panel(Color.WHITE, 12, 11, 5, [l])
		b.visible = false
		_afloat(b)
		bubbles.append({"node": b, "label": l, "next": 5.0 + i * 12, "p": null})
	for id in Game.sites: _make_tag(id)
	for t in Game.data.get("transit", []): _make_hub(t)
	if CityService.exists(): _make_service()
	for i in Concierge.MOST: marks.append(_tap_label(UiKit.panel(UiKit.GOLD, 20, 6, 6, [UiKit.icon("concierge", 26)]), open_wishes))
	famous = _tap_label(UiKit.panel(UiKit.PAPER, 20, 6, 6, [UiKit.icon("crown", 28)]), func(): main.greet_vip())
	for n in main.halls.houses: _make_house(n)
	if Hotel.exists(): _make_hotel()
	_make_top()
	add_child(sounds)
	sounds.muted = Game.w.muted
	sounds.loud = str(Game.w.get("volume", "full"))
	show_fps = Game.w.get("fps", false)
	world.ui = self
	world.main = main
	Game.lang_changed.connect(_apply_lang)
	get_window().size_changed.connect(func(): fit(get_window()); layout())   # browser zoom, or the window moved to another screen
	layout()

## Pictures for checking are taken in silence.
func sound(note: String) -> void:
	if main.shot.is_empty(): sounds.play_note(note)

# ---- title screen ----
func open_title() -> void:
	bars = 0.0
	low_bar = 0.0
	eye = 0.0
	seen = 0.0
	main.camera.title_view(true)
	title = Title.new()
	title.ui = self
	title.play.connect(_leave_title)
	front.add_child(title)

func _leave_title() -> void:
	title = null
	Game.started = true
	sound("stage")
	main.camera.title_view(false)
	if not Game.w.seen:      # a new game begins at the first sight, with something in the fountain to collect
		var first: String = Game.sites[0]
		main.camera.focus(first)
		if Economy.is_fountain(first): Game.s.pots[first] = Economy.FIRST_COINS
	Game.w.seen = true
	Game.save()
	if Game.away > 0: show_panel("away")
	if Game.page: Game.page.keep()      # the browser is asked not to throw the save away

## The game goes on after the device had put it to sleep. A short time is not worth a panel, and it waits until the city is on screen again.
const GREET := 300.0
var greeting := false
func welcome() -> void:
	if title: return      # it is shown when the title screen is left
	greeting = Game.away_for >= GREET
	if not greeting: Game.forget_away()

func _greet() -> void:
	if main.globe.on or main.flying or title: return
	greeting = false
	if Game.away > 0: show_panel("away")

# ---- top of the screen ----
## One bar: what the player can spend (money, gems) and the settings, and below them the state of the city: weather and season,
## tourists, beds. On a wide screen it is a single line, on a phone a grid (_fit_grid). A tap anywhere opens the statistics, on a field at the page about it.
func _toggle(m: String) -> void:
	world.close()
	if m == "interest" and _later("interest") or m == "hotel" and _later("hotel"): return
	sound("tap")
	if m == "settings":
		if mode == m: close()
		else: show_panel(m)
	elif mode == "figures" and figure == m: close()
	else: show_figures(m)

func _stripe(size: Vector2) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.13)
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## A part of the bar that opens a panel.
func _part(content: Control, height: int, m: String, color := Color.TRANSPARENT) -> PanelContainer:
	var p := UiKit.panel(color, 13, 6 if color.a == 0 else 8, 0, [content])
	p.custom_minimum_size.y = height
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_toggle.bind(m))
	p.add_child(b)
	return p

## One of the facts about the city: its picture, its number (kept in `w` as n) and perhaps something more.
func _fact(n: String, pic: TextureRect, m: String, more: Control = null) -> Control:
	w[n] = UiKit.label("", 17, Color.WHITE, UiKit.HEAD)
	var r := UiKit.row(6, [pic, w[n]])
	if more: r.add_child(more)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	return UiKit.wide(_part(r, 34, m, Color(0, 0, 0, 0.24)))

## Something the player can spend, on a darker field of its own.
func _purse(content: Control, m: String) -> PanelContainer: return _part(content, 42, m, Color(0, 0, 0, 0.24))

func _make_top() -> void:
	w.coins = UiKit.label("", 22, Color.WHITE, UiKit.HEAD)
	w.rate = UiKit.label("", 12, Color("#ffdf8e"))
	w.purse_i = [UiKit.icon("cash", 32), UiKit.icon("gem", 26), UiKit.icon("star", 26)]
	var money := UiKit.row(6, [w.purse_i[0], UiKit.wide(UiKit.column(-5, [w.coins, w.rate]))])
	w.gems = UiKit.label("", 20, Color.WHITE, UiKit.HEAD)
	w.stars = UiKit.label("", 20, Color.WHITE, UiKit.HEAD)      # of all cities together: they open everything
	var cog := UiKit.icon("gear", 30)
	cog.modulate = Color(1.35, 1.35, 1.35)
	w.cog = cog
	var gear := _part(cog, 42, "settings")
	w.split = _stripe(Vector2(1, 22))   # between the gems and the city, on one line only
	w.sun = UiKit.icon("sun", 24)
	w.season_i = UiKit.icon("winter", 22)
	w.season_l = UiKit.label("", 15, Color.WHITE, UiKit.HEAD)
	var line := Control.new()   # how much of the season has passed
	line.custom_minimum_size.y = 3
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func():
		line.draw_rect(Rect2(Vector2.ZERO, line.size), Color(1, 1, 1, 0.22))
		line.draw_rect(Rect2(Vector2.ZERO, line.size * Vector2(fmod(Game.year, 1.0), 1)), Color.WHITE))
	w.season_bar = line
	var both := UiKit.row(5, [w.season_i, w.season_l])
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	w.season = UiKit.panel(Color("#4a86c5"), 11, 8, 2, [UiKit.column(1, [both, line])])
	w.season.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.season.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.fact_i = [w.sun, UiKit.icon("person", 21), UiKit.icon("bed", 24)]
	w.facts = UiKit.row(5, [_fact("time", w.sun, "climate", w.season), _fact("tourists_l", w.fact_i[1], "stats")])
	if Hotel.exists(): w.facts.add_child(_fact("beds_l", w.fact_i[2], "hotel"))
	w.first = UiKit.row(5, [UiKit.wide(_purse(money, "money")), _purse(UiKit.row(6, [w.purse_i[2], w.stars]), "overview"), _purse(UiKit.row(6, [w.purse_i[1], w.gems]), "gems"), w.split])
	w.above = w.first.get_children().slice(0, 3)      # the fields of the two lines on a phone
	w.below = w.facts.get_children()
	UiKit.add_lock(w.fact_i[2])      # beds come later
	w.gear = gear
	w.lines = UiKit.column(GAP, [w.first, w.facts])
	w.top = UiKit.panel(Color(UiKit.NIGHT, 0.96), 20, 6, 6, [UiKit.row(GAP, [UiKit.wide(w.lines), gear])])
	w.top.mouse_filter = Control.MOUSE_FILTER_STOP
	w.top.gui_input.connect(func(e: InputEvent):      # between the fields
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _toggle("overview"))
	w.fps_l = UiKit.label("", 13, Color.WHITE)
	w.fps = UiKit.panel(Color(UiKit.NIGHT, 0.85), 10, 8, 3, [w.fps_l])
	w.fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.party_t = UiKit.label("", 17, UiKit.BROWN, UiKit.HEAD)
	w.party = UiKit.panel(UiKit.GOLD, 18, 9, 4, [UiKit.row(5, [UiKit.icon("festa", 26), w.party_t])])
	w.alarm_i = UiKit.icon("fire", 28)
	w.alarm_l = UiKit.label("", 15, UiKit.BROWN, UiKit.HEAD)
	w.alarm = _part(UiKit.row(6, [w.alarm_i, w.alarm_l]), 38, "service")      # the city service is needed
	w.alarm.add_theme_stylebox_override("panel", UiKit.style(UiKit.GOLD, 18, 10, 3))
	w.alarm.visible = false
	_make_news()
	for n in ["top", "party", "fps", "alarm", "news"]: board.add_child(w[n])
	_make_dock()

# ---- bottom bar ----
const DOCK := [["projects", "crane", "Build"], ["staff", "staff", "Staff"], ["world", "globe", "World"], ["festa", "festa", "Festa"], ["goals", "goals", "Goals"]]
const HIGH := 82.0          # of a button; less on a low window, see layout()
## These two are last on the rail of a computer, under the right end of the top bar on a phone: the eye that lights up all tourists, and the post box.
const SIDE := [["watch", "watch", "Watch"], ["post", "post", "Post"]]
var dock := {}

func _dock_text(id: String, fallback: String) -> String:
	return Game.t("dock_" + id) if Game.lang == "de" else fallback

func _apply_lang() -> void:
	for q in DOCK + SIDE:
		if dock.has(q[0]): dock[q[0]].label.text = _dock_text(q[0], q[2])
	if sheet: render()
	if main.globe.on: world.refresh()
	layout.call_deferred()      # the words of the top bar are of another length now

## The lights on all tourists, see watch.gd. From the globe it first leads back to the city.
func toggle_watch() -> void:
	main.watch.on = not main.watch.on or main.globe.on
	world.close()
	refresh(false)

func _make_dock() -> void:
	var bar := BoxContainer.new()   # a row on a phone, a column on a computer, see layout()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in DOCK + SIDE:
		var pic := UiKit.picture("res://icons/%s_s.svg" % q[1], Vector2(58, 58))
		var tag_l := UiKit.label(_dock_text(q[0], q[2]), 13, Color.WHITE)
		var tag := UiKit.panel(UiKit.NIGHT, 9, 9, 1, [tag_l])
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var c := UiKit.column(-5, [pic, tag])
		c.alignment = BoxContainer.ALIGNMENT_END
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		var b := Button.new()
		for s in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(78, HIGH)
		b.add_child(c)
		var badge := UiKit.badge()
		b.add_child(badge)
		UiKit.add_lock(pic)
		b.pressed.connect(func():
			if _locked(q[0]):
				world.close()
				_later(OPENS[q[0]][0])
				return
			sound("tap")
			if q[0] == "watch":
				toggle_watch()
				return
			if q[0] == "world":
				if main.globe.on: world.close()
				else: world.open()
				return
			world.close()
			if mode == q[0]: close()
			else:
				mail = ""
				show_panel(q[0]))
		bar.add_child(b)
		dock[q[0]] = {"button": b, "tag": tag, "label": tag_l, "badge": badge, "pic": pic, "name": q[2]}
	bar.draw.connect(func():   # on a computer the rail has a dark background, like the top bar
		if bar.vertical: bar.draw_style_box(UiKit.style(Color(UiKit.NIGHT, 0.9), 22), Rect2(-6, -9, bar.size.x + 12, bar.size.y + 18)))
	w.dock = bar
	for q in SIDE: w[q[0]] = dock[q[0]].button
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
		for part in [["top", "party", "fps"], ["alarm"], ["news"], ["dock"], ["watch", "post"]]:
			var r := Rect2()
			for n in part:
				if n in ["watch", "post"] and w.watch.get_parent() != board: continue      # on the rail it is part of that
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
	_show_known()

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

func safe_area() -> Rect2:   # what the notch and the home bar leave free
	var full := Vector2(DisplayServer.window_get_size())
	var r := Rect2(Vector2.ZERO, full)
	if OS.has_feature("mobile") or OS.has_feature("web_ios"): r = Rect2(DisplayServer.get_display_safe_area())
	var k := get_window().content_scale_factor
	return Rect2(r.position / k, r.size / k)

## The room left and right in the fields of the top bar, and in the sign of the season.
func _pads(field_pad: int, season_pad: int) -> void:
	for field in w.above + w.below + [w.season]:
		var box: StyleBoxFlat = field.get_theme_stylebox("panel")
		box.content_margin_left = season_pad if field == w.season else field_pad
		box.content_margin_right = box.content_margin_left

## Smaller letters, the season without its name, at last smaller icons, until the top bar fits.
func _fit(room: float) -> void:
	w.top.custom_minimum_size.x = 0      # what is written in the fields does not count, see _reserve()
	var one: bool = w.facts.get_parent() == w.first
	for i in w.above.size() + w.below.size():
		var field: PanelContainer = (w.above + w.below)[i]
		field.custom_minimum_size = Vector2(0, 40 if not one else 42 if i < w.above.size() else 34)
	for field in w.below:
		field.get_child(0).alignment = BoxContainer.ALIGNMENT_CENTER if one else BoxContainer.ALIGNMENT_BEGIN
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL if one or field == w.below[0] else Control.SIZE_FILL      # in the grid the first column takes the odd pixels, in both lines
	w.season.size_flags_horizontal = Control.SIZE_FILL if one else Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	w.gear.add_theme_stylebox_override("panel", UiKit.style(Color.TRANSPARENT if one else Color(0, 0, 0, 0.24), 13, 6 if one else 4))
	if not one:
		_fit_grid(room)
		return
	_pads(8, 8)
	for field in w.above + w.below: field.get_child(0).add_theme_constant_override("separation", 6)
	w.season_i.custom_minimum_size.x = 22
	for step in 7:
		_fit_facts(step)
		_fit_purse(step)
		if w.top.get_combined_minimum_size().x <= room: return

const GAP := 5      # between the fields of the top bar, across and down
## A phone: money, stars and gems above, the facts about the city below. Each line fills the bar with its own fields.
## The settings stand beside them, as high as both lines.
func _fit_grid(room: float) -> void:
	w.first.add_theme_constant_override("separation", GAP)
	w.facts.add_theme_constant_override("separation", GAP)
	var lines := [w.above, w.below]
	var free: Array[float] = [0.0, 0.0]
	for step in 9:
		var size: int = [18, 18, 17, 16, 15, 14, 13, 12, 11][step]
		var pic_size: int = [26, 26, 24, 24, 22, 20, 18, 16, 16][step]
		var pad: int = [8, 8, 7, 6, 6, 5, 5, 4, 3][step]
		for n in ["stars", "gems", "time", "tourists_l", "beds_l"]: if w.has(n): letters[n] = size
		letters.coins = size + 2
		letters.rate = clampi(size - 3, 9, 12)
		w.season_l.visible = step == 0
		for pic in w.purse_i + w.fact_i: pic.custom_minimum_size.x = pic_size
		w.season_i.custom_minimum_size.x = pic_size - 4
		w.cog.custom_minimum_size.x = pic_size + 2
		_pads(pad, maxi(pad - 2, 2))
		for field in w.above + w.below: field.get_child(0).add_theme_constant_override("separation", pad - 1)
		_reserve()
		for k in 2:
			free[k] = room - 12 - GAP * lines[k].size() - w.gear.get_combined_minimum_size().x
			for field in lines[k]: free[k] -= field.get_combined_minimum_size().x
		if minf(free[0], free[1]) >= 0: break
	for k in 2:      # what is left over goes to all fields of the line alike
		for field in lines[k]: field.custom_minimum_size.x = field.get_combined_minimum_size().x + floorf(maxf(free[k], 0) / lines[k].size())

func _fit_facts(step: int) -> void:
	for n in ["time", "tourists_l", "beds_l"]: if w.has(n): letters[n] = [17, 15, 16, 14, 12, 12, 11][step]
	w.season_l.visible = step < 2
	for i in w.fact_i.size(): w.fact_i[i].custom_minimum_size.x = [24, 21, 24][i] if step < 5 else [18, 15, 18][i]
	for r: Container in [w.facts, w.sun.get_parent()]: r.add_theme_constant_override("separation", (5 if r == w.facts else 6) if step < 6 else 3)
	_reserve()

func _fit_purse(step: int) -> void:
	for n in ["stars", "gems"]: letters[n] = [20, 20, 19, 17, 17, 15, 13][step]
	letters.coins = [22, 22, 21, 19, 19, 17, 16][step]
	letters.rate = [12, 12, 12, 12, 12, 11, 10][step]
	for i in 3: w.purse_i[i].custom_minimum_size.x = [32, 26, 26][i] if step < 4 else [22, 18, 18][i]
	w.cog.custom_minimum_size.x = 30 if step < 6 else 20
	w.first.add_theme_constant_override("separation", 5 if step < 4 else 3)
	_reserve()

## The longest that usually stands in each field of the top bar, 0 for any digit. Every number has exactly that much room, whatever
## it is: what is longer is written smaller (_write). So the bar has the width that the window gives it, and never another one.
const LONGEST := {"coins": ["00,000", "000K", "0.00M"], "rate": ["+00,000", "+000K", "+0.00M"], "gems": ["0000"], "stars": ["000"],
	"time": ["00:00"], "tourists_l": ["000/000"], "beds_l": ["00/00"]}
var letters := {}         # how large they are in each field, if there is room
func _reserve() -> void:
	for n: String in letters:
		w[n].clip_text = true      # else a label is never narrower than its text
		w[n].custom_minimum_size.x = _widest(w[n], letters[n], LONGEST[n].map(func(t): return t + (Game.t("/day") if n == "rate" else "")))
		_squeeze(n)
	w.season_l.custom_minimum_size.x = _widest(w.season_l, w.season_l.get_theme_font_size("font_size"), Game.SEASONS.map(func(q): return Game.t(q)))

func _widest(l: Label, size: int, texts: Array) -> float:
	var font := l.get_theme_font("font")
	var most := 0.0
	for t: String in texts:
		for digit in ("0123456789" if "0" in t else "0"):      # they are not all of the same width
			most = maxf(most, font.get_string_size(t.replace("0", digit), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return ceilf(most)

## Everything in the fields of the top bar is written by this.
func _write(n: String, text: String) -> void:
	if w[n].text == text: return
	w[n].text = text
	_squeeze(n)

func _squeeze(n: String) -> void:
	var l: Label = w[n]
	var size: int = letters.get(n, l.get_theme_font_size("font_size"))
	while size > 6 and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.custom_minimum_size.x: size -= 1
	if l.get_theme_font_size("font_size") != size: l.add_theme_font_size_override("font_size", size)

## On a wide screen every panel stands at the right, so that the city stays in sight beside it; on a phone held upright a little below
## the middle, nearer to the thumb. With those about the whole game the camera stays where it is; those about a place
## in the city shift the picture, so that the place is seen beside the panel, or above it on a phone held upright.
var of_place := false      # Build was opened by a tap on the station or the like
func _about_place() -> bool: return of_place or mode in ["land", "hotel", "service", "hall", "lab"]

func layout() -> void:
	var a := safe_area()
	var top := maxf(10, a.position.y)
	var desk := desktop()
	var s: Vector2 = main.camera.size()
	var bar_w := minf(a.size.x - 16, 480)
	var one := a.size.x >= 800   # everything fits on one line
	if one != (w.facts.get_parent() == w.first):
		w.facts.reparent(w.first if one else w.lines)
		if one: w.first.move_child(w.facts, w.split.get_index() + 1)
		w.facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.facts.size_flags_stretch_ratio = 1.5
	if one: bar_w = a.size.x - 16
	w.facts.visible = true       # measured with everything on it, so it is as wide over the globe
	w.split.visible = one
	_fit(bar_w)
	if one: bar_w = minf(bar_w, maxf(w.top.get_combined_minimum_size().x, 720))      # no wider than it has to be
	w.facts.visible = not main.globe.on
	w.split.visible = one and not main.globe.on
	w.top.custom_minimum_size.x = bar_w
	w.top.reset_size()
	w.top.position = Vector2(a.position.x + (a.size.x - bar_w) / 2, top)
	var under: float = top + w.top.size.y + 8
	w.party.position = Vector2(w.top.position.x, under)
	# frame rate top left; under the bar where a phone leaves no room beside it
	w.fps.position = Vector2(a.position.x + 10, top if w.top.position.x > a.position.x + 120 else under)
	if w.party.visible and w.fps.position.y == under: w.fps.position.y = under + w.party.size.y + 6
	w.alarm.reset_size()
	w.alarm.position = Vector2(a.position.x + (a.size.x - w.alarm.size.x) / 2, under)
	if w.fps.visible and w.alarm.get_rect().intersects(w.fps.get_rect()): w.alarm.position.y = w.fps.position.y + w.fps.size.y + 6
	var narrow := s.x < 900
	var low := maxf(8, s.y - a.end.y)   # room the home bar needs
	# bottom bar: buttons share a phone's width
	var bw := minf(96, (s.x - 12) / DOCK.size()) if s.x < 560 else 78.0
	for m in dock: dock[m].button.custom_minimum_size.x = bw
	var bar: BoxContainer = w.dock
	bar.vertical = desk   # on a computer a rail down the left side, on a phone a bar along the bottom
	if desk != (w.watch.get_parent() == bar): for q in SIDE: w[q[0]].reparent(bar if desk else board, false)
	var each := clampf((s.y - under - 76) / dock.size(), 53, HIGH) if desk else clampf(s.y * 0.16, 62, HIGH)      # lower on a phone held sideways: the panels need the room
	for m in dock:
		dock[m].button.custom_minimum_size.y = each
		dock[m].pic.custom_minimum_size.y = each - 24
	if desk:
		for m in dock: dock[m].button.custom_minimum_size.x = 84
		bar.add_theme_constant_override("separation", int(clampf((s.y - 160) / dock.size() - HIGH, 0, 6)))
	else: bar.add_theme_constant_override("separation", 0 if s.x < 560 else int(clampf((s.x - 12) / DOCK.size() - bw, 0, 26)))
	bar.reset_size()
	if desk: bar.position = Vector2(a.position.x + 10, maxf(under + 50, (s.y - bar.size.y) / 2))
	else:
		bar.position = Vector2((s.x - bar.size.x) / 2, s.y - low - bar.size.y)
		for i in SIDE.size():
			var b: Button = w[SIDE[i][0]]
			b.reset_size()
			b.position = Vector2(w.top.position.x + bar_w - b.size.x * (i + 1), under)
		# the city service makes room for it, and goes under what stands on the left if it has to
		w.alarm.position.x = minf(w.alarm.position.x, w.post.position.x - w.alarm.size.x - 6)
		for n in ["party", "fps"]:
			if w[n].visible and w.alarm.get_rect().intersects(w[n].get_rect()): w.alarm.position.y = w[n].position.y + w[n].size.y + 6
	_place_news(a, under)
	for m in dock: dock[m].badge.position = Vector2(minf(dock[m].button.custom_minimum_size.x / 2 + 14, dock[m].button.custom_minimum_size.x - 23), -4)
	board_new = 2
	if not sheet: return
	var wdt := 520.0 if desk else minf(460, s.x - 20)
	var from := a.position.y + 12 if mode == "settings" else under      # at the settings the top bar is gone and the panel may use its room
	var to := a.end.y - 12 if desk else bar.position.y - 6
	var tall := minf(to - from, 720 if mode == "settings" else 680)
	if narrow and s.y > s.x and _about_place(): tall = minf(tall, s.y * 0.6)      # the place is seen above it
	var body: ScrollContainer = w.scroll
	if w.sheet_head: tall -= w.sheet_head.get_combined_minimum_size().y
	sheet.custom_minimum_size = Vector2(wdt, 0)
	var fixed: bool = mode in ["settings", "figures", "projects", "hall", "post"]      # as large on every page; the others need only the room for what is in them
	var inside: float = tall - 76 if fixed else minf(w.body.get_combined_minimum_size().y, tall - 76)
	body.custom_minimum_size = Vector2(wdt - 15, inside)
	sheet.reset_size()
	sheet.size.x = wdt
	sheet.position = a.position + (a.size - sheet.size) / 2
	if s.x > s.y:      # in the middle, unless it is about a building: that is seen beside it
		if _about_place(): sheet.position.x = a.end.x - (20 if desk else 10) - wdt
	elif mode != "away": sheet.position.y = lerpf(from, to - sheet.size.y, 0.75)
	sheet.position.y = maxf(minf(sheet.position.y, to - sheet.size.y), from)
	w.scroll.scroll_vertical = roundi(sheet_pos)
	# centre the attraction in what the panel leaves free
	var aim: Dictionary = main.camera.aim
	aim.side = 0.0
	aim.lift = 0.0
	if not _about_place(): return
	if s.x > s.y: aim.side = (s.x - (bar.get_rect().end.x if desk else a.position.x) - sheet.position.x) / 2
	else: aim.lift = maxf(0, (s.y / 2 - (under + sheet.position.y) / 2) / s.y * 2 * tan(main.camera.fov() / 2) / sin(main.camera.tilt))

# ---- labels over the attractions ----
## Every place has a round sign with a symbol of it, in the colour of its grade (ui/medal.gd). Prices, stars and opening hours are in its panel.
func _make_tag(id: String) -> void:
	var m := Medal.new(id)
	tags[id] = {"node": _tap_label(UiKit.panel(Color.TRANSPARENT, 22, 0, 0, [m]), func(): tap_site(id)), "medal": m}

func _refresh_tag(id: String) -> void:
	var m: Medal = tags[id].medal
	if not Economy.lv(id): m.display(0, "can" if Game.coins >= float(Game.site(id).unlock) else "lock")
	elif not Game.is_open(id): m.display(Economy.site_stars(id), "moon")
	else: m.display(Economy.site_stars(id), "", clampf(float(main.people.shown(id)) / maxi(1, Game.tourism.cap_of(id)), 0.0, 1.0))
	m.offer(Economy.can_buy(id) if Economy.lv(id) else 0, Economy.star_ready(id))

## The signs of the station and the airport.
var hubs := {}
func _make_hub(t: Dictionary) -> void:
	var m := Medal.new(t.kind)
	hubs[t.id] = {"node": _tap_label(UiKit.panel(Color.TRANSPARENT, 22, 0, 0, [m]), func(): open_transit(t.id)), "medal": m, "d": t}

func _refresh_hub(id: String) -> void:
	hubs[id].medal.display(Economy.transit_stars(id), "" if Economy.transit_level(id) else "can" if Economy.can_improve_transit(id) else "lock")
	hubs[id].medal.offer(Economy.transit_steps(id) if Economy.transit_level(id) else 0)

## The sign of the hotel.
var inn := {}
func _make_hotel() -> void:
	var m := Medal.new("hotel")
	inn = {"medal": m, "node": _tap_label(UiKit.panel(Color.TRANSPARENT, 22, 0, 0, [m]), open_hotel)}

func _refresh_hotel() -> void:
	if inn.is_empty(): return
	inn.medal.display(Hotel.level(), "" if Hotel.level() else "can" if Hotel.can_improve() else "lock")
	inn.medal.offer(Hotel.steps() if Hotel.level() else 0)

func open_hotel() -> void:
	if _later("hotel"): return
	sound("tap")
	main.camera.focus(Hotel.id())
	show_panel("hotel")

## The sign of the city service, and the mark over the sight where the crew is needed. Its three levels are bronze, silver and gold.
var service := {}
func _make_service() -> void:
	var m := Medal.new(CityService.info().icon)
	service = {"medal": m, "node": _tap_label(UiKit.panel(Color.TRANSPARENT, 22, 0, 0, [m]), open_service),
		"mark": _tap_label(UiKit.panel(UiKit.GOLD, 24, 7, 7, [UiKit.icon(CityService.info().icon, 34)]), open_call)}

## A tap on the arrow beside a sign counts as well.
class SignButton extends Button:
	var medal: Medal
	func _has_point(p: Vector2) -> bool: return medal.touches(p) if medal else Rect2(Vector2.ZERO, size).has_point(p)

func _tap_label(p: PanelContainer, action: Callable) -> PanelContainer:
	var b := SignButton.new()
	b.medal = p.get_child(0) as Medal
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	p.add_child(b)
	_afloat(p)
	p.visible = false
	return p

func _refresh_service() -> void:
	var c := CityService.job
	var needed: bool = CityService.exists() and not c.is_empty() and c.state == "open" and mode not in ["service", "figures"] and not main.globe.on and not title and bars > 0.01
	var text: String = Game.t("We are needed!") if needed else ""
	if w.alarm.visible != needed or w.alarm_l.text != text:
		w.alarm.visible = needed
		w.alarm_l.text = text
		if needed: w.alarm_i.texture = load("res://icons/%s.svg" % CityService.info().icon)
		layout.call_deferred()
	if service.is_empty(): return
	service.medal.display(CityService.level(), "" if CityService.level() else "can" if CityService.can_buy() else "lock")
	service.medal.offer(CityService.steps() if CityService.level() else 0)

## The station was tapped.
func open_service() -> void:
	if _later("service"): return
	sound("tap")
	var at: Vector3 = main.services.tr.origin
	main.camera.look(at.x, at.z, 60.0 if main.camera.tall() else 46.0)
	show_panel("service")

## The mark over a sight was tapped: look there, and choose.
func open_call() -> void:
	sound("tap")
	show_panel("service")
	if not CityService.job.is_empty(): main.camera.focus(CityService.job.site)

## The bells over special guests with a wish. A tap leads to the concierge.
var marks: Array[PanelContainer] = []
func open_wishes() -> void:
	sound("tap")
	staff = "concierge"
	show_panel("staff")

## The crown over the famous guest: a tap says hello.
var famous: PanelContainer
func famous_here() -> bool: return main.people.vip != null and main.people.vip.state != "gone"
func _show_famous(near: bool) -> void:
	famous.visible = near and famous_here() and not main.people.vip.hidden
	if famous.visible and _put(famous, main.people.seen_at(main.people.vip, main.clock) + Vector3.UP * 1.5 * main.people.vip.size, Vector2(0.5, 1.1), true): _below_bar(famous)

## The signs of the town hall and of the house of the specialist, and a golden mark above them: the face of whoever waits at the town
## hall, or of the specialist who is back.
var houses := {}
func _make_house(n: String) -> void:
	var m := Medal.new("townhall" if n == "hall" else Specialist.info().icon)
	var face := UiKit.icon("spec_" + Game.city, 38)
	var go := open_hall if n == "hall" else open_lab
	houses[n] = {"medal": m, "node": _tap_label(UiKit.panel(Color.TRANSPARENT, 22, 0, 0, [m]), go), "face": face, "mark": _tap_label(UiKit.panel(UiKit.GOLD, 24, 5, 5, [face]), go), "who": ""}

func _refresh_houses() -> void:
	for n in houses:
		var h: Dictionary = houses[n]
		var l := TownHall.level() if n == "hall" else Specialist.level()
		h.medal.display(l, "" if l else "can" if Specialist.can_improve() else "lock")
		h.medal.offer((TownHall.steps() if n == "hall" else Specialist.steps()) if l else 0)
		var who := "" if main.preview else "item_" + TownHall.visitor() if n == "hall" and TownHall.visitor() else "spec_" + Game.city if n == "lab" and Specialist.ready() else ""
		if h.who == who: continue
		h.who = who
		tidy = true
		if who: h.face.texture = load("res://icons/%s.svg" % who)

func open_hall() -> void: _open_house("hall")
func open_lab() -> void: _open_house("lab")
func _open_house(n: String) -> void:
	if _later(n): return
	sound("tap")
	item = ""
	if n == "hall": hall_page = "items"
	if main.halls.houses.has(n): main.halls.look_at_house(n)
	show_panel(n)

## A number rising from the map: bank notes, or what kind says: "gem" or "smile".
func float_text(at: Vector3, t: String, kind := "") -> void:
	var f: Dictionary = floats.reduce(func(a, b): return b if b.t > a.t else a)
	f.at = at
	f.t = 0.0
	f.label.text = t
	if f.has("pic"): f.pic.texture = load(UiKit.icon_file(kind if kind in ["gem", "smile"] else "cash"))

## A sight was tapped: its panel opens. Once a fountain's panel is open, another tap scoops the coins out of the water.
func tap_site(id: String) -> void:
	if land != id: open(id)
	elif Economy.is_fountain(id) and Economy.lv(id) and not Game.guides.has(id): Economy.collect(id)

## The main station or the airport was tapped: its place in the building list, with the camera on it.
func open_transit(id: String) -> void:
	if _later("transit"): return
	sound("tap")
	tab = "projects" if Economy.transit_info(id).kind == "falls" else "transit"
	main.camera.focus_transit(id)
	show_panel("projects", true)

## Hangs a label over the city. Godot puts controls on whole pixels of the layout, and one of those is up to three on a phone:
## what follows somebody who walks would jerk along. So each has a holder that takes the rest.
func _afloat(node: Control) -> void:
	var holder := Node2D.new()
	holder.add_child(node)
	labels.add_child(holder)

## smooth: for what moves by itself; everything else stays on the pixels of the screen, so that its letters are sharp.
func _put(node: Control, at: Vector3, anchor: Vector2, smooth := false) -> bool:
	at = Ground.on(at)
	var ok: bool = not main.camera.eye.is_position_behind(at)
	var p: Vector2 = main.camera.eye.unproject_position(at)
	var s: Vector2 = main.camera.size()
	ok = ok and p.x > -80 and p.x < s.x + 80 and p.y > -40 and p.y < s.y + 60
	node.visible = ok
	node.reset_size()
	p -= node.size * anchor
	if not smooth: p = (p * dots).round() / dots
	node.position = p.round()
	node.get_parent().position = p - p.round()
	return ok

## No label half hidden behind the top bar.
func _below_bar(node: Control) -> bool:
	node.visible = not w.top.get_rect().intersects(node.get_rect())
	return node.visible

const FADE := Vector2(235, 270)        # the labels: past CameraRig.farthest(), so only a journey through the clouds hides them
const FADE_SMALL := Vector2(118, 138)  # rising numbers and the rings over the people: only clutter from farther away
## High above the city the labels fade away, the small pop-ups sooner.
func update(dt: float) -> void:
	_sheet_glide(dt)
	_fade_bars(dt)
	seen = move_toward(seen, 0.0 if title else 1.0, dt * 2)
	labels.modulate.a = (1 - smoothstep(FADE.x, FADE.y, main.camera.now.dist)) * seen
	labels.visible = labels.modulate.a > 0.01 and not main.globe.on
	every -= dt
	if every < 0:
		every = 0.2
		rounds += 1
		refresh(rounds % 5 == 0)
		if greeting: _greet()
		tidy = true
	dots = get_window().content_scale_factor
	if main.camera.moved or tidy: _place_labels()
	tidy = false
	var small := 1 - smoothstep(FADE_SMALL.x, FADE_SMALL.y, main.camera.now.dist)
	_show_famous(small > 0.5)
	for f in floats:
		f.t += dt
		if f.t > 1.3:
			f.node.visible = false
			continue
		_put(f.node, f.at + Vector3.UP * f.t * 2.2, Vector2(0.5, 0.5), true)
		f.node.visible = f.node.visible and labels.modulate.a > 0 and small > 0
		f.node.modulate.a = ((1.3 - f.t) / 0.4 if f.t > 0.9 else 1.0) * small
	_talk(dt)
	world.update()
	_draw_board()

var dots := 1.0      # pixels of the screen for one of the layout
var tidy := true     # do the labels have to be put in their places again?
const NEXT := 2
func _place_labels() -> void:
	var closed := 0      # of the sights that are not open yet only the next ones have a sign
	for id in tags:
		var s: Dictionary = Game.site(id)
		if not Economy.lv(id):
			closed += 1
			tags[id].node.visible = closed <= NEXT or Game.coins >= float(s.unlock)
			if not tags[id].node.visible: continue
		if _put(tags[id].node, Vector3(s.x, main.height(id) + 0.6, s.z), Vector2(0.5, 1.1)): _below_bar(tags[id].node)
	for id in hubs:
		hubs[id].node.visible = Discovery.knows("transit") and (Economy.transit_level(id) > 0 or Game.coins >= Economy.transit_cost(id) * 0.25)
		if hubs[id].node.visible and _put(hubs[id].node, Vector3(hubs[id].d.cx, main.transit.height(id) + 0.6, hubs[id].d.cz), Vector2(0.5, 1.1)): _below_bar(hubs[id].node)
	if not inn.is_empty():
		inn.node.visible = Discovery.knows("hotel") and (Hotel.level() > 0 or Game.coins >= Hotel.cost() * 0.25)      # not before it is within reach
		var q: Dictionary = Game.data.hotel
		if inn.node.visible and _put(inn.node, Vector3(q.x, main.height(q.id) + 0.6, q.z), Vector2(0.5, 1.1)): _below_bar(inn.node)
	for n in houses:
		var h: Dictionary = houses[n]
		h.node.visible = Discovery.knows(n) and (n == "hall" or Specialist.level() > 0 or Game.coins >= Specialist.cost() * 0.25)      # not before it is within reach
		if h.node.visible and _put(h.node, main.halls.top(n), Vector2(0.5, 1.1)): _below_bar(h.node)
		h.mark.visible = h.who != ""
		if h.mark.visible and _put(h.mark, main.halls.top(n), Vector2(0.5, 1.1)):
			h.mark.position.y -= h.node.size.y + 4
			_below_bar(h.mark)
	for i in marks.size():
		var p: People.Person = Concierge.wishes[i].t.body if i < Concierge.wishes.size() else null
		marks[i].visible = p != null and not p.hidden and main.camera.now.dist < FADE_SMALL.x
		if marks[i].visible and _put(marks[i], main.people.seen_at(p, main.clock) + Vector3.UP * 1.5 * p.size, Vector2(0.5, 1.1), true): _below_bar(marks[i])
	if service.is_empty(): return
	service.node.visible = Discovery.knows("service") and (CityService.level() > 0 or Game.coins >= CityService.cost() * 0.25)      # not before it is within reach
	if service.node.visible and _put(service.node, Vector3(main.services.tr.origin.x, 0, main.services.tr.origin.z) + Vector3.UP * (main.services.height() + 0.4), Vector2(0.5, 1.1)): _below_bar(service.node)
	service.mark.visible = not CityService.job.is_empty()
	if service.mark.visible:
		var s: Dictionary = Game.site(CityService.job.site)
		var tag: Control = tags[CityService.job.site].node
		if _put(service.mark, Vector3(s.x, main.height(CityService.job.site) + 0.6, s.z), Vector2(0.5, 1.1)):
			service.mark.position.y -= tag.size.y + 4
			_below_bar(service.mark)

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
			if main.camera.now.dist > 95: continue
			var s: Vector2 = main.camera.size()
			var taken := []
			for id in tags: taken.append(tags[id].node.get_rect().grow_individual(90, 40, 90, 40))
			for id in hubs: taken.append(hubs[id].node.get_rect().grow_individual(90, 40, 90, 40))
			for o in bubbles: if o.p: taken.append(o.node.get_rect().grow_individual(110, 60, 110, 60))
			var who: Array = main.people.list.filter(func(q):
				if q.kind != "" or q.state not in ["look", "queue", "guide"]: return false
				var at: Vector2 = main.camera.eye.unproject_position(Ground.on(q.pos) + Vector3.UP * 1.3 * q.size)
				return at.x > s.x * 0.15 and at.x < s.x * 0.8 and at.y > s.y * 0.2 and at.y < s.y * 0.7 and not taken.any(func(r): return r.has_point(at)))
			if who.is_empty(): continue
			b.p = who.pick_random()
			b.next = 3.2
			var lines: Array = Texts.bubble_lines("roses" if b.p.state == "guide" and Economy.sells(b.p.place.id) else "guides" if b.p.state == "guide" else "queue" if b.p.state == "queue" else "tourists")
			b.label.text = lines.pick_random()
		if b.p: _put(b.node, main.people.seen_at(b.p, main.clock) + Vector3.UP * 1.3 * b.p.size, Vector2(0.5, 1.3), true)

# ---- panels ----
func open(id: String) -> void:
	sound("tap")
	land = id
	main.select(id)
	main.camera.focus(id)
	show_panel("land")

func close() -> void:
	if mode == "away": Game.forget_away()
	sheet_of = ""
	sheet_touch = -1
	sheet_mouse = false
	mode = ""
	land = ""
	main.select("")
	if sheet: sheet.queue_free()
	sheet = null
	current = null
	main.camera.aim.side = 0.0
	main.camera.aim.lift = 0.0
	layout.call_deferred()

## The sights the arrows in the title of a panel lead to: all that are open, and the next two that are not.
func _tour() -> Array:
	var closed := Game.sites.filter(func(id): return not Economy.lv(id)).slice(0, NEXT)
	return Game.sites.filter(func(id): return Economy.lv(id) or id in closed or id == land)

func _arrow(sign: String, by: int) -> Button:
	var b := UiKit.press(UiKit.label(sign, 30, Color.WHITE, UiKit.HEAD), 40, Color.TRANSPARENT, Color.TRANSPARENT, func():
		var all := _tour()
		open(all[posmod(all.find(land) + by, all.size())]), 0, 12)
	b.custom_minimum_size.x = 38
	return b

## The statistics, at this page.
func show_figures(at := "overview") -> void:
	figure = at
	show_panel("figures")

func show_panel(m: String, place := false) -> void:
	of_place = place
	if m in FIGURES:
		figure = m
		m = "figures"
	if m != "land":
		land = ""
		main.select("")
	if mode == "away" and m != "away": Game.forget_away()
	mode = m
	sure = false
	incoming = {}
	note = ""
	render()

func _key() -> String:
	var s := Game.s
	var k: String = mode + tab + figure + str([Game.w.known.size(), s.levels.size(), s.projects.values(), s.quests.size(), s.transit.values(), s.policies.values(), s.active, Policies.slots(), s.hotel, s.service, s.hall, s.lab, s.items, Game.w.items.size(), TownHall.visitor(), Specialist.away(), Specialist.ready(), item, hall_page, CityService.job.get("state", ""), CityService.job.get("site", "")])
	if mode == "post": k += post_page + post_city + mail + str([Game.w.post.box.size(), Post.unread(), Game.w.cities.keys().map(func(c): return Post.reports(c).size())])
	return k + (land + str(Economy.stage(land)) + str(Game.guides.has(land)) + str(Game.tourism.line_level(land)) + str([s.desks.size(), s.fast.size()]) if land else "")

func render() -> void:
	key = _key()
	_look_at()
	if sheet: sheet.queue_free()
	var x := UiKit.press(UiKit.label("×", 30, Color.WHITE, UiKit.HEAD), 40, Color.TRANSPARENT, Color.TRANSPARENT, close, 0, 12)
	x.custom_minimum_size.x = 44
	current = PANELS[mode].new()
	current.ui = self
	current.main = main
	var bar := PanelContainer.new()
	var st := UiKit.style(UiKit.RED, 0, 16, 2, UiKit.RED2, 4)
	st.corner_radius_top_left = 15; st.corner_radius_top_right = 15
	bar.add_theme_stylebox_override("panel", st)
	var name := UiKit.label(current.title(), 25, Color.WHITE, UiKit.HEAD)
	bar.add_child(UiKit.row(4, [UiKit.line(name), _arrow("‹", -1), _arrow("›", 1), x] if mode == "land" else [UiKit.wide(name), x]))
	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 3)
	for s in ["top", "bottom"]: body.add_theme_constant_override("margin_" + s, 4)
	body.add_child(current.build())
	UiKit.wide(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE      # room for the bar on short pages too, or everything gets wider there
	scroll.follow_focus = false
	scroll.add_child(body)
	var sb := scroll.get_v_scroll_bar()   # thin, round and clear of the edge of the panel
	var rail := StyleBoxEmpty.new()
	rail.content_margin_left = 3; rail.content_margin_right = 3
	sb.add_theme_stylebox_override("scroll", rail)
	for q in [["grabber", "#d9bd8c"], ["grabber_highlight", "#cfae78"], ["grabber_pressed", "#c29d62"]]: sb.add_theme_stylebox_override(q[0], UiKit.style(Color(q[1]), 3))
	sb.scrolling.connect(func(): sheet_pos = sb.value; sheet_vel = 0.0; sheet_goal = -1.0)
	var now := mode + land + tab + page + dev + figure + (post_page + post_city + mail if mode == "post" else "")      # not hall_page: its tabs scroll along and should not jump away from the finger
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
	var box := UiKit.style(UiKit.PAPER, 20, 4, 4)
	box.border_color = Color.WHITE
	box.set_border_width_all(4)
	box.shadow_color = Color("#43202f3d")
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 5)
	sheet.add_theme_stylebox_override("panel", box)
	var parts := [bar, framed]
	w.sheet_head = null
	var above := current.head()
	if above:
		w.sheet_head = MarginContainer.new()
		for q in [["left", 10], ["right", 10], ["top", 8]]: w.sheet_head.add_theme_constant_override("margin_" + q[0], q[1])
		w.sheet_head.add_child(above)
		parts.insert(1, w.sheet_head)
	sheet.add_child(UiKit.column(0, parts))
	root.add_child(sheet)
	refresh()
	layout.call_deferred()
	if not get_tree().process_frame.is_connected(layout):
		get_tree().process_frame.connect(layout, CONNECT_ONE_SHOT)   # again once wrapped text knows its height

# ---- numbers ----
## The picture for the weather and the time of day.
static func sky_icon() -> String:
	var h := Game.hour()
	return "storm" if Weather.wet() and Weather.storm > 0.5 else "rain" if Weather.wet() else "moon" if h < 6 or h >= 19.5 else "sun"

var rounds := -1
## Five times a second. all = also what hardly ever changes, or is slow to count
func refresh(all := true) -> void:
	_write("coins", Texts.fmt(Game.coins))
	_write("rate", "+" + Texts.fmt(Economy.per_day()) + Game.t("/day"))
	_write("gems", str(Game.gems))
	_write("stars", str(Economy.stars()))
	var row := [w.fps.visible, w.party.visible]      # what stands under the top bar: the rest of that row moves when it changes
	w.fps.visible = show_fps and not title
	var h := Game.hour()
	_write("time", "%d:%d0" % [int(h), int(fmod(h, 1) * 6)])
	w.sun.texture = load("res://icons/%s.svg" % sky_icon())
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
	_write("tourists_l", "%d/%d" % [Game.tourism.in_city(), Game.tourism.city_cap()])
	if w.has("beds_l"): _write("beds_l", "%d/%d" % [Game.tourism.sleepers(), Hotel.beds()] if Hotel.level() else "-")
	if w.facts.visible == main.globe.on: layout()
	for id in tags: _refresh_tag(id)
	for id in hubs: _refresh_hub(id)
	_refresh_service()
	_refresh_hotel()
	_refresh_houses()
	w.party.visible = Game.w.festa > 0 and not main.globe.on
	w.party_t.text = "2x " + Texts.fmt_time(Game.w.festa)
	if row != [w.fps.visible, w.party.visible]: layout.call_deferred()
	for m in dock:
		var on: bool = main.watch.on and not main.globe.on if m == "watch" else main.globe.on if m == "world" else mode == m and not main.globe.on
		if dock[m].get("on") == on: continue
		dock[m].on = on
		dock[m].tag.add_theme_stylebox_override("panel", UiKit.style(UiKit.RED if on else UiKit.NIGHT, 9, 9, 1))
		dock[m].pic.position.y = -5.0 if on else 0.0
	_show_known()
	_refresh_news()
	if all: _refresh_badges()
	if main.globe.on: world.refresh()
	if not sheet: return
	if _key() != key:
		render()
		return
	current.refresh_prices()
	current.refresh()

## How much there is to do on each page of Build. The button in the bar shows the sum.
var build_badges := {}
func _count_build() -> void:
	var hubs_ready := Economy.transit_list().filter(func(t): return Economy.can_improve_transit(t.id))
	if not Discovery.knows("transit"): hubs_ready.clear()
	var falls := hubs_ready.filter(func(t): return t.kind == "falls").size()      # stands among the projects
	build_badges = {
		"sights": Game.sites.filter(func(id): return not Economy.lv(id) and Game.coins >= Game.site(id).unlock).size(),
		"projects": Game.data.city.projects.filter(func(p): return p.id != "bus" and not Economy.has_project(p.id) and Game.coins >= p.cost).size() + int(Hotel.can_improve() and Discovery.knows("hotel")) + int(Specialist.can_improve() and Discovery.knows("lab")) + int(Specialist.ready() or Specialist.idle()) + falls,
		"transit": hubs_ready.size() - falls + int(Economy.can_improve_bus()),
		"hall": int(TownHall.can_improve()) + int(TownHall.visitor() != "") + int(Items.places_left() > 0 and Items.all.keys().any(Items.can_place)) + int(Policies.active().size() < Policies.slots() and Policies.ALL.keys().any(func(id): return Policies.level(id) == 0 and Policies.can_improve(id)))}
	for p in build_badges: if not knows_tab(p): build_badges[p] = 0

func _refresh_badges() -> void:
	_count_build()
	var badges := {
		"staff": int(Gems.can_promote() and Discovery.knows("manager")) + int(Marketing.can_promote() and Discovery.knows("marketing")) + int(Marketing.here() and Marketing.poster() == "") + int(Concierge.can_promote() and Discovery.knows("concierge")) + Concierge.wishes.filter(Concierge.can_grant).size(),
		"projects": build_badges.values().reduce(func(a, b): return a + b, 0),
		"world": Game.cities.keys().filter(func(c): return not Game.w.cities.has(c) and Economy.is_open_city(c) or WorldMenu.waits(c)).size(),
		"festa": int(famous_here()),
		"goals": Goals.open().filter(func(o): return o.done).size(),
		"post": Post.unread()}
	for m in badges: UiKit.count(dock[m].badge, 0 if _locked(m) else badges[m], Discovery.new_at("dock", m))

# ---- step by step: what the player knows so far (game/discovery.gd) ----
func knows_tab(p: String) -> bool: return p == "sights" or Discovery.knows(p)

## Everything is there from the start. What opens later has a lock, and a tap says how many stars it needs.
const OPENS := {"staff": ["manager", "marketing", "concierge"], "world": ["world"], "festa": ["festa"]}      # a button of the bar -> any of these opens it
func _locked(button: String) -> bool: return OPENS.has(button) and not OPENS[button].any(Discovery.knows)

var shown_for := -1
func _show_known() -> void:
	if shown_for == Game.w.known.size(): return
	shown_for = Game.w.known.size()
	UiKit.set_lock(w.fact_i[2], not Discovery.knows("hotel"))
	for id in dock: UiKit.set_lock(dock[id].pic, _locked(id))
	tidy = true
	layout.call_deferred()

## Under the top bar: something new, with one line on what it is good for. It waits until no panel is open; a tap leads there.
## The same place says when something in the city opens that was tapped too early.
const NEWS_TIME := 25.0
const LATER_TIME := 5.0
var news := ""             # what it is about
var news_t := 0.0          # seconds left
var early := false         # it is not known yet
var told := {}             # told since the game was opened
func _make_news() -> void:
	w.news_i = UiKit.icon("festa", 36)
	w.news_l = UiKit.label("", 17, UiKit.BROWN, UiKit.HEAD)
	w.news_t = UiKit.label("", 13, UiKit.BROWN)
	w.news = _part(UiKit.row(9, [w.news_i, UiKit.column(-3, [w.news_l, w.news_t])]), 50, "settings")
	var b: Button = w.news.get_child(1)
	b.pressed.disconnect(_toggle)
	b.pressed.connect(_open_news)
	w.news.add_theme_stylebox_override("panel", UiKit.style(UiKit.GOLD, 18, 12, 4))
	w.news.visible = false

func _tell(id: String, not_yet: bool, name := "") -> void:
	news = id
	early = not_yet
	news_t = LATER_TIME if not_yet else NEWS_TIME
	if not not_yet: told[id] = true
	var q := Discovery.step(id)
	w.news_i.texture = load("res://icons/%s.svg" % ("lock" if not_yet else q.icon))
	w.news_i.modulate = Color(0.45, 0.25, 0.15) if not_yet else Color.WHITE      # a golden lock would not show on gold
	w.news_l.text = (name if name else Game.t(q.name)) if not_yet else Game.t("New: %s") % Game.t(q.name)
	w.news_t.text = Discovery.needs(id) if not_yet else Game.t(q.text)
	layout.call_deferred()

## Five times a second.
func _refresh_news() -> void:
	if news and (news_t <= 0 or not early and not Discovery.is_new(news)): news = ""
	if news == "":
		for id in Discovery.unseen():
			if told.has(id) or not Discovery.step(id).has("name"): continue
			_tell(id, false)
			break
	var on: bool = news != "" and not title and not main.globe.on and not main.flying and bars > 0.01 and (mode == "" or early)
	if on: news_t -= 0.2
	if w.news.visible == on: return
	w.news.visible = on
	layout.call_deferred()

## In the middle under the top bar, below whatever else stands there.
func _place_news(a: Rect2, under: float) -> void:
	w.news.reset_size()
	w.news.position = Vector2(a.position.x + (a.size.x - w.news.size.x) / 2, under)
	for i in 2:
		for n in ["fps", "party", "alarm", "watch", "post"]:
			if n in ["watch", "post"] and w.watch.get_parent() != board or not w[n].visible: continue
			if w.news.get_rect().intersects(w[n].get_rect()): w.news.position.y = w[n].position.y + w[n].size.y + 6

func _open_news() -> void:
	var id := news
	news = ""
	if early or id == "":
		_refresh_news()
		return
	lead_to(id)

## To the place where something of discovery.gd is found: from the news, and from the letter about it.
func lead_to(id: String) -> void:
	Discovery.saw(id)
	match id:
		"interest": _toggle("interest")
		"hotel": open_hotel()
		"service": open_service()
		"hall", "lab": _open_house(id)
		"world":
			sound("tap")
			world.open()
		_:
			sound("tap")
			if id in ["manager", "marketing", "concierge"]: staff = id
			tab = Discovery.step(id).get("tab", tab)
			show_panel(Discovery.step(id).dock)

## The panel that is open now shows these: they are no news any more.
func _look_at() -> void:
	for id in Discovery.unseen().duplicate():
		var q := Discovery.step(id)
		if mode == q.get("tab", "-") or mode == id or mode == "figures" and figure == "interest" and id == "interest" \
			or mode == q.get("dock", "-") and (mode != "projects" or tab == q.tab): Discovery.saw(id)

## Something was tapped that opens later: say when.
func _later(id: String, name := "") -> bool:
	if Discovery.knows(id): return false
	sound("tap")
	_tell(id, true, name)
	_refresh_news()
	return true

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
func sheet_max() -> float: return maxf(0.0, w.body.get_combined_minimum_size().y - w.scroll.size.y)

func _sheet_hold() -> void:
	sheet_drag = false
	sheet_moved = 0.0
	if absf(sheet_vel) > 60: UiKit.blocked_until = Time.get_ticks_msec() + 250   # a touch only stops the glide
	sheet_vel = 0.0
	sheet_goal = -1.0
	sheet_t = Time.get_ticks_msec()

func _sheet_move(d: Vector2, slop: float) -> void:
	sheet_moved += d.y
	if not sheet_drag:
		if absf(sheet_moved) < slop or sheet_max() <= 0: return
		sheet_drag = true
		d.y = sheet_moved - signf(sheet_moved) * slop   # no jump when it starts
	var now := Time.get_ticks_msec()
	sheet_vel = lerpf(sheet_vel, -d.y / maxf(0.008, (now - sheet_t) / 1000.0), 0.4)
	sheet_t = now
	sheet_pos = clampf(sheet_pos - d.y, 0.0, sheet_max())
	UiKit.blocked_until = now + 200
	get_viewport().set_input_as_handled()

func _sheet_free() -> void:
	if sheet_drag:
		UiKit.blocked_until = Time.get_ticks_msec() + 200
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
			sheet_goal = clampf((sheet_goal if sheet_goal >= 0 else sheet_pos) + wheel * 90, 0.0, sheet_max())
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
		if sheet_pos <= 0 or sheet_pos >= sheet_max(): sheet_vel = 0.0
	elif not sheet_drag: return
	sheet_pos = clampf(sheet_pos, 0.0, sheet_max())
	w.scroll.scroll_vertical = roundi(sheet_pos)

## While the settings are open the top bar fades out, and comes back afterwards. The bottom bar always stays, over the globe as well;
## only the title screen and the flight to another city do without it. The eye and the post box under the top bar make way for the panels.
var bars := 1.0
var low_bar := 1.0
var eye := 1.0
func _fade_bars(dt: float) -> void:
	var to := 0.0 if mode == "settings" or title else 1.0
	var to_low := 0.0 if title or main.flying else 1.0
	var apart: bool = w.watch.get_parent() == board
	var to_side := to_low if not apart or mode == "" and not main.globe.on else 0.0
	if bars == to and low_bar == to_low and eye == to_side and w.dock.visible == (low_bar > 0.01) and w.watch.visible == (eye > 0.01): return
	var step := dt * (6 if Game.started else 2)
	bars = move_toward(bars, to, step)
	low_bar = move_toward(low_bar, to_low, step)
	eye = move_toward(eye, to_side, step)
	board_new = 2
	for n in ["top", "party"]: w[n].modulate.a = bars
	w.dock.modulate.a = low_bar
	for q in SIDE: w[q[0]].modulate.a = eye if apart else 1.0
	w.top.visible = bars > 0.01
	w.dock.visible = low_bar > 0.01
	for q in SIDE: w[q[0]].visible = eye > 0.01

func _input(e: InputEvent) -> void:
	if sheet and not world.box: _sheet_input(e)

## Frame rate, counted over half a second of real time.
func _process(_dt: float) -> void:
	if not show_fps: return
	fps_n += 1
	var now := Time.get_ticks_usec() / 1e6
	if fps_t == 0.0: fps_t = now
	if now - fps_t < 0.5: return
	var ms := (now - fps_t) * 1000.0 / fps_n
	w.fps_l.text = "%d FPS · %.1f ms" % [roundi(1000.0 / ms), ms] + ("\n" + Game.t("no graphics card in use") if no_card and OS.has_feature("web") else "") \
		+ ("\n" + Game.t("%d cars, %d reached their goal, %d got stuck\n%d people") % [main.traffic.cars.filter(func(c): return not c.segs.is_empty()).size(), main.traffic.arrived, main.traffic.gave_up, main.people.list.size()] if Game.stress.people or Game.stress.cars else "")
	fps_n = 0
	fps_t = now
