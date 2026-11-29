extends SceneTree
## Hand evaluator test: godot --headless -s tests/hand_test.gd
## 1) labelled hands, 2) fast search vs brute force over every subset of up to 5 tiles,
## 3) steps add up, 4) deal rates on the 84-tile wall vs the design doc, 5) speed.

const HandScript := preload("res://scripts/core/hand_eval.gd")
const T := HandScript.T

var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	labelled()
	brute_force()
	steps_sum()
	deal_rates()
	speed()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func type_of(tiles: Array) -> int:
	return HandScript.evaluate(tiles)["type"]


func labelled() -> void:
	# ids: 9-17 circles 1-9, 18-26 bamboo 1-9, 31-33 dragons
	var cases := [
		[[31], T.HIGH_TILE], [[3, 9, 20], T.HIGH_TILE],
		[[12, 12], T.PAIR], [[12, 12, 5], T.PAIR], [[31, 31, 20, 9], T.PAIR],
		[[11, 12, 13], T.RUN], [[11, 12, 13, 31], T.RUN], [[13, 11, 12], T.RUN], [[11, 12, 14], T.HIGH_TILE],
		[[17, 18, 19], T.HIGH_TILE],   # 9 circles, 1 bamboo, 2 bamboo: suits do not wrap
		[[11, 11, 14, 14], T.TWO_PAIRS], [[11, 11, 14, 14, 20], T.TWO_PAIRS], [[31, 31, 32, 32], T.TWO_PAIRS],
		[[18, 19, 20, 31, 31], T.SET_EYES], [[18, 19, 20, 9, 9], T.SET_EYES],
		[[9, 10, 11, 16, 16], T.PURE_HAND], [[18, 19, 20, 22, 22], T.PURE_HAND],
		[[9, 10, 11, 9, 9], T.TRIPLET],   # the triplet inside outranks the run + pair
		[[20, 20, 20], T.TRIPLET], [[31, 31, 31, 9], T.TRIPLET], [[31, 31, 31, 9, 10], T.TRIPLET],
		[[31, 31, 31, 20, 20], T.FULL_HOUSE], [[11, 11, 11, 20, 20], T.FULL_HOUSE],
		[[31, 31, 31, 32, 32], T.PURE_HOUSE],   # all honors count as one suit, as in the design-doc simulation
		[[18, 19, 20, 21, 22], T.PURE_STRAIGHT], [[9, 10, 11, 12, 13], T.PURE_STRAIGHT], [[13, 14, 15, 16, 17], T.PURE_STRAIGHT],
		[[9, 10, 11, 12, 22], T.RUN],
		[[11, 11, 11, 15, 15], T.PURE_HOUSE], [[20, 20, 20, 22, 22], T.PURE_HOUSE],
		[[8, 8, 8, 8], T.KONG], [[31, 31, 31, 31, 20], T.KONG], [[20, 20, 20, 20], T.KONG],
		[[20, 20, 20, 20, 20], T.FIVE_IDENTICAL],
		# ties resolve to the higher hand
		[[11, 11, 11, 12, 13], T.TRIPLET],       # triplet beats the run inside it
		[[11, 12, 13, 13, 13], T.TRIPLET],
		[[11, 11, 12, 12, 13], T.TWO_PAIRS],     # two pairs outranks the run inside it
		[[11, 11, 12, 13, 13], T.TWO_PAIRS],
	]
	for c in cases:
		check(type_of(c[0]) == c[1], "labelled %s is %s (got %s)" % [str(c[0]), HandScript.NAMES[c[1]], HandScript.NAMES[type_of(c[0])]])
	# leftovers do not score
	var r: Dictionary = HandScript.evaluate([12, 12, 3, 31, 25])
	check(r["tiles"] == [12, 12] and r["chips"] == 10 + 4 + 4 and r["total"] == (10 + 8) * 2, "pair scores only its own tiles (got %s)" % str(r["total"]))
	var kong: Dictionary = HandScript.evaluate([31, 31, 31, 31, 20])
	check(kong["chips"] == 60 + 40 and kong["mult"] == 7 and kong["total"] == 700, "kong of dragons scores 4 x 10 + base, leftover 0 (got %s)" % str(kong["total"]))
	var lv: Dictionary = HandScript.evaluate([12, 12], {"Pair": 2})
	check(lv["chips"] == 10 + 30 + 8 and lv["mult"] == 4 and lv["level"] == 2, "Scroll level 2 on Pair: +30 chips, +2 mult")
	check(HandScript.evaluate([]).is_empty() and HandScript.evaluate([1, 2, 3, 4, 5, 6]).is_empty(), "0 or 6 tiles is not a play")


func brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var wall: Array = []
	for k in range(9, 27):
		for c in 4:
			wall.append(k)
	for k in [31, 32, 33]:
		for c in 4:
			wall.append(k)
	var bad := 0
	var bad_chips := 0
	for n in 400:
		var hand: Array = []
		var pool: Array = wall.duplicate()
		for i in 10:
			hand.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		if n % 4 == 0:   # bias toward made hands so the rare types are exercised
			hand[0] = hand[1]
			hand[2] = hand[1]
			hand[3] = hand[4]
		var best_type := -1
		var best_chips := -1
		var m := hand.size()
		for mask in range(1, 1 << m):
			var bits := 0
			var x := mask
			while x > 0:
				bits += x & 1
				x >>= 1
			if bits > 5:
				continue
			var sub: Array = []
			for i in m:
				if mask & (1 << i):
					sub.append(hand[i])
			var ty := HandScript.exact_type(sub)
			if ty < 0:
				continue
			var ch := 0
			for t in sub:
				ch += HandScript.tile_chips(t)
			if ty > best_type or (ty == best_type and ch > best_chips):
				best_type = ty
				best_chips = ch
		var cands: Dictionary = HandScript.candidates(hand)
		var top := -1
		for t in cands:
			top = maxi(top, int(t))
		if top != best_type:
			bad += 1
			if bad <= 3:
				print("  mismatch type: ", hand, " brute ", HandScript.NAMES[best_type], " fast ", HandScript.NAMES[top])
		else:
			var gc := 0
			for t in cands[top]["tiles"]:
				gc += HandScript.tile_chips(t)
			if gc != best_chips:
				bad_chips += 1
				if bad_chips <= 3:
					print("  mismatch chips: ", hand, " brute ", best_chips, " fast ", gc)
	check(bad == 0, "fast search finds the same top hand type as brute force on 400 hands (%d differ)" % bad)
	check(bad_chips == 0, "fast search finds the highest-chip example of that type (%d differ)" % bad_chips)


func steps_sum() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad := 0
	for n in 200:
		var hand: Array = []
		for i in rng.randi_range(1, 5):
			hand.append(rng.randi_range(9, 26) if rng.randf() < 0.85 else rng.randi_range(31, 33))
		var res: Dictionary = HandScript.evaluate(hand, {"Pair": 1, "Run": 2})
		var c := 0
		var m := 0
		for st in res["steps"]:
			c += int(st["chips"])
			if st["kind"] == "base":
				m = int(st["mult"])
		if c != res["chips"] or m != res["mult"] or res["total"] != res["chips"] * res["mult"]:
			bad += 1
	check(bad == 0, "steps add up to chips and mult on 200 hands (%d wrong)" % bad)


func deal_rates() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wall: Array = []
	for k in range(9, 27):
		for c in 4:
			wall.append(k)
	for k in [31, 32, 33]:
		for c in 4:
			wall.append(k)
	check(wall.size() == 84, "starter wall has 84 tiles")
	var n := 20000
	var tally := {}
	for i in n:
		var pool: Array = wall.duplicate()
		var hand: Array = []
		for j in 10:
			hand.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		var cands: Dictionary = HandScript.candidates(hand)
		for t in cands:
			tally[t] = int(tally.get(t, 0)) + 1
		# Shapes: a Pure House is also a Full House, and a Pure Hand is also a Set and Eyes.
		if cands.has(T.FULL_HOUSE) or cands.has(T.PURE_HOUSE):
			tally["fh_shape"] = int(tally.get("fh_shape", 0)) + 1
		if cands.has(T.SET_EYES) or cands.has(T.PURE_HAND):
			tally["se_shape"] = int(tally.get("se_shape", 0)) + 1
	var rates := {}
	for t in tally:
		rates[t] = 100.0 * tally[t] / n
	# Design doc (84 tiles, 10 in hand): Pair 87, Two Pairs 45, Run 49, Set and Eyes 34 (see below), Pure Hand 15,
	# Triplet 10, Full House 5.8, Pure Straight 4.0, Pure House 2.3, Kong 0.2. Tolerance: 1.5 points (n = 20000).
	var want := {T.PAIR: 86.5, T.TWO_PAIRS: 45.0, T.RUN: 49.2, T.TRIPLET: 9.5, "fh_shape": 5.6, "se_shape": 32.8,
			T.PURE_STRAIGHT: 4.0, T.PURE_HOUSE: 2.1, T.KONG: 0.3}
	for t in want:
		var got: float = rates.get(t, 0.0)
		var nm: String = HandScript.NAMES[t] if typeof(t) == TYPE_INT else str(t)
		print("  %-14s %5.1f%%  (reference %.1f%%)" % [nm, got, want[t]])
		check(absf(got - want[t]) < 1.5, "deal rate %s within 1.5 points" % nm)
	print("  %-14s %5.1f%%  (reference 14.1%%)" % [HandScript.NAMES[T.PURE_HAND], rates.get(T.PURE_HAND, 0.0)])
	check(absf(rates.get(T.PURE_HAND, 0.0) - 14.1) < 1.5, "deal rate Pure Hand within 1.5 points")


func speed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var hands: Array = []
	for i in 300:
		var h: Array = []
		for j in 10:
			h.append(rng.randi_range(9, 26))
		hands.append(h)
	var t0 := Time.get_ticks_usec()
	for h in hands:
		HandScript.best_play(h)
	var per: float = (Time.get_ticks_usec() - t0) / 1000.0 / hands.size()
	print("  best_play on 10 tiles: %.3f ms each" % per)
	check(per < 5.0, "under 5 ms per evaluation")
