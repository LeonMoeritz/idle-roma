extends UiPanel
## A single sight. What can be bought comes first: the next levels, right under the title, so nobody has to scroll for it.
## Then how it is doing, in as few lines as possible, and last its waiting line and its guide.

func title() -> String: return Game.site_name(ui.land)

func build() -> Control:
	var s: Dictionary = Game.site(ui.land)
	if not Game.lv(ui.land):
		var price := cash(w, "price", 23, BROWN)
		w.price.text = Game.fmt(s.unlock)
		w.unlock = press(row(8, [wide(label(Game.t("Open this attraction"), 21, BROWN, HEAD)), price]), 56, GOLD, GOLD2, func(): Game.unlock(ui.land))
		return column(8, [w.unlock, paragraph(Game.site_fact(ui.land), 14)])
	var fountain := Game.is_fountain(ui.land)
	var kids := [_head(), _upgrade()]
	if fountain and not Game.guides.has(ui.land): kids.append(_collect())
	kids += [_goal(), _numbers(fountain)]
	if Game.has_queue(ui.land): kids.append(_line())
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
		Game.upgrade(ui.land, ui.buy)
		ui.refresh())
	return w.buy

func _collect() -> Control:
	w.potn = label("", 13, SOFT)
	w.collect = press(row(8, [icon("cash", 30), wide(column(-3, [label(Game.t("Collect the coins"), 17, BROWN, HEAD), w.potn])), cash(w, "pot", 20, BROWN)]), 52, GOLD, GOLD2, func(): Game.collect(ui.land))
	return w.collect

## The way to the next star, and those it has.
func _goal() -> Control:
	w.bar = ProgressBar.new()
	w.bar.show_percentage = false
	w.bar.custom_minimum_size = Vector2(0, 10)
	w.bar.step = 0.001
	w.bar.max_value = 1
	w.bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
	w.bar.add_theme_stylebox_override("fill", style(GOLD, 5, 0, 0, GOLD2, 3))
	w.goal = line(label("", 13, SOFT))
	w.pstars = []
	for i in 5: w.pstars.append(icon("star", 17))
	return column(2, [w.bar, row(8, [w.goal, row(1, w.pstars)])])

## Money, visitors and opening hours in one box.
func _numbers(fountain: bool) -> Control:
	w.tour = label("", 17, INK, HEAD)
	var stats := row(6, [])
	for q in [[Game.t("Per coin" if fountain else "Per tourist"), cash(w, "per", 17)], [Game.t("Coin every" if fountain else "Tour time"), w.tour], [Game.t("Per second"), cash(w, "ps", 17)]]:
		stats.add_child(wide(column(-3, [label(q[0], 12, SOFT), q[1]])))
	w.crowd_l = line(label("", 13))
	w.oh_icon = icon("sun", 18)
	w.oh = label("", 13, SOFT)
	return panel(SAND, 14, 11, 6, [column(4, [stats, row(5, [dark(icon("person", 18)), w.crowd_l, w.oh_icon, w.oh])])])

func _line() -> Control:
	var l := Game.tourism.line_level(ui.land)
	w.line_l = paragraph("")
	w.line_l.add_theme_constant_override("line_spacing", -4)
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= Tourism.LINE_MAX else price_button("line_c", Game.line_cost(ui.land), func(): Game.upgrade_line(ui.land); ui.refresh())
	var pips: Array = []
	for i in Tourism.LINE_MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 5, 3, []))
	return panel(SAND, 14, 11, 6, [row(9, [icon("ticket", 28), middle(column(2, [label(Game.t("Waiting line"), 16, INK, HEAD), row(3, pips), w.line_l])), middle(right, false)])])

