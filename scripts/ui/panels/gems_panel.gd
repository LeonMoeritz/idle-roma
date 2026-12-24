extends UiPanel
## What gems buy: the town manager for all cities, decorations for this one.

func title() -> String: return Game.t("Gems")

func build() -> Control:
	w.have = label("", 26, INK, HEAD)
	var rows := column(8, [
		row(8, [icon("gem", 34), w.have, paragraph(Game.t("They count in every city. Goals bring the most of them."))]),
		row(8, [wide(text_button(Game.t("Goals"), _go.bind("goals"))), wide(text_button(Game.t("Festa"), _go.bind("festa")))]),
		label(Game.t("For all cities"), 19, INK, HEAD), _manager(),
		label(Game.t("Decorations for %s") % Texts.city_name(), 19, INK, HEAD)])
	for q in Gems.DECOR: rows.add_child(_decor(q))
	rows.add_child(paragraph(Game.t("Decorations earn nothing. They are there to be looked at.")))
	return rows

func _go(m: String) -> void:
	ui.sound("tap")
	ui.show_panel(m)

func _buy(n: String, cost: int, action: Callable) -> Button:
	var b := price_button(str(cost), cost, func():
		if action.call():
			ui.sound("up")
			ui.render(), true)
	w[n] = b
	b.set_meta("gems", cost)
	return b

func _manager() -> Control:
	var l := Gems.level()
	var most := Gems.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var says := func(what: String, n: int) -> Control: return paragraph(Game.t(what) % [roundi(Gems.rate(n) * 100), Gems.hours(n)])
	var body := column(5, [row(3, pips), paragraph(Game.t("Looks after your cities while you are away.")), says.call("Now: %d%% of the income, for up to %d hours.", l)])
	if l < most: body.add_child(says.call("Next level: %d%%, for up to %d hours.", l + 1))
	return item("clock", Game.t("Town manager"), body, label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else _buy("manager", Gems.COSTS[l], Gems.promote))

func _decor(q: Dictionary) -> Control:
	if not Gems.has(q.id): return item(q.icon, Game.t(q.name), paragraph(Game.t(q.text)), _buy("d_" + q.id, q.cost, Gems.buy.bind(q.id)))
	return item(q.icon, Game.t(q.name), column(5, [paragraph(Game.t(q.text)), switch(Game.t("On show"), Gems.is_up(q.id), func():
		if Gems.switch(q.id):
			ui.sound("tap")
			ui.render())]), label(Game.t("Bought"), 16, Color("#35a05a"), HEAD))

func refresh() -> void:
	w.have.text = str(Game.gems)
	for n in w: if w[n].has_meta("gems"): w[n].disabled = Game.gems < int(w[n].get_meta("gems"))
