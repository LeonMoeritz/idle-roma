class_name WorldMenu extends UiKit
## The menu over the globe (globe.gd): names of the cities, the card of the chosen one. The button World of the bottom bar closes it again.

var ui: GameUI
var main: Main
var w := {}                # widgets that change, by name
var box: Control           # holds all of it, null while the globe is closed
var pin_tags := {}         # city -> its round sign on the globe, and its name, which only the chosen one shows
var dots: Control          # holds the signs; drawn below them: where the cities really are, and the ring around the one you are in
var dot_at := {}           # city -> [where on screen, how solid, where its sign is]
var card := {}             # the city that was tapped on the globe

const SIGNS := {"kyoto": "inari", "gastein": "therme"}      # the symbol of a city, where it is not that of its main sight
const SMALL := 0.8         # the signs of the cities that are not chosen

static func _sign(c: String) -> Medal: return Medal.new(SIGNS.get(c, Game.meta(c).hero))

## Its colour is what the sights of the city have reached on average: diamond only when every one has all its stars.
static func _show_sign(m: Medal, c: String) -> void:
	m.display(floori(float(Economy.stars_in(c)) / Game.meta(c).order.size()), "" if Economy.is_open_city(c) else "lock")

## Is there something to fetch in this city? The specialist is back, or no more money comes in.
static func waits(c: String) -> bool: return c != Game.city and (Specialist.ready(c) or Economy.box_full(c))

func _style_pin_tag(c: String) -> void:
	if not pin_tags.has(c): return
	var pt: Dictionary = pin_tags[c]
	var sel: bool = c == main.globe.sel
	_show_sign(pt.medal, c)
	pt.mark.visible = waits(c)
	pt.medal.scale = Vector2.ONE * (1.0 if sel else SMALL)
	if sel:
		pt.medal.move_to_front()
		pt.node.move_to_front()

func open() -> void:
	if main.globe.on: return
	Discovery.saw("world")
	ui.close()
	main.open_world()
	ui.labels.visible = false
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(box)
	ui.root.move_child(box, ui.labels.get_index() + 1)   # under the counters
	dots = Control.new()
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	box.add_child(dots)
	pin_tags = {}
	dot_at = {}
	_last_on = ""
	_last_top = -1.0
	for c: String in Game.cities:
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
		var mark := badge(20, 13)
		mark.get_child(0).text = "!"
		mark.position = Vector2(Medal.SIZE - 14, -5)
		face.add_child(mark)
		pin_tags[c] = {"node": tag, "name": name, "small": small, "side": 0, "medal": face, "mark": mark}
	# the one city that was tapped
	card = {"pic": picture("res://icons/rome_colosseum_5.png", Vector2(76, 62)), "title": label("", 21, INK, HEAD), "desc": paragraph("", 13), "info": label("", 13, SOFT), "go_l": label("", 18, BROWN, HEAD), "go_c": cash(w, "wc", 16, BROWN)}
	card.go = press(row(6, [wide(card.go_l), card.go_c]), 46, GOLD, GOLD2, func(): main.travel(main.globe.sel), 14, 14)
	card.node = panel(PAPER, 20, 12, 11, [column(7, [row(10, [card.pic, wide(column(1, [card.title, card.desc, card.info]))]), card.go])])
	card.node.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(card.node)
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
		main.globe.sel = Game.city
		refresh()

func _city_state(c: String) -> String:
	if not Economy.is_open_city(c): return Game.t("Opens at %d stars. You have %d.") % [Game.meta(c).stars, Economy.stars()]
	var t: String = Game.t("%d of %d stars") % [Economy.stars_in(c), Game.meta(c).order.size() * 5]
	if Game.w.cities.has(c): t += Game.t(",  %s per day") % Texts.fmt(Economy.per_day(c) * (1.0 if c == Game.city else Gems.rate() * (1.0 + Marketing.away(c))))
	if Marketing.city() == c: t += "\n" + Game.t("The marketing manager is here.")
	if Economy.box_full(c): t += "\n" + Game.t("Full: %d hours count at most") % Gems.hours()
	if Specialist.away(c): t += "\n" + Game.t(Specialist.info(c).name) + ": " + Game.t("back from the journey!" if Specialist.ready(c) else "on a journey")
	return t

