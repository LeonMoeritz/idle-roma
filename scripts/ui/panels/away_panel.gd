extends UiPanel
## What was earned while the game was closed.

func title() -> String: return Game.t("Welcome back")

func build() -> Control:
	var t := label(Game.t("Earned while you were away, at a slower pace."), 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var c := cash(w, "earned", 30, Color("#7d2f86"))
	w.earned.text = "+" + Texts.fmt(Game.away)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var rows := column(10, [t, c, press(label(Game.t("Back to %s") % Texts.city_name(), 21, BROWN, HEAD), 56, GOLD, GOLD2, ui.close)])
	if Discovery.knows("manager") and Gems.level() < Gems.COSTS.size(): rows.add_child(text_button(Game.t("Earn more while you are away"), func():
		ui.sound("tap")
		ui.staff = "manager"
		ui.show_panel("staff")))
	return rows
