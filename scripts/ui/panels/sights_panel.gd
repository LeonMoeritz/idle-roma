extends UiPanel
## All sights of the city.

func title() -> String: return Game.t("Sights")

func build() -> Control:
	var rows := column(8, [])
	for id in Game.sites:
		var s: Dictionary = Game.site(id)
		var lv := Economy.lv(id)
		var pic := picture("res://icons/%s_%s_%d.png" % [Game.files(), id, maxi(1, Economy.stage(id))], Vector2(64, 52))
		if not lv: pic.modulate.a = 0.55
		var info := paragraph("")
		w["ll_" + id] = info
		var right: Control
		if lv: right = column(-4, [cash(w, "lr_" + id, 18), label(Game.t("per second"), 12, SOFT)])
		else:
			right = cash(w, "lu_" + id, 18)
			w["lu_" + id].text = Texts.fmt(s.unlock)
		rows.add_child(press(row(10, [pic, wide(column(-2, [named(Texts.site_name(id)), info])), right]), 76, SAND, SAND, ui.open.bind(id), 14, 8))
	return rows

func refresh() -> void:
	for id in Game.sites:
		var s: Dictionary = Game.site(id)
		var l := Economy.lv(id)
		var st_n := Economy.site_stars(id)
		var open_s := Game.t("always open") if not s.has("hours") else Game.t("open until %s") % Texts.clock_text(s.hours[1]) if Game.is_open(id) else Game.t("opens at %s") % Texts.clock_text(s.hours[0])
		w["ll_" + id].text = Game.t("Not open yet") if not l else Game.t("Level %d, %d star, %s" if st_n == 1 else "Level %d, %d stars, %s") % [l, st_n, open_s]
		if l: w["lr_" + id].text = Texts.fmt(Game.tourism.site_rate(id))
