extends UiPanel
## The sights, city projects, transport, the town hall and decorations.

const Sights := preload("res://scripts/ui/panels/sights_panel.gd")
const Hall := preload("res://scripts/ui/panels/hall_panel.gd")
const Lab := preload("res://scripts/ui/panels/lab_panel.gd")
var page: UiPanel            # the page with the sights or the town hall, while it is open: a panel of its own

var badges := {}             # page -> the red number on its button

func _show_badges() -> void:
	for p in badges: count(badges[p], ui.build_badges.get(p, 0), Discovery.new_at("tab", p))

func title() -> String: return Game.t("Build")

## The tabs stay where they are while the page below them scrolls. All are there from the start, those that open later with a lock.
func head() -> Control:
	var tabs := choice([["sights", Game.t("dock_list") if Game.lang == "de" else Game.t("Sights")], ["projects", Game.t("Projects")], ["transit", Game.t("Transport")], ["hall", Game.t("Town hall")], ["decor", Game.t("Decor")]], ui.tab, func(v):
		ui.tab = v
		ui.sound("tap")
		ui.render())
	var pages := ["sights", "projects", "transit", "hall", "decor"]
	for i in pages.size():      # the number of the button in the bar, here for each page
		var tab: Control = tabs.get_child(0).get_child(i)
		var b: Control = badge(20, 12)
		if not ui.knows_tab(pages[i]):
			tab.get_child(0).modulate.a = 0.5
			b = icon("lock", 20)
		tab.add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.offset_right = 4
		b.offset_top = -13      # above the word
		b.offset_bottom = 7
		if ui.knows_tab(pages[i]): badges[pages[i]] = b
	_show_badges()
	var gap := Control.new()      # so that the numbers stay clear of the title
	gap.custom_minimum_size.y = 5
	return column(0, [gap, tabs])

func build() -> Control:
	var rows := column(8, [])
	if not ui.knows_tab(ui.tab):
		rows.add_child(locked(ui.tab))
		return rows
	if ui.tab == "sights":
		_show(Sights.new(), rows)
		return rows
	if ui.tab == "projects":
		for t in Economy.transit_list():
			if t.kind == "falls": rows.add_child(_hub_card(t) if Discovery.knows("transit") else locked("transit", t.kind, Texts.transit_name(t)))
		if Hotel.exists(): rows.add_child(hotel_card() if Discovery.knows("hotel") else locked("hotel"))
		if Discovery.knows("lab"): rows.add_child(_lab_card())
		var next := 3 if Economy.stars() < Discovery.FEW else 99      # so many that are not built yet
		var shown := not CityService.exists() or not CityService.calls()      # the city service stands among them by its price; Rome's workshop is only on the map
		for p in Game.data.city.projects:
			if p.id == "bus": continue      # stands with the transport
			if not shown and p.cost > CityService.cost():
				shown = true
				rows.add_child(_service_card() if Discovery.knows("service") else locked("service"))
			var done := Economy.has_project(p.id)
			if not done: next -= 1
			if next < 0 and not done: continue
			var right: Control = label(Game.t("Built"), 16, Color("#35a05a"), HEAD) if done else price_button("pc_" + p.id, p.cost, func(): Economy.build(p.id))
			rows.add_child(item(p.icon, Texts.project_name(p), _income(p, done), right))
		if not Discovery.knows("lab"): rows.add_child(locked("lab"))
		return rows
	if ui.tab == "transit":
		for t in Economy.transit_list():
			if t.kind != "falls": rows.add_child(_hub_card(t))
			if t.kind == "parking": rows.add_child(_bus_card())
		return rows
	if ui.tab == "hall":
		_show(Hall.new(), rows)
		return rows
	for q in Gems.list(): rows.add_child(_decor_card(q))
	return rows

func _show(p: UiPanel, rows: Container) -> void:
	page = p
	page.ui = ui
	page.main = main
	rows.add_child(page.build())

## The house of the specialist, as in its own panel. Its price button belongs to this one.
func _lab_card() -> Control:
	var lab := Lab.new()
	lab.ui = ui
	lab.main = main
	var card: Control = lab.house_card(false)
	prices += lab.prices
	return card

