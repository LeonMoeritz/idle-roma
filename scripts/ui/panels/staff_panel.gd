extends UiPanel
## The people who work for the player, one page for each of them, paid in gems: the town manager, the marketing manager, the concierge
## and the archaeologist.
## A new one: a line in PAGES and what is on the page in build().

const PAGES := [["manager", "Town manager"], ["marketing", "Marketing"], ["concierge", "Concierge"], ["digs", "Digs"]]

func title() -> String: return Game.t("Staff")

func build() -> Control:
	var rows := column(8, [choice(PAGES.map(func(q): return [q[0], Game.t(q[1])]), ui.staff, func(v):
		ui.staff = v
		ui.sure = false
		ui.sound("tap")
		ui.render())])
	match ui.staff:
		"manager": rows.add_child(_manager())
		"marketing": for k in _marketing(): rows.add_child(k)
		"concierge": for k in _concierge(): rows.add_child(k)
		"digs": for k in _digs(): rows.add_child(k)
	return rows

func decimal(x: float) -> String: return str(x).trim_suffix(".0").replace(".", "," if Game.lang == "de" else ".")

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
		return paragraph(Game.t(what) % [decimal(Marketing.PULL[n - 1]), roundi(Marketing.AWAY[n - 1] * 100)])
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
	if w.has("wishes"): _refresh_wishes()
	_refresh_dig()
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

# ---- the concierge and the wishes of the special guests (game/concierge.gd) ----
func _concierge() -> Array:
	var l := Concierge.level()
	var most := Concierge.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var each := func(list: Array, say: Callable) -> Array: return [say.call(list[l - 1]) if l else "", say.call(list[l]) if l < most else ""]
	var time: Array = each.call(Concierge.TIME, func(x): return "%ds" % x)
	var thanks: Array = each.call(Concierge.THANKS, func(x): return "x" + decimal(x))
	var guests: Array = each.call(Concierge.SURE, func(x): return "%ds" % x)
	var body := column(5, [row(3, pips), paragraph(Game.t("Sees to the wishes of special guests, one at a time, in whichever city you are.")),
		facts([fact("clock", "Per wish", time[0], time[1]), fact("gem", "Thanks", thanks[0], thanks[1]), fact("crown", "A guest at least every", guests[0], guests[1])])])
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else price_button(str(Concierge.COSTS[l]), Concierge.COSTS[l], func():
		if Concierge.promote(): _changed("up"), true)
	var kids: Array = [item("concierge", Game.t("Concierge"), body, right)]
	if not l: return kids
	w.wishes = column(6, [])
	kids.append(group(Game.t("Wishes"), [w.wishes]))
	kids.append(paragraph(Game.t("Wishes come true so far: %d") % int(Game.s.get("wishes", 0)), 14))
	return kids

## The list is built anew only when it changes, or a finger on a button would press nothing.
func _refresh_wishes() -> void:
	var now := str(Concierge.wishes.map(func(q): return [q.t.get_instance_id(), Concierge.lacks(q)])) + str(Concierge.job.get("wish", {}).get("what", "-")) + str(Concierge.job.is_empty())
	if w.get("wishes_now", "") != now:
		w.wishes_now = now
		for k in w.wishes.get_children():
			w.wishes.remove_child(k)
			k.queue_free()
		w.erase("left")
		if not Concierge.job.is_empty(): w.wishes.add_child(_wish(Concierge.job.wish, true))
		for q in Concierge.wishes: w.wishes.add_child(_wish(q, false))
		if w.wishes.get_child_count() == 0: w.wishes.add_child(paragraph(Game.t("Nobody has a wish just now. Decorations bring more special guests."), 14))
	if w.has("left") and not Concierge.job.is_empty(): w.left.text = "%ds" % ceili(Concierge.job.t)

func _wish(q: Dictionary, busy: bool) -> Control:
	var lacks := "" if busy else Concierge.lacks(q)
	var gives := row(4, [icon(Concierge.GIVES[q.guest], 22), label(Concierge.thanks_text(q), 16, BROWN, HEAD)])
	var right: Control = gives
	if busy:
		w.left = label("", 18, BROWN, HEAD)
		right = row(8, [gives, w.left])
	elif lacks == "":
		var b := press(gives, 42, GOLD, GOLD2, func():
			if Concierge.grant(q):
				ui.sound("tap")
				_refresh_wishes(), 13, 10)
		b.custom_minimum_size.x = 104
		b.disabled = not Concierge.job.is_empty()
		right = b
	var lines: Array = [label(Game.t(SpecialGuests.KINDS[q.guest]), 16, INK, HEAD), paragraph(Concierge.text(q), 13, INK)]
	if lacks: lines.append(paragraph(lacks, 13, RED2))
	return panel(Color("#ffe39a") if busy else SAND, 14, 11, 7, [row(9, [icon(Gems.decor(q.what).icon if q.kind == "decor" else Concierge.ICONS[q.kind], 32), middle(column(0, lines)), middle(right, false)])])

