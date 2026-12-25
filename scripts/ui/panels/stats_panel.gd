extends UiPanel
## The tourists: what each of them does right now, what they are here for, the special guests among them, and how they come.

func title() -> String: return Game.t("Tourists")

## See Tourism.doing() and Tourism.plan().
const DOING := [["sight", "temple", "Visiting a sight"], ["line", "ticket", "Waiting in line"], ["walk", "person", "Walking"], ["bus", "bus", "Taking the bus"],
	["rest", "gelato", "Resting"], ["park", "spring", "Strolling in the park"], ["meet", "clock", "Waiting for their group"], ["bed", "bed", "Sleeping in the hotel"]]
const PLANS := [["new", "bag", "Just arrived"], ["see", "temple", "Seeing the city"], ["stay", "hotel", "Staying the night"], ["home", "car", "Going home"]]
const WHITE := ["person", "clock"]      # these icons are white, for the dark bar
const BLUE := Color("#3d8bea")

func build() -> Control:
	var T := Game.tourism
	w.live = paragraph("", 13, SOFT)
	w.tip = paragraph("", 14, INK)
	var rows := column(8, [
		row(8, [cell("now", "Tourists in town"), cell("came", "Arrivals per day")]),
		w.live,
		panel(Color("#fde9b0"), 14, 12, 9, [w.tip]),
		heading("What they are doing right now"), _list("d_", DOING, GOLD),
		heading("What they have in mind"), _list("p_", PLANS, BLUE),
		heading("Special guests"), _guests(),
		heading("On average"),
		row(8, [cell("stay", "Average stay"), cell("sights", "Sights per tourist")]),
		row(8, [cell("spend", "Spent per tourist"), cell("total", "Tourists so far")]),
		heading("Arrivals")])
	for m in Tourism.MODES:
		var pic: String = {"car": "parking", "train": "train", "plane": "plane"}[m]
		var name: String = {"car": "By car", "train": "By train", "plane": "By plane"}[m]
		rows.add_child(panel(SAND, 14, 10, 8, [bar_line("a_" + m, icon(pic, 34), Game.t(name), BLUE)]))
	w.turned = paragraph("", 13, SOFT)
	rows.add_child(w.turned)
	rows.add_child(heading("Most visited sights"))
	w.rank = column(8, [])
	for id in T.ranking():
		w["x_" + id] = paragraph("", 12, SOFT)
		var card := panel(SAND, 14, 10, 8, [column(3, [bar_line("v_" + id, sight_sign(id), Texts.site_name(id)), w["x_" + id]])])
		w["card_" + id] = card
		w.rank.add_child(card)
	rows.add_child(w.rank)
	rows.add_child(heading("Tourists in town, last 2 days"))
	rows.add_child(chart("chart", BLUE, Tourism.KEEP))
	return rows

func _list(prefix: String, what: Array, color: Color) -> Control:
	var kids := []
	for q in what:
		var pic := icon(q[1], 26)
		if q[1] in WHITE: dark(pic)
		kids.append(bar_line(prefix + q[0], pic, Game.t(q[2]), color))
	return panel(SAND, 14, 12, 10, [column(7, kids)])

## How many special guests are in town, a button that shows them one after the other, and the way to what brings more of them.
func _guests() -> Control:
	w.guests = label("", 26, INK, HEAD)
	w.who = paragraph("", 13, SOFT)
	w.find = press(label(Game.t("Find"), 15, BROWN, HEAD), 36, GOLD, GOLD2, find_guest, 12, 12)
	w.find.custom_minimum_size.x = 84
	return column(6, [panel(SAND, 14, 12, 9, [row(10, [icon("crown", 34), w.guests, middle(w.who), middle(w.find, false)])]),
		link(Game.t("Attractiveness") + "  %d / 100" % SpecialGuests.attractiveness(), func():
			ui.sound("tap")
			ui.show_panel("attract"))])

func refresh() -> void:
	var T := Game.tourism
	var st := T.stats()
	var n := T.in_city()
	w.now.text = "%d / %d" % [n, T.city_cap()]
	w.came.text = Texts.fmt(T.arrivals_per_day())
	w.live.text = Game.t("%d would like to come, there is room for %d.") % [T.wanted(), T.city_cap()]
	w.tip.text = T.advice()
	for q in [["d_", DOING, T.count(Tourism.doing)], ["p_", PLANS, T.count(Tourism.plan)]]:
		for x in q[1]:
			var many := int(q[2].get(x[0], 0))
			w[q[0] + x[0]].text = str(many)
			w[q[0] + x[0] + "_bar"].value = float(many) / maxi(1, n)
	_show_guests()
	var left := int(st.left) > 0
	w.stay.text = Texts.fmt_hours(T.avg_stay()) if left else "-"
	w.sights.text = "%.1f" % T.avg_sights() if left else "-"
	w.spend.text = Texts.fmt(T.avg_spend()) if left else "-"
	w.total.text = Texts.fmt(float(int(st.left) + n))
	var came := 0
	var turned := 0
	for m in Tourism.MODES:
		came += int(st.arrived[m])
		turned += int(st.turned[m])
	for m in Tourism.MODES:
		w["a_" + m + "_bar"].value = float(st.arrived[m]) / maxi(1, came)
		var extra := "  (%d/%d P)" % [T.parked, T.garage_slots()] if m == "car" else ""
		if m == "train" and not Economy.transit_level("termini") or m == "plane" and not Economy.transit_level("airport"): extra = "  (-)"
		w["a_" + m].text = Texts.fmt(int(st.arrived[m])) + extra
	w.turned.text = Game.t("%d could not come: the town or the garage was full.") % turned
	var ranked := T.ranking()
	var top := 1
	for id in ranked: top = maxi(top, int(st.visits.get(id, 0)))
	for i in ranked.size():
		var id: String = ranked[i]
		if not w.has("card_" + id): continue
		if w["card_" + id].get_index() != i: w.rank.move_child(w["card_" + id], i)
		var many := int(st.visits.get(id, 0))
		w["v_" + id + "_bar"].value = float(many) / top
		w["v_" + id].text = Game.t("%s a day") % Texts.fmt(T.visits_per_day(id))
		w["x_" + id].text = Game.t("%s visits so far, %d skipped for the queue, %d gave up. Now %d inside, %d waiting.") % [Texts.fmt(many), int(st.skipped.get(id, 0)), int(st.gave_up.get(id, 0)), main.people.shown(id), main.people.waiting(id)]
	draw_chart("chart", st.hist_tou)

func _show_guests() -> void:
	var here := SpecialGuests.in_town()
	w.guests.text = str(here.size())
	var kinds := {}
	for t in here: kinds[t.guest] = int(kinds.get(t.guest, 0)) + 1
	var names: Array = kinds.keys().map(func(k): return Game.t(SpecialGuests.KINDS[k]) + (" x%d" % kinds[k] if kinds[k] > 1 else ""))
	w.who.text = ", ".join(names) if names else Game.t("Nobody special in town just now.")
	w.find.disabled = not here.any(func(t): return t.body and not t.body.hidden)
