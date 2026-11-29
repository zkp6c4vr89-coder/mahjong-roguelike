extends RefCounted
## Teaching helper: names the best hand you hold and the best one-tile upgrade still in the wall.

const HandScript := preload("res://scripts/core/hand_eval.gd")
const TileScript := preload("res://scripts/core/tile.gd")


## Returns {"now": best_play result, "upgrade": {} or {name, outs, kinds, total}}.
## The upgrade is the hand type reachable by drawing ONE specific tile kind that maximises
## outs x (score gain). Outs are copies of that kind still in the wall.
static func advice(hand: Array, wall: Array, levels: Dictionary = {}, charms: Array = [], rule: Dictionary = {}) -> Dictionary:
	var now: Dictionary = HandScript.best_play(hand, levels, charms, rule)
	var out := {"now": now, "upgrade": {}}
	if now.is_empty():
		return out
	var counts := {}
	for t in wall:
		counts[t] = int(counts.get(t, 0)) + 1
	var by_type := {}   # resulting hand type -> {outs, kinds, total}
	for k in counts:
		var r: Dictionary = HandScript.best_play(hand + [k], levels, charms, rule)
		if r.is_empty() or int(r["type"]) <= int(now["type"]) or int(r["total"]) <= int(now["total"]):
			continue   # only a real score gain counts as an upgrade
		var ty: int = int(r["type"])
		if not by_type.has(ty):
			by_type[ty] = {"outs": 0, "kinds": [], "total": int(r["total"]), "type": ty}
		by_type[ty]["outs"] += int(counts[k])
		by_type[ty]["kinds"].append(k)
		by_type[ty]["total"] = maxi(int(by_type[ty]["total"]), int(r["total"]))
	var best_value := -1.0
	for ty in by_type:
		var u: Dictionary = by_type[ty]
		var value: float = float(u["outs"]) * float(maxi(int(u["total"]) - int(now["total"]), 1))
		if value > best_value:
			best_value = value
			out["upgrade"] = {"name": HandScript.NAMES[ty], "type": ty, "outs": u["outs"], "kinds": u["kinds"], "total": u["total"]}
	return out


static func text(adv: Dictionary) -> String:
	var now: Dictionary = adv["now"]
	if now.is_empty():
		return "Select tiles to see what they make."
	var s := "Best hand you hold: %s (%d points)." % [now["name"], int(now["total"])]
	var u: Dictionary = adv["upgrade"]
	if u.is_empty():
		return s + " Nothing better is one tile away: discard to dig for a new shape."
	var names: Array = []
	for k in u["kinds"]:
		if names.size() < 3:
			names.append(TileScript.tile_name(k))
	var more := "" if u["kinds"].size() <= 3 else " ..."
	return "%s One tile from %s: draw %s%s (%d left in the wall)." % [s, u["name"], " or ".join(names), more, int(u["outs"])]


## One short line for the strip above the hand: "Best: Set and Eyes · 1 tile from Pure Straight (8 Bamboo, 4 left)".
static func short(adv: Dictionary) -> String:
	var now: Dictionary = adv["now"]
	if now.is_empty():
		return ""
	var s := "Best: %s" % now["name"]
	var u: Dictionary = adv["upgrade"]
	if u.is_empty():
		return s + "  ·  discard to dig for a new shape"
	var names: Array = []
	for k in u["kinds"]:
		if names.size() < 2:
			names.append(TileScript.tile_name(k))
	var more := "" if u["kinds"].size() <= 2 else " ..."
	return "%s  ·  1 tile from %s (%s%s, %d left)" % [s, u["name"], " or ".join(names), more, int(u["outs"])]


## The hand tiles worth a glow: the ones that make your best hand now.
static func glow_tiles(adv: Dictionary) -> Array:
	var now: Dictionary = adv["now"]
	return [] if now.is_empty() else now["tiles"].duplicate()
