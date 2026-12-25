extends UiPanel
## The page of Build (build_panel.gd) with all sights of the city, each with a button that upgrades or opens it on the spot. A tap beside the button leads to the sight.

func build() -> Control:
	var rows := column(6, [row(8, [wide(label(Game.t("Upgrade by"), 15, SOFT)), steps_choice()])] if Discovery.knows("guide") else [])
	for id in Game.sites: rows.add_child(_sight(id))
	return rows

func _sight(id: String) -> Control:
	var moon := dark(icon("moon", 15))
	w["moon_" + id] = moon
	w["info_" + id] = line(label("", 12, SOFT))
	var stars := label("", 13, SOFT)
	w["stars_" + id] = stars
	var under := row(3, [stars, icon("star", 14), w["info_" + id], moon])
	w["under_" + id] = under
	w["do_" + id] = label("", 12, BROWN)
	var act := press(column(-4, [w["do_" + id], cash(w, "cost_" + id, 15, BROWN)]), 48, GOLD, GOLD2, _buy.bind(id), 12, 8)
	act.custom_minimum_size.x = 106
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w["act_" + id] = act
	hold(act, func(): if Economy.lv(id): _buy(id))
	return press(row(9, [sight_sign(id), middle(column(0, [line(label(Texts.site_name(id), 16, INK, HEAD)), under])), act]), 58, SAND, SAND, ui.open.bind(id), 14, 7)

func _buy(id: String) -> void:
	if Economy.lv(id): Economy.upgrade(id, ui.buy)
	else: Economy.unlock(id)
	ui.refresh()

func refresh() -> void:
	for id in Game.sites:
		var l := Economy.lv(id)
		var n := Economy.amount(id, ui.buy) if l else 1
		var c: float = Economy.cost(id, n) if l else float(Game.site(id).unlock)
		var soon := Texts.soon(Economy.seconds_to(c))      # "+10 in 12m"
		w["do_" + id].text = ("+%d " % n if l else Game.t("Open") + " ") + soon if soon else Game.t("Upgrade +%d") % n if l else Game.t("Open")
		w["cost_" + id].text = Texts.fmt(c)
		w["act_" + id].disabled = Game.coins < c
		w["info_" + id].text = Game.t("Lv %d") % l + " · " + Texts.fmt(Game.tourism.site_per_day(id)) + Game.t("/day") if l else Game.t("Not open yet")
		w["stars_" + id].text = str(Economy.site_stars(id))
		for i in 2: w["under_" + id].get_child(i).visible = l > 0
		w["moon_" + id].visible = l > 0 and not Game.is_open(id)
