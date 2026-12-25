extends UiPanel
## The nights: how many beds there are and who sleeps in them, what the hotel earns, and its next star.

func title() -> String: return Texts.site_name(Hotel.id())

func build() -> Control:
	var kids := []
	if Hotel.level():
		w.text = paragraph("", 13, SOFT)
		kids = [row(8, [cell("taken", "Beds taken tonight"), cell("earns", "Income per day")]), meter("full", Color("#3d8bea")), w.text,
			row(8, [cell("nights", "Nights per day"), cell("price", "Per night")])]
	else: kids.append(paragraph(Game.t("Without a hotel everybody goes home in the evening."), 14))
	kids += [hotel_card(), paragraph(Texts.site_fact(Hotel.id()), 14)]
	return column(8, kids)

func _set_text(l: Label, text: String) -> void:
	if l.text != text:
		l.text = text

func refresh() -> void:
	if not w.has("taken"): return
	var T := Game.tourism
	# Single pass matching Tourism.sleepers() and Tourism.doing() == "bed" without reduce/Callable allocations.
	var taken: int = 0
	var asleep: int = 0
	for t: Tourism.Tourist in T.all:
		if t.room or t.booked:
			taken += 1
		if t.state == "sleep" or t.state == "inn":
			asleep += 1
	var beds: int = Hotel.beds()
	_set_text(w.taken, "%d / %d" % [taken, beds])
	var full_val: float = float(taken) / maxi(1, beds)
	if w.full.value != full_val:
		w.full.value = full_val
	_set_text(w.earns, Texts.fmt(T.hotel_per_day()))
	_set_text(w.nights, Texts.fmt(roundi(T.nights_per_day())))
	_set_text(w.price, Texts.money(Hotel.price()))
	_set_text(w.text, Game.t("%d asleep now, %d have a room and are still out.") % [asleep, maxi(0, taken - asleep)] + "\n" + Game.t("Guests take their rooms in the evening. Nights so far: %d") % int(Game.s.stats.nights))
