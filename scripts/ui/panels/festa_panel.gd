extends UiPanel
## Throw a street party.

func title() -> String: return Game.t("Festa")

func build() -> Control:
	var f: Dictionary = Game.data.festa
	var top := panel(SAND, 14, 12, 10, [row(12, [icon("festa", 52), paragraph(Game.t("Throw a street party and every attraction earns double. Parties stack up to %d minutes.") % (f.max / 60), 15, INK)])])
	w.fl = label("", 19, INK, HEAD)
	w.fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := press(row(8, [wide(label(Game.t("Add %d minutes") % (f.seconds / 60), 21, BROWN, HEAD)), icon("gem", 30), label(str(int(f.gems)), 21, BROWN, HEAD)]), 56, GOLD, GOLD2, func(): Economy.start_festa())
	w.fb = go
	return column(10, [top, w.fl, go, paragraph(Game.t("Gems come from goals and %s, who strolls through town now and then. Look for a golden shimmer and tap it.") % Texts.vip_name())])

func refresh() -> void:
	var f: Dictionary = Game.data.festa
	w.fl.text = Game.t("Party on for %s") % Texts.fmt_time(Game.w.festa) if Game.w.festa > 0 else Game.t("No party right now")
	w.fb.disabled = Game.gems < f.gems or Game.w.festa + f.seconds > f.max + 1
