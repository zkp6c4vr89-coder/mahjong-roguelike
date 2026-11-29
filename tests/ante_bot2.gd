extends RefCounted
## Smarter bot: before discarding, it tries several keep-sets and estimates each by redrawing from the
## real wall (Monte Carlo), then takes the best expected score. Plays when the hand in hand beats the chase.

const HandScript := preload("res://scripts/core/hand_eval.gd")

const SAMPLES := 24


static func _indices_of(hand: Array, tiles: Array) -> Array:
	var want: Array = tiles.duplicate()
	var idxs: Array = []
	for i in hand.size():
		var k := want.find(hand[i])
		if k >= 0:
			want.remove_at(k)
			idxs.append(i)
	return idxs


## Expected best score if we keep `keep_idx` tiles, throw the rest (max 5) and redraw.
static func _expect(t, keep_idx: Array, rng: RandomNumberGenerator) -> float:
	var throw: Array = []
	for i in t.hand.size():
		if not keep_idx.has(i):
			throw.append(i)
	if throw.is_empty() or throw.size() > 5:
		return -1.0
	var sum := 0.0
	for s in SAMPLES:
		var pool: Array = t.wall.duplicate()
		var h: Array = []
		for i in keep_idx:
			h.append(t.hand[i])
		for k in throw.size():
			if pool.is_empty():
				break
			h.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		# the rest of the hand that was not thrown nor kept does not exist: keep_idx IS everything kept
		sum += float(HandScript.best_play(h, t.levels, t.charms, t.rule).get("total", 0))
	return sum / SAMPLES


static func play_table(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.seed_value * 17 + 3
	var guard := 0
	while not t.is_over() and guard < 40:
		guard += 1
		var best: Dictionary = HandScript.best_play(t.hand, t.levels, t.charms, t.rule)
		var need: float = float(t.target - t.total) / float(maxi(t.hands_left, 1))
		if t.discards_left > 0 and t.hands_left > 0 and float(best["total"]) < need * 1.5:
			# Candidate keep-sets: the tiles of each hand type available, grown to the best 5-tile shapes.
			var cands: Dictionary = HandScript.candidates(t.hand)
			var options: Array = []
			var seen := {}
			for ty in cands:
				var keep := _indices_of(t.hand, cands[ty]["tiles"])
				var key := str(keep)
				if not seen.has(key) and t.hand.size() - keep.size() <= 5:
					seen[key] = true
					options.append(keep)
			# Also try keeping each pair-or-better plus its neighbours: here, extend with up to 2 other tiles
			# that sit next to kept tiles in the same suit (run/straight potential).
			var extra_opts: Array = []
			for keep in options:
				var ext: Array = keep.duplicate()
				for i in t.hand.size():
					if ext.size() >= 5:
						break
					if ext.has(i):
						continue
					for j in keep:
						var a: int = t.hand[i]
						var b: int = t.hand[j]
						if a < 27 and b < 27 and a / 9 == b / 9 and absi(a - b) <= 2 and a != b:
							ext.append(i)
							break
				if ext.size() > keep.size() and not seen.has(str(ext)) and t.hand.size() - ext.size() <= 5:
					seen[str(ext)] = true
					extra_opts.append(ext)
			options.append_array(extra_opts)
			var top_keep: Array = []
			var top_val: float = float(best["total"])   # compare against just playing it now
			for keep in options:
				var v := _expect(t, keep, rng)
				# a chase also costs a discard, which is free here, but not a hand: compare to playing now
				if v > top_val * 1.15:
					top_val = v
					top_keep = keep
			if not top_keep.is_empty():
				var throw: Array = []
				for i in t.hand.size():
					if not top_keep.has(i):
						throw.append(i)
				if t.discard(throw):
					continue
		var idxs := _indices_of(t.hand, best["tiles"])
		if idxs.is_empty():
			idxs = [0]
		t.play(idxs)
