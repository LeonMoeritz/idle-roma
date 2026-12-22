extends UiPanel
## Statistics about the tourists.

func title() -> String: return Game.t("Statistics")

func build() -> Control:
	var T := Game.tourism
	var rows := column(8, [])
	rows.add_child(row(8, [_cell("st_now", Game.t("Tourists in town")), _cell("st_rate", Game.t("Income per second"))]))
	rows.add_child(row(8, [_cell("st_stay", Game.t("Average stay")), _cell("st_sights", Game.t("Sights per tourist"))]))
	rows.add_child(row(8, [_cell("st_spend", Game.t("Spent per tourist")), _cell("st_total", Game.t("Tourists so far"))]))
	w.st_live = paragraph("", 13, SOFT)
	rows.add_child(w.st_live)
	w.st_tip = paragraph("", 14, INK)
	rows.add_child(panel(Color("#fde9b0"), 14, 12, 9, [w.st_tip]))
	rows.add_child(label(Game.t("Arrivals"), 19, INK, HEAD))
	for m in Tourism.MODES:
		var ic: String = {"car": "parking", "train": "train", "plane": "plane"}[m]
		var name: String = {"car": Game.t("By car"), "train": Game.t("By train"), "plane": Game.t("By plane")}[m]
		w["sa_" + m] = label("", 15, INK, HEAD)
		rows.add_child(panel(SAND, 14, 10, 8, [row(10, [icon(ic, 34), wide(column(3, [row(4, [wide(label(name, 15, INK, HEAD)), w["sa_" + m]]), _meter("sb_" + m, Color("#3d8bea"))]))])]))
	w.st_turn = paragraph("", 13, SOFT)
	rows.add_child(w.st_turn)
	rows.add_child(label(Game.t("Most visited sights"), 19, INK, HEAD))
	var rank_box := column(8, [])
	w.st_rank_box = rank_box
	for id in T.ranking():
		w["sv_" + id] = label("", 14, INK, HEAD)
		w["sx_" + id] = paragraph("", 12, SOFT)
		var card := panel(SAND, 14, 10, 8, [column(3, [row(4, [wide(label(Texts.site_name(id), 16, INK, HEAD)), w["sv_" + id]]), _meter("sm_" + id), w["sx_" + id]])])
		w["sr_" + id] = card
		rank_box.add_child(card)
	rows.add_child(rank_box)
	rows.add_child(label(Game.t("Income, last 30 minutes"), 19, INK, HEAD))
	rows.add_child(_chart("ch_inc", Color("#35a05a")))
	rows.add_child(label(Game.t("Tourists in town, last 30 minutes"), 19, INK, HEAD))
	rows.add_child(_chart("ch_tou", Color("#3d8bea")))
	rows.add_child(paragraph(Game.t("Tourists come by car, train and plane, walk from sight to sight and leave. Queues that are too long make them skip a sight. Buses get them through town faster, so more can come.")))
	return rows

func _meter(name: String, color := GOLD) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = 1
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 5))
	bar.add_theme_stylebox_override("fill", style(color, 5))
	w[name] = bar
	return bar

func _chart(name: String, color: Color) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size = Vector2(0, 64)
	for i in Tourism.KEEP:
		var r := ColorRect.new()
		r.color = color
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		r.custom_minimum_size = Vector2(0, 2)
		box.add_child(r)
	w[name] = box
	return panel(SAND, 14, 10, 8, [box])

func _cell(name: String, caption: String) -> Control:
	var v := label("", 22, INK, HEAD)
	w[name] = v
	return wide(panel(SAND, 14, 10, 8, [column(-2, [v, paragraph(caption, 12, SOFT)])]))

func refresh() -> void:
	var T := Game.tourism
	var st := T.stats()
	w.st_now.text = "%d / %d" % [T.in_city(), T.city_cap()]
	w.st_rate.text = Texts.fmt(Economy.income_now())
	w.st_stay.text = Texts.fmt_time(T.avg_stay()) if int(st.left) else "-"
	w.st_sights.text = "%.1f" % T.avg_sights() if int(st.left) else "-"
	w.st_spend.text = Texts.fmt(T.avg_spend()) if int(st.left) else "-"
	w.st_total.text = Texts.fmt(float(int(st.left) + T.in_city()))
	var move_mode := Game.t("Bus service active") if Economy.has_project("bus") else Game.t("Walking on foot")
	var seen := 0   # the people one can see and count at the sights
	var lined := 0
	for id in Game.sites:
		seen += main.people.shown(id)
		lined += main.people.waiting(id)
	w.st_live.text = Game.t("%d sightseeing · %d in queues · %d moving (%s)") % [seen, lined, maxi(0, T.in_city() - seen - lined), move_mode]
	var arr := 0
	for m in Tourism.MODES: arr += int(st.arrived[m])
	for m in Tourism.MODES:
		var n := int(st.arrived[m])
		w["sb_" + m].value = float(n) / maxf(1.0, arr)
		var extra := ""
		if m == "car": extra = "  (%d/%d P)" % [T.parked, T.garage_slots()]
		elif m == "train" and not Economy.transit_level("termini"): extra = "  (-)"
		elif m == "plane" and not Economy.transit_level("airport"): extra = "  (-)"
		w["sa_" + m].text = "%s%s" % [Texts.fmt(n), extra]
	var tn := 0
	for m in Tourism.MODES: tn += int(st.turned[m])
	w.st_turn.text = Game.t("%d could not come: the town or the garage was full.") % tn
	var ranked := T.ranking()
	var top := 1
	for id in ranked: top = maxi(top, int(st.visits.get(id, 0)))
	for idx in ranked.size():
		var id: String = ranked[idx]
		if not w.has("sm_" + id): continue
		if is_instance_valid(w.get("st_rank_box")) and is_instance_valid(w.get("sr_" + id)):
			w.st_rank_box.move_child(w["sr_" + id], idx)
		var n := int(st.visits.get(id, 0))
		w["sm_" + id].value = float(n) / top
		w["sv_" + id].text = Game.t("%s visits") % Texts.fmt(n)
		w["sx_" + id].text = Game.t("%s earned, %d skipped for the queue, %d gave up. Now %d inside, %d waiting.") % [Texts.fmt(float(st.income.get(id, 0.0))), int(st.skipped.get(id, 0)), int(st.gave_up.get(id, 0)), main.people.shown(id), main.people.waiting(id)]
	w.st_tip.text = T.advice()
	for q in [["ch_inc", st.hist_inc], ["ch_tou", st.hist_tou]]:
		var vals: Array = q[1]
		var peak := 0.001
		for v in vals: peak = maxf(peak, float(v))
		var box: HBoxContainer = w[q[0]]
		for i in box.get_child_count():
			var k := vals.size() - box.get_child_count() + i
			var v: float = float(vals[k]) if k >= 0 else 0.0
			box.get_child(i).custom_minimum_size.y = 2.0 + 60.0 * v / peak
