extends UiPanel
## The post box (game/post.gd): the letters, and for each city its reports. What is open is `post_page`, `post_city` and `mail` in ui.gd.

const PAGES := {"letters": "Letters", "reports": "City report"}

func title() -> String: return Game.t("Post box")

## The tabs stay where they are while the page below them scrolls.
func head() -> Control:
	var reports: int = Game.w.cities.keys().reduce(func(n, c): return n + Post.new_reports(c), 0)
	var news := {"letters": Post.new_letters(), "reports": reports}
	return choice(PAGES.keys().map(func(p): return [p, Game.t(PAGES[p]) + (" (%d)" % news[p] if news[p] else "")]), ui.post_page, func(p):
		ui.post_page = p
		_go(""))

func _go(mail: String, sure := false) -> void:
	ui.sound("tap")
	ui.sure = sure
	ui.mail = mail
	ui.render()

func _city() -> String: return ui.post_city if Game.w.cities.has(ui.post_city) else Game.city

func build() -> Control:
	if ui.post_page == "reports":
		var q := Post.report(_city(), int(ui.mail)) if ui.mail else {}
		return _reports() if q.is_empty() else _report(q)
	return _letters() if Post.letter(ui.mail).is_empty() or not Post.all.has(ui.mail) else _letter(ui.mail)

# ---- the lists ----
## One line of a list: bold and with a red dot as long as it has not been read.
func _line(pic: Control, name: String, small: String, read: bool, mail: String, right: Control = null) -> Control:
	var words := column(-2, [line(label(name, 16, SOFT, HEAD) if read else label(name, 16, INK, HEAD)), line(label(small, 13, SOFT))])
	var kids := [middle(pic, false), middle(words)]
	if right: kids.append(middle(right, false))
	if not read: kids.append(middle(_dot(), false))
	kids.append(label("›", 22, SOFT, HEAD))
	var c := Color("#fdf1d8") if read else SAND
	return press(row(10, kids), 56, c, c, _go.bind(mail), 14, 12)

func _dot() -> Control:
	var d := panel(RED, 6, 0, 0, [])
	d.custom_minimum_size = Vector2(12, 12)
	return d

## Some of the icons are white, for the dark bar.
func _pic(n: String, size: int) -> TextureRect: return dark(icon(n, size)) if n in ["moon", "clock", "person"] else icon(n, size)

func _letters() -> Control:
	var rows := column(7, [])
	for q in Post.box():
		if not Post.all.has(q.id): continue
		rows.add_child(_line(_pic(Post.all[q.id].icon, 34), Post.title_of(q.id), Post.text_of(q.id).get_slice("\n", 0), q.read, q.id))
	if Post.box().is_empty(): rows.add_child(paragraph(Game.t("No letters. When something new opens, one will be here."), 15, INK))
	elif Post.box().any(func(q): return q.read): rows.add_child(_sweep("Delete all read letters", Post.drop_read))
	return rows

## Asks once more before many are gone.
func _sweep(what: String, action: Callable) -> Control:
	return text_button(Game.t("Tap again to delete" if ui.sure else what), func():
		if ui.sure: action.call()
		_go("", not ui.sure), Color("#f3a08f") if ui.sure else Color("#fbd6c9"))

func _reports() -> Control:
	var c := _city()
	var rows := column(7, [])
	var there: Array = Game.cities.keys().filter(func(q): return Game.w.cities.has(q))
	if there.size() > 1:
		var tabs := flow(6, [], 6)
		for q in there: tabs.add_child(_city_tab(q, q == c))
		rows.add_child(tabs)
	rows.add_child(paragraph(Game.t("City report: %s") % Texts.city_name(c), 19, INK, HEAD))
	for q in Post.reports(c):
		var money := row(4, [picture(icon_file("cash", c), Vector2(24, 24)), label("+" + Texts.fmt(q.earned), 17, GREEN, HEAD)])
		rows.add_child(_line(icon(_season(q), 32), _day(q), Game.t("%s guests came") % Texts.fmt(q.came), q.read, str(int(q.day)), money))
	if Post.reports(c).is_empty(): rows.add_child(paragraph(Game.t("No report yet. One comes after each day you are in the city, at midnight there."), 15, INK))
	elif Post.reports(c).any(func(q): return q.read): rows.add_child(_sweep("Delete all reports of this city", Post.drop_reports.bind(c)))
	return rows

func _city_tab(c: String, on: bool) -> Control:
	var kids := [label(Texts.city_name(c), 14, RED2 if on else INK)]
	if Post.new_reports(c): kids.append(middle(_dot(), false))
	var color := Color.WHITE if on else TAB
	var inside := row(6, kids)
	var b := press(inside, 38, color, RED if on else color, func():
		ui.post_city = c
		_go(""), 11, 11)
	b.custom_minimum_size.x = inside.get_combined_minimum_size().x + 24
	return b

func _day(q: Dictionary) -> String: return Game.t("Day %d") % int(q.day)
func _season(q: Dictionary) -> String: return Game.SEASONS[int(q.season)].to_lower()

