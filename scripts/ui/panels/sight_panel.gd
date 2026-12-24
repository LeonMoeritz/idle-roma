extends UiPanel
## A single sight. What can be bought comes first: the next levels, right under the title, so nobody has to scroll for it.
## Then how it is doing, in as few lines as possible, and last its waiting line and its guide.

const GREEN := Color("#2c8a4c")      # better, or done

func title() -> String: return Texts.site_name(ui.land)

func build() -> Control:
	var s: Dictionary = Game.site(ui.land)
	if not Economy.lv(ui.land):
		var price := cash(w, "price", 23, BROWN)
		w.price.text = Texts.fmt(s.unlock)
		w.unlock = press(row(8, [wide(label(Game.t("Open this attraction"), 21, BROWN, HEAD)), price]), 56, GOLD, GOLD2, func(): Economy.unlock(ui.land))
		return column(8, [w.unlock, paragraph(Texts.site_fact(ui.land), 14)])
	var fountain := Economy.is_fountain(ui.land)
	var kids := [_head(), _upgrade()]
	if fountain and not Game.guides.has(ui.land): kids.append(_collect())
	kids += [_goal(), _numbers(fountain)]
	if Economy.has_queue(ui.land):
		kids.append(_line())
		kids.append(_desk())
		if Economy.can_fast(ui.land): kids.append(_fast())
	kids.append(_guide(s, fountain))
	return column(7, kids)

## Level and how many levels to buy at once.
func _head() -> Control:
	w.lv = label("", 20, INK, HEAD)
	return row(8, [wide(w.lv), steps_choice()])

func _upgrade() -> Control:
	w.next = label("", 21, BROWN, HEAD)
	w.gain = label("", 14, BROWN)
	w.buy = press(row(8, [wide(column(-3, [w.next, w.gain])), cash(w, "cost", 23, BROWN)]), 58, GOLD, GOLD2, func():
		Economy.upgrade(ui.land, ui.buy)
		ui.refresh())
	return w.buy

func _collect() -> Control:
	w.potn = label("", 13, SOFT)
	w.collect = press(row(8, [icon("coin", 30), wide(column(-3, [label(Game.t("Collect the coins"), 17, BROWN, HEAD), w.potn])), cash(w, "pot", 20, BROWN)]), 52, GOLD, GOLD2, func(): Economy.collect(ui.land))
	return w.collect

## The way to the next star, without words: the stars it has, the bar, the next star with its level in it, those after it,
## and what it brings: the new look and how many times the income.
func _goal() -> Control:
	w.road = middle(row(4, []))
	w.prize = middle(row(0, []), false)
	w.goal = row(8, [w.road, w.prize])
	return w.goal

## Only when there is something new to reach.
func _show_goal(lv: int, next: int) -> void:
	w.next_goal = next
	for box: Container in [w.road, w.prize]:
		for k in box.get_children():
			box.remove_child(k)
			k.queue_free()
	var stars := Economy.stars_of(lv)
	var star := next in Economy.STAR_LEVELS
	var won: Array = []
	for i in stars: won.append(icon("star", 16))
	if won: w.road.add_child(row(0, won))
	w.bar = ProgressBar.new()
	w.bar.show_percentage = false
	w.bar.custom_minimum_size = Vector2(0, 14)
	w.bar.step = 0.001
	w.bar.max_value = 1
	w.bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	w.bar.add_theme_stylebox_override("fill", style(GOLD, 7, 0, 0, GOLD2, 3))
	w.road.add_child(middle(row(-13 if star else 4, [middle(w.bar), _mark(next, star)])))   # the star sits on the end of the bar
	var later: Array = []
	for i in 5 - stars - int(star): later.append(_faint(icon("star", 16)))
	if later: w.road.add_child(row(0, later))
	var times := middle(panel(Color("#ffe39a"), 9, 6, 0, [row(3, [icon("cash", 18), label("x%d" % (2 if lv >= 100 else int(Game.data.stageMult[Economy.stage_of(lv)])), 16, BROWN, HEAD)])]), false)
	if Economy.stage_of(next) > Economy.stage_of(lv):
		w.prize.add_child(picture("res://icons/%s_%s_%d.png" % [Game.city, ui.land, Economy.stage_of(next)], Vector2(58, 46)))
	w.prize.add_child(times)

