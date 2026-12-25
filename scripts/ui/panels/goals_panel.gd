extends UiPanel
## What to do next, and the gems for it.

func title() -> String: return Game.t("Goals")

func build() -> Control:
	var list := Goals.open()
	var spend := text_button(Game.t("What gems are good for"), func():
		ui.sound("tap")
		ui.show_panel("gems"))
	if list.is_empty(): return column(8, [paragraph(Game.t("Every goal reached. %s is yours.") % Texts.city_name(), 15, INK), spend])
	w.sum = label("", 18, BROWN, HEAD)
	w.all = press(row(6, [wide(label(Game.t("Claim all"), 18, BROWN, HEAD)), icon("gem", 26), w.sum]), 46, GOLD, GOLD2, func():
		if Goals.claim_all():
			ui.sound("vip")
			ui.render())
	var rows := column(8, [w.all])
	for o in list:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		bar.max_value = 1
		bar.step = 0.001
		bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
		bar.add_theme_stylebox_override("fill", style(GOLD, 5))
		w["qb_%d" % o.i] = bar
		w["qt_%d" % o.i] = label("", 13, SOFT)
		var b := price_button(str(int(o.q.gems)), 0, func():
			if Goals.claim(o.i):
				ui.sound("vip")
				ui.render(), true)
		w["qc_%d" % o.i] = b
		rows.add_child(panel(SAND, 14, 12, 9, [row(10, [wide(column(4, [paragraph(Texts.goal_text(o.q.text), 16, INK), bar, w["qt_%d" % o.i]])), b])]))
	rows.add_child(paragraph(Game.t("%d of %d goals reached") % [Game.s.quests.size(), Goals.total()]))
	rows.add_child(spend)
	return rows

func refresh() -> void:
	if not w.has("all"): return
	var ready := Goals.ready()
	w.all.visible = ready.size() > 1
	w.sum.text = "+%d" % ready.reduce(func(sum, o): return sum + int(o.q.gems), 0)
	for o in Goals.open():
		if not w.has("qb_%d" % o.i): continue
		w["qb_%d" % o.i].value = float(o.have) / o.want
		w["qt_%d" % o.i].text = Game.t("%s of %s") % [Texts.fmt(o.have), Texts.fmt(o.want)]
		w["qc_%d" % o.i].disabled = not o.done
