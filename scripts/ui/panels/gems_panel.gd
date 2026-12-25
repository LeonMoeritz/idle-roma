extends UiPanel
## Where gems come from, and everything they buy.

func title() -> String: return Game.t("Gems")

func build() -> Control:
	w.have = label("", 26, INK, HEAD)
	var rows := column(8, [row(8, [icon("gem", 34), w.have, paragraph(Game.t("They count in every city."))]),
		link(Game.t("Earn some with goals"), _go.bind("goals"))])
	var uses := {
		"decor": ["Decorations", func():
			ui.tab = "decor"
			_go("projects")],
		"manager": ["Town manager", _staff.bind("manager")],
		"marketing": ["Marketing manager", _staff.bind("marketing")],
		"concierge": ["Concierge", _staff.bind("concierge")],
		"hall": ["Special people", func():
			ui.hall_page = "items"
			_go("hall")],
		"festa": ["Festa", _go.bind("festa")]}
	var known := uses.keys().filter(Discovery.knows)
	if known: rows.add_child(label(Game.t("What gems are good for"), 19, INK, HEAD))
	else: rows.add_child(paragraph(Game.t("Win your first star to find out what gems are good for."), 14))
	for id in known: rows.add_child(link(Game.t(uses[id][0]), uses[id][1]))
	return rows

func _staff(who: String) -> void:
	ui.staff = who
	_go("staff")

func _go(m: String) -> void:
	ui.sound("tap")
	ui.show_panel(m)

func refresh() -> void: w.have.text = str(Game.gems)
