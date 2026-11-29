extends SceneTree
## Karma balance: godot --headless -s tests/karma_sim.gd
## Same seeds for every condition (paired). Reports clear rates per level and pick rates.
## For every pair of conditions and every level, the "better" one is the one that clears more
## seeds; a gap of TIE_GAP seeds or less is a tie. Two pick-rate tables are printed:
##   CLEAR-ONLY : ties split 50/50 (judge balance on this one, coins are not spendable yet)
##   WITH COINS : ties broken by the larger coin bonus, then split 50/50
## Healthy pick rate: 30-70%. Above 70% = automatic choice, below 30% = never picked.

const BotScript := preload("res://tests/bot.gd")
const LevelScript := preload("res://scripts/run/level_state.gd")
const KarmaScript := preload("res://scripts/run/karma.gd")
const ModScript := preload("res://scripts/run/modifiers.gd")

const SEEDS := 60
const LEVELS := [1, 2, 3, 4, 5, 6]
const TIE_GAP := 3


func _init() -> void:
	var settings := [
		["no mods", []],
		["2 mods (Runner's Charm + Bamboo Banner)", [ModScript.runners_charm(), ModScript.bamboo_banner()]],
	]
	for setting in settings:
		run_setting(setting[0], setting[1])
	quit(0)


func run_setting(label: String, mods: Array) -> void:
	print("=== %s, greedy bot, %d paired seeds ===" % [label, SEEDS])
	var conds: Array = [{"id": "none", "name": "(no karma)"}] + KarmaScript.CONDITIONS
	var wins := {}  # id -> Array[int] per level
	for c in conds:
		var row: Array = []
		for level in LEVELS:
			var w := 0
			for s in SEEDS:
				var karma: Dictionary = {} if c["id"] == "none" else c
				var l = BotScript.play_level(LevelScript, level, s + 1, karma, mods, "greedy")
				if l.phase == LevelScript.Phase.WON:
					w += 1
			row.append(w)
		wins[c["id"]] = row
		var cells: Array = []
		var total := 0
		for w in row:
			cells.append("%2d" % w)
			total += w
		print("%-18s %s   overall %3d%%" % [c["name"], " ".join(cells),
				int(round(100.0 * total / (SEEDS * LEVELS.size())))])
	print("(columns: levels %s, clears out of %d)" % [str(LEVELS), SEEDS])
	var clear_only: Dictionary = pick_rates(wins, false)
	var with_coins: Dictionary = pick_rates(wins, true)
	print("-- pick rates, share of pair-comparisons won (healthy 30-70%) --")
	print("%-18s %s   %s" % ["", "CLEAR-ONLY", "WITH COINS"])
	for c in KarmaScript.CONDITIONS:
		var a: int = clear_only[c["id"]]
		var b: int = with_coins[c["id"]]
		var flag := ""
		if a > 70 or b > 70:
			flag = "  <-- AUTOMATIC PICK" + (" (clear-only)" if a > 70 else " (only via coins)")
		elif a < 30 or b < 30:
			flag = "  <-- NEVER PICKED" + (" (clear-only)" if a < 30 else " (only via coins)")
		print("%-18s %9d%%   %9d%%%s" % [c["name"], a, b, flag])
	print("")


func pick_rates(wins: Dictionary, use_coins: bool) -> Dictionary:
	var picks := {}
	var counted := {}
	var conditions: Array = KarmaScript.CONDITIONS
	for c in conditions:
		picks[c["id"]] = 0.0
		counted[c["id"]] = 0
	for i in conditions.size():
		for j in range(i + 1, conditions.size()):
			var a: Dictionary = conditions[i]
			var b: Dictionary = conditions[j]
			for k in LEVELS.size():
				var gap: int = wins[a["id"]][k] - wins[b["id"]][k]
				var a_share := 0.5
				if abs(gap) > TIE_GAP:
					a_share = 1.0 if gap > 0 else 0.0
				elif use_coins:
					var coin_gap: int = int(a.get("coin_bonus", 0)) - int(b.get("coin_bonus", 0))
					if coin_gap != 0:
						a_share = 1.0 if coin_gap > 0 else 0.0
				picks[a["id"]] += a_share
				picks[b["id"]] += 1.0 - a_share
				counted[a["id"]] += 1
				counted[b["id"]] += 1
	var out := {}
	for c in conditions:
		out[c["id"]] = int(round(100.0 * picks[c["id"]] / counted[c["id"]]))
	return out