## The level to reach: in a big star, or in a plain badge where only the income grows.
func _mark(level: int, star: bool) -> Control:
	var l := label(str(level), 17 if star else 15, Color.WHITE if star else BROWN, HEAD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not star: return middle(panel(Color("#ffe39a"), 11, 8, 2, [l]), false)
	var pic := icon("star", 56)
	l.add_theme_color_override("font_outline_color", BROWN)
	l.add_theme_constant_override("outline_size", 7)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = 4
	pic.add_child(l)
	return pic

func _faint(t: TextureRect) -> TextureRect:
	t.modulate = Color(0.5, 0.4, 0.35, 0.3)
	return t

## Money, visitors and opening hours in one box.
func _numbers(fountain: bool) -> Control:
	w.tour = label("", 17, INK, HEAD)
	var stats := GridContainer.new()
	stats.columns = 3
	stats.add_theme_constant_override("h_separation", 6)
	stats.add_theme_constant_override("v_separation", 4)
	# the second row is measured, not worked out: how long people really stay, and how many really get in
	w.visit = label("", 17, INK, HEAD)
	var cells := [[Game.t("Per coin" if fountain else "Per tourist"), cash(w, "per", 17)], [Game.t("Tourists/min" if fountain else "Tour time"), w.tour], [Game.t("Per second"), cash(w, "ps", 17)], [Game.t("Average visit"), w.visit]]
	if not fountain:      # a fountain has its visitors per minute in the row above
		w.let_in = label("", 17, INK, HEAD)
		cells.append([Game.t("Let in/min" if Economy.has_queue(ui.land) else "Tourists/min"), w.let_in])
	for q in cells: stats.add_child(wide(column(-3, [label(q[0], 12, SOFT), q[1]])))
	w.crowd_l = line(label("", 13))
	w.oh_icon = icon("sun", 18)
	w.oh = label("", 13, SOFT)
	return panel(SAND, 14, 11, 6, [column(4, [stats, row(5, [dark(icon("person", 18)), w.crowd_l, w.oh_icon, w.oh])])])

## The waiting line without words: seconds for a ticket and room for how many, each as it is and, in green, after the next step.
func _line() -> Control:
	var l := Game.tourism.line_level(ui.land)
	var right: Control = label(Game.t("Max"), 16, GREEN, HEAD) if l >= Tourism.LINE_MAX else price_button("line_c", Economy.line_cost(ui.land), func(): Economy.upgrade_line(ui.land); ui.refresh())
	var pips: Array = []
	for i in Tourism.LINE_MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 5, 3, []))
	var name := _flow(8, [label(Game.t("Waiting line"), 16, INK, HEAD), middle(row(3, pips), false)])
	var numbers := _flow(10, [_step("clock", "ticket", l), _step("person", "room", l)])
	return panel(SAND, 14, 11, 6, [row(9, [icon("ticket", 28), middle(column(3, [name, numbers])), middle(right, false)])])

## A picture, the number now, and an arrow to the next one while there is a next one.
func _step(pic: String, n: String, level: int) -> Control:
	w[n] = label("", 15, INK, HEAD)
	var kids: Array = [dark(icon(pic, 16)), w[n]]
	if level < Tourism.LINE_MAX:
		var arrow := Control.new()      # drawn, for the fonts have no arrow
		arrow.custom_minimum_size = Vector2(7, 10)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.draw.connect(func(): arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(7, 5), Vector2(0, 10)]), SOFT))
		w[n + "_next"] = label("", 15, GREEN, HEAD)
		kids += [middle(arrow, false), w[n + "_next"]]
	return row(3, kids)

## A row that goes on below where a phone is too narrow for it.
func _flow(gap: int, kids: Array) -> Container:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", 1)
	return fill(f, kids)

## The second desk, once the line is long enough for it.
func _desk() -> Control:
	var has := Economy.has_desk(ui.land)
	var ready := Game.tourism.line_level(ui.land) >= Economy.DESK_FROM
	var right: Control = label(Game.t("Open"), 16, GREEN, HEAD) if has else price_button("desk_c", Economy.desk_cost(ui.land), func(): Economy.second_desk(ui.land)) if ready else icon("lock", 26)
	return _extra("ticket", "Second ticket desk", Game.t("Serves two at a time.") if has or ready else Game.t("From level %d of the waiting line on.") % Economy.DESK_FROM, right)

## The fast lane, paid with hearts.
func _fast() -> Control:
	var right: Control = label(Game.t("Open"), 16, GREEN, HEAD)
	if not Economy.has_fast(ui.land):
		right = press(row(5, [icon("heart", 24), label(str(Economy.fast_cost()), 16, BROWN, HEAD)]), 42, GOLD, GOLD2, func(): Economy.fast_lane(ui.land), 13, 10)
		right.custom_minimum_size.x = 104
		w.fast = right
	return _extra("heart", "Fast lane", Game.t("Some guests pay half as much again and walk past the line."), right)

func _extra(pic: String, name: String, text: String, right: Control) -> Control:
	return panel(SAND, 14, 11, 6, [row(9, [icon(pic, 28), middle(column(0, [label(Game.t(name), 16, INK, HEAD), paragraph(text)])), middle(right, false)])])

