extends UiPanel
## What was earned while the game was closed.

func title() -> String: return Game.t("Welcome back")

func build() -> Control:
	var t := label(Game.t("Earned while you were away, at a slower pace."), 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var c := cash(w, "earned", 30, Color("#7d2f86"))
	w.earned.text = "+" + Texts.fmt(Game.away)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var most := Gems.hours() * 3600.0
	var full := Game.away_for > most
	var time := row(6, [dark(icon("clock", 20)), label(Texts.fmt_time(Game.away_for), 17, INK, HEAD), label(Game.t("%d hours count at most") % Gems.hours(), 13, RED2 if full else SOFT)])
	time.alignment = BoxContainer.ALIGNMENT_CENTER
	var rows := column(10, [t, time, c, press(label(Game.t("Back to %s") % Texts.city_name(), 21, BROWN, HEAD), 56, GOLD, GOLD2, ui.close)])
	if Discovery.knows("manager") and Gems.level() < Gems.COSTS.size(): rows.add_child(text_button(Game.t("Earn more while you are away"), func():
		ui.sound("tap")
		ui.staff = "manager"
		ui.show_panel("staff")))
	var news := _news()
	if news: rows.add_child(group(Game.t("Waiting for you"), news))
	return rows

## What is ready, here and in the other cities. A tap leads there.
func _news() -> Array:
	var kids: Array = []
	if Specialist.ready(): kids.append(_line("spec_" + Game.city, Game.t(Specialist.info().name), Game.t("Back from the journey!"), ui.open_lab))
	for c: String in Game.cities:
		if not WorldMenu.waits(c): continue
		var what := Game.t(Specialist.info(c).name) + ": " + Game.t("back from the journey!") if Specialist.ready(c) else "+" + Texts.fmt(Economy.waiting_in(c))
		kids.append(_line("spec_" + c if Specialist.ready(c) else "cash_" + c, Texts.city_name(c), what, func():
			ui.close()
			ui.world.open()
			ui.world.pick(c)))
	return kids

func _line(pic: String, name: String, what: String, action: Callable) -> Control:
	var file := pic if ResourceLoader.exists("res://icons/%s.svg" % pic) else "cash"      # Rome's bank note has no name of its own
	return press(row(9, [picture("res://icons/%s.svg" % file, Vector2(34, 34)), middle(column(-3, [line(label(name, 16, INK, HEAD)), line(label(what, 13))])), label("›", 22, SOFT, HEAD)]), 52, SAND, SAND, action, 14, 12)
