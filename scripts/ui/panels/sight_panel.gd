extends UiPanel
## A single sight: upgrade it, its waiting line and its guide.

func title() -> String: return Texts.site_name(ui.land)

func build() -> Control:
	var s: Dictionary = Game.site(ui.land)
	var st := Economy.stage(ui.land)
	var fact := label(Texts.site_fact(ui.land), 14, SOFT)
	fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not st:
		var price := cash(w, "price", 23, BROWN)
		w.price.text = Texts.fmt(s.unlock)
		w.unlock = press(row(8, [wide(label(Game.t("Open this attraction"), 21, BROWN, HEAD)), price]), 56, GOLD, GOLD2, func(): Economy.unlock(ui.land))
		return column(9, [fact, w.unlock])
	w.lv = label("", 21, INK, HEAD)
	w.bar = ProgressBar.new()
	w.bar.show_percentage = false
	w.bar.custom_minimum_size = Vector2(0, 14)
	w.bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.bar.step = 0.001
	w.bar.max_value = 1
	w.bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	w.bar.add_theme_stylebox_override("fill", style(GOLD, 7, 0, 0, GOLD2, 4))
	w.goal = label("", 14, SOFT)
	w.tour = label("", 18, INK, HEAD)
	var stats := row(6, [])
	var fountain := Economy.is_fountain(ui.land)
	for q in [[Game.t("Per coin" if fountain else "Per tourist"), cash(w, "per", 18)], [Game.t("Coin every" if fountain else "Tour time"), w.tour], [Game.t("Per second"), cash(w, "ps", 18)]]:
		var c := panel(SAND, 11, 9, 4, [column(0, [label(q[0], 13, SOFT), q[1]])])
		c.size_flags_stretch_ratio = 1
		c.custom_minimum_size.x = 100
		stats.add_child(wide(c))
	w.crowd_l = label("", 14, INK)
	w.crowd_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.oh_icon = icon("sun", 22)
	w.oh = label("", 14, SOFT)
	w.next = label("", 21, BROWN, HEAD)
	w.gain = label("", 14, BROWN)
	w.buy = press(row(8, [wide(column(-3, [w.next, w.gain])), cash(w, "cost", 23, BROWN)]), 58, GOLD, GOLD2, func():
		Economy.upgrade(ui.land, ui.buy)
		ui.refresh())
	w.pstars = []
	for i in 5: w.pstars.append(icon("star", 24))
	w.pnext = label("", 14, SOFT)
	var kids := [row(12, [w.lv, wide(w.bar)]), w.goal, row(2, w.pstars + [Control.new(), w.pnext]), stats, row(7, [dark(icon("person", 22)), wide(w.crowd_l)]), row(7, [w.oh_icon, w.oh]), choice([["1", Game.t("x1")], ["10", Game.t("x10")], ["max", Game.t("Max")]], ui.buy, func(v):
		ui.buy = v
		ui.sound("tap")
		ui.render()), w.buy]
	if fountain and not Game.guides.has(ui.land):
		w.potn = label("", 13, SOFT)
		w.collect = press(row(8, [icon("cash", 34), wide(column(-3, [label(Game.t("Collect the coins"), 17, BROWN, HEAD), w.potn])), cash(w, "pot", 20, BROWN)]), 56, GOLD, GOLD2, func(): Economy.collect(ui.land))
		kids.insert(3, w.collect)
	if Economy.has_queue(ui.land):
		var l := Game.tourism.line_level(ui.land)
		w.line_l = paragraph("", 14, INK)
		var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= Tourism.LINE_MAX else price_button("line_c", Economy.line_cost(ui.land), func(): Economy.upgrade_line(ui.land); ui.refresh())
		var pips: Array = []
		for i in Tourism.LINE_MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 7, 3, []))
		kids.append(panel(SAND, 14, 11, 8, [column(3, [row(10, [icon("ticket", 34), middle(column(4, [named(Game.t("Waiting line")), row(3, pips)])), middle(right, false)]), w.line_l])]))
	if Game.guides.has(ui.land):
		kids.append(row(10, [icon("rose" if Economy.sells(ui.land) else "guide", 36), paragraph(Game.t("%s collects the coins for you." if fountain else "%s sells roses in front of the steps. Each rose brings 1 gem." if Economy.sells(ui.land) else "%s leads the tours here. Twice the speed.") % s.guideName, 14, INK)]))
	else:
		w.hire = press(row(8, [icon("rose" if Economy.sells(ui.land) else "guide", 36), wide(column(-3, [label(Game.t("Hire %s") % s.guideName, 15), label(Game.t("Collects the coins for you" if fountain else "Sells roses, 1 gem each" if Economy.sells(ui.land) else "Tours run twice as fast"), 13, SOFT)])), cash(w, "guide", 18)]), 50, Color("#f6dfb4"), Color("#f6dfb4"), func(): Economy.hire(ui.land))
		w.guide.text = Texts.fmt(s.guide)
		kids.append(w.hire)
	return column(8, kids)

