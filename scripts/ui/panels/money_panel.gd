extends UiPanel
## The money: how much there is, and what every sight and service brings in a day.

func title() -> String: return Game.t("Income")

var open: Array = []         # the sights in the list

func build() -> Control:
	w.per_day = label("", 20, GREEN, HEAD)
	var head := row(8, [icon("cash", 36), wide(cash_only("have")), w.per_day])
	var list := column(9, [])
	w.list = list
	open = Game.sites.filter(func(id): return Economy.lv(id) > 0)
	for id in open:
		w["n_" + id] = label("", 12, SOFT)
		var card := press(bar_line("c_" + id, sight_sign(id), Texts.site_name(id), GOLD, line(w["n_" + id])), 66, SAND, SAND, ui.open.bind(id), 14, 10)
		w["card_" + id] = card
		list.add_child(card)
	var others := column(8, [])
	if Hotel.level():
		w.hotel_n = label("", 12, SOFT)
		others.add_child(press(bar_line("hotel", icon("hotel", 36), Texts.site_name(Hotel.id()), GOLD, line(w.hotel_n)), 66, SAND, SAND, _go.bind("hotel"), 14, 10))
	if CityService.level():
		others.add_child(press(bar_line("service", icon(CityService.info().icon, 36), Game.t(CityService.info().name), GOLD, line(label(Game.t("What guests spend more thanks to it"), 12, SOFT))), 66, SAND, SAND, _go.bind("service"), 14, 10))
	if RooftopBar.on():
		others.add_child(panel(SAND, 14, 10, 8, [bar_line("bar", icon("cocktail", 36), Game.t("Rooftop bar"), GOLD, line(label(Game.t("A quarter of what its guests have spent that day"), 12, SOFT)))]))
	others.add_child(panel(SAND, 14, 10, 8, [bar_line("street", icon("gelato", 36), Game.t("In the streets"), GOLD, line(label(Game.t("Market, ice cream, musicians"), 12, SOFT)))]))
	return column(8, [head, heading("Sights, per day"), list, heading("Services, per day"), others,
		paragraph(Game.t("Station, airport, car park and buses sell no tickets. They bring the guests who pay here.")),
		heading("Income, last 2 days"), chart("chart", Color("#35a05a"), Tourism.KEEP)])

func cash_only(n: String) -> Label:
	w[n] = label("", 26, INK, HEAD)
	return w[n]

func _go(m: String) -> void:
	ui.sound("tap")
	if m == "hotel": ui.show_figures(m)
	else: ui.show_panel(m)

func refresh() -> void:
	var T := Game.tourism
	w.have.text = Texts.fmt(Game.coins)
	w.per_day.text = "+" + Texts.fmt(Economy.per_day()) + Game.t("/day")
	var earns := {"street": T.street_per_day()}
	for id in open: earns["c_" + id] = T.site_per_day(id)
	if w.has("hotel"): earns.hotel = T.hotel_per_day()
	if w.has("bar"): earns.bar = T.bar_per_day()
	if w.has("service"): earns.service = T.service_per_day()
	var sum := 0.001
	for k in earns: sum += earns[k]
	for k in earns:
		w[k].text = Texts.fmt(earns[k])
		w[k + "_bar"].value = earns[k] / sum
	for id in open:
		w["n_" + id].text = Game.t("%s guests a day") % Texts.fmt(T.visits_per_day(id)) + ("" if Game.is_open(id) else " · " + Game.t("opens at %s") % Texts.clock_text(Game.site(id).hours[0]))
	if w.has("hotel"): w.hotel_n.text = Game.t("%s nights a day") % Texts.fmt(roundi(T.nights_per_day()))
	var order := open.duplicate()
	order.sort_custom(func(a, b): return earns["c_" + a] > earns["c_" + b])
	for i in order.size(): if w["card_" + order[i]].get_index() != i: w.list.move_child(w["card_" + order[i]], i)
	draw_chart("chart", T.stats().hist_inc)
