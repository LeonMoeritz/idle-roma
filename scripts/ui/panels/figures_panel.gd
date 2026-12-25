extends UiPanel
## The statistics, in the middle of the screen: an overview, and a page for every field of the top bar. The other pages are panels of their own
## (money_panel.gd, stats_panel.gd ...); here they only get the tabs above them. Which page is open is `figure` in ui.gd.

## page -> [picture, name]
const PAGES := {
	"overview": ["chart", "Overview"], "sights": ["temple", "Sights"], "money": ["cash", "Income"], "interest": ["heart", "Public interest"], "gems": ["gem", "Gems"],
	"climate": ["sun", "Weather and season"], "stats": ["person", "Tourists"], "hotel": ["bed", "Hotel"]}

const LATER := {"interest": "hearts", "hotel": "hotel"}      # pages that open later: what they wait for (game/discovery.gd)

var inner: UiPanel      # the page, if it is a panel of its own

func title() -> String: return Game.t("Statistics")

## The tabs stay where they are while the page below them scrolls.
func head() -> Control:
	var tabs := row(4, [])
	for id in PAGES:
		if id == "hotel" and not Hotel.exists(): continue
		var pic := icon(PAGES[id][0], 26)
		if id == "stats": dark(pic)      # white, for the dark bar
		if LATER.has(id): set_lock(add_lock(pic), not Discovery.knows(LATER[id]))
		var on: bool = id == ui.figure
		var c := Color.WHITE if on else TAB
		var b := press(pic, 40, c, RED if on else c, _go.bind(id), 10, 2)
		tabs.add_child(wide(b))
	return panel(Color("#ecd5aa"), 14, 4, 4, [tabs])

func build() -> Control:
	var name := heading(PAGES[ui.figure][1])
	if ui.figure == "overview": return column(8, [name, _overview()])
	if LATER.has(ui.figure) and not Discovery.knows(LATER[ui.figure]): return column(8, [name, locked(LATER[ui.figure])])
	inner = GameUI.PANELS[ui.figure].new()
	inner.ui = ui
	inner.main = main
	return column(8, [name, inner.build()])

func _go(id: String) -> void:
	ui.sound("tap")
	ui.show_figures(id)

func refresh_prices() -> void:
	super()
	if inner: inner.refresh_prices()

func refresh() -> void:
	if inner:
		inner.refresh()
		return
	if ui.figure != "overview": return      # still locked
	var T := Game.tourism
	w.coins.text = Texts.fmt(Game.coins)
	w.per_day.text = "+" + Texts.fmt(Economy.per_day())
	w.town.text = "%d / %d" % [T.in_city(), T.city_cap()]
	w.came.text = Texts.fmt(T.arrivals_per_day())
	w.hearts.text = Texts.fmt(Happiness.hearts())
	w.mood.text = "%d%%" % roundi(Happiness.mood() * 100)
	w.sights.text = "%d / %d" % [Game.sites.filter(func(id): return Economy.lv(id) > 0).size(), Game.sites.size()]
	w.stars.text = str(Economy.stars_in(Game.city))
	draw_chart("income", T.stats().hist_inc)
	draw_chart("tourists", T.stats().hist_tou)
	var best := _best()
	var most := maxf(0.001, T.site_per_day(best[0]) if best else 0.0)
	for i in TOP:
		w["top_%d" % i].visible = i < best.size()
		if i >= best.size(): continue
		w["sign_%d" % i].become(best[i])
		_show_sign(w["sign_%d" % i], best[i])
		w["name_%d" % i].text = Texts.site_name(best[i])
		w["earn_%d" % i].text = Texts.fmt(T.site_per_day(best[i]))
		w["earn_%d_bar" % i].value = T.site_per_day(best[i]) / most

# ---- the overview ----
const TOP := 3

func _best() -> Array:
	var open := Game.sites.filter(func(id): return Economy.lv(id) > 0)
	open.sort_custom(func(a, b): return Game.tourism.site_per_day(a) > Game.tourism.site_per_day(b))
	return open.slice(0, TOP)

func _overview() -> Control:
	var best := column(8, [])
	for i in TOP:
		var name := line(label("", 15, INK))
		w["name_%d" % i] = name
		w["earn_%d" % i] = label("", 16, INK, HEAD)
		w["sign_%d" % i] = Medal.new("sight")
		w["top_%d" % i] = row(9, [w["sign_%d" % i], middle(column(2, [row(6, [name, w["earn_%d" % i]]), meter("earn_%d_bar" % i)]))])
		best.add_child(w["top_%d" % i])
	var happy := row(8, [_cell("hearts", "heart", "Hearts"), _cell("mood", "smile", "Mood of the guests")])
	happy.visible = Discovery.knows("hearts")
	return column(8, [
		row(8, [_cell("coins", "cash", "Money"), _cell("per_day", "cash", "Income per day")]),
		row(8, [_cell("town", "person", "Tourists in town"), _cell("came", "person", "Arrivals per day")]),
		happy,
		row(8, [_cell("sights", "temple", "Sights open"), _cell("stars", "star", "Stars in this city")]),
		heading("Income, last 2 days"), chart("income", Color("#35a05a"), Tourism.KEEP),
		heading("Tourists in town, last 2 days"), chart("tourists", Color("#3d8bea"), Tourism.KEEP),
		heading("What earns the most, per day"), panel(SAND, 14, 12, 10, [best])])

func _cell(n: String, pic: String, text: String) -> Control:
	w[n] = label("", 21, INK, HEAD)
	var p := icon(pic, 30)
	if pic == "person": dark(p)
	return wide(panel(SAND, 14, 9, 7, [row(8, [p, wide(column(-2, [w[n], paragraph(Game.t(text), 12)]))])]))
