extends UiPanel
## The settings: Game, Graphics and Help for everybody, and Developer, which has pages of its own. Which one is open is `page` and `dev` in ui.gd.

func title() -> String: return Game.t("Settings")

const PAGES := {"game": "Game", "graphics": "Graphics", "help": "Help", "dev": "Developer"}
const DEV := {"city": "City", "progress": "Progress", "speed": "Performance"}

## The tabs stay where they are while the page below them scrolls.
func head() -> Control:
	var names := []
	for id in PAGES: if id != "dev" or _dev(): names.append([id, Game.t(PAGES[id])])
	var tabs := choice(names, _page(), func(v):
		ui.page = v
		ui.sure = false
		_again())
	if _page() != "dev": return tabs
	return column(6, [tabs, choice(DEV.keys().map(func(id): return [id, Game.t(DEV[id])]), ui.dev, func(v):
		ui.dev = v
		_again(), 30)])

func build() -> Control:
	match _page():
		"graphics": return _graphics()
		"help": return _help()
		"dev":
			match ui.dev:
				"progress": return _dev_progress()
				"speed": return _dev_speed()
			return _dev_city()
	return _game()

## The developer page is there while the game is being made: in Godot and on the test page, but not in the app of a store.
func _dev() -> bool: return OS.is_debug_build() or OS.has_feature("web")
func _page() -> String: return ui.page if PAGES.has(ui.page) and (ui.page != "dev" or _dev()) else "game"

func _again(sound := "tap") -> void:
	ui.sound(sound)
	ui.render()

## Something about this device: kept at once.
func _keep(k: String, v: Variant) -> void:
	Game.w[k] = v
	Game.save()

## A line that leads somewhere, with a picture.
func _go(pic: String, t: String, action: Callable) -> Button:
	return press(row(10, [icon(pic, 28), middle(label(t, 16)), label("›", 22, SOFT, HEAD)]), 52, SAND, SAND, func():
		ui.sound("tap")
		action.call(), 14, 14)

# ---- for everybody ----
func _game() -> Control:
	var kids := [
		_go("chart", Game.t("Statistics"), ui.show_figures),
		group(Game.t("Language"), [choice([["en", "English"], ["de", "Deutsch"]], Game.lang, func(v):
			ui.sound("tap")
			Game.set_lang(v))]),
		group(Game.t("Sound"), [switch(Game.t("Sounds"), not ui.sounds.muted, func():
			ui.sounds.muted = not ui.sounds.muted
			_keep("muted", ui.sounds.muted)
			_again())])]
	if not GameUI.touch(): kids.append(_size())
	kids.append(group(Game.t("Start over"), [
		paragraph(Game.t("Erases all cities, gems and staff for good. Your settings stay.")),
		text_button(Game.t("Tap again to erase all progress" if ui.sure else "Erase all progress"), func():
			if ui.sure: main.start_over()
			else:
				ui.sure = true
				_again(), Color("#f3a08f") if ui.sure else Color("#fbd6c9"))]))
	return column(16, kids)

## How large text and buttons are: on a computer only, a phone knows the size of its screen.
func _size() -> Control:
	return group(Game.t("Size of the menus"), [choice([["s", Game.t("Small")], ["m", Game.t("Normal")], ["l", Game.t("Large")], ["xl", Game.t("Very large")]], Game.w.get("ui_size", "m"), func(v):
		_keep("ui_size", v)
		GameUI.fit(ui.get_window())
		_again())])

func _graphics() -> Control:
	var effects := [choice([["off", Game.t("Off")], ["tiny", Game.t("Miniature")], ["film", Game.t("Cinema")]], Lens.kind(), func(v):
			_keep("lens", v)
			_again()),
		paragraph(Game.t("Miniature: soft in front and behind, like a photo of a model. Cinema: lights shine and the picture bulges a little as well."))]
	if Quality.step == Quality.LOW: effects.append(paragraph(Game.t("Not visible with low quality."), 13, RED2))
	var kids := [
		group(Game.t("Quality"), [choice([["auto", Game.t("Automatic")], ["high", Game.t("High")], ["medium", Game.t("Medium")], ["low", Game.t("Low")]], Game.w.get("quality", "auto"), func(v):
			main.quality.choose(v)
			Game.save()
			_again()), paragraph(Game.t("Automatic finds out what this device can do. Lower runs faster and saves battery."))]),
		group(Game.t("Frame rate"), [
			switch(Game.t("Limit to 60 FPS"), not Game.w.get("uncapped", false), func():
				_keep("uncapped", not Game.w.get("uncapped", false))
				Quality.limit()
				_again()),
			paragraph(Game.t("Without it: smoother, but uses more battery.")),
			_show_fps()]),
		group(Game.t("Picture effects"), effects)]
	if ui.no_card: kids.push_front(_chip())
	return column(16, kids)

