extends SceneTree
## Balance simulation: godot --headless -s tests/sim.gd
## Runs several bot strategies over levels, with and without modifiers and Karma conditions.

const BotScript := preload("res://tests/bot.gd")
const LevelScript := preload("res://scripts/run/level_state.gd")
const KarmaScript := preload("res://scripts/run/karma.gd")
const ModScript := preload("res://scripts/run/modifiers.gd")

const SEEDS := 40
const LEVELS := [1, 2, 3, 4, 5, 6, 8]


func _init() -> void:
	var mods_none: Array = []
	var mods_two: Array = [ModScript.runners_charm(), ModScript.bamboo_banner()]
	var mods_five: Array = ModScript.all()

	print("=== strategies, no mods, no karma ===")
	for strat in ["greedy", "early", "random"]:
		report(strat, strat, mods_none, {})

	print("=== greedy bot with modifiers ===")
	report("2 mods", "greedy", mods_two, {})
	report("5 mods", "greedy", mods_five, {})
	quit(0)


func report(label: String, strat: String, mods: Array, karma: Dictionary) -> void:
	var parts: Array = []
	for level in LEVELS:
		var wins := 0
		for s in SEEDS:
			var l = BotScript.play_level(LevelScript, level, s + 1, karma, mods, strat)
			if l.phase == LevelScript.Phase.WON:
				wins += 1
		parts.append("L%d %2d/%d" % [level, wins, SEEDS])
	print("%-22s %s" % [label, "  ".join(parts)])