func _guide(s: Dictionary, fountain: bool) -> Control:
	var seller := Game.sells(ui.land)
	var pic := icon("rose" if seller else "guide", 30)
	if Game.guides.has(ui.land):
		return row(9, [pic, paragraph(Game.t("%s collects the coins for you." if fountain else "%s sells roses in front of the steps. Each rose brings 1 gem." if seller else "%s leads the tours here. Twice the speed.") % s.guideName)])
	w.hire = press(row(9, [pic, wide(column(-3, [line(label(Game.t("Hire %s") % s.guideName, 15)), line(label(Game.t("Collects the coins for you" if fountain else "Sells roses, 1 gem each" if seller else "Tours run twice as fast"), 12, SOFT))])), cash(w, "guide", 17)]), 46, Color("#f6dfb4"), Color("#f6dfb4"), func(): Game.hire(ui.land), 14, 11)
	w.guide.text = Game.fmt(s.guide)
	return w.hire

func refresh() -> void:
	var lv := Game.lv(ui.land)
	var s: Dictionary = Game.site(ui.land)
	if not lv:
		w.unlock.disabled = Game.coins < s.unlock
		return
	var T := Game.tourism
	var st := Game.stage(ui.land)
	var nx := Game.next_look(lv)
	var from: int = lv / 50 * 50 if lv >= 100 else int(Game.data.stageLevels[st - 1])
	var stars := Game.site_stars(ui.land)
	w.lv.text = Game.t("Level %d") % lv
	for i in 5: w.pstars[i].modulate = Color.WHITE if i < stars else Color(0.5, 0.4, 0.35, 0.3)
	w.bar.value = float(lv - from) / (nx - from)
	w.goal.text = Game.t("Level %d: new star, income x%d" if nx in Game.STAR_LEVELS else "Level %d: income x%d") % [nx, 2 if lv >= 100 else int(Game.data.stageMult[st])]
	# upgrade
	var n := Game.amount(ui.land, ui.buy)
	var c := Game.cost(ui.land, n)
	var dp := T.price(ui.land, lv + n) - T.price(ui.land)
	var dc := T.cap_of(ui.land, lv + n) - T.cap_of(ui.land)
	w.next.text = Game.t("Upgrade +%d") % n
	w.gain.text = Game.t("+%s per tourist") % Game.fmt(dp) + (Game.t(", +%d capacity") % dc if dc > 0 else "")
	w.cost.text = Game.fmt(c)
	w.buy.disabled = Game.coins < c
	if w.has("collect"):
		var full := Game.pot(ui.land) >= Game.pot_cap(ui.land) * 0.999
		w.pot.text = Game.fmt(Game.pot(ui.land))
		w.potn.text = Game.t("The water is full") if full else Game.t("Holds up to %s") % Game.fmt(Game.pot_cap(ui.land))
		w.collect.disabled = Game.pot(ui.land) < 1
	# how it is doing
	w.per.text = Game.fmt(T.price(ui.land))
	w.tour.text = "%ss" % str(Game.tour_time(ui.land)).trim_suffix(".0")
	w.ps.text = Game.fmt(T.site_rate(ui.land))
	var inside: int = main.people.shown(ui.land)
	if Game.has_queue(ui.land): w.crowd_l.text = Game.t("%d/%d inside · %d waiting") % [inside, T.cap_of(ui.land), main.people.waiting(ui.land)]
	else: w.crowd_l.text = Game.t("%d/%d visitors") % [inside, T.cap_of(ui.land)]
	var on := Game.is_open(ui.land)
	w.oh.text = Game.t("always open") if not s.has("hours") else Game.t("open until %s") % Game.clock_text(s.hours[1]) if on else Game.t("opens at %s") % Game.clock_text(s.hours[0])
	w.oh_icon.texture = load("res://icons/%s.svg" % ("sun" if on else "moon"))
	if w.has("line_l"):
		var l := T.line_level(ui.land)
		var now := "%.1f" % T.ticket_time(ui.land)
		w.line_l.text = Game.t("Ticket %s s, room for %d") % [now, T.max_queue(ui.land)] if l >= Tourism.LINE_MAX else Game.t("Ticket %s → %s s\nRoom %d → %d") % [now, "%.1f" % T.ticket_time(ui.land, l + 1), T.max_queue(ui.land), T.max_queue(ui.land, l + 1)]
	if w.has("hire"): w.hire.disabled = Game.coins < s.guide