func _show_fps() -> Control:
	return switch(Game.t("Show frame rate"), ui.show_fps, func():
		ui.show_fps = not ui.show_fps
		_keep("fps", ui.show_fps)
		_again())

const TOUCH := [["Tap", "Open a sight"], ["Drag", "Move the map"], ["Pinch", "Zoom"], ["Twist two fingers", "Turn the map"], ["Slide two fingers up or down", "Tilt the view"]]
const MOUSE := [["Click", "Open a sight"], ["Drag", "Move the map"], ["Scroll", "Zoom"], ["Right-click and drag", "Turn and tilt"], ["Q, E", "Turn the map"], ["R, F", "Tilt the view"], ["1 to 5", "Open the menus"], ["Esc", "Close the panel"]]

func _help() -> Control:
	var lines := column(5, [])
	for q in (TOUCH if DisplayServer.is_touchscreen_available() else MOUSE):
		lines.add_child(row(8, [paragraph(Game.t(q[0]), 14, INK), paragraph(Game.t(q[1]), 14)]))
	return column(16, [
		group(Game.t("Controls"), [panel(SAND, 14, 14, 10, [lines])]),
		_go("guide", Game.t("Show the tutorial again"), func():
			Game.w.tutorial = 0
			ui.close()),
		group(Game.t("Tips"), _tips()),
		group(Game.t("Maps"), [paragraph(Game.t("The streets follow the real cities, much simplified. Map data: © OpenStreetMap contributors (ODbL)."))])])

## What the tips (tips.gd) have explained so far, to be read again.
func _tips() -> Array:
	var kids: Array = [switch(Game.t("Explain new things while I play"), Tips.on(), func():
		_keep("tips_on", not Tips.on())
		_again())]
	for id in Tips.read():
		var t := Tips.words(id)
		kids.append(item(Tips.picture(id), t[0], paragraph(t[1]), Control.new()))
	return kids

# ---- for developers: what is to be seen in the city ----
## A line that does something at once.
func _do(t: String, action: Callable, sound := "tap") -> Button:
	return link(Game.t(t), func():
		ui.sound(sound)
		action.call(), "+")

func _dev_city() -> Control:
	var seasons := []
	for i in 4: seasons.append([str(i), Game.t(Game.SEASONS[i])])
	var weather := []
	if not (Game.has_seasons() and Game.year >= 3): weather.append(_do("Start a shower", main.weather.turn_to.bind(true)))      # in winter it snows there
	if Weather.stormy_season(): weather.append(_do("Brew up a thunderstorm", main.weather.brew))
	weather.append(switch(Game.t("Always rain"), Game.stress.rain, func():
		main.weather.keep(not Game.stress.rain)
		_again()))
	var events := [
		_do("Send the famous guest", func(): main.people.spawn_vip()),
		_do("The next arrival is a special guest", func(): SpecialGuests.wanted = true)]
	if CityService.calls() and CityService.level(): events.append(_do("Call the city service", func(): if CityService.job.is_empty(): CityService.happen()))
	if Game.city == "gastein": events.append(_do("Send the racing cyclists", main.traffic.send_racers))
	return column(16, [
		group(Game.t("Time of day"), [choice([["6", Game.t("Dawn")], ["12", Game.t("Noon")], ["18.3", Game.t("Sunset")], ["21", Game.t("Evening")], ["1", Game.t("Night")]], "", func(v):
			Game.day = float(v) * Game.data.day.hour
			ui.sound("tap"))]),
		group(Game.t("Season"), [choice(seasons, str(int(Game.year) % 4), func(v):
			Game.year = int(v) + 0.12      # when its colours are there
			_again())]),
		group(Game.t("Weather"), weather),
		group(Game.t("Events"), events),
		group(Game.t("Show all sights at a stage"), [choice([["0", Game.t("Off")], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]], str(main.preview), func(v):
			main.set_preview(int(v))
			_again()), paragraph(Game.t("Only how they look. 5 also shows all projects."))])])

