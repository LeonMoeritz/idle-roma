extends ItemPanel
## The house of the specialist of this city (game/specialist.gd): sending them out, what they have found, the chances, and what is still
## hidden here. At the bottom those of the other cities, to see at a glance who is back.

func title() -> String: return Game.t(Specialist.info().house)

const TRIPS := ["A look around the corner", "A day out", "A great expedition"]

func build() -> Control:
	var l := Specialist.level()
	var kids: Array = []
	if not Specialist.last.is_empty() and Specialist.last.city == Game.city: kids.append(_found())
	if Specialist.ready(): kids.append(_back(Game.city))
	kids.append(house_card())
	if l:
		if Specialist.away() and not Specialist.ready(): kids.append(_away())
		elif Specialist.idle(): kids.append(_send())
	w.famous = paragraph("", 14, INK)
	kids.append(w.famous)
	var list := Items.things_of(Game.city)
	kids.append(group(Game.t("Hidden in %s") % Texts.city_name() + "  %d/%d" % [list.filter(func(q): return Items.has(q.id)).size(), list.size()], [
		tiles(list.map(func(q): return {"id": q.id, "count": Items.owned(q.id), "known": Items.has(q.id)}), _card),
		paragraph(Game.t("Complete: guests are happier here.") if Game.s.get("whole", false) else Game.t("Find all of them: %d gems, and guests are happier here for good.") % Specialist.PRIZE)]))
	var others: Array = []
	for c: String in Game.cities:
		if c == Game.city or not Specialist.level(c): continue
		others.append(_back(c) if Specialist.ready(c) else _far(c))
	if others: kids.append(group(Game.t("In your other cities"), others))
	if Discovery.knows("hall"): kids.append(link(Game.t("Town hall"), ui.open_hall))
	return column(10, kids)

## The house and who works there. Also in Build.
func house_card(button := true) -> Control:
	var l := Specialist.level()
	var full := l >= Specialist.MAX
	var q := Specialist.info()
	var kids: Array = [stars_row(l, Specialist.MAX)] if l else []
	kids.append(paragraph(Game.t(q.text)))
	var now := Specialist.odds(l)
	var then := Specialist.odds(mini(l + 1, Specialist.MAX))
	var odds := flow(12, [], 3)
	for r in 5:
		var parts: Array = [rare_label(r, 12)]
		if l: parts.append(label("%d%%" % roundi(now[r] * 100), 13, INK, HEAD))
		if not full:
			if l: parts.append(arrow())
			parts.append(label("%d%%" % roundi(then[r] * 100), 13, GREEN, HEAD))
		odds.add_child(row(4, parts))
	kids.append(odds)
	var right: Control = label(Game.t("Max"), 16, GREEN, HEAD) if full else price_button("lab_c", Specialist.cost(), Specialist.improve)
	if not button and l: right = press(label(Game.t("Open"), 16, BROWN, HEAD), 42, GOLD, GOLD2, ui.open_lab, 13, 10)
	if not button and l: right.custom_minimum_size.x = 104
	return item("spec_" + Game.city, Game.t(q.name), column(5, kids), right)

# ---- out and back ----
func _send() -> Control:
	var rows: Array = []
	for i in Specialist.HOURS.size():
		var good := 0.0
		for r in [2, 3, 4]: good += Specialist.best_odds(Specialist.FINDS[i])[r]
		var n: int = Specialist.FINDS[i]
		rows.append(press(row(8, [wide(column(-2, [label(Game.t(TRIPS[i]), 16, BROWN, HEAD), label(Game.t("%d find" if n == 1 else "%d finds") % n + "  ·  " + Game.t("Rare or better: %d%%") % roundi(good * 100), 13, BROWN)])), label(Texts.fmt_time(Specialist.time(i)), 17, BROWN, HEAD)]), 54, GOLD, GOLD2, func():
			if Specialist.start(i): changed()))
	return group(Game.t("Send them out"), rows)

func _away() -> Control:
	w.trip_left = label("", 18, INK, HEAD)
	return panel(Color("#fde9b0"), 14, 12, 9, [column(7, [row(8, [line(label(Game.t("On a journey, back in"), 16, INK, HEAD)), w.trip_left]), meter("trip_bar"),
		text_button(Game.t("Sure? Nothing will be found.") if ui.sure else Game.t("Call back"), func():
			if ui.sure: Specialist.call_off()
			ui.sure = not ui.sure
			changed())])])

func _back(c: String) -> Control:
	return press(row(9, [icon("spec_" + c, 40), wide(column(-3, [label(Game.t("Back from the journey!"), 17, BROWN, HEAD), label(Game.t(Specialist.info(c).name) + ", " + Texts.city_name(c), 13, BROWN)])), label(Game.t("Show me"), 16, BROWN, HEAD)]), 58, GOLD, GOLD2, func():
		if Specialist.collect(c): changed("stage"))

func _far(c: String) -> Control:
	return panel(SAND, 14, 11, 7, [row(9, [icon("spec_" + c, 34), middle(column(-2, [line(label(Texts.city_name(c), 16, INK, HEAD)), label(Game.t(Specialist.info(c).name), 13, SOFT)])), label(Texts.fmt_time(Specialist.left(c)) if Specialist.away(c) else Game.t("Has nothing to do"), 14, SOFT if Specialist.away(c) else RED2)])])

## What they have brought.
func _found() -> Control:
	var kids: Array = [label(Game.t("Brought back"), 17, RED2, HEAD)]
	for q in Specialist.last["items"]:
		var id: String = q.id
		var buttons: Array = []
		if Items.can_place(id): buttons.append(gold(Game.t("Put in the town hall"), func():
			if Items.place(id): changed("up")))
		if Items.can_sell(id): buttons.append(gold(Game.t("Sell one") + "  +%d" % Items.WORTH[Items.item(id).rare], func():
			if Items.sell(id): changed()))
		var c := item_card(id, buttons, Color("#ffe39a") if q.new else SAND)
		kids.append(column(1, [label(Game.t("New!"), 14, GREEN, HEAD), c]) if q.new else c)
	if Specialist.last.whole: kids.append(paragraph(Game.t("The collection is complete! +%d gems, and guests are happier here from now on.") % Specialist.PRIZE, 14, GREEN))
	return column(6, kids)

func _card(id: String) -> Control:
	var q := Items.item(id)
	if not Items.has(id): return panel(SAND, 14, 11, 9, [column(2, [rare_label(q.rare), paragraph(Game.t("Still hidden somewhere in %s.") % Texts.city_name(q.city), 14, INK)])])
	return item_card(id, [gold(Game.t("Put in the town hall"), func():
		if Items.place(id): changed("up"))] if Items.can_place(id) else [])

func refresh() -> void:
	if w.has("trip_left") and Specialist.away():
		w.trip_left.text = Texts.fmt_time(Specialist.left())
		w.trip_bar.value = 1.0 - Specialist.left() / maxf(1.0, float(Specialist.trip().until) - float(Specialist.trip().from))
	if w.has("famous"):
		var on := Specialist.famous()
		w.famous.visible = on != ""
		if on: w.famous.text = Game.t("Famous now: %s, for %s") % [Texts.site_name(on), Texts.fmt_time(Game.s.famous.t)]