# ---- what is open ----
func _back() -> Control: return wide(text_button(Game.t("Back"), _go.bind("")))
func _delete(action: Callable) -> Control:
	return wide(text_button(Game.t("Delete"), func():
		action.call()
		_go(""), Color("#fbd6c9")))

func _letter(id: String) -> Control:
	Post.letter(id).read = true
	var sheet := column(11, [row(10, [_pic(Post.all[id].icon, 44), middle(paragraph(Post.title_of(id), 21, RED2, HEAD))])])
	for t in Post.text_of(id).split("\n\n"): sheet.add_child(paragraph(t, 15, INK))
	var from := label(Game.t("The town clerk"), 14, SOFT)
	from.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sheet.add_child(from)
	var rows := column(8, [panel(Color.WHITE, 14, 16, 14, [sheet])])
	var where := _place(id)
	if where.is_valid(): rows.add_child(press(label(Game.t("Show me"), 18, BROWN, HEAD), 48, GOLD, GOLD2, where))
	rows.add_child(row(8, [_back(), _delete(Post.drop.bind(id))]))
	return rows

## Where a letter leads to, if there is such a place in the city on screen.
func _place(id: String) -> Callable:
	var open := Game.sites.filter(func(s): return Economy.lv(s) > 0)
	match str(Post.all[id].get("go", "")):
		"": return ui.lead_to.bind(id) if Discovery.knows(id) and (id != "hotel" or Hotel.exists()) and (id != "service" or CityService.exists()) else Callable()
		"sight": return ui.open.bind(open[0]) if open else Callable()
		"line":
			var lines := open.filter(Economy.has_queue)
			return ui.open.bind(lines[0]) if lines else Callable()
		"reports": return func():
			ui.post_page = "reports"
			_go("")
		"goals": return func():
			ui.sound("tap")
			ui.show_panel("goals")
		"rule": return _figures.bind("interest") if id == "city_" + Game.city and Discovery.knows("interest") else Callable()
	return _figures.bind(Post.all[id].go)

func _figures(page: String) -> void:
	ui.sound("tap")
	ui.show_figures(page)

func _report(q: Dictionary) -> Control:
	var c := _city()
	q.read = true
	var note := picture(icon_file("cash", c), Vector2(40, 40))
	var top := [row(10, [note, middle(label("+" + Texts.fmt(q.earned), 28, GREEN, HEAD))])]
	if float(q.before) > 0:
		var more := float(q.earned) / float(q.before) - 1.0
		top.append(paragraph(Game.t("%s compared with the day before") % percent(more), 14, GREEN if more >= 0 else RED2))
	var rows := column(8, [
		paragraph("%s, %s · %s" % [Texts.city_name(c), _day(q), Game.t(Game.SEASONS[int(q.season)])], 19, INK, HEAD),
		panel(SAND, 14, 14, 10, [column(2, top)]),
		row(8, [_cell("person", Texts.fmt(q.came), "Guests came"), _cell("ticket", Texts.fmt(q.visits), "Visits to sights")]),
		row(8, [_cell("smile", "%d%%" % roundi(float(q.mood) * 100), "Mood of the guests"), _cell("star", "+%d" % int(q.stars), "New stars")]),
		row(8, [_cell("crane", Texts.fmt(q.spent), "Spent on the city"), _cell("bed", str(int(q.nights)), "Nights in the hotel")])])
	var tip := Post.advice(q, c)
	if tip: rows.add_child(panel(Color("#ffe39a"), 14, 12, 9, [paragraph(tip, 14, INK)]))
	var most := 0.001
	for s in q.sites: most = maxf(most, float(s[1]))
	var sights: Array = q.sites.filter(func(s): return Game.meta(c).sites.has(s[0]))
	if sights:
		rows.add_child(heading("Visited sights"))
		var list := column(9, [])
		for i in sights.size():
			var s: Array = sights[i]
			var n := "site_%d" % i
			list.add_child(bar_line(n, icon("temple", 28), Texts.site_in(c, s[0]), GOLD, label(Game.t("%s visits") % Texts.fmt(s[2]), 12, SOFT)))
			w[n].text = Texts.fmt(s[1])
			w[n + "_bar"].value = float(s[1]) / most
		rows.add_child(panel(SAND, 14, 12, 10, [list]))
	var others := column(5, [])
	for o in [["hotel", "Hotel", q.hotel], ["cocktail", "Rooftop bar", q.bar], ["gelato", "Streets and everything else", q.rest], ["clock", "Earned while you were away", q.away]]:
		if float(o[2]) >= 0.5: others.add_child(row(9, [_pic(o[0], 26), line(label(Game.t(o[1]), 15)), label(Texts.fmt(o[2]), 16, INK, HEAD)]))
	if others.get_child_count():
		rows.add_child(heading("Other income"))
		rows.add_child(panel(SAND, 14, 12, 10, [others]))
	rows.add_child(row(8, [_back(), _delete(Post.drop_report.bind(c, int(q.day)))]))
	return rows

func _cell(pic: String, n: String, text: String) -> Control:
	return wide(panel(SAND, 14, 9, 7, [row(8, [_pic(pic, 28), wide(column(-2, [label(n, 20, INK, HEAD), paragraph(Game.t(text), 12)]))])]))