func _city_button(c: String) -> String:
	var need: int = int(Game.meta(c).stars) - Economy.stars()
	return Game.t("You are here") if c == Game.city else Game.t("Travel") if Economy.is_open_city(c) else Game.t("%d more star" if need == 1 else "%d more stars") % need

func _set_text(l: Label, text: String) -> bool:
	if l.text == text:
		return false
	l.text = text
	return true

func refresh() -> void:
	if not box: return
	for c in pin_tags:
		var pt: Dictionary = pin_tags[c]
		var been: bool = Game.w.cities.has(c)
		var changed: bool = _set_text(pt.name, Texts.city_name(c))
		var small_t: String = Game.t("You are here") if c == Game.city else (Game.t("+%s bank notes") % Texts.fmt(Economy.waiting_in(c)) if been else Game.t("New city")) if Economy.is_open_city(c) else Game.t("Locked")
		changed = _set_text(pt.small, small_t) or changed
		if changed:
			pt.dirty = true
		_style_pin_tag(c)
	var on: String = main.globe.sel
	var show_card: bool = on != Game.city
	if card.node.visible != show_card:
		card.node.visible = show_card
	var hero_path: String = "res://icons/%s_%s_5.png" % [on, Game.meta(on).hero]
	if card.get("hero_path", "") != hero_path:
		card.hero_path = hero_path
		card.pic.texture = tex(hero_path)
	_set_text(card.title, Texts.city_name(on))
	_set_text(card.desc, Texts.city_text(on))
	_set_text(card.info, _city_state(on))
	_set_text(card.go_l, _city_button(on))
	var go_off: bool = not Economy.is_open_city(on)
	if card.go.disabled != go_off:
		card.go.disabled = go_off
	var waiting: float = Economy.waiting_in(on)
	var show_wc: bool = Economy.is_open_city(on) and waiting >= 1
	if card.go_c.visible != show_wc:
		card.go_c.visible = show_wc
	var cash_path: String = icon_file("cash", on)      # the money waiting there is that city's
	if card.get("cash_path", "") != cash_path:
		card.cash_path = cash_path
		w.wc.get_parent().get_child(0).texture = tex(cash_path)
	_set_text(w.wc, "+" + Texts.fmt(waiting))

var _last_on := ""
var _last_top := -1.0
var _last_foot := -1.0
var _last_ax0 := -1.0
var _last_ax1 := -1.0

