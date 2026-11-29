extends RefCounted
## Shared bot strategies for the balance sims. Strategies: "greedy", "early", "random".

const ScoringScript := preload("res://scripts/core/scoring.gd")


## Plays one scoring attempt of the level (draw/discard until the attempt is scored).
static func play_attempt(l, strat: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = l.seed_value * 31 + l.attempts_left
	var start_attempts: int = l.attempts_left
	while not l.is_over() and l.attempts_left == start_attempts:
		l.draw()
		if l.is_over() or l.attempts_left != start_attempts:
			return
		var cur: Dictionary = ScoringScript.best(l.hand, l.mods, l.karma)
		if cur["complete"]:
			l.score_attempt()
			return
		# "early": bank as soon as this attempt alone could carry its share of the target.
		if strat == "early":
			var need: float = float(l.target - l.total) / float(l.attempts_left)
			if cur["total"] >= need:
				l.score_attempt()
				return
		while l.hand.size() > l.HAND_SIZE:
			if strat == "random":
				l.discard(rng.randi_range(0, l.hand.size() - 1))
			elif strat == "pairs" or strat == "triplets" or strat == "onesuit":
				l.discard(build_discard(l, strat))
			else:
				l.discard(best_discard(l))


static func best_discard(l) -> int:
	var best_i := 0
	var best_val := -1
	var seen := {}
	for i in l.hand.size():
		if seen.has(l.hand[i]):
			continue
		seen[l.hand[i]] = true
		var trial: Array = l.hand.duplicate()
		trial.remove_at(i)
		var val := hand_value(trial, l)
		if val > best_val:
			best_val = val
			best_i = i
	return best_i


## Score of the hand plus a small bonus for tiles that pair up (progress toward melds).
static func hand_value(tiles: Array, l) -> int:
	var v: int = ScoringScript.best(tiles, l.mods, l.karma)["total"] * 10
	var counts := {}
	for t in tiles:
		counts[t] = counts.get(t, 0) + 1
	for t in tiles:
		if counts[t] >= 2:
			v += 3
		if t < 27 and t % 9 < 8 and counts.has(t + 1):
			v += 2
		if t < 27 and t % 9 < 7 and counts.has(t + 2):
			v += 1
	return v


## Plays a whole level with the strategy. Returns the finished level.
static func play_level(level_script, level: int, seed_value: int, karma: Dictionary,
		mods: Array, strat: String):
	var l = level_script.new(level, seed_value, karma, mods)
	while not l.is_over():
		play_attempt(l, strat)
	return l


## Builder bots, to stand in for a human who commits to a plan.
## pairs: with 4+ pair kinds, keep pairs and throw singles (aims at Seven Pairs).
## triplets: keep anything held twice or more, throw the least useful single.
## onesuit: commit to Bamboo (suit 2); throw off-suit and honor tiles first.
static func build_discard(l, strat: String) -> int:
	var counts := {}
	for t in l.hand:
		counts[t] = counts.get(t, 0) + 1
	var cands: Array = []
	if strat == "pairs":
		var pair_kinds := 0
		for k in counts:
			if counts[k] >= 2:
				pair_kinds += 1
		if pair_kinds < 4:
			return best_discard(l)
		for i in l.hand.size():
			if counts[l.hand[i]] >= 3 or counts[l.hand[i]] == 1:
				cands.append(i)
	elif strat == "triplets":
		for i in l.hand.size():
			if counts[l.hand[i]] == 1:
				cands.append(i)
	else:
		for i in l.hand.size():
			var t: int = l.hand[i]
			if t >= 27 or t / 9 != 2:
				cands.append(i)
	if cands.is_empty():
		return best_discard(l)
	var best_i: int = cands[0]
	var best_val := -1
	for i in cands:
		var trial: Array = l.hand.duplicate()
		trial.remove_at(i)
		var val := hand_value(trial, l)
		if val > best_val:
			best_val = val
			best_i = i
	return best_i
