extends UiPanel
## How attractive the city is, and what that brings.

func title() -> String: return Game.t("Attractiveness")

func build() -> Control:
	var n := SpecialGuests.attractiveness()
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100
	bar.value = n
	bar.add_theme_stylebox_override("background", style(Color("#ecd5aa"), 7))
	bar.add_theme_stylebox_override("fill", style(GOLD, 7))
	w.guests = paragraph("", 14, INK)
	w.find = press(label(Game.t("Find"), 15, BROWN, HEAD), 36, GOLD, GOLD2, _find_guest, 12, 12)
	w.find.custom_minimum_size.x = 84
	return column(8, [row(8, [icon("crown", 34), label("%d / 100" % n, 26, INK, HEAD)]), bar,
		panel(SAND, 14, 12, 9, [column(6, [paragraph(Game.t("%s of the arrivals are special guests. They pay %d times as much.") % [SpecialGuests.share(), int(SpecialGuests.SPENDS)]),
			row(8, [w.guests, w.find])])]),
		text_button(Game.t("Decorations"), func():
			ui.sound("tap")
			ui.tab = "decor"
			ui.show_panel("projects"))])

var found := 0
## The camera goes to one after the other.
func _find_guest() -> void:
	var list := SpecialGuests.in_town().filter(func(t): return t.body and not t.body.hidden)
	if list.is_empty(): return
	ui.sound("tap")
	found += 1
	var at: Vector3 = list[found % list.size()].body.pos
	main.camera.look(at.x, at.z, 34.0)

func refresh() -> void:
	var here := SpecialGuests.in_town()
	w.guests.text = Game.t("In town now: %d") % here.size()
	w.find.disabled = not here.any(func(t): return t.body and not t.body.hidden)
