extends RefCounted

const Build = preload("res://build.gd")


static func lure(main: Node3D) -> Variant:
	var him: Node3D = main.titan
	if not him._doing(["_charge"]) or him._marks.is_empty() or him._dazed or him._speed.length() > 0.3:
		return null
	var best: Variant = null
	var near := 16.0
	for pillar: Dictionary in main.arena.columns:
		var gap: float = main.player.position.distance_to(pillar.pos)
		if gap < near and Build.flat(pillar.pos - him.frame.at).length() > 16.0:
			near = gap
			best = pillar.pos + Build.flat(him.frame.at - pillar.pos).normalized() * (pillar.size + 3.0)
	return best
