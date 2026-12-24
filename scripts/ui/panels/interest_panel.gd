extends UiPanel
## How happy the guests are, why, and what it brings.

func title() -> String: return Game.t("Public interest")

func build() -> Control:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 1
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	bar.add_theme_stylebox_override("fill", style(Color("#ee4a5f"), 7, 0, 0, Color("#c92c48"), 4))
	w.bar = bar
	w.hearts = label("", 26, INK, HEAD)
	var rule: Array = CityRule.TEXTS[CityRule.id()]
	w.rule_l = paragraph("", 13, INK)
	var rows := [
		row(8, [_cell("rate", "heart", "Hearts per minute"), _cell("spend", "cash", "Of the normal price")]),
		bar,
		label(Game.t("What spoils their day"), 19, INK, HEAD),
		_why("wait", "ticket", "Waiting in line", "A better line, a second desk or a fast lane helps."),
		_why("skip", "guide", "Too full", "Sights they walked past because the line or the place was full."),
		_why("unseen", "temple", "Not seen", "Sights they had in mind but never got to."),
		item(rule[0], Game.t(rule[1]), column(2, [paragraph(Game.t(rule[2])), w.rule_l]), Control.new()),
		panel(Color("#ffdfe3"), 14, 12, 9, [column(6, [row(8, [icon("heart", 34), w.hearts, wide(paragraph(Game.t("The better their day, the more of them leave a heart. Hearts pay for policies and fast lanes.")))]),
			text_button(Game.t("City policies"), func():
				ui.sound("tap")
				ui.tab = "policies"
				ui.show_panel("projects"))])]),
		text_button(Game.t("Tourist statistics"), func():
			ui.sound("tap")
			ui.show_panel("stats")),
	]
	return column(8, rows)

func _cell(k: String, pic: String, text: String) -> Control:
	w[k] = label("", 26, INK, HEAD)
	return wide(panel(SAND, 14, 10, 8, [row(8, [icon(pic, 36), wide(column(-2, [w[k], paragraph(Game.t(text), 12)]))])]))

func _why(k: String, pic: String, name: String, text: String) -> Control:
	w["why_" + k] = label("", 18, INK, HEAD)
	return item(pic, Game.t(name), paragraph(Game.t(text)), w["why_" + k])

func refresh() -> void:
	w.bar.value = Happiness.mood()
	var rate := Happiness.per_minute()
	w.rate.text = "+" + Texts.fmt(rate) if rate >= 0 else "-"
	w.spend.text = "%d%%" % roundi(Happiness.spend() * 100)
	w.hearts.text = Texts.fmt(Happiness.hearts())
	var why: Dictionary = Game.s.stats.get("why", {})
	for k in ["wait", "skip", "unseen"]:
		var x := roundi(float(why.get(k, 0.0)) * 100)
		w["why_" + k].text = "-%d%%" % x if x else "0%"
		w["why_" + k].add_theme_color_override("font_color", RED2 if x else Color("#35a05a"))
	var fav := CityRule.favourite()
	w.rule_l.visible = fav != "" or CityRule.id() == "kyoto"
	w.rule_l.text = Game.t("Right now: %s.") % Texts.site_name(fav) if fav else Game.t("Right now: %d%% full.") % roundi(100.0 * Game.tourism.in_city() / maxi(1, Game.tourism.city_cap()))
