extends UiPanel
## A little page of a guide book: what the weather, the seasons and the hour do in this city. Says only what the rules of the game
## really do: weather.gd, life.gd, tourism.gd (_park), scenes.gd, daily.gd and game/city_rule.gd.

func title() -> String: return Game.t("Weather and season")

## By city: how it is there, and which rule of city_rule.gd belongs to the hour of the day.
const PLACES := {
	"rome": "Warm and mostly sunny. A shower now and then washes the old stones.",
	"paris": "Mild, with a shower now and then. The best hours come after dark.",
	"cairo": "Desert climate: rain is rare. What counts here is the heat at midday.",
	"kyoto": "Mild, with a shower now and then that empties the temple gardens.",
	"gastein": "A valley in the Alps. The seasons change everything here, and in summer there are thunderstorms.",
	"berlin": "Changeable, with a shower now and then. The city wakes up at night.",
	"shanghai": "Warm and humid, with a shower now and then. The evenings belong to the lights.",
}
const BY_HOUR := ["paris", "cairo", "berlin", "shanghai"]

func build() -> Control:
	w.sky = icon("sun", 40)
	w.sky_l = label("", 20, INK, HEAD)
	w.sky_t = paragraph("", 13, SOFT)
	w.season_l = label("", 20, INK, HEAD)
	w.season_t = paragraph("", 13, SOFT)
	w.season = icon("winter", 40)
	var rows := column(8, [
		panel(SAND, 14, 12, 9, [row(10, [w.sky, middle(column(0, [w.sky_l, w.sky_t]))])]),
		panel(SAND, 14, 12, 9, [row(10, [w.season, middle(column(0, [w.season_l, w.season_t]))])]),
		paragraph(Game.t(PLACES.get(Game.city, PLACES.rome)), 15, INK),
		heading("When it rains")])
	for q in _rain(): rows.add_child(_note(q[0], q[1]))
	rows.add_child(heading("The seasons"))
	for q in _seasons(): rows.add_child(q)
	rows.add_child(heading("The hours of the day"))
	if Game.city in BY_HOUR:
		var rule: Array = CityRule.TEXTS[Game.city]
		rows.add_child(item(rule[0], Game.t(rule[1]), paragraph(Game.t(rule[2])), Control.new()))
	rows.add_child(chart("day", Color("#ecbf6a"), 24))
	rows.add_child(row(0, [wide(label("0:00", 12, SOFT)), wide(label("8:00", 12, SOFT)), wide(label("16:00", 12, SOFT)), label("24:00", 12, SOFT)]))
	draw_chart("day", Daily.GUESTS)
	rows.add_child(paragraph(Game.t("How full of tourists the town gets, hour by hour. At night only the guests of the hotel stay.")))
	return rows

func _note(pic: String, text: String) -> Control:
	return panel(SAND, 14, 12, 8, [row(10, [dark(icon(pic, 28)) if pic == "person" else icon(pic, 28), middle(paragraph(text, 14, INK))])])

func _rain() -> Array:
	var out := []
	var dry := Weather.DRY.map(func(s): return roundi(s * (4 if Game.city == "cairo" else 1) / float(Game.data.day.hour)))
	var wet := Weather.SHOWER.map(func(s): return roundi(s / float(Game.data.day.hour)))
	out.append(["rain", Game.t("A shower comes every %d to %d hours and lasts %d to %d.") % (dry + wet)])
	if Game.has_seasons(): out.append(["storm", Game.t("In summer more than half of them are thunderstorms. In winter it snows instead.")])
	if Game.tourism.has_park(): out.append(["spring", Game.t("Nobody goes for a walk in the park. Guests see the next sight instead, or go home.")])
	out.append(["gelato", Game.t("No ice cream and no street music, so guests spend a little less in the streets.")])
	out.append(["person", Game.t("Without an umbrella they hurry, or wait under a roof until it is over.")])
	return out

func _seasons() -> Array:
	if not Game.has_seasons(): return [_note("sun", Game.t("Each season lasts two days. Here they pass without a change: guests come and spend the same all year."))]
	var out := []
	for i in 4:
		var id: String = CityRule.FAVOURITES[i]
		var text := Game.t("Favourite: %s. It draws 60%% more guests, who pay 50%% more.") % Texts.site_name(id)
		if i == 1: text += " " + Game.t("Thunderstorms.")
		if i == 3: text += " " + Game.t("Snow, and more calls for the mountain rescue.")
		var card := item(Game.SEASONS[i].to_lower(), Game.t(Game.SEASONS[i]), paragraph(text), Control.new())
		w["s_%d" % i] = card
		out.append(card)
	out.append(paragraph(Game.t("Each season lasts two days.")))
	return out

func refresh() -> void:
	var h := Game.hour()
	var night := h < 6 or h >= 19.5
	var state := "Thunderstorm" if Weather.wet() and Weather.storm > 0.5 else "Rain" if Weather.wet() else "Clouds are gathering" if Weather.gloom > 0.3 and Weather.damp < 0.1 else "Clear night" if night else "Sunny"
	var sky_k: String = GameUI.sky_icon()
	if w.get("sky_k", "") != sky_k:
		w.sky_k = sky_k
		w.sky.texture = UiKit.tex("res://icons/%s.svg" % sky_k)
	var state_t: String = Game.t(state)
	if w.sky_l.text != state_t:
		w.sky_l.text = state_t
	var clock_t: String = "%d:%02d" % [int(h), int(fmod(h, 1) * 60)]
	if w.sky_t.text != clock_t:
		w.sky_t.text = clock_t
	var part := int(Game.year) % 4
	if w.get("season_k", -1) != part:
		w.season_k = part
		w.season.texture = UiKit.tex("res://icons/%s.svg" % Game.SEASONS[part].to_lower())
		var season_name: String = Game.t(Game.SEASONS[part])
		if w.season_l.text != season_name:
			w.season_l.text = season_name
	var next_t: String = Game.t("%s in %d hours") % [Game.t(Game.SEASONS[(part + 1) % 4]), ceili((1.0 - fmod(Game.year, 1.0)) * 24 * Game.SEASON_DAYS)]
	if w.season_t.text != next_t:
		w.season_t.text = next_t
	var h_idx: int = int(h)
	if w.get("hour_k", -1) != h_idx:
		w.hour_k = h_idx
		for i in 24: w.day.get_child(i).color = Color("#e2950f") if i == h_idx else Color("#ecbf6a")
	if w.get("lit", -1) == part or not w.has("s_0"): return
	w.lit = part
	for i in 4: w["s_%d" % i].add_theme_stylebox_override("panel", style(Color("#ffe08a") if i == part else SAND, 14, 11, 8))
