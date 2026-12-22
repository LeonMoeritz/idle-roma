extends UiPanel
## City projects and transport.

func title() -> String: return Game.t("Build")

func build() -> Control:
	var tabs := choice([["projects", Game.t("Projects")], ["transit", Game.t("Transport")]], ui.tab, func(v):
		ui.tab = v
		ui.sound("tap")
		ui.render())
	var rows := column(8, [tabs])
	if ui.tab == "projects":
		for t in Economy.transit_list():
			if t.kind == "falls": rows.add_child(_hub_card(t))
		for p in Game.data.city.projects:
			var done := Economy.has_project(p.id)
			var right: Control = label(Game.t("Built"), 16, Color("#35a05a"), HEAD) if done else price_button("pc_" + p.id, p.cost, func(): Economy.build(p.id))
			rows.add_child(item(p.icon, Texts.project_name(p), paragraph(Game.t("%s All income x%s.") % [Texts.project_text(p), str(p.mult)]), right))
		return rows
	if ui.tab == "transit":
		rows.add_child(paragraph(Game.t("Cars bring the first tourists via the parking garage. Later trains and planes bring even more, up to the number of tourists the city holds.")))
		for t in Economy.transit_list():
			if t.kind != "falls": rows.add_child(_hub_card(t))
		return rows
	return rows

## Something with stars that earns no money itself: station, airport, car park, the waterfall.
func _hub_card(t: Dictionary) -> Control:
	var l := Economy.transit_level(t.id)
	var full := l >= Economy.TRANSIT_MAX
	var gain := roundi(Economy.TRANSIT_INTEREST)
	var stars: Array = []
	for i in 5:
		var st := icon("star", 18)
		st.modulate = Color.WHITE if i < l - 1 else Color(0.5, 0.4, 0.35, 0.3)
		stars.append(st)
	var txt := ""
	if t.kind == "falls":
		txt = Texts.transit_text(t)
		if l > 1: txt += " " + (Game.t("Now +%d%% public interest.") % ((l - 1) * gain))
		if not full: txt += "\n" + (Game.t("Next star: +%d%% public interest, so more tourists come.") % gain)
	elif t.kind == "parking":
		txt = Game.t("Cars bring the first tourists. Holds %d cars.") % Game.tourism.garage_slots(l)
		if l > 1: txt += " " + (Game.t("Now +%d%% public interest.") % ((l - 1) * gain))
		if not full: txt += "\n" + (Game.t("Next star: %d cars and +%d%% interest.") % [Game.tourism.garage_slots(l + 1), gain])
	else:
		txt = Game.t("Now +%d%% public interest and a stream of tourists.") % (l * gain) if l else Texts.transit_text(t)
		if not full: txt += "\n" + (Game.t("Next star: +%d%% more interest, a bigger stream.") if l else Game.t("Opening: +%d%% public interest and a stream of tourists.")) % gain
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD) if full else price_button("tc_" + t.id, Economy.transit_cost(t.id), func(): Economy.build_transit(t.id))
	var body := column(3, [row(2, stars), paragraph(txt)] if l else [paragraph(txt)])
	return item(t.kind, Texts.transit_name(t), body, right)