# ---- for developers: getting on faster ----
const LEVELS := [1, 10, 25, 50, 100, 200]

func _dev_progress() -> Control:
	return column(16, [
		group(Game.t("Give"), [
			_do("Add an hour of income", func(): Economy.earn(maxf(1000, Economy.income_in(Game.city) * 3600)), "coin"),
			_do("Add 50 gems", func(): Game.w.gems += 50, "vip"),
			_do("Add 100 hearts", func(): Game.s.hearts = Happiness.hearts() + 100, "vip")]),
		group(Game.t("Raise all sights to level"), [
			choice(LEVELS.map(func(l): return [str(l), str(l)]), "", func(v): _raise(int(v))),
			_do("Build everything in this city", _fill),
			paragraph(Game.t("Nothing gets lower, but it cannot be undone. The city is built anew."))]),
		group(Game.t("Staff"), [
			_do("All staff at the top level", _promote, "vip"),
			_do("The archaeologist is back now", func(): if Archaeology.busy(): Game.w.dig.until = Game.now())]),
		group(Game.t("World"), [
			switch(Game.t("Every city is open"), Game.w.openAll, func():
				Game.w.openAll = not Game.w.openAll
				_again("vip")),
			_do("Come back after 8 hours", _away)])])

func _raise(to: int) -> void:
	ui.sound("tap")
	for id in Game.sites: Game.s.levels[id] = maxi(Economy.lv(id), to)
	_rebuild()

func _fill() -> void:
	var had: Dictionary = Game.s.levels.duplicate()
	Game._fill(Game.s)
	for id in Game.sites: Game.s.levels[id] = maxi(Economy.lv(id), int(had.get(id, 0)))
	_rebuild()

func _rebuild() -> void:
	ui.close()
	main.rebuild()

func _promote() -> void:
	for who in [Gems, Marketing, Concierge, Archaeology]:
		while who.level() < who.COSTS.size():
			Game.w.gems += who.COSTS[who.level()]
			who.promote()

func _away() -> void:
	Game.away = 0
	Game.s.last = Game.now() - 8 * 3600
	Game._welcome_back(false)
	if Game.away > 0: ui.show_panel("away")

# ---- for developers: how fast it runs ----
func _dev_speed() -> Control:
	w.state = paragraph("", 13, SOFT)
	return column(16, [
		group(Game.t("This device"), [_chip(), w.state, _show_fps(), link(Game.t("Speed test (half a minute)"), func():
			ui.sound("tap")
			ui.close()
			main.add_child(PerfTest.new(main)))]),
		group(Game.t("Stress test"), [
			paragraph(Game.t("Tourists in the city at once")),
			choice([["0", Game.t("Normal")], ["500", "500"], ["1000", "1000"], ["2000", "2000"], ["4000", "4000"]], str(Game.stress.people), func(v): _stress("people", int(v))),
			paragraph(Game.t("Cars")),
			choice([["1", Game.t("Normal")], ["2", "× 2"], ["5", "× 5"], ["10", "× 10"]], str(Game.stress.cars), func(v): _stress("cars", int(v))),
			switch(Game.t("Always rush hour"), Game.stress.rush, func():
				Game.stress.rush = not Game.stress.rush
				_again()),
			paragraph(Game.t("Tourists and cars: the city is built anew. All of it lasts until the game is closed."))])])

func _stress(what: String, n: int) -> void:
	ui.sound("tap")
	if Game.stress[what] == n: return
	Game.stress[what] = n
	ui.show_fps = true
	_rebuild()

## Which graphics chip draws the city, and what to do if there is none at work.
func _chip() -> Label:
	var l := paragraph(Game.t("Graphics chip: %s") % ui.chip, 13, RED2 if ui.no_card else SOFT)
	if ui.no_card: l.text += "\n" + Game.t("Graphics card not in use. Turn on hardware acceleration in the browser and restart it.")
	return l

func refresh() -> void:
	if w.has("state"): w.state.text = Game.t("Quality step %d (0 is the finest), sharpness %d%%") % [Quality.step, roundi(Quality.sharp * 100)]
