extends UiPanel
## Two pages: Game for everybody, and Developer.

func title() -> String: return Game.t("Settings")

func build() -> Control:
	if not _dev(): return _settings_game()
	return column(12, [choice([["game", Game.t("Game")], ["dev", Game.t("Developer")]], ui.page, func(v):
		ui.page = v
		ui.sure = false
		ui.sound("tap")
		ui.render()), _settings_dev() if ui.page == "dev" else _settings_game()])

## The developer page is there while the game is being made: in Godot and on the test page, but not in the app of a store.
func _dev() -> bool: return OS.is_debug_build() or OS.has_feature("web")

func _settings_game() -> Control:
	var last := text_button(Game.t("Tap again to erase all progress" if ui.sure else "Start over"), func():
		if not ui.sure:
			ui.sure = true
			ui.render()
			return
		main.start_over(), Color("#fbd6c9"))
	return column(16, [
		group(Game.t("Language"), [choice([["en", "English"], ["de", "Deutsch"]], Game.lang, func(v):
			ui.sound("tap")
			Game.set_lang(v))]),
		group(Game.t("Sound"), [switch(Game.t("Sounds"), not ui.sounds.muted, func(): ui.sounds.muted = not ui.sounds.muted; Game.w.muted = ui.sounds.muted; ui.sound("tap"); ui.render())]),
		group(Game.t("Graphics"), [choice([["auto", Game.t("Automatic")], ["high", Game.t("High")], ["medium", Game.t("Medium")], ["low", Game.t("Low")]], Game.w.get("quality", "auto"), func(v):
			main.quality.choose(v)
			ui.sound("tap")
			ui.render()), paragraph(Game.t("Lower runs faster and saves battery.")),
			switch(Game.t("Limit to 60 FPS"), not Game.w.get("uncapped", false), func():
				Game.w.uncapped = not Game.w.get("uncapped", false)
				Quality.limit()
				Game.save()
				ui.sound("tap")
				ui.render()),
			paragraph(Game.t("Without it: smoother, but uses more battery."))]),
		group(Game.t("Picture effects"), [choice([["off", Game.t("Off")], ["tiny", Game.t("Miniature")], ["film", Game.t("Cinema")]], Lens.kind(), func(v):
			Game.w.lens = v
			Game.save()
			ui.sound("tap")
			ui.render()), paragraph(Game.t("Miniature: soft in front and behind, like a photo of a model. Cinema: lights shine and the picture bulges a little as well."))]),
		_size(),
		group(Game.t("Your city"), [link(Game.t("Tourist statistics"), func(): ui.sound("tap"); ui.show_panel("stats"))]),
		group(Game.t("Controls"), [paragraph(Game.t("Drag to move, pinch to zoom, twist two fingers to turn the map. Slide both fingers up or down to look from higher up or from the side." if DisplayServer.is_touchscreen_available() else "Drag to move, scroll to zoom, right-click drag to turn and tilt (or Q, E and R, F). 1 to 5 open menus, Esc closes."), 14)]),
		group(Game.t("Progress"), [link(Game.t("Show the tutorial again"), func():
			ui.sound("tap")
			Game.w.tutorial = 0
			ui.close()), last]),
		group(Game.t("Maps"), [paragraph(Game.t("The streets follow the real cities, much simplified. Map data: © OpenStreetMap contributors (ODbL)."))])])

## How large text and buttons are: on a computer only, a phone knows the size of its screen.
func _size() -> Control:
	if GameUI.touch(): return Control.new()
	return group(Game.t("Size of the menus"), [choice([["s", Game.t("Small")], ["m", Game.t("Normal")], ["l", Game.t("Large")], ["xl", Game.t("Very large")]], Game.w.get("ui_size", "m"), func(v):
		Game.w.ui_size = v
		Game.save()
		ui.sound("tap")
		GameUI.fit(ui.get_window())
		ui.render())])

func _settings_dev() -> Control:
	var look := [choice([["6", Game.t("Dawn")], ["12", Game.t("Noon")], ["18.3", Game.t("Sunset")], ["21", Game.t("Evening")], ["1", Game.t("Night")]], "", func(v):
		Game.day = float(v) * 30
		ui.sound("tap"))]
	if Game.has_seasons():
		var names := []
		for i in 4: names.append([str(i), Game.t(Game.SEASONS[i])])
		look.append(choice(names, str(int(Game.year)), func(v):
			Game.year = int(v) + 0.02
			ui.sound("tap")
			ui.render()))
	if Weather.stormy_season(): look.append(link(Game.t("Brew up a thunderstorm"), func():
		main.weather.brew()
		ui.sound("tap"), "+"))
	var streets := []
	if Game.city == "gastein": streets.append(link(Game.t("Send the racing cyclists"), func():
		main.traffic.send_racers()
		ui.sound("tap"), "+"))
	var kids := [group(Game.t("Speed"), [switch(Game.t("Show frame rate"), ui.show_fps, func(): ui.show_fps = not ui.show_fps; ui.sound("tap"); ui.render()), _chip(), link(Game.t("Speed test (half a minute)"), func():
		ui.sound("tap")
		ui.close()
		main.add_child(PerfTest.new(main)), ">")]),
		group(Game.t("Time and season" if Game.has_seasons() else "Time of day"), look),
		group(Game.t("Show all sights at a stage"), [choice([["0", Game.t("Off")], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]], str(main.preview), func(v):
			main.set_preview(int(v))
			ui.render())])]
	kids.append(group(Game.t("Stress test"), [
		paragraph(Game.t("Tourists in the city at once")),
		choice([["0", Game.t("Normal")], ["500", "500"], ["1000", "1000"], ["2000", "2000"], ["4000", "4000"]], str(Game.stress.people), func(v): _stress("people", int(v))),
		paragraph(Game.t("Cars")),
		choice([["1", Game.t("Normal")], ["2", "× 2"], ["5", "× 5"], ["10", "× 10"]], str(Game.stress.cars), func(v): _stress("cars", int(v))),
		paragraph(Game.t("The city is built anew.")),
		switch(Game.t("Always rush hour"), Game.stress.rush, func(): Game.stress.rush = not Game.stress.rush; ui.sound("tap"); ui.render()),
		switch(Game.t("Always rain"), Game.stress.rain, func(): main.weather.keep(not Game.stress.rain); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Lasts until the game is closed."))]))
	if not streets.is_empty(): kids.append(group(Game.t("Streets"), streets))
	kids.append(group(Game.t("Cheats"), [
		link(Game.t("Add an hour of income"), func():
			Economy.earn(maxf(1000, Economy.income_in(Game.city) * 3600))
			ui.sound("coin"), "+"),
		link(Game.t("Add 50 gems"), func():
			Game.w.gems += 50
			ui.sound("vip"), "+"),
		switch(Game.t("Every city is open"), Game.w.openAll, func():
			Game.w.openAll = not Game.w.openAll
			ui.sound("vip")
			ui.render())]))
	return column(16, kids)

func _stress(what: String, n: int) -> void:
	ui.sound("tap")
	if Game.stress[what] == n: return
	Game.stress[what] = n
	ui.show_fps = true
	ui.close()
	main.rebuild()

## Which graphics chip draws the city, and what to do if there is none at work.
func _chip() -> Label:
	var l := label(Game.t("Graphics chip: %s") % ui.chip, 13, RED2 if ui.no_card else SOFT)
	if ui.no_card: l.text += "\n" + Game.t("Graphics card not in use. Turn on hardware acceleration in the browser and restart it.")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
