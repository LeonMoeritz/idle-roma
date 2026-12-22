extends UiPanel
## What makes up the public interest.

func title() -> String: return Game.t("Public interest")

func build() -> Control:
	var p := Economy.interest_parts()
	var pct := label("%d%%" % roundi(p.total), 34, INK, HEAD)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100
	bar.value = minf(100.0, p.total)
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	bar.add_theme_stylebox_override("fill", style(GOLD, 7, 0, 0, GOLD2, 4))
	var st_sub := Game.t("%d star × %d%%" if p.stars_count == 1 else "%d stars × %d%%") % [p.stars_count, roundi(Economy.STAR_INTEREST)]
	var tr_sub := Game.t("Parking garage, buses, trains and planes push interest and bring more tourists.")
	var rows := [
		row(10, [dark(icon("person", 38)), wide(column(-2, [label(Texts.city_name(), 18, INK, HEAD), paragraph(Game.t("Public interest regulates how many tourists visit the city."), 13, SOFT)])), pct]),
		bar,
		item("temple", Game.t("Base interest"), paragraph(Game.t("Every city attracts visitors from day one.")), label("%d%%" % roundi(p.base), 18, INK, HEAD)),
		item("star", Game.t("Star levels"), paragraph(st_sub), label("+%d%%" % roundi(p.stars), 18, Color("#35a05a"), HEAD)),
		item("bus", Game.t("Public transport"), paragraph(tr_sub), label("+%d%%" % roundi(p.transport), 18, Color("#35a05a") if p.transport > 0 else SOFT, HEAD)),
		paragraph(Game.t("%d tourists in town, room for %d.") % [Game.tourism.in_city(), Game.tourism.city_cap()], 14, INK),
		text_button(Game.t("Tourist statistics"), func():
			ui.sound("tap")
			ui.show_panel("stats")),
	]
	return column(8, rows)
