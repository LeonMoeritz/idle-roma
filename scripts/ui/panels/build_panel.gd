extends UiPanel
## City projects, transport and policies.

func title() -> String: return Game.t("Build")

func build() -> Control:
	var tabs := choice([["projects", Game.t("Projects")], ["transit", Game.t("Transport")], ["policies", Game.t("Policies")]], ui.tab, func(v):
		ui.tab = v
		ui.sound("tap")
		ui.render())
	var rows := column(8, [tabs])
	if ui.tab == "projects":
		for t in Economy.transit_list():
			if t.kind == "falls": rows.add_child(_hub_card(t))
		if Hotel.exists(): rows.add_child(hotel_card())
		var shown := not CityService.exists() or not CityService.calls()      # the city service stands among them by its price; Rome's workshop is only on the map
		for p in Game.data.city.projects:
			if p.id == "bus": continue      # stands with the transport
			if not shown and p.cost > CityService.COST:
				shown = true
				rows.add_child(_service_card())
			var done := Economy.has_project(p.id)
			var right: Control = label(Game.t("Built"), 16, Color("#35a05a"), HEAD) if done else price_button("pc_" + p.id, p.cost, func(): Economy.build(p.id))
			rows.add_child(item(p.icon, Texts.project_name(p), paragraph(Texts.project_use(p)), right))
		return rows
	if ui.tab == "transit":
		for t in Economy.transit_list():
			if t.kind != "falls": rows.add_child(_hub_card(t))
			if t.kind == "parking": rows.add_child(_bus_card())
		return rows
	w.hearts = label("", 24, INK, HEAD)
	w.places = paragraph("", 14, INK)
	rows.add_child(row(8, [icon("heart", 32), w.hearts, w.places]))
	for id in Policies.ALL: rows.add_child(_policy_card(id))
	return rows

func _service_card() -> Control:
	var q := CityService.info()
	var l := CityService.level()
	var b: Control = price_button("service_c", CityService.COST, CityService.improve) if l == 0 else press(label(Game.t("Station"), 16, BROWN, HEAD), 42, GOLD, GOLD2, ui.open_service, 13, 10)
	b.custom_minimum_size.x = 104
	return item(q.icon, Game.t(q.name), paragraph(Game.t(q.text) if l == 0 else CityService.guard_text(l)), b)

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
	var body := column(5, [row(3, pips), paragraph(Game.t(p.text))])
	if l:
		var s := switch(Game.t("In force"), on, func():
			if Policies.switch(id): ui.sound("tap"))
		w["sw_" + id] = s
		body.add_child(s)
	var card := item(p.icon, Game.t(p.name), body, right)
	if on: card.add_theme_stylebox_override("panel", style(Color("#ffe08a"), 14, 11, 8))
	return card

func refresh() -> void:
	if not w.has("hearts"): return
	w.hearts.text = Texts.fmt(Happiness.hearts())
	w.places.text = Game.t("%d of %d policies in force") % [Policies.active().size(), Policies.slots()]
	for id in Policies.ALL:
		if w.has("pol_" + id): w["pol_" + id].disabled = Happiness.hearts() < Policies.cost(id)
		if w.has("sw_" + id): w["sw_" + id].modulate.a = 1.0 if Policies.is_on(id) or Policies.active().size() < Policies.slots() else 0.45

func _stars(l: int) -> Control:
	var stars: Array = []
	for i in 5:
		var st := icon("star", 18)
		st.modulate = Color.WHITE if i < l - 1 else Color(0.5, 0.4, 0.35, 0.3)
		stars.append(st)
	return row(2, stars)

## The bus service: every star puts more seats into each bus.
func _bus_card() -> Control:
	var p := Economy.project("bus")
	var l := Economy.bus_level()
	var full := l >= Economy.TRANSIT_MAX
	var txt := Texts.project_use(p) if not l else Game.t("%d seats per bus.") % Economy.bus_seats() + " " + Game.t("Room for +%d tourists.") % (Tourism.BUS_ROOM + (l - 1) * Tourism.HUB_ROOM)
	if not full: txt += "\n" + (Game.t("Next star: %d seats, +%d tourists.") if l else Game.t("Opening: %d seats, +%d tourists.")) % [Economy.bus_seats(l + 1), Tourism.HUB_ROOM if l else Tourism.BUS_ROOM]
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("bus_c", Economy.bus_cost(), Economy.improve_bus)
	return item(p.icon, Texts.project_name(p), column(3, [_stars(l), paragraph(txt)] if l else [paragraph(txt)]), right)

## Something with stars that earns no money itself: station, airport, car park, the waterfall.
func _hub_card(t: Dictionary) -> Control:
	var l := Economy.transit_level(t.id)
	var full := l >= Economy.TRANSIT_MAX
	var gain := Tourism.PARKING_ROOM if t.kind == "parking" else Tourism.HUB_ROOM
	var room := Game.t("Room for +%d tourists.")
	var lines: Array[String] = []      # what it does now, what the next star adds
	if t.kind == "falls":
		if l > 1: lines.append(room % ((l - 1) * gain))
		if not full: lines.append(Game.t("Next star: +%d tourists.") % gain)
	elif t.kind == "parking":
		lines.append(Game.t("Holds %d cars.") % Game.tourism.garage_slots(l) + (" " + room % ((l - 1) * gain) if l > 1 else ""))
		if not full: lines.append(Game.t("Next star: %d cars, +%d tourists.") % [Game.tourism.garage_slots(l + 1), gain])
	else:
		if l: lines.append(Game.t("More arrivals, room for +%d tourists.") % (l * gain))
		if not full: lines.append((Game.t("Next star: +%d tourists.") if l else Game.t("Opening: more arrivals, +%d tourists.")) % gain)
	var txt := "\n".join(lines)
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("tc_" + t.id, Economy.transit_cost(t.id), func(): Economy.build_transit(t.id))
	var body := column(3, [_stars(l), paragraph(txt)] if l else [paragraph(txt)])
	return item(t.kind, Texts.transit_name(t), body, right)
