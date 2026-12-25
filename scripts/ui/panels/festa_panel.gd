extends UiPanel
## Throw a street party.

func title() -> String: return Game.t("Festa")

func build() -> Control:
	var f: Dictionary = Game.data.festa
	var top := panel(SAND, 14, 12, 10, [row(12, [icon("festa", 52), paragraph(Game.t("Double income everywhere. Stacks up to %d minutes.") % (f.max / 60), 15, INK)])])
	w.fl = label("", 19, INK, HEAD)
	w.fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := press(row(8, [wide(label(Game.t("Add %d minutes") % (f.seconds / 60), 21, BROWN, HEAD)), icon("gem", 30), label(str(int(f.gems)), 21, BROWN, HEAD)]), 56, GOLD, GOLD2, func(): Economy.start_festa())
	w.fb = go
	var find := press(label(Game.t("Find"), 15, BROWN, HEAD), 36, GOLD, GOLD2, find_famous, 12, 12)
	find.custom_minimum_size.x = 84
	w.famous = panel(Color("#ffe39a"), 14, 12, 9, [row(10, [icon("crown", 34), middle(paragraph(Game.t("%s is in town.") % Texts.vip_name(true), 15, INK)), icon("gem", 24), middle(label("+3", 17, INK, HEAD), false), middle(find, false)])])
	return column(10, [w.famous, top, w.fl, go, paragraph(Game.t("Gems come from goals and %s: tap the golden crown in town.") % Texts.vip_name())])

func refresh() -> void:
	w.famous.visible = ui.famous_here()
	var f: Dictionary = Game.data.festa
	w.fl.text = Game.t("Party on for %s") % Texts.fmt_time(Game.w.festa) if Game.w.festa > 0 else Game.t("No party right now")
	w.fb.disabled = Game.gems < f.gems or Game.w.festa + f.seconds > f.max + 1