func refresh() -> void:
	var lv := Economy.lv(ui.land)
	if not lv:
		w.unlock.disabled = Game.coins < Game.site(ui.land).unlock
		return
	var st := Economy.stage(ui.land)
	var nx := Economy.next_look(lv)
	var from: int = lv / 50 * 50 if lv >= 100 else int(Game.data.stageLevels[st - 1])
	var n := Economy.amount(ui.land, ui.buy)
	var c := Economy.cost(ui.land, n)
	w.lv.text = Game.t("Level %d") % lv
	var stars := Economy.site_stars(ui.land)
	for i in 5: w.pstars[i].modulate = Color.WHITE if i < stars else Color(0.5, 0.4, 0.35, 0.3)
	w.pnext.text = Game.t("  All five stars") if stars >= 5 else Game.t("  Next star at level %d") % Economy.next_star(lv)
	if w.has("collect") and is_instance_valid(w.collect) and Economy.is_fountain(ui.land) and not Game.guides.has(ui.land):
		w.pot.text = Texts.fmt(Economy.pot(ui.land))
		w.potn.text = Game.t("The water is full") if Economy.pot(ui.land) >= Economy.pot_cap(ui.land) * 0.999 else Game.t("Holds up to %s") % Texts.fmt(Economy.pot_cap(ui.land))
		w.collect.disabled = Economy.pot(ui.land) < 1
	w.goal.text = Game.t("x2 income at %d") % nx if lv >= 100 else Game.t("%s at %d, income x%d") % [Texts.stage_name(st), nx, Game.data.stageMult[st]]
	w.bar.value = float(lv - from) / (nx - from)
	var T := Game.tourism
	w.per.text = Texts.fmt(T.price(ui.land))
	w.tour.text = "%ss" % str(Economy.tour_time(ui.land)).trim_suffix(".0")
	w.ps.text = Texts.fmt(T.site_rate(ui.land))
	var visits_n := int(T.stats().visits.get(ui.land, 0))
	if Economy.has_queue(ui.land):
		w.crowd_l.text = Game.t("%d/%d inside · %d waiting · %s visits") % [main.people.shown(ui.land), T.cap_of(ui.land), main.people.waiting(ui.land), Texts.fmt(visits_n)]
	else:
		w.crowd_l.text = Game.t("%d/%d visitors · %s visits") % [main.people.shown(ui.land), T.cap_of(ui.land), Texts.fmt(visits_n)]
	var s: Dictionary = Game.site(ui.land)
	var on := Game.is_open(ui.land)
	w.oh.text = Game.t("Open day and night") if not s.has("hours") else Game.t("Open until %s") % Texts.clock_text(s.hours[1]) if on else Game.t("Closed, opens at %s") % Texts.clock_text(s.hours[0])
	w.oh_icon.texture = load("res://icons/%s.svg" % ("sun" if on else "moon"))
	if w.has("line_l") and is_instance_valid(w.line_l) and Economy.has_queue(ui.land):
		var ll := T.line_level(ui.land)
		var now := "%.1f s" % T.ticket_time(ui.land)
		w.line_l.text = Game.t("A ticket takes %s. Room for %d people.") % [now, T.max_queue(ui.land)] if ll >= Tourism.LINE_MAX else Game.t("A ticket takes %s, then %s. Room for %d people, then %d.") % [now, "%.1f s" % T.ticket_time(ui.land, ll + 1), T.max_queue(ui.land), T.max_queue(ui.land, ll + 1)]
	w.next.text = Game.t("Upgrade +%d") % n
	var dp := T.price(ui.land, lv + n) - T.price(ui.land)
	var dc := T.cap_of(ui.land, lv + n) - T.cap_of(ui.land)
	w.gain.text = Game.t("+%s per tourist") % Texts.fmt(dp) + (Game.t(", +%d capacity") % dc if dc > 0 else "")
	w.cost.text = Texts.fmt(c)
	w.buy.disabled = Game.coins < c
	if not Game.guides.has(ui.land): w.hire.disabled = Game.coins < s.guide
