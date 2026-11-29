extends SceneTree
## How easy is it to build a hand? godot --headless --script tests/draw_sim.gd
## One attempt, greedy bot, no mods. Variants: turns per attempt, tiles swapped per turn, wall contents.
## Reports: share of attempts ending as a complete hand, share with 3+ sets, average score.

const WallScript := preload("res://scripts/core/wall.gd")
const ScoringScript := preload("res://scripts/core/scoring.gd")
const BotScript := preload("res://tests/bot.gd")

const N := 400


class Fake:
	var hand: Array = []
	var mods: Array = []
	var karma: Dictionary = {}


func _init() -> void:
	print("variant                          seen   complete  3+sets  avg score")
	run("baseline: 10 turns, swap 1", 10, 1, [])
	run("15 turns, swap 1", 15, 1, [])
	run("20 turns, swap 1", 20, 1, [])
	run("6 turns, swap 2", 6, 2, [])
	run("5 turns, swap 3", 5, 3, [])
	run("4 turns, swap 5 (Balatro-like)", 4, 5, [])
	run("10 turns, swap 1, no honors", 10, 1, range(27, 34))
	run("10 turns, swap 1, no honors+char", 10, 1, range(27, 34) + range(0, 9))
	run("5 turns, swap 2, no honors", 5, 2, range(27, 34))
	quit(0)


func run(label: String, turns: int, swap: int, removed: Array) -> void:
	var complete := 0
	var three := 0
	var total := 0.0
	var seen := 13 + turns * swap
	for s in N:
		var w = WallScript.new(s * 7919 + 13)
		if not removed.is_empty():
			var keep: Array = []
			for t in w.tiles:
				if not removed.has(t):
					keep.append(t)
			w.tiles = keep
		var f := Fake.new()
		f.hand = w.draw(13)
		f.hand.sort()
		var res: Dictionary = {}
		var done := false
		for t in turns:
			f.hand.append_array(w.draw(swap))
			f.hand.sort()
			# Completion is judged on the best 14 of the tiles held (a bigger hand cannot be "complete").
			var probe := Fake.new()
			probe.hand = f.hand.duplicate()
			while probe.hand.size() > 14:
				probe.hand.remove_at(BotScript.best_discard(probe))
			res = ScoringScript.best(probe.hand)
			if res["complete"]:
				done = true
				break
			# swap: discard `swap` tiles one at a time, best first (hand has 13+swap tiles).
			for k in swap:
				f.hand.remove_at(BotScript.best_discard(f))
		if not done:
			# Final hand: with swap>1 the hand may hold extra tiles, trim to 14 max for scoring.
			while f.hand.size() > 14:
				f.hand.remove_at(BotScript.best_discard(f))
			res = ScoringScript.best(f.hand)
		if res["complete"]:
			complete += 1
		if res["melds"].size() >= 3:
			three += 1
		total += res["total"]
	print("%-32s %3d    %3d%%     %3d%%    %5.0f" % [label, seen, 100 * complete / N, 100 * three / N, total / N])
