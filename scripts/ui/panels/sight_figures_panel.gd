extends UiPanel
## A page of the statistics: every sight with its level, who is there now and in a day, and how its waiting line is doing.
## A tap on a card leads to the sight.

func title() -> String: return Game.t("Sights")

func build() -> Control:
	var rows := column(8, [])
	for id in Game.sites: rows.add_child(_card(id))
	return rows

func _card(id: String) -> Control:
	w["level_" + id] = label("", 16, INK, HEAD)
	w["state_" + id] = line(label("", 12, SOFT))
	var kids := [row(9, [sight_sign(id), middle(column(-1, [line(label(Texts.site_name(id), 17, INK, HEAD)), w["state_" + id]])), w["level_" + id]])]
	if Economy.lv(id):
		kids.append(meter("full_" + id, Color("#3d8bea")))
		kids.append(_grid([_number("in_" + id, "Inside now"), _number("day_" + id, "Guests/day")], 2))
		if Economy.has_queue(id):
			kids.append(row(6, [icon("ticket", 22), label(Game.t("Waiting line"), 15, INK, HEAD)]))
			kids.append(_grid([_number("line_" + id, "In line now"), _number("wait_" + id, "Waiting time"), _number("ticket_" + id, "Per ticket"),
				_number("grade_" + id, "Line level"), _number("past_" + id, "Walked past"), _number("gave_" + id, "Gave up")], 3))
	var card := panel(SAND, 14, 12, 9, [column(6, kids)])
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): if Time.get_ticks_msec() > blocked_until: ui.open(id))      # not at the end of a swipe
	card.add_child(b)
	return card

func _number(n: String, caption: String) -> Control:
	w[n] = label("", 17, INK, HEAD)
	return wide(column(-3, [line(label(Game.t(caption), 12, SOFT)), w[n]]))

func _grid(kids: Array, columns: int) -> Control:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 4)
	return fill(g, kids)

func refresh() -> void:
	var T := Game.tourism
	var st := T.stats()
	for id in Game.sites:
		var lv := Economy.lv(id)
		var s: Dictionary = Game.site(id)
		w["level_" + id].text = Game.t("Level %d") % lv if lv else ""
		w["state_" + id].text = Game.t("Not open yet") if not lv else Game.t("always open") if not s.has("hours") \
			else Game.t("open until %s") % Texts.clock_text(s.hours[1]) if Game.is_open(id) else Game.t("opens at %s") % Texts.clock_text(s.hours[0])
		if not lv or not w.has("in_" + id): continue
		var room := T.cap_of(id)
		w["in_" + id].text = "%d / %d" % [T.inside(id), room]
		w["full_" + id].value = float(T.inside(id)) / maxi(1, room)
		w["day_" + id].text = Texts.fmt(T.visits_per_day(id))
		if not w.has("line_" + id): continue
		w["line_" + id].text = "%d / %d" % [T.queue_len(id), T.max_queue(id)]
		w["wait_" + id].text = Texts.fmt_time(T.wait_of(id))
		w["ticket_" + id].text = "%.1fs" % T.ticket_time(id)
		w["grade_" + id].text = "%d / %d" % [T.line_level(id), Tourism.LINE_MAX]
		w["past_" + id].text = Texts.fmt(int(st.skipped.get(id, 0)))
		w["gave_" + id].text = Texts.fmt(int(st.gave_up.get(id, 0)))
