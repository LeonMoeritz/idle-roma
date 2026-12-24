extends UiPanel
## The hotel: its stars, and who sleeps there.

func title() -> String: return Texts.site_name(Hotel.id())

func build() -> Control:
	var kids := [hotel_card()]
	if Hotel.level():
		w.taken = label("", 19, INK, HEAD)
		w.price = paragraph("", 14)
		kids.append(panel(SAND, 14, 12, 9, [column(3, [paragraph(Game.t("Tonight"), 14), w.taken, w.price])]))
	else: kids.append(paragraph(Game.t("Without a hotel everybody goes home in the evening."), 14))
	kids.append(paragraph(Texts.site_fact(Hotel.id()), 14))
	return column(8, kids)

func refresh() -> void:
	if not w.has("taken"): return
	w.taken.text = Game.t("%d of %d beds taken") % [Game.tourism.sleepers(), Hotel.beds()]
	w.price.text = Game.t("A night costs about %s.") % Texts.fmt(Hotel.price()) + "\n" + Game.t("Nights so far: %d") % int(Game.s.stats.nights)
