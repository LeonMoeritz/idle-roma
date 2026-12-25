class_name WorldMenu extends UiKit
## The menu over the globe (globe.gd): names of the cities, the card of the chosen one, the list of all of them.

var ui: GameUI
var main: Main
var w := {}                # widgets that change, by name
var box: Control           # holds all of it, null while the globe is closed
var pin_tags := {}         # city -> its name on the globe
var dots: Control          # the cities on the globe
var dot_at := {}           # city -> [where on screen, how solid]
var cards := {}            # city -> its line in the list
var card := {}             # the city that was tapped on the globe
var city_list := false     # the list of cities is open

func _style_pin_tag(c: String) -> void:
	if not pin_tags.has(c): return
	var pt: Dictionary = pin_tags[c]
	var sel: bool = c == main.globe.sel
	var open := Economy.is_open_city(c)
	pt.small.visible = sel
	pt.name.add_theme_font_size_override("font_size", 13 if sel else 12)
	var st := style(NIGHT if sel else Color.TRANSPARENT, 10, 9 if sel else 5, 3 if sel else 4)   # only the chosen city has a frame, the others are plain names
	pt.node.add_theme_stylebox_override("panel", st)
	pt.name.add_theme_constant_override("outline_size", 0 if sel else 5)
	pt.name.add_theme_color_override("font_outline_color", Color(0.1, 0.16, 0.28, 0.75))
	pt.alpha = 1.0 if open or sel else 0.85
	if sel: pt.node.move_to_front()

func open() -> void:
	if main.globe.on: return
	ui.close()
	main.open_world()
	ui.labels.visible = false
	city_list = false
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(box)
	ui.root.move_child(box, ui.labels.get_index() + 1)   # under the counters
	w.stars = label("", 21, Color.WHITE, HEAD)
	w.how = panel(NIGHT, 16, 12, 3, [row(5, [icon("star", 24), w.stars])])
	box.add_child(w.how)
	dots = Control.new()
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	box.add_child(dots)
	pin_tags = {}
	cards = {}
	var order: Array = Game.cities.keys()
	order.sort_custom(func(a, b): return Game.meta(a).stars < Game.meta(b).stars)
	var lines := GridContainer.new()
	for s in ["h", "v"]: lines.add_theme_constant_override(s + "_separation", 6)
	for c in order:
		var small := label("", 11, Color("#ffe9c0"))
		var name := label(Texts.city_name(c), 14, Color.WHITE, HEAD)
		for l in [name, small]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tag := panel(NIGHT, 12, 8, 2, [column(-2, [name, small])])
		var tb := Button.new()
		tb.flat = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(pick.bind(c))
		tag.add_child(tb)
		box.add_child(tag)
		pin_tags[c] = {"node": tag, "name": name, "small": small, "side": 0, "alpha": 1.0}
		# its line in the list: a tap turns the globe there, the button flies there at once
		var title_l := label(Texts.city_name(c), 18, INK, HEAD)
		var info := label("", 12, SOFT)
		var go_l := label("", 15, BROWN, HEAD)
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
		line.add_child(row(8, [picture("res://icons/%s_%s_5.png" % [c, Game.meta(c).hero], Vector2(54, 44)), wide(column(-1, [row(6, [title_l, picture(icon_file("cash", c), Vector2(26, 22))]), info])), go]))
		lines.add_child(line)
		cards[c] = {"node": line, "title": title_l, "info": info, "go": go, "go_l": go_l}
	w.lines_grid = lines
	w.list = panel(PAPER, 20, 9, 9, [lines])
	w.list.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(w.list)
	# the one city that was tapped
	card = {"pic": picture("res://icons/rome_colosseum_5.png", Vector2(76, 62)), "title": label("", 21, INK, HEAD), "desc": paragraph("", 13), "info": label("", 13, SOFT), "go_l": label("", 18, BROWN, HEAD), "go_c": cash(w, "wc", 16, BROWN)}
	card.go = press(row(6, [wide(card.go_l), card.go_c]), 46, GOLD, GOLD2, func(): main.travel(main.globe.sel), 14, 14)
	card.node = panel(PAPER, 20, 12, 11, [column(7, [row(10, [card.pic, wide(column(1, [card.title, card.desc, card.info]))]), card.go])])
	card.node.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(card.node)
	w.back_l = label("", 17, Color.WHITE, HEAD)
	w.cities_l = label("", 17, BROWN, HEAD)
	w.back = press(row(7, [icon("temple", 26), w.back_l]), 48, RED, RED2, close, 18, 16)
	w.cities = press(row(7, [icon("globe", 26), w.cities_l]), 48, GOLD, GOLD2, func():
		ui.sound("tap")
		city_list = not city_list
		refresh(), 18, 16)
	for n in ["back", "cities"]: box.add_child(w[n])
	pick(Game.city, false)
	ui.layout()

func close() -> void:
	if not main.globe.on or main.flying: return
	ui.sound("tap")
	main.close_world()
	if box: box.queue_free()
	box = null
	ui.labels.visible = true
	ui.layout()

## Off to another city: only the globe and the plane are to be seen.
func leave() -> void: if box: box.create_tween().tween_property(box, "modulate:a", 0.0, 0.3)

func pick(c: String, tap := true) -> void:
	if main.flying: return
	if tap: ui.sound("tap")
	city_list = false
	main.globe.look(c)
	refresh()