# ---- the archaeologist, the dig and the collection of the city (game/archaeology.gd) ----
func _digs() -> Array:
	var l := Archaeology.level()
	var most := Archaeology.COSTS.size()
	var pips: Array = []
	for i in most: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var nose := func(n: int) -> String: return "%d%%" % roundi(Archaeology.NOSE[n] * 100)
	var body := column(5, [row(3, pips), paragraph(Game.t("Digs for finds, also while you are away. A new find makes its sight famous for a day: more guests, who pay 50% more.")),
		fact("dig", "Goes for what is missing", nose.call(l - 1) if l else "", nose.call(l) if l < most else "")])
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if l >= most else price_button(str(Archaeology.COSTS[l]), Archaeology.COSTS[l], func():
		if Archaeology.promote(): _changed("up"), true)
	var kids: Array = [item("dig", Game.t("Archaeologist"), body, right)]
	if not l: return kids
	if not Archaeology.last.is_empty(): kids.append(_found())
	if Archaeology.busy(): kids.append(_dig())
	elif Archaeology.idle(): kids.append(_start())
	if not Archaeology.finds().is_empty(): kids.append(_collection())
	return kids

## Three digs to choose from, and what each of them may bring.
func _start() -> Control:
	var rows: Array = []
	for i in Archaeology.HOURS.size():
		var odds := row(10, [])
		for r in 3:
			var x := roundi(Archaeology.CHANCES[i][r] * 100)
			if x: odds.add_child(label("%s %d%%" % [Game.t(Archaeology.RARE[r]), x], 13, _tone(r)))
		rows.append(press(row(8, [wide(column(-2, [label(Game.t("%d hours" if Archaeology.HOURS[i] > 1 else "%d hour") % Archaeology.HOURS[i], 17, BROWN, HEAD), odds])), label("›", 22, BROWN, HEAD)]), 54, GOLD, GOLD2, func():
			if Archaeology.start(i): _changed("tap")))
	return group(Game.t("Dig in %s") % Texts.city_name(), rows)

func _tone(rare: int) -> Color: return [BROWN, Color("#1f5fae"), Color("#a81f2d")][rare]

func _dig() -> Control:
	var q := Archaeology.dig()
	w.dig_ready = Archaeology.ready()
	if w.dig_ready:
		return press(row(9, [icon("dig", 32), wide(column(-3, [label(Game.t("The archaeologist is back!"), 17, BROWN, HEAD), label(Texts.city_name(q.city), 13, BROWN)])), label(Game.t("Show me"), 16, BROWN, HEAD)]), 56, GOLD, GOLD2, func():
			if Archaeology.collect(): ui.render())
	w.dig_left = label("", 18, INK, HEAD)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.max_value = 1
	bar.step = 0.001
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 6))
	bar.add_theme_stylebox_override("fill", style(GOLD, 6))
	w.dig_bar = bar
	return panel(Color("#fde9b0"), 14, 12, 9, [column(7, [row(8, [line(label(Game.t("Digging in %s") % Texts.city_name(q.city), 16, INK, HEAD)), w.dig_left]), bar,
		text_button(Game.t("Sure? Nothing will be found.") if ui.sure else Game.t("Call off"), func():
			if ui.sure: Archaeology.call_off()
			ui.sure = not ui.sure
			_changed("tap"))])])

## What has just been found.
func _found() -> Control:
	var q: Dictionary = Archaeology.last.find
	var lines: Array = [label(Game.t("New find!" if Archaeology.last.new else "Found once more"), 14, RED2, HEAD), named(Game.t(q.name))]
	if Archaeology.last.new: lines.append(paragraph(Game.t("Now in the collection of %s.") % Texts.city_name(Archaeology.last.city), 13, INK))
	else: lines.append(paragraph(Game.t("Another museum gives you %d gems for it.") % Archaeology.AGAIN[q.rare], 13, INK))
	if Archaeology.last.whole: lines.append(paragraph(Game.t("The collection is complete! +%d gems, and guests are happier here from now on.") % Archaeology.PRIZE, 13, Color("#2c8a4c")))
	return panel(Color("#ffe39a"), 14, 12, 9, [row(11, [icon("find_" + q.icon, 58), middle(column(0, lines))])])

func _collection() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var all := Archaeology.finds()
	for q in all:
		var has := Archaeology.has(q.id)
		var pic := icon("find_" + q.icon, 46)
		if not has: pic.modulate = Color(0.25, 0.16, 0.12, 0.22)
		var name := paragraph(Game.t(q.name) if has else "?", 12, INK if has else SOFT)
		var rare := label(Game.t(Archaeology.RARE[q.rare]), 11, _tone(q.rare) if has else SOFT)
		for t: Label in [name, rare]: t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var c := panel(SAND, 12, 5, 7, [column(1, [pic, name, rare])])
		c.custom_minimum_size.x = 90
		grid.add_child(wide(c))
	var kids: Array = [grid]
	w.famous = paragraph("", 14, INK)
	kids.push_front(w.famous)
	kids.append(paragraph(Game.t("Complete: guests are happier here.") if Archaeology.whole() else Game.t("All six: %d gems, and guests are happier here for good.") % Archaeology.PRIZE))
	return group(Game.t("Collection of %s") % Texts.city_name() + "  %d/%d" % [all.filter(func(q): return Archaeology.has(q.id)).size(), all.size()], kids)

func _refresh_dig() -> void:
	if w.has("dig_ready") and w.dig_ready != Archaeology.ready():
		ui.render()
		return
	if w.has("dig_left") and Archaeology.busy():
		w.dig_left.text = Texts.fmt_time(Archaeology.left())
		w.dig_bar.value = 1.0 - Archaeology.left() / maxf(1.0, float(Archaeology.dig().until) - float(Archaeology.dig().from))
	if w.has("famous"):
		var on := Archaeology.famous()
		w.famous.visible = on != ""
		if on: w.famous.text = Game.t("Famous now: %s, for %s") % [Texts.site_name(on), Texts.fmt_time(Game.s.famous.t)]