## Every frame while the globe is open: the card in place, and the names over the cities kept apart.
func update() -> void:
	if not box: return
	var s: Vector2 = main.camera.size()
	var a := ui.safe_area()
	var wide_screen := s.x > s.y * 1.2
	var x0 := maxf(12.0, a.position.x + 8)
	var x1 := minf(s.x - 12, a.end.x - 8)
	var dock: Rect2 = ui.w.dock.get_rect()      # the bar of the menus stays: beside its rail, or above the bar
	var foot := dock.position.y - 6
	if ui.desktop():
		x0 = dock.end.x + 14
		foot = minf(s.y - 12, a.end.y - 6)
	main.globe.side = 0.0
	var sheet: Control = card.node
	if sheet.visible:
		var bw := minf(x1 - x0, minf(400.0, s.x * 0.4) if wide_screen else 400.0)
		if wide_screen and not main.flying: main.globe.side = minf(bw / 2, s.x * 0.18)
		if sheet.custom_minimum_size.x != bw:
			sheet.custom_minimum_size.x = bw
			sheet.size = Vector2(bw, 0)
		# on a wide screen it stands beside the globe
		var next_pos := Vector2(x1 - bw if wide_screen else (s.x - bw) / 2, foot - sheet.size.y)
		if sheet.position != next_pos:
			sheet.position = next_pos
	var hb: float = ui.w.top.position.y + ui.w.top.size.y
	main.globe.lift = s.y / 2 - (hb + foot) / 2
	main.globe.band = foot - hb - 12
	# every city has its sign over it; the chosen one also its name beside it, on the first side where nothing is in the way
	var on: String = main.globe.sel
	var prev_at: Dictionary = dot_at
	dot_at = {}
	var top: float = hb + 4
	var moved: bool = prev_at.is_empty()
	for c in pin_tags:
		var p: Array = main.globe.spot(c)
		var solid := smoothstep(Globe.FRONT, Globe.FRONT + 0.15, p[1]) if not main.flying else 0.0
		var vis: bool = solid > 0 and p[0].y > top + 22 and p[0].y < foot - 22
		if pin_tags[c].medal.visible != vis:
			pin_tags[c].medal.visible = vis
			moved = true
		if c != on and pin_tags[c].node.visible:
			pin_tags[c].node.visible = false
		if vis:
			dot_at[c] = [p[0], solid, p[0]]
			if not moved:
				if not prev_at.has(c) or prev_at[c][0].distance_squared_to(p[0]) > 0.01 or absf(prev_at[c][1] - solid) > 0.002:
					moved = true
	if not moved and prev_at.size() != dot_at.size():
		moved = true
	if on != _last_on or top != _last_top or foot != _last_foot or a.position.x != _last_ax0 or a.end.x != _last_ax1:
		_last_on = on
		_last_top = top
		_last_foot = foot
		_last_ax0 = a.position.x
		_last_ax1 = a.end.x
		moved = true
	if moved:
		_spread()
		for c in dot_at:
			pin_tags[c].medal.position = dot_at[c][2] - Vector2.ONE * Medal.SIZE / 2
			pin_tags[c].medal.modulate.a = dot_at[c][1]
	else:
		for c in dot_at:
			dot_at[c][2] = prev_at[c][2]
	if moved or dot_at.has(Game.city):
		dots.queue_redraw()
	if not dot_at.has(on):
		if pin_tags[on].node.visible:
			pin_tags[on].node.visible = false
		return
	var room := Rect2(maxf(6.0, a.position.x), top, minf(s.x - 6.0, a.end.x) - maxf(6.0, a.position.x), foot - 6 - top)
	var tag: Dictionary = pin_tags[on]
	var t: Control = tag.node
	var at: Vector2 = dot_at[on][2]
	if not t.visible:
		t.visible = true
	var alpha: float = dot_at[on][1]
	if t.modulate.a != alpha:
		t.modulate.a = alpha
	if tag.get("dirty", true):
		tag.dirty = false
		t.reset_size()
		moved = true
	if not moved:
		return
	var best := INF
	var was: int = tag.side
	var off := Medal.SIZE / 2 + 4
	var best_pos := t.position
	for k in 4:
		var side := (was + k) % 4       # where it was before comes first, so that it does not jump about
		var delta: Vector2
		match side:
			0: delta = Vector2(off, -t.size.y / 2)
			1: delta = Vector2(-off - t.size.x, -t.size.y / 2)
			2: delta = Vector2(-t.size.x / 2, -off - t.size.y)
			_: delta = Vector2(-t.size.x / 2, off)
		var r := Rect2(at + delta, t.size)
		var bad := r.get_area() - r.intersection(room).get_area()
		for c in dot_at: if c != on: bad += r.intersection(Rect2(dot_at[c][2], Vector2.ZERO).grow(Medal.SIZE * SMALL / 2)).get_area()
		if bad < best - 1.0:
			best = bad
			tag.side = side
			best_pos = r.position
		if best < 1.0: break
	if t.position != best_pos:
		t.position = best_pos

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
