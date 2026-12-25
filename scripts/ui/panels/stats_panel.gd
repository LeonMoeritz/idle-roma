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
	var special := column(8, [heading("Special guests"), _guests()])
	special.visible = Discovery.knows("decor")
	var rows := column(8, [
		row(8, [cell("now", "Tourists in town"), cell("came", "Arrivals per day")]),
		w.live,
		heading("What they are doing right now"), _list("d_", DOING, GOLD),
		heading("What they have in mind"), _list("p_", PLANS, BLUE),
		special,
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

func _set_text(l: Label, text: String) -> void:
	if l.text != text:
		l.text = text

func _set_val(bar: ProgressBar, val: float) -> void:
	if bar.value != val:
		bar.value = val

func refresh() -> void:
	var T := Game.tourism
	var st := T.stats()
	var n := T.in_city()
	_set_text(w.now, "%d / %d" % [n, T.city_cap()])
	_set_text(w.came, Texts.fmt(T.arrivals_per_day()))
	_set_text(w.live, Game.t("%d would like to come, there is room for %d.") % [T.wanted(), T.city_cap()])
	# Single pass matching Tourism.doing(), Tourism.plan(), and SpecialGuests.in_town() without Callable/lambda or array allocations.
	var d_counts: Dictionary[String, int] = {}
	var p_counts: Dictionary[String, int] = {}
	var guest_total: int = 0
	var guest_kinds: Dictionary[String, int] = {}
	var can_find_guest: bool = false
	for t: Tourism.Tourist in T.all:
		var p: People.Person = t.body
		var ts: String = t.state
		var dk: String
		if ts == "sleep" or ts == "inn":
			dk = "bed"
		elif (p != null and p.rest) or ts == "bar":
			dk = "rest"
		elif ts == "visit" or ts == "out":
			dk = "sight"
		elif ts == "queue":
			dk = "line"
		elif ts == "park" or ts == "meet":
			dk = ts
		elif p != null and (p.state == "to_stop" or p.state == "wait" or p.state == "board" or p.state == "ride"):
			dk = "bus"
		else:
			dk = "walk"
		d_counts[dk] = d_counts.get(dk, 0) + 1
		var pk: String
		if ts == "sleep" or ts == "inn" or t.goal.begins_with("h:"):
			pk = "stay"
		elif ts == "leave":
			pk = "home"
		elif t.done.is_empty() and ts == "walk":
			pk = "new"
		else:
			pk = "see"
		p_counts[pk] = p_counts.get(pk, 0) + 1
		if t.guest != "":
			guest_total += 1
			guest_kinds[t.guest] = guest_kinds.get(t.guest, 0) + 1
			if p != null and not p.hidden:
				can_find_guest = true
	var denom: float = float(maxi(1, n))
	for x in DOING:
		var many: int = d_counts.get(x[0], 0)
		_set_text(w["d_" + x[0]], str(many))
		_set_val(w["d_" + x[0] + "_bar"], float(many) / denom)
	for x in PLANS:
		var many: int = p_counts.get(x[0], 0)
		_set_text(w["p_" + x[0]], str(many))
		_set_val(w["p_" + x[0] + "_bar"], float(many) / denom)
	_show_guests(guest_total, guest_kinds, can_find_guest)
	var left := int(st.left) > 0
	_set_text(w.stay, Texts.fmt_hours(T.avg_stay()) if left else "-")
	_set_text(w.sights, "%.1f" % T.avg_sights() if left else "-")
	_set_text(w.spend, Texts.money(T.avg_spend()) if left else "-")
	_set_text(w.total, Texts.fmt(float(int(st.left) + n)))
	var came := 0
	var turned := 0
	for m in Tourism.MODES:
		came += int(st.arrived[m])
		turned += int(st.turned[m])
	var came_denom: float = float(maxi(1, came))
	var has_train: bool = Economy.transit_level("termini") > 0
	var has_plane: bool = Economy.transit_level("airport") > 0
	for m in Tourism.MODES:
		_set_val(w["a_" + m + "_bar"], float(st.arrived[m]) / came_denom)
		var extra := "  (%d/%d P)" % [T.parked, T.garage_slots()] if m == "car" else ""
		if (m == "train" and not has_train) or (m == "plane" and not has_plane): extra = "  (-)"
		_set_text(w["a_" + m], Texts.fmt(int(st.arrived[m])) + extra)
	_set_text(w.turned, Game.t("%d could not come: the town or the garage was full.") % turned)
	var ranked := T.ranking()
	var top := 1
	for id in ranked: top = maxi(top, int(st.visits.get(id, 0)))
	var top_f: float = float(top)
	for i in ranked.size():
		var id: String = ranked[i]
		if not w.has("card_" + id): continue
		if w["card_" + id].get_index() != i: w.rank.move_child(w["card_" + id], i)
		var many := int(st.visits.get(id, 0))
		_set_val(w["v_" + id + "_bar"], float(many) / top_f)
		_set_text(w["v_" + id], Game.t("%s a day") % Texts.fmt(T.visits_per_day(id)))
		_set_text(w["x_" + id], Game.t("%s visits so far, %d skipped for the queue, %d gave up. Now %d inside, %d waiting.") % [Texts.fmt(many), int(st.skipped.get(id, 0)), int(st.gave_up.get(id, 0)), main.people.shown(id), main.people.waiting(id)])
	var hist: Array = st.hist_tou
	var prev_hist: Array = w.get("hist_prev", [])
	var hist_changed: bool = prev_hist.size() != hist.size()
	if not hist_changed:
		for i: int in hist.size():
			if prev_hist[i] != hist[i]:
				hist_changed = true
				break
	if hist_changed:
		w.hist_prev = hist.duplicate()
		draw_chart("chart", hist)

func _show_guests(total: int, kinds: Dictionary[String, int], can_find: bool) -> void:
	_set_text(w.guests, str(total))
	var names := PackedStringArray()
	for k: String in kinds:
		var count_k: int = kinds[k]
		names.append(Game.t(SpecialGuests.KINDS[k]) + (" x%d" % count_k if count_k > 1 else ""))
	_set_text(w.who, ", ".join(names) if not names.is_empty() else Game.t("Nobody special in town just now."))
	var disabled: bool = not can_find
	if w.find.disabled != disabled:
		w.find.disabled = disabled
