extends ItemPanel
## The town hall: its level, who waits at the door, and three pages: the items in it and all others the player has, the policies,
## and the collection with everything there is to find. Also a page of Build. The rules: game/town_hall.gd, game/items.gd, game/policies.gd.

func title() -> String: return Game.t("Town hall")

func build() -> Control:
	var kids: Array = []
	if TownHall.visitor(): kids.append(_visitor(TownHall.visitor()))
	kids.append(_level())
	kids.append(choice([["items", Game.t("Items")], ["policies", Game.t("Policies")], ["album", Game.t("Collection")]], ui.hall_page, func(v):
		ui.hall_page = v
		ui.item = ""
		changed()))
	kids += _items() if ui.hall_page == "items" else _policies() if ui.hall_page == "policies" else _album()
	return column(9, kids)

func _level() -> Control:
	var l := TownHall.level()
	var full := l >= TownHall.MAX
	var body := column(4, [stars_row(l, TownHall.MAX), facts([
		fact("gem", "Places for items", str(TownHall.ITEMS[l - 1]), "" if full else str(TownHall.ITEMS[l])),
		fact("heart", "Places for policies", str(TownHall.POLICIES[l - 1]), "" if full or TownHall.POLICIES[l] == TownHall.POLICIES[l - 1] else str(TownHall.POLICIES[l]))])])
	return item("townhall", Game.t("Town hall of %s") % Texts.city_name(), body, label(Game.t("Max"), 16, GREEN, HEAD) if full else price_button("hall_c", TownHall.cost(), TownHall.improve))

# ---- somebody special at the door ----
func _visitor(id: String) -> Control:
	w.stay = label("", 13, BROWN)
	var n := TownHall.price_of(id)
	var hire := price_button(str(n), n, func():
		if TownHall.hire(): changed("up"), true)
	var no := press(line_free(label(Game.t("Sure?" if ui.sure else "No, thanks"), 13, RED2 if ui.sure else SOFT)), 40, Color("#ffedbd"), Color("#ffedbd"), func():
		if ui.sure: TownHall.send_away()
		ui.sure = not ui.sure
		changed(), 12, 6)
	no.custom_minimum_size.x = 92
	var c := item_card(id, [middle(label(Game.t("Hire for good"), 15, BROWN, HEAD)), no, hire], Color("#ffe39a"))
	return column(3, [row(6, [line(label(Game.t("Somebody waits at the door!"), 17, RED2, HEAD)), w.stay]), c])

# ---- the items ----
func _items() -> Array:
	var here := Items.placed()
	var places := row(6, [])
	var many: int = TownHall.ITEMS[-1]
	var size := mini(52, int((room() + 6) / many) - 6)      # all of them in one row, on a narrow phone too
	for i in many:
		if i < here.size(): places.add_child(tile(here[i], size))
		else: places.add_child(_place(i < TownHall.item_places(), size))
	var kids: Array = [places]
	if ui.item in here: kids.append(_card(ui.item))
	for s in Items.sets_in(): kids.append(panel(TILES[3], 12, 11, 7, [column(2, [label(Game.t("Set complete: %s") % s.name[1 if Game.lang == "de" else 0], 15, TONES[3], HEAD), effects(s)])]))
	var rest: Array = []
	for id in Items.all:
		if not Items.has(id) or id in here: continue
		var n := Items.spare(id)
		rest.append({"id": id, "count": n, "from": Items.in_cities(id)[0] if n == 0 else ""})
	rest.sort_custom(func(a, b): return Items.item(a.id).rare > Items.item(b.id).rare if Items.item(a.id).rare != Items.item(b.id).rare else a.id < b.id)
	if rest.is_empty() and here.is_empty(): kids.append(paragraph(Game.t("No items yet. Your specialist goes looking for them, and special people come to cities that are praised and attractive."), 14))
	elif rest: kids.append(group(Game.t("Depot, for all cities"), [tiles(rest, _card)]))
	var others: Array = [paragraph(Game.t("Items work in the city whose town hall they stand in. Moving them costs nothing."), 13)]
	others.append(link(Game.t(Specialist.info().house) + " – " + Game.t(Specialist.info().name), ui.open_lab) if Discovery.knows("lab") else locked("lab"))
	return kids + others

## A free place, or one that a higher level opens.
func _place(open: bool, size: int) -> Control:
	var p := panel(Color("#f3e2bf") if open else Color("#e9d9ba"), 13, 0, 0, [])
	p.custom_minimum_size = Vector2(size, size)
	if open:
		var plus := label("+", 24, Color("#c9ad7c"), HEAD)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(plus)
	else:
		var lock := icon("lock", 22)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lock.modulate = Color(0.5, 0.38, 0.28, 0.5)
		p.add_child(lock)
	return p

