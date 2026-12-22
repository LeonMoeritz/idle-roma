extends UiPanel
## What the test city has and the others do not (yet). The button for it is at the edge of the screen, only there.
## Whoever changes something for Game.testing() only adds it here.

func title() -> String: return Game.t("Only in this city")

func build() -> Control:
	var all := int(Game.data.traffic.zebras)
	var gone: int = Game.data.get("gone", []).size()
	var kids := [
		switch(Game.t("Traffic lights"), Economy.has_project("signals"), func(): main.switch_lights(); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Off: signs show who goes first."))]
	if gone: kids.append(_part("Fewer crossings", [Game.t("%d instead of %d: mostly one for each stretch of street, not one at each end.") % [all - gone, all],
		Game.t("People take the way over the crossings that are left.")]))
	kids.append_array([
		_part("Lights that look at the traffic", [Game.t("Green lasts as long as cars keep coming: 4 to 15 seconds instead of always 6."),
			Game.t("A street where nobody waits is left out."),
			Game.t("People get red first. Then those who turn have a free way.")]),
		_part("Lights for people", [Game.t("A red and a green man at every crossing with lights.")]),
		_part("Cars and people", [Game.t("Cars stop for people who are in their lane or about to be, not for those far away or already past."),
			Game.t("Whoever turns waits right in front of the crossing, no longer at the stop line."),
			Game.t("At a crossing without lights several cars may go in a gap, not only one."),
			Game.t("Nobody stops on a crossing in a jam, and between two gaps for cars people have more time."),
			Game.t("People wait a step back from the kerb.")]),
		_part("Main roads", [Game.t("Priority road, give way and roundabout signs, waiting lines and edge lines."),
			Game.t("Cars are faster on main roads and slower in side streets.")]),
		_part("Full load", [Game.t("Five times the cars, crowds everywhere, everything built."), Game.t("Nothing here counts.")])])
	return column(14, kids)

func _part(name: String, lines: Array) -> Control:
	return group(Game.t(name), lines.map(func(l): return paragraph("•  " + l, 14, INK)))
