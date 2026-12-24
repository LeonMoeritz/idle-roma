extends UiPanel
## The people who work for the player, one page for each of them, paid in gems: the town manager and the marketing manager.
## A new one: a line in PAGES and what is on the page in build().

const PAGES := [["manager", "Town manager"], ["marketing", "Marketing"]]

func title() -> String: return Game.t("Staff")

func build() -> Control:
	var rows := column(8, [choice(PAGES.map(func(q): return [q[0], Game.t(q[1])]), ui.staff, func(v):
		ui.staff = v
		ui.sound("tap")
		ui.render())])
	match ui.staff:
		"manager": rows.add_child(_manager())
		"marketing": for k in _marketing(): rows.add_child(k)
	return rows

func _manager() -> Control:
	var l := Gems.level()
	var most := Gems.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var says := func(what: String, n: int) -> Control: return paragraph(Game.t(what) % [roundi(Gems.rate(n) * 100), Gems.hours(n)])
	var body := column(5, [row(3, pips), paragraph(Game.t("Looks after all your cities while you are away.")), says.call("Now: %d%% of the income, for up to %d hours.", l)])
	if l < most: body.add_child(says.call("Next level: %d%%, for up to %d hours.", l + 1))
	return item("manager", Game.t("Town manager"), body, label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else price_button(str(Gems.COSTS[l]), Gems.COSTS[l], func():
		if Gems.promote():
			ui.sound("up")
			ui.render(), true))

# ---- marketing: the person, the city they work in, the sight on the poster (game/marketing.gd) ----
func _marketing() -> Array:
	var l := Marketing.level()
	var most := Marketing.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var says := func(what: String, n: int) -> Control:
		return paragraph(Game.t(what) % [str(Marketing.PULL[n - 1]).trim_suffix(".0").replace(".", "," if Game.lang == "de" else "."), roundi(Marketing.AWAY[n - 1] * 100)])
	var body := column(5, [row(3, pips), paragraph(Game.t("Works in one city at a time. More guests want to see the sight on the poster there."))])
	if l: body.add_child(says.call("Now: the poster attracts %s times as many, the city earns %d%% more while you are away.", l))
	if l < most: body.add_child(says.call("Next level: %s times as many, %d%% more." if l else "First level: %s times as many, and the city earns %d%% more while you are away.", l + 1))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else price_button(str(Marketing.COSTS[l]), Marketing.COSTS[l], func():
		if Marketing.promote(): _changed("up"), true)
	var kids: Array = [item("marketing", Game.t("Marketing manager"), body, right)]
	if not l: return kids
	if Marketing.here():
		var sights: Array = [paragraph(Game.t("Guests who see it go home happier. If it is full, they go home disappointed."))]
		w.result = paragraph("", 13, INK)
		sights.append(w.result)
		for id in Game.sites: if Economy.lv(id): sights.append(_sight(id))
		kids.append(group(Game.t("On the poster"), sights))
	var towns := Game.cities.keys().filter(func(c): return Game.w.cities.has(c))
	if towns.size() > 1 or not Marketing.here():
		kids.append(group(Game.t("Works in"), towns.map(func(c):
			var on: bool = c == Marketing.city()
			return _pick(row(8, [line(label(Texts.city_name(c), 16, INK, HEAD)), label(Game.t("Works here" if on else "Send there"), 13, BROWN if on else SOFT)]), 44, on, func():
				if Marketing.send(c): _changed("tap")))))
	return kids

func _sight(id: String) -> Control:
	w["room_" + id] = line(label("", 13, SOFT))
	var pic := picture("res://icons/%s_%s_%d.png" % [Game.city, id, maxi(1, Economy.stage(id))], Vector2(54, 46))
	var on := id == Marketing.poster()
	var kids: Array = [pic, middle(column(0, [line(label(Texts.site_name(id), 16, INK, HEAD)), w["room_" + id]]))]
	if on: kids.append(middle(icon("marketing", 30), false))
	return _pick(row(8, kids), 56, on, func():
		Marketing.show(id)
		_changed("tap"))

## A line to choose, golden if it is the one.
func _pick(content: Control, height: int, on: bool, action: Callable) -> Button:
	var c := Color("#ffe39a") if on else SAND
	return press(content, height, c, c, action, 14, 10)

func _changed(sound: String) -> void:
	ui.sound(sound)
	ui.render()

## How much room there is just now, for whoever looks for a sight to put on the poster.
func refresh() -> void:
	if w.has("result"):
		var r := Marketing.result()
		w.result.visible = not r.is_empty()
		if r: w.result.text = Game.t("So far %d%% saw it, %d%% found it full.") % [roundi(r[0] * 100), roundi(r[1] * 100)]
	var T := Game.tourism
	for id in Game.sites:
		if not w.has("room_" + id): continue
		var line_up := Economy.has_queue(id)
		var free := T.max_queue(id) - T.queue_len(id) if line_up else T.cap_of(id) - T.inside(id)
		w["room_" + id].text = Game.t("Room for %d more in line" if line_up else "Room for %d more") % free if free > 0 else Game.t("Full")
		w["room_" + id].add_theme_color_override("font_color", SOFT if free > 0 else RED2)