func _guide(s: Dictionary, fountain: bool) -> Control:
	var seller := Economy.sells(ui.land)
	var pic := icon("rose" if seller else "guide", 30)
	if Game.guides.has(ui.land):
		return row(9, [pic, paragraph(Game.t("%s collects the coins for you." if fountain else "%s sells roses in front of the steps. Each rose brings 1 gem." if seller else "%s leads the tours here. Twice the speed.") % s.guideName)])
	w.hire = press(row(9, [pic, wide(column(-3, [line(label(Game.t("Hire %s") % s.guideName, 15, BROWN)), line(label(Game.t("Collects the coins for you" if fountain else "Sells roses, 1 gem each" if seller else "Tours run twice as fast"), 12, BROWN))])), cash(w, "guide", 17, BROWN)]), 50, GOLD, GOLD2, func(): Economy.hire(ui.land), 14, 11)
	w.guide.text = Texts.fmt(s.guide)
	return w.hire

func refresh() -> void:
	var lv := Economy.lv(ui.land)
	var s: Dictionary = Game.site(ui.land)
	if not lv:
		w.unlock.disabled = Game.coins < s.unlock
		return
	var T := Game.tourism
	var st := Economy.stage(ui.land)
	var nx := Economy.next_look(lv)
	var from: int = lv / 50 * 50 if lv >= 100 else int(Game.data.stageLevels[st - 1])
	w.lv.text = Game.t("Level %d") % lv
	if w.get("next_goal", 0) != nx: _show_goal(lv, nx)
	w.bar.value = float(lv - from) / (nx - from)
	# upgrade
	var n := Economy.amount(ui.land, ui.buy)
	var c := Economy.cost(ui.land, n)
	var dp := (T.price(ui.land, lv + n) - T.price(ui.land)) * T.spend(ui.land)
	var dc := T.cap_of(ui.land, lv + n) - T.cap_of(ui.land)
	w.next.text = Game.t("Upgrade +%d") % n
	w.gain.text = Game.t("+%s per tourist") % Texts.fmt(dp) + (Game.t(", +%d capacity") % dc if dc > 0 else "")
	w.cost.text = Texts.fmt(c)
	w.buy.disabled = Game.coins < c
	if w.has("collect"):
		var full := Economy.pot(ui.land) >= Economy.pot_cap(ui.land) * 0.999
		w.pot.text = Texts.fmt(Economy.pot(ui.land))
		w.potn.text = Game.t("The water is full") if full else Game.t("Holds up to %s") % Texts.fmt(Economy.pot_cap(ui.land))
		w.collect.disabled = Economy.pot(ui.land) < 1
	# how it is doing
	w.per.text = Texts.fmt(T.price(ui.land) * T.spend(ui.land))
	w.tour.text = str(T.visitors_per_minute(ui.land)) if Economy.is_fountain(ui.land) else "%ss" % str(Economy.tour_time(ui.land)).trim_suffix(".0")
	w.ps.text = Texts.fmt(T.site_rate(ui.land))
	w.visit.text = "%ds" % roundi(T.avg_visit(ui.land))
	if w.has("let_in"): w.let_in.text = str(T.let_in_per_minute(ui.land) if Economy.has_queue(ui.land) else T.visitors_per_minute(ui.land))
	var inside: int = main.people.shown(ui.land)
	if Economy.has_queue(ui.land): w.crowd_l.text = Game.t("%d/%d inside · %d waiting") % [inside, T.cap_of(ui.land), main.people.waiting(ui.land)]
	else: w.crowd_l.text = Game.t("%d/%d visitors") % [inside, T.cap_of(ui.land)]
	var on := Game.is_open(ui.land)
	w.oh.text = Game.t("always open") if not s.has("hours") else Game.t("open until %s") % Texts.clock_text(s.hours[1]) if on else Game.t("opens at %s") % Texts.clock_text(s.hours[0])
	w.oh_icon.texture = load("res://icons/%s.svg" % ("sun" if on else "moon"))
	if w.has("ticket"):
		var l := T.line_level(ui.land)
		w.ticket.text = "%.1f" % T.ticket_time(ui.land) + ("" if w.has("ticket_next") else "s")
		w.room.text = str(T.max_queue(ui.land))
		if w.has("ticket_next"):
			w.ticket_next.text = "%.1fs" % T.ticket_time(ui.land, l + 1)
			w.room_next.text = str(T.max_queue(ui.land, l + 1))
	if w.has("fast"): w.fast.disabled = Happiness.hearts() < Economy.fast_cost()
	if w.has("hire"): w.hire.disabled = Game.coins < s.guide
