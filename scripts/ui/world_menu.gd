class_name WorldMenu extends UiKit
## The menu over the globe (globe.gd): names of the cities, the card of the chosen one, the list of all of them.

var ui: GameUI
var main: Main
var w := {}                # widgets that change, by name
var box: Control           # holds all of it, null while the globe is closed
var pin_tags := {}         # city -> its round sign on the globe, and its name, which only the chosen one shows
var dots: Control          # holds the signs; drawn below them: where the cities really are, and the ring around the one you are in
var dot_at := {}           # city -> [where on screen, how solid, where its sign is]
var cards := {}            # city -> its line in the list
var card := {}             # the city that was tapped on the globe
var city_list := false     # the list of cities is open

const SIGNS := {"kyoto": "inari", "gastein": "therme"}      # the symbol of a city, where it is not that of its main sight
const SMALL := 0.8         # the signs of the cities that are not chosen

static func _sign(c: String) -> Medal: return Medal.new(SIGNS.get(c, Game.meta(c).hero))

## Its colour is what the sights of the city have reached on average: diamond only when every one has all its stars.
static func _show_sign(m: Medal, c: String) -> void:
	m.display(floori(float(Economy.stars_in(c)) / Game.meta(c).order.size()), "" if Economy.is_open_city(c) else "lock")

func _style_pin_tag(c: String) -> void:
	if not pin_tags.has(c): return
	var pt: Dictionary = pin_tags[c]
	var sel: bool = c == main.globe.sel
	_show_sign(pt.medal, c)
	pt.medal.scale = Vector2.ONE * (1.0 if sel else SMALL)
	if sel:
		pt.medal.move_to_front()
		pt.node.move_to_front()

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
		dots.add_child(tag)
		var face := _sign(c)
		face.pivot_offset = Vector2.ONE * Medal.SIZE / 2
		dots.add_child(face)
		pin_tags[c] = {"node": tag, "name": name, "small": small, "side": 0, "medal": face}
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
		var pic := _sign(c)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(row(8, [pic, wide(column(-1, [row(6, [title_l, picture(icon_file("cash", c), Vector2(26, 22))]), info])), go]))
		lines.add_child(line)
		cards[c] = {"node": line, "title": title_l, "info": info, "go": go, "go_l": go_l, "medal": pic}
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
	var c := ""
	var reach := 34.0
	for k in dot_at:
		if dot_at[k][2].distance_to(p) < reach:
			reach = dot_at[k][2].distance_to(p)
			c = k
	if c != "": pick(c)
	else:
		city_list = false
		main.globe.sel = Game.city
		refresh()

func _city_state(c: String) -> String:
	if not Economy.is_open_city(c): return Game.t("Opens at %d stars. You have %d.") % [Game.meta(c).stars, Economy.stars()]
	var t: String = Game.t("%d of %d stars") % [Economy.stars_in(c), Game.meta(c).order.size() * 5]
	if Game.w.cities.has(c): t += Game.t(",  %s per day") % Texts.fmt(Economy.per_day(c) * (1.0 if c == Game.city else Gems.rate() * (1.0 + Marketing.away(c))))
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
		_show_sign(q.medal, c)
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
	var dock: Rect2 = ui.w.dock.get_rect()      # the bar of the menus stays: beside its rail, and above the bar if there is no room beside it
	if ui.desktop(): x0 = dock.end.x + 14
	elif x0 + w.back.size.x + 6 > dock.position.x or x1 - w.cities.size.x - 6 < dock.end.x:
		foot = dock.position.y - 6
		y = foot - w.back.size.y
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
	# every city has its sign over it; the chosen one also its name beside it, on the first side where nothing is in the way
	dot_at = {}
	var top: float = (hb if wide_screen else how.position.y + how.size.y) + 4
	for c in pin_tags:
		var p: Array = main.globe.spot(c)
		var solid := smoothstep(Globe.FRONT, Globe.FRONT + 0.15, p[1]) if not city_list and not main.flying else 0.0
		pin_tags[c].medal.visible = solid > 0 and p[0].y > top + 22 and p[0].y < y - 22
		pin_tags[c].node.visible = false
		if pin_tags[c].medal.visible: dot_at[c] = [p[0], solid, p[0]]
	_spread()
	for c in dot_at:
		pin_tags[c].medal.position = dot_at[c][2] - Vector2.ONE * Medal.SIZE / 2
		pin_tags[c].medal.modulate.a = dot_at[c][1]
	dots.queue_redraw()
	var on: String = main.globe.sel
	if not dot_at.has(on): return
	var room := Rect2(maxf(6.0, a.position.x), top, minf(s.x - 6.0, a.end.x) - maxf(6.0, a.position.x), y - 6 - top)
	var tag: Dictionary = pin_tags[on]
	var t: Control = tag.node
	var at: Vector2 = dot_at[on][2]
	t.visible = true
	t.modulate.a = dot_at[on][1]
	t.reset_size()
	var best := INF
	var was: int = tag.side
	var off := Medal.SIZE / 2 + 4
	for k in 4:
		var side := (was + k) % 4       # where it was before comes first, so that it does not jump about
		var r := Rect2(at + [Vector2(off, -t.size.y / 2), Vector2(-off - t.size.x, -t.size.y / 2), Vector2(-t.size.x / 2, -off - t.size.y), Vector2(-t.size.x / 2, off)][side], t.size)
		var bad := r.get_area() - r.intersection(room).get_area()
		for c in dot_at: if c != on: bad += r.intersection(Rect2(dot_at[c][2], Vector2.ZERO).grow(Medal.SIZE * SMALL / 2)).get_area()
		if bad < best - 1.0:
			best = bad
			tag.side = side
			t.position = r.position
		if best < 1.0: break

func _radius(c: String) -> float: return Medal.SIZE / 2 * (1.0 if c == main.globe.sel else SMALL)

## The cities of Europe lie so close together that their signs would cover each other: they push each other away until they do not.
func _spread() -> void:
	var list: Array = dot_at.keys()
	for n in 24:
		var calm := true
		for i in list.size():
			for j in i:
				var way: Vector2 = dot_at[list[i]][2] - dot_at[list[j]][2]
				var miss := _radius(list[i]) + _radius(list[j]) + 3 - way.length()
				if miss <= 0.1: continue
				calm = false
				way = way.normalized() * miss / 2 if way.length() > 0.01 else Vector2(miss / 2, 0)
				dot_at[list[i]][2] += way
				dot_at[list[j]][2] -= way
		if calm: return

## Where a sign had to move away, a line leads to its city. A slow ring: where you are.
func _draw_dots() -> void:
	for c in dot_at:
		var p: Vector2 = dot_at[c][0]
		var a: float = dot_at[c][1]
		var at: Vector2 = dot_at[c][2]
		if c == Game.city:
			var u := fmod(main.globe.clock * 0.45, 1.0)
			dots.draw_circle(at, _radius(c) + u * 13, Color(1, 0.85, 0.4, 0.55 * (1 - u) * a), true, -1, true)
		if at.distance_to(p) < 3: continue
		dots.draw_line(p, at, Color(1, 0.98, 0.93, a), 2.0, true)
		dots.draw_circle(p, 3.5, Color(1, 0.98, 0.93, a), true, -1, true)
