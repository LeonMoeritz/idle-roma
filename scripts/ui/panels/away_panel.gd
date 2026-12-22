extends UiPanel
## What was earned while the game was closed.

func title() -> String: return Game.t("Welcome back")

func build() -> Control:
	var t := label(Game.t("The ticket booths kept working at a much slower pace while you were away."), 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var c := cash(w, "earned", 30, Color("#7d2f86"))
	w.earned.text = "+" + Texts.fmt(Game.away)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	return column(10, [t, c, press(label(Game.t("Back to %s") % Texts.city_name(), 21, BROWN, HEAD), 56, GOLD, GOLD2, ui.close)])
