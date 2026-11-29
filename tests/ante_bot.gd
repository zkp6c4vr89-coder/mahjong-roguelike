extends RefCounted
## Bot for the Balatro-style table: play a good hand when it is enough, otherwise discard junk and chase.

const HandScript := preload("res://scripts/core/hand_eval.gd")
const TableScript := preload("res://scripts/run/table_state.gd")


static var prefer_suit := -1   ## when set (0..2), the bot throws other suits first


static func _junk_indices(hand: Array, keep: Array) -> Array:
	# Keep tiles inside the hand we are chasing; among the rest, throw singles with no close neighbour first.
	var keep_left: Array = keep.duplicate()
	var counts := {}
	for t in hand:
		counts[t] = int(counts.get(t, 0)) + 1
	var scored: Array = []
	for i in hand.size():
		var t: int = hand[i]
		var idx := keep_left.find(t)
		if idx >= 0:
			keep_left.remove_at(idx)
			continue
		var value := 0
		if int(counts[t]) >= 2:
			value += 4
		if t < 27:
			for d in [-2, -1, 1, 2]:
				var n: int = t + d
				if n >= 0 and n < 27 and n / 9 == t / 9 and counts.has(n):
					value += 2 if absi(d) == 1 else 1
		if prefer_suit >= 0 and t < 27 and t / 9 == prefer_suit:
			value += 3
		scored.append([value, i])
	scored.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for s in scored:
		if out.size() >= 5:
			break
		out.append(s[1])
	return out


## Plays one whole table with the bot. Returns the table (finished).
static func play_table(t) -> void:
	var guard := 0
	while not t.is_over() and guard < 40:
		guard += 1
		var best: Dictionary = HandScript.best_play(t.hand, t.levels, t.charms, t.rule)
		var need: float = float(t.target - t.total) / float(maxi(t.hands_left, 1))
		var good_enough: bool = float(best["total"]) >= need
		if t.discards_left > 0 and not good_enough and t.hands_left > 0:
			# Chase: keep the tiles of the best hand type found, throw the junk.
			var junk := _junk_indices(t.hand, best["tiles"])
			if not junk.is_empty() and t.discard(junk):
				continue
		# Play the best hand: find indices of its tiles in the hand.
		var want: Array = best["tiles"].duplicate()
		var idxs: Array = []
		for i in t.hand.size():
			var k := want.find(t.hand[i])
			if k >= 0:
				want.remove_at(k)
				idxs.append(i)
		if idxs.is_empty():
			idxs = [0]
		t.play(idxs)
