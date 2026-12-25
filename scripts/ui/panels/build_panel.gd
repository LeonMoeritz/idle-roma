extends UiPanel
## The sights, city projects, transport, policies and decorations.

const Sights := preload("res://scripts/ui/panels/sights_panel.gd")
var sights: Sights           # the page with the sights, while it is open

var badges := {}             # page -> the red number on its button

func _show_badges() -> void:
	for p in badges: count(badges[p], ui.build_badges.get(p, 0))

func title() -> String: return Game.t("Build")

func build() -> Control:
	var tabs := choice([["sights", Game.t("dock_list") if Game.lang == "de" else Game.t("Sights")], ["projects", Game.t("Projects")], ["transit", Game.t("Transport")], ["policies", Game.t("Policies")], ["decor", Game.t("Decor")]], ui.tab, func(v):
		ui.tab = v
		ui.sound("tap")
		ui.render())
	var pages := ["sights", "projects", "transit", "policies", "decor"]
	for i in pages.size():      # the number of the button in the bar, here for each page
		var b := badge(20, 12)
		tabs.get_child(0).get_child(i).add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.offset_right = 4
		b.offset_top = -13      # above the word
		b.offset_bottom = 7
		badges[pages[i]] = b
	_show_badges()
	var rows := column(8, [Control.new(), tabs])      # a gap above, so that the numbers are not cut off
	if ui.tab == "sights":
		sights = Sights.new()
		sights.ui = ui
		sights.main = main
		rows.add_child(sights.build())
		return rows
	if ui.tab == "projects":
		for t in Economy.transit_list():
			if t.kind == "falls": rows.add_child(_hub_card(t))
		if Hotel.exists(): rows.add_child(hotel_card())
		var shown := not CityService.exists() or not CityService.calls()      # the city service stands among them by its price; Rome's workshop is only on the map
		for p in Game.data.city.projects:
			if p.id == "bus": continue      # stands with the transport
			if not shown and p.cost > CityService.cost():
				shown = true
				rows.add_child(_service_card())
			var done := Economy.has_project(p.id)
			var right: Control = label(Game.t("Built"), 16, Color("#35a05a"), HEAD) if done else price_button("pc_" + p.id, p.cost, func(): Economy.build(p.id))
			rows.add_child(item(p.icon, Texts.project_name(p), _income(p, done), right))
		return rows
	if ui.tab == "transit":
		for t in Economy.transit_list():
			if t.kind != "falls": rows.add_child(_hub_card(t))
			if t.kind == "parking": rows.add_child(_bus_card())
		return rows
	if ui.tab == "decor":
		for q in Gems.list(): rows.add_child(_decor_card(q))
		return rows
	w.hearts = label("", 24, INK, HEAD)
	w.places = paragraph("", 14, INK)
	rows.add_child(row(8, [icon("heart", 32), w.hearts, w.places]))
	for id in Policies.ALL: rows.add_child(_policy_card(id))
	return rows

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

## What a policy changes: picture and name of everything in Policies.ALL.
const EFFECTS := {
	"spend": ["cash", "Guests spend"], "room": ["person", "Room in town"], "desk": ["ticket", "Ticket speed"], "mood": ["smile", "Mood"],
	"evening": ["moon", "Income from 18:00"], "morning": ["sun", "Income before noon"], "seen": ["cash", "Per sight seen"],
	"visit": ["clock", "Length of visits"], "wait": ["clock", "Waiting stress"], "hearts": ["heart", "Hearts"],
}

## What gets better, now and with the next level, and in red the price of it.
func _effects(id: String, l: int) -> Control:
	var p: Dictionary = Policies.ALL[id]
	var brings: Array = []
	for k in p.good:
		var v: Array = p.good[k].map(func(x): return percent(_part(k, x)))
		brings.append(fact(EFFECTS[k][0], EFFECTS[k][1], v[l - 1] if l else "", v[l] if l < Policies.MAX else ""))
	if id == "water" and Game.city == "cairo": brings.append(fact("sun", "Heat stress", percent(-1) if l else "", "" if l else percent(-1)))
	for k in p.bad: brings.append(fact(EFFECTS[k][0], EFFECTS[k][1], percent(_part(k, p.bad[k])), "", RED2))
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
	var body := column(5, [row(3, pips), _effects(id, l)])
	if l:
		var s := switch(Game.t("In force"), on, func():
			if Policies.switch(id): ui.sound("tap"))
		w["sw_" + id] = s
		body.add_child(s)
	var card := item(p.icon, Game.t(p.name), body, right)
	if on: card.add_theme_stylebox_override("panel", style(Color("#ffe08a"), 14, 11, 8))
	return card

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
	if sights:
		sights.refresh_prices()
		sights.refresh()
		return
	if not w.has("hearts"): return
	w.hearts.text = Texts.fmt(Happiness.hearts())
	w.places.text = Game.t("%d of %d policies in force") % [Policies.active().size(), Policies.slots()]
	for id in Policies.ALL:
		if w.has("pol_" + id): w["pol_" + id].disabled = Happiness.hearts() < Policies.cost(id)
		if w.has("sw_" + id): w["sw_" + id].modulate.a = 1.0 if Policies.is_on(id) or Policies.active().size() < Policies.slots() else 0.45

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