func _card(id: String) -> Control:
	var buttons: Array = []
	if id in Items.placed(): buttons.append(gold(Game.t("Take out"), func():
		if Items.take_out(id): changed()))
	else:
		var full := Items.places_left() <= 0
		if Items.spare(id) > 0: buttons.append(gold(Game.t("No place free") if full else Game.t("Put in the town hall"), func():
			if Items.place(id): changed("up"), full))
		elif Items.has(id): buttons.append(gold(Game.t("No place free") if full else Game.t("Fetch from %s") % Texts.city_name(Items.in_cities(id)[0]), func():
			if Items.fetch(id): changed("up"), full))
	if Items.can_sell(id): buttons.append(press(row(5, [label(Game.t("Sell one"), 14), icon("gem", 20), label("+%d" % Items.WORTH[Items.item(id).rare], 15, INK, HEAD)]), 40, Color("#f6dfb4"), Color("#f6dfb4"), func():
		if Items.sell(id): changed(), 13, 10))
	if Items.can_sell(id): buttons[-1].custom_minimum_size.x = 132
	return item_card(id, buttons)

# ---- the collection ----
func _album() -> Array:
	var kids: Array = []
	for c: String in Game.cities: kids.append(_page(Texts.city_name(c), Items.things_of(c)))
	kids.append(_page(Game.t("Special people"), Items.people()))
	var sets: Array = []
	for s in Items.book.sets:
		var three := row(6, s.items.map(func(id): return tile(id, 46, 0, "", Items.has(id), false)))
		var on: bool = s in Items.sets_in()
		sets.append(panel(TILES[3] if on else SAND, 14, 11, 8, [column(5, [label(s.name[1 if Game.lang == "de" else 0], 16, INK, HEAD), row(10, [three, middle(effects(s))])])]))
	kids.append(group(Game.t("Sets: all three in one town hall"), sets))
	return kids

func _page(name: String, list: Array) -> Control:
	return group(name + "  %d/%d" % [list.filter(func(q): return Items.has(q.id)).size(), list.size()], [tiles(list.map(func(q): return {"id": q.id, "count": Items.owned(q.id), "known": Items.has(q.id)}), func(id): return _card(id) if Items.has(id) else unknown(id))])

## What can be said about something nobody has found yet.
func unknown(id: String) -> Control:
	var q := Items.item(id)
	var where := Game.t("Somebody who comes to cities that are praised and attractive.") if Items.is_person(id) else Game.t("Still hidden somewhere in %s.") % Texts.city_name(q.city)
	if Items.is_person(id) and q.has("city"): where = Game.t("Somebody who only comes to %s.") % Texts.city_name(q.city)
	return panel(SAND, 14, 11, 9, [column(2, [rare_label(q.rare), paragraph(where, 14, INK)])])

# ---- the policies ----
func _policies() -> Array:
	w.hearts = label("", 24, INK, HEAD)
	w.places = paragraph("", 14, INK)
	return [row(8, [icon("heart", 32), w.hearts, w.places])] + Policies.ALL.keys().map(_policy_card)

## What gets better, now and with the next level, and in red the price of it.
func _policy_effects(id: String, l: int) -> Control:
	var p: Dictionary = Policies.ALL[id]
	var brings: Array = []
	for k in p.good:
		var v: Array = p.good[k].map(func(x): return percent(_part(k, x)))
		brings.append(fact(Items.EFFECTS[k][0], Items.EFFECTS[k][1], v[l - 1] if l else "", v[l] if l < Policies.MAX else ""))
	if id == "water" and Game.city == "cairo": brings.append(fact("sun", "Heat stress", percent(-1) if l else "", "" if l else percent(-1)))
	for k in p.bad: brings.append(fact(Items.EFFECTS[k][0], Items.EFFECTS[k][1], percent(_part(k, p.bad[k])), "", RED2))
	return facts(brings)

## The change in it: some are factors, some are added.
func _part(k: String, x: float) -> float: return x if k in ["mood", "seen"] else x - 1.0

## A policy: what it does, its levels, the button for the next one and the switch.
func _policy_card(id: String) -> Control:
	var p: Dictionary = Policies.ALL[id]
	var l := Policies.level(id)
	var on := Policies.is_on(id)
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD)
	if l < Policies.MAX:
		var b := press(row(5, [icon("heart", 24), label(str(Policies.cost(id)), 16, BROWN, HEAD)]), 42, GOLD, GOLD2, func():
			if Policies.improve(id): ui.sound("up"), 13, 10)
		b.custom_minimum_size.x = 92
		w["pol_" + id] = b
		right = b
	var pips: Array = []
	for i in Policies.MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 9, 3, []))
	var body := column(5, [row(3, pips), _policy_effects(id, l)])
	if l:
		var s := switch(Game.t("In force"), on, func():
			if Policies.switch(id): ui.sound("tap"))
		w["sw_" + id] = s
		body.add_child(s)
	var card := item(p.icon, Game.t(p.name), body, right)
	if on: card.add_theme_stylebox_override("panel", style(Color("#ffe08a"), 14, 11, 8))
	return card

func refresh() -> void:
	if w.has("stay"): w.stay.text = Game.t("stays %s more") % Texts.fmt_time(TownHall.visitor_left())
	if not w.has("hearts"): return
	w.hearts.text = Texts.fmt(Happiness.hearts())
	w.places.text = Game.t("%d of %d policies in force") % [Policies.active().size(), Policies.slots()]
	for id in Policies.ALL:
		if w.has("pol_" + id): w["pol_" + id].disabled = Happiness.hearts() < Policies.cost(id)
		if w.has("sw_" + id): w["sw_" + id].modulate.a = 1.0 if Policies.is_on(id) or Policies.active().size() < Policies.slots() else 0.45
