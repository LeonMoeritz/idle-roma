extends UiPanel
## All sights of the city, each with a button that upgrades or opens it on the spot. A tap beside the button leads to the sight.

func title() -> String: return Game.t("Sights")

func build() -> Control:
	var rows := column(6, [row(8, [wide(label(Game.t("Upgrade by"), 15, SOFT)), steps_choice()])])
	for id in Game.sites: rows.add_child(_sight(id))
	return rows

func _sight(id: String) -> Control:
	var pic := picture(_look(id), Vector2(54, 46))
	w["pic_" + id] = pic
	w["look_" + id] = Economy.stage(id)
	if not Economy.lv(id): pic.modulate.a = 0.55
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
	return press(row(7, [pic, middle(column(0, [line(label(Texts.site_name(id), 16, INK, HEAD)), under])), act]), 58, SAND, SAND, ui.open.bind(id), 14, 7)

func _look(id: String) -> String: return "res://icons/%s_%s_%d.png" % [Game.city, id, maxi(1, Economy.stage(id))]

func _buy(id: String) -> void:
	if Economy.lv(id): Economy.upgrade(id, ui.buy)
	else: Economy.unlock(id)
	ui.refresh()

func refresh() -> void:
	for id in Game.sites:
		var l := Economy.lv(id)
		var n := Economy.amount(id, ui.buy) if l else 1
		var c: float = Economy.cost(id, n) if l else float(Game.site(id).unlock)
		w["do_" + id].text = Game.t("Upgrade +%d") % n if l else Game.t("Open")
		w["cost_" + id].text = Texts.fmt(c)
		w["act_" + id].disabled = Game.coins < c
		w["info_" + id].text = Game.t("Lv %d") % l + " · " + Texts.fmt(Game.tourism.site_rate(id)) + Game.t("/min") if l else Game.t("Not open yet")
		w["stars_" + id].text = str(Economy.site_stars(id))
		for i in 2: w["under_" + id].get_child(i).visible = l > 0
		w["moon_" + id].visible = l > 0 and not Game.is_open(id)
		if w["look_" + id] != Economy.stage(id):   # it has just been given a new look
			w["look_" + id] = Economy.stage(id)
			w["pic_" + id].texture = load(_look(id))
