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

func refresh() -> void:
	if not w.has("taken"): return
	var T := Game.tourism
	var taken := T.sleepers()
	w.taken.text = "%d / %d" % [taken, Hotel.beds()]
	w.full.value = float(taken) / maxi(1, Hotel.beds())
	w.earns.text = Texts.fmt(T.hotel_per_day())
	w.nights.text = Texts.fmt(roundi(T.nights_per_day()))
	w.price.text = Texts.money(Hotel.price())
	var asleep := int(T.count(Tourism.doing).get("bed", 0))
	w.text.text = Game.t("%d asleep now, %d have a room and are still out.") % [asleep, maxi(0, taken - asleep)] + "\n" + Game.t("Guests take their rooms in the evening. Nights so far: %d") % int(Game.s.stats.nights)
