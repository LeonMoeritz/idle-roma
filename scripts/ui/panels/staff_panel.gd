extends UiPanel
## The people who work for the player, one page for each of them. So far there is the town manager, paid in gems.
## A new one: a line in PAGES and what is on the page in build().

const PAGES := [["manager", "Town manager"]]

func title() -> String: return Game.t("Staff")

func build() -> Control:
	var rows := column(8, [choice(PAGES.map(func(q): return [q[0], Game.t(q[1])]), ui.staff, func(v):
		ui.staff = v
		ui.sound("tap")
		ui.render())])
	match ui.staff:
		"manager": rows.add_child(_manager())
	return rows

func _manager() -> Control:
	var l := Gems.level()
	var most := Gems.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var says := func(what: String, n: int) -> Control: return paragraph(Game.t(what) % [roundi(Gems.rate(n) * 100), Gems.hours(n)])
	var body := column(5, [row(3, pips), paragraph(Game.t("Looks after all your cities while you are away.")), says.call("Now: %d%% of the income, for up to %d hours.", l)])
	if l < most: body.add_child(says.call("Next level: %d%%, for up to %d hours.", l + 1))
	return item("manager", Game.t("Town manager"), body, label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else price_button(str(Gems.COSTS[l]), Gems.COSTS[l], func():
		if Gems.promote():
			ui.sound("up")
			ui.render(), true))
