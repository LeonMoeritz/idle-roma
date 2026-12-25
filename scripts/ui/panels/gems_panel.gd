extends UiPanel
## Where gems come from, and everything they buy.

func title() -> String: return Game.t("Gems")

func build() -> Control:
	w.have = label("", 26, INK, HEAD)
	return column(8, [row(8, [icon("gem", 34), w.have, paragraph(Game.t("They count in every city."))]),
		link(Game.t("Earn some with goals"), _go.bind("goals")),
		label(Game.t("What gems are good for"), 19, INK, HEAD),
		link(Game.t("Decorations"), func():
			ui.tab = "decor"
			_go("projects")),
		link(Game.t("Town manager"), func():
			ui.staff = "manager"
			_go("staff")),
		link(Game.t("Marketing manager"), func():
			ui.staff = "marketing"
			_go("staff")),
		link(Game.t("Concierge"), func():
			ui.staff = "concierge"
			_go("staff")),
		link(Game.t("Special people"), func():
			ui.hall_page = "items"
			_go("hall")),
		link(Game.t("Festa"), _go.bind("festa"))])

func _go(m: String) -> void:
	ui.sound("tap")
	ui.show_panel(m)

func refresh() -> void: w.have.text = str(Game.gems)
