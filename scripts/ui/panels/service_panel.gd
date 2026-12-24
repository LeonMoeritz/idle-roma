extends UiPanel
## The city service: what is going on, and its station.

func title() -> String: return Game.t(CityService.info().name)

func build() -> Control:
	var q := CityService.info()
	var l := CityService.level()
	var kids := []
	if l and CityService.calls(): kids.append(_now(q))
	var pips: Array = []
	for i in CityService.MAX: pips.append(panel(GOLD2 if i < l else Color("#dcc193"), 3, 14, 3, []))
	var right: Control = label(Game.t("Max"), 16, Color("#35a05a"), HEAD)
	if l == 0: right = price_button("service_c", CityService.COST, CityService.improve)
	elif l < CityService.MAX:
		right = press(row(5, [icon("heart", 24), label(str(CityService.HEARTS[l]), 16, BROWN, HEAD)]), 42, GOLD, GOLD2, CityService.improve, 13, 10)
		right.custom_minimum_size.x = 104
		w.more = right
	var body := column(5, [row(3, pips), paragraph(Game.t(q.text))])
	if l: body.add_child(paragraph(CityService.guard_text(l), 14, INK))
	kids.append(item(q.icon, Game.t("Station"), body, right))
	if l < CityService.MAX:
		var gain := CityService.guard_text(l + 1)
		if CityService.calls(): gain += "\n" + Game.t("When the crew helps: %d hearts, or %d s of double takings.") % [CityService.REWARD[l], roundi(CityService.RUSH[l])]
		if CityService.calls() and l == CityService.MAX - 1: gain += "\n" + Game.t("The crew also sets off by itself if you do not choose.")
		kids.append(item("up", Game.t("Next level") if l else Game.t("With a station"), paragraph(gain), Control.new()))
	if l and CityService.calls(): kids.append(paragraph(Game.t("Helped so far: %d") % int(Game.s.get("helped", 0)), 14))
	return column(8, kids)

## What has happened, and the two ways to deal with it.
func _now(q: Dictionary) -> Control:
	var c := CityService.job
	if c.is_empty(): return panel(SAND, 14, 12, 9, [paragraph(Game.t("All is quiet. When something happens, you hear from us."), 14)])
	var rows := [label(Game.t("We are needed!") if c.state == "open" else Game.t("The crew is on its way."), 19, INK, HEAD), paragraph(Game.t(q["call"]) % Texts.site_name(c.site), 15, INK)]
	if c.state == "open":
		rows.append(_way("heart", q.hearts, Game.t("+%d hearts") % CityService.reward(), "hearts"))
		rows.append(_way("cash", q.rush, Game.t("Guests there pay double for %d s") % roundi(CityService.rush_time()), "rush"))
	return panel(Color("#ffe3b0"), 14, 12, 9, [column(7, rows)])

func _way(pic: String, name: String, gain: String, what: String) -> Control:
	return press(row(9, [icon(pic, 32), wide(column(-3, [line(label(Game.t(name), 17, BROWN, HEAD)), line(label(gain, 13, BROWN))]))]), 54, GOLD, GOLD2, func(): CityService.choose(what))

func refresh() -> void:
	if w.has("more"): w.more.disabled = not CityService.can_buy()