## A tap on the globe itself: the city under the finger, or away with what is open.
func tap(p: Vector2) -> void:
	if main.flying: return
	var c: String = main.globe.city_at(p, 40.0)
	if c != "": pick(c)
	else:
		city_list = false
		main.globe.sel = Game.city
		refresh()

func _city_state(c: String) -> String:
	if not Economy.is_open_city(c): return Game.t("Opens at %d stars. You have %d.") % [Game.meta(c).stars, Economy.stars()]
	var t: String = Game.t("%d of %d stars") % [Economy.stars_in(c), Game.meta(c).order.size() * 5]
	if Game.w.cities.has(c): t += Game.t(",  %s per minute") % Texts.fmt(60.0 * Economy.income_in(c) * (1.0 if c == Game.city else Gems.rate() * (1.0 + Marketing.away(c))))
	if Marketing.city() == c: t += "\n" + Game.t("The marketing manager is here.")
	if Archaeology.dig().get("city", "") == c: t += "\n" + Game.t("The archaeologist is back with a find." if Archaeology.ready() else "The archaeologist digs here.")
	return t

func _city_button(c: String) -> String:
	var need: int = int(Game.meta(c).stars) - Economy.stars()
	return Game.t("You are here") if c == Game.city else Game.t("Travel") if Economy.is_open_city(c) else Game.t("%d more star" if need == 1 else "%d more stars") % need

func refresh() -> void:
	if not box: return
	var all := Economy.stars()
	w.stars.text = "%d %s" % [all, Game.t("star" if all == 1 else "stars")]
	w.back_l.text = Game.t("Back")
	w.cities_l.text = Game.t("Cities")
	for c in cards:
		var q: Dictionary = cards[c]
		q.title.text = Texts.city_name(c)
		q.info.text = _city_state(c) if Economy.is_open_city(c) else Game.t("Opens at %d stars") % Game.meta(c).stars
		q.go_l.text = _city_button(c)
		q.go.disabled = c == Game.city or not Economy.is_open_city(c)
		var been: bool = Game.w.cities.has(c)
		pin_tags[c].name.text = Texts.city_name(c)
		pin_tags[c].small.text = Game.t("You are here") if c == Game.city else (Game.t("+%s bank notes") % Texts.fmt(Economy.waiting_in(c)) if been else Game.t("New city")) if Economy.is_open_city(c) else Game.t("Locked")
		_style_pin_tag(c)
	var on: String = main.globe.sel
	w.list.visible = city_list
	card.node.visible = not city_list and on != Game.city
	card.pic.texture = load("res://icons/%s_%s_5.png" % [on, Game.meta(on).hero])
	card.title.text = Texts.city_name(on)
	card.desc.text = Texts.city_text(on)
	card.info.text = _city_state(on)
	card.go_l.text = _city_button(on)
	card.go.disabled = not Economy.is_open_city(on)
	card.go_c.visible = Economy.is_open_city(on) and Economy.waiting_in(on) >= 1
	w.wc.get_parent().get_child(0).texture = load(icon_file("cash", on))      # the money waiting there is that city's
	w.wc.text = "+" + Texts.fmt(Economy.waiting_in(on))

## Every frame while the globe is open: buttons, card and list in place, and the names over the cities kept apart.
func update() -> void:
	if not box: return
	var s: Vector2 = main.camera.size()
	var a := ui.safe_area()
	var how: Control = w.how
	how.reset_size()
	var wide_screen := s.x > s.y * 1.2
	how.position = Vector2(a.position.x + 10, ui.w.fps.position.y + (ui.w.fps.size.y + 6 if ui.w.fps.visible else 0.0)) if wide_screen else Vector2((s.x - how.size.x) / 2, ui.w.top.position.y + ui.w.top.size.y + 7)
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
	for sheet: Control in [card.node, w.list]:
		if not sheet.visible: continue
		var two: bool = sheet == w.list and s.y < 520 and s.x > 640
		if sheet == w.list: w.lines_grid.columns = 2 if two else 1
		var bw := minf(x1 - x0, 720.0 if two else minf(400.0, s.x * 0.4) if wide_screen else 400.0)
		if wide_screen and not two and not main.flying: main.globe.side = minf(bw / 2, s.x * 0.18)
		sheet.custom_minimum_size.x = bw
		if two: for c in cards: cards[c].node.custom_minimum_size.x = (bw - 24) / 2
		else: for c in cards: cards[c].node.custom_minimum_size.x = 0
		sheet.size = Vector2(bw, 0)
		# on a wide screen it stands beside the globe
		sheet.position = Vector2(x1 - bw if wide_screen else (s.x - bw) / 2, y - 10 - sheet.size.y)
	var hb: float = ui.w.top.position.y + ui.w.top.size.y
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
		var open := Economy.is_open_city(c)
		var r := (7.0 if c == main.globe.sel else 5.0) if open else (6.0 if c == main.globe.sel else 4.0)
		if c == Game.city:
			var u := fmod(main.globe.clock * 0.45, 1.0)
			dots.draw_circle(p, r + 3 + u * 11, Color(1, 0.85, 0.4, 0.45 * (1 - u) * a), true, -1, true)
		dots.draw_circle(p + Vector2(0, 1.5), r + 2.5, Color(0.08, 0.1, 0.2, 0.35 * a), true, -1, true)
		dots.draw_circle(p, r + 2, Color(1, 0.98, 0.93, a * (1.0 if open else 0.75)), true, -1, true)
		dots.draw_circle(p, r, Color(GOLD if open else Color("#7d8aa3"), a), true, -1, true)
