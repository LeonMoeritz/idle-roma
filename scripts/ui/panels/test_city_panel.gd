extends UiPanel
## What the test city has and the others do not (yet). The button for it is at the edge of the screen, only there.
## Whoever changes something for Game.testing() only adds it here.

func title() -> String: return Game.t("Only in this city")

func build() -> Control:
	var all := int(Game.data.traffic.zebras)
	var before := int(Game.data.get("before", 0))
	var kids := [
		switch(Game.t("Traffic lights"), Economy.has_project("signals"), func(): main.switch_lights(); ui.sound("tap"); ui.render()),
		paragraph(Game.t("Off: signs show who goes first."))]
	if before: kids.append(_part("Streets like real ones", [Game.t("%d crossings instead of %d, planned like in a real city: at junctions, with room between them and to the next corner.") % [all, before],
		Game.t("Without lights: zebra crossings with their sign. With lights: two broken lines instead."),
		Game.t("Stop lines, waiting lines, solid lines in front of junctions, raised strips for the blind at the kerb."),
		Game.t("Zones of 30 in the side streets, with signs and the number on the road.")]))
	kids.append_array([
		_part("Cars you can read", [Game.t("Indicators before turning, when leaving a roundabout and when a bus sets off, but not when driving into a roundabout."),
			Game.t("Brake lights, and front wheels that steer.")]),
		_part("People who mind each other", [Game.t("At a crossing they wait side by side and behind each other, everybody in a place of their own."),
			Game.t("They keep right, walk behind each other and go round whoever stands in the way."),
			Game.t("While they wait they look around, check the phone, tap a foot, rock on their toes or wave.")]),
		_part("Lights that look at the traffic", [Game.t("Green lasts as long as cars keep coming: 4 to 15 seconds instead of always 6."),
			Game.t("A street where nobody waits is left out."),
			Game.t("People get red first. Then those who turn have a free way.")]),
		_part("Lights for people", [Game.t("A red and a green man at every crossing with lights.")]),
		_part("Cars and people", [Game.t("Cars stop for people who are in their lane or about to be, not for those far away or already past."),
			Game.t("Whoever turns waits right in front of the crossing, no longer at the stop line."),
			Game.t("At a crossing without lights several cars may go in a gap, not only one."),
			Game.t("Nobody stops on a crossing in a jam, and between two gaps for cars people have more time.")]),
		_part("Main roads", [Game.t("Priority road, give way and roundabout signs, waiting lines and edge lines."),
			Game.t("Cars are faster on main roads and slower in side streets.")]),
		_part("Full load", [Game.t("Five times the cars, crowds everywhere, everything built."), Game.t("Nothing here counts.")])])
	return column(14, kids)

func _part(name: String, lines: Array) -> Control:
	return group(Game.t(name), lines.map(func(l): return paragraph("•  " + l, 14, INK)))