func _service_card() -> Control:
	var q := CityService.info()
	var l := CityService.level()
	var b: Control = price_button("service_c", CityService.cost(), CityService.improve) if l == 0 else press(label(Game.t("Station"), 16, BROWN, HEAD), 42, GOLD, GOLD2, ui.open_service, 13, 10)
	b.custom_minimum_size.x = 104
	return item(q.icon, Game.t(q.name), column(4, [paragraph(Game.t(q.text)), service_facts()] if l == 0 else [service_facts()]), b)

## What a project does to all income, green as long as it is not built.
func _income(p: Dictionary, done: bool) -> Control:
	var times := percent(p.mult - 1.0)
	return facts([fact("cash", "All income", times if done else "", "" if done else times)])

func _decor_card(q: Dictionary) -> Control:
	var n := SpecialGuests.attractiveness()
	var more := n + int(q.points)
	var up := Gems.is_up(q.id)
	var text := column(4, [paragraph(Gems.text(q)), facts([fact("crown", "Attractiveness", "+%d" % int(q.points))] if up else [fact("crown", "Attractiveness", str(n), str(more)), fact("bag", "Special guests", SpecialGuests.share(n), SpecialGuests.share(more))])])
	if not Gems.has(q.id): return item(q.icon, Game.t(q.name), text, price_button(str(int(q.cost)), q.cost, func():
		if Gems.buy(q.id):
			ui.sound("up")
			ui.render(), true))
	return item(q.icon, Game.t(q.name), column(5, [text, switch(Game.t("On show"), Gems.is_up(q.id), func():
		if Gems.switch(q.id):
			ui.sound("tap")
			ui.render())]), label(Game.t("Bought"), 16, Color("#35a05a"), HEAD))

func refresh() -> void:
	_show_badges()
	if page:
		page.refresh_prices()
		page.refresh()
		return

## The bus service: every star puts more seats into each bus.
func _bus_card() -> Control:
	var p := Economy.project("bus")
	var l := Economy.bus_level()
	var full := l >= Economy.HUB_MAX
	var brings := [fact("seat", "Seats per bus", str(Economy.bus_seats()) if l else "", "" if full else str(Economy.bus_seats(l + 1))), _room(Tourism.hub_room(l, Tourism.BUS_FIRST), -1 if full else Tourism.hub_room(l + 1, Tourism.BUS_FIRST))]
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("bus_c", Economy.bus_cost(), Economy.improve_bus)
	return item(p.icon, Texts.project_name(p), column(4, [stars_row(l) if l else paragraph(Game.t("Faster trips through town.")), facts(brings)]), right)

## The room in town something makes, and with the next star (-1: there is none).
func _room(now: int, next: int) -> Control: return fact("person", "Room in town", "+%d" % now if now else "", "+%d" % next if next >= 0 else "")

const WAYS := {"parking": "car", "train": "train", "plane": "plane"}      # who comes there, as Tourism.rate() calls them

## Something with stars that earns no money itself: station, airport, car park, the waterfall.
func _hub_card(t: Dictionary) -> Control:
	var l := Economy.transit_level(t.id)
	var full := l >= Economy.transit_max(t.id)
	var brings: Array = []
	if t.kind == "parking": brings.append(fact("car", "Parking spaces", str(Game.tourism.garage_slots(l)), "" if full else str(Game.tourism.garage_slots(l + 1))))
	if Economy.starts_open(t.id):
		var gain := Tourism.PARKING_ROOM if t.kind == "parking" else Tourism.HUB_ROOM
		var now := (l - 1) * gain
		if now or not full: brings.append(_room(now, -1 if full else now + gain))
	else: brings.append(_room(Tourism.hub_room(l), -1 if full else Tourism.hub_room(l + 1)))
	if not full and WAYS.has(t.kind): brings.append(fact("bag", "Arrivals", "", percent(Game.tourism.more_arrivals(WAYS[t.kind]))))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("tc_" + t.id, Economy.transit_cost(t.id), func(): Economy.build_transit(t.id))
	return item(t.kind, Texts.transit_name(t), column(4, [stars_row(Economy.transit_stars(t.id)), facts(brings)] if l else [facts(brings)]), right)
