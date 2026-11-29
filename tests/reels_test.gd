extends SceneTree
## Spirit Reels: godot --headless -s tests/reels_test.gd
const ReelsScript := preload("res://scripts/run/reels.gd")
const RunScript := preload("res://scripts/run/ante_run.gd")
const TableScript := preload("res://scripts/run/table_state.gd")
const BossScript := preload("res://scripts/run/ante_boss.gd")
const O = ReelsScript.O

var failures := 0
var checks := 0

func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)

func _init() -> void:
	enumeration()
	spin_rates()
	hold_rates()
	costs()
	apply_side()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func enumeration() -> void:
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for a in 8:
		for b in 8:
			for c in 8:
				counts[ReelsScript.classify(a, b, c)] += 1
	check(counts == [1, 6, 1, 12, 21, 147, 324], "all 512 combinations classify into 1, 6, 1, 12, 21, 147, 324 (got %s)" % str(counts))
	check(counts == ReelsScript.COUNTS, "COUNTS constant matches the enumeration")
	check(counts.reduce(func(x, y): return x + y) == 512, "counts sum to 512")
	check(ReelsScript.classify(6, 6, 7) == O.PAIR, "Dragon, Dragon, Ghost is a pair")
	check(ReelsScript.classify(7, 7, 0) == O.TWO_GHOSTS and ReelsScript.classify(7, 0, 7) == O.TWO_GHOSTS, "two Ghosts in any position")
	check(ReelsScript.classify(2, 0, 1) == O.RUN123 and ReelsScript.classify(5, 3, 4) == O.RUN123, "a permuted same-suit 1-2-3 is a run")
	check(ReelsScript.classify(0, 4, 2) == O.NOTHING, "Circle 1, Bamboo 2, Circle 3 is nothing")
	check(ReelsScript.classify(0, 0, 0) == O.TRIPLE and ReelsScript.classify(6, 6, 6) == O.DRAGONS and ReelsScript.classify(7, 7, 7) == O.GHOSTS, "triples")
	check(ReelsScript.classify(0, 1, 6) == O.NOTHING and ReelsScript.classify(0, 1, 7) == O.NOTHING, "Circle 1, Circle 2, Dragon/Ghost is nothing")


func spin_rates() -> void:
	var r = ReelsScript.new(12345)
	var n := 100000
	var hits := [0, 0, 0, 0, 0, 0, 0]
	for i in n:
		r.spins = 0
		hits[r.roll()] += 1
	var tol := {O.PAIR: 0.0057, O.NOTHING: 0.0061, O.TWO_GHOSTS: 0.0025, O.RUN123: 0.0019, O.TRIPLE: 0.0014}
	for o in tol:
		var want: float = float(ReelsScript.COUNTS[o]) / 512.0
		var got: float = float(hits[o]) / n
		check(absf(got - want) < tol[o], "%s rate %.4f within %.4f of %.4f" % [ReelsScript.NAMES[o], got, tol[o], want])
	check(hits[O.DRAGONS] >= 140 and hits[O.DRAGONS] <= 250, "Three Dragons hit %d times in 100000 (expect about 195)" % hits[O.DRAGONS])
	check(hits[O.GHOSTS] >= 140 and hits[O.GHOSTS] <= 250, "Three Ghosts hit %d times in 100000 (expect about 195)" % hits[O.GHOSTS])
	# Same seed, same spins.
	var a = ReelsScript.new(9)
	var b = ReelsScript.new(9)
	var same := true
	for i in 20:
		if a.roll() != b.roll() or a.symbols != b.symbols:
			same = false
	check(same, "spins are deterministic for a seed")


func hold_rates() -> void:
	# Exact value by enumeration: hold Circle 1 (symbol 0), re-spin the other two.
	var better := 0
	var run_count := 0
	for b in 8:
		for c in 8:
			var o := ReelsScript.classify(0, b, c)
			if o == O.DRAGONS or o == O.TRIPLE or o == O.RUN123 or o == O.PAIR:
				better += 1
			if o == O.RUN123:
				run_count += 1
	var exact_better: float = float(better) / 64.0
	var exact_run: float = float(run_count) / 64.0
	print("  held number tile: pair-or-better %d/64 = %.4f, run %d/64 = %.4f (the design spec said 0.3125 for pair-or-better; its own list sums to %d/64)" % [better, exact_better, run_count, exact_run, better])
	var r = ReelsScript.new(777)
	var n := 100000
	var got_better := 0
	var got_run := 0
	for i in n:
		r.symbols = [0, 0, 0]
		var o := r.roll(0)
		if o == O.DRAGONS or o == O.TRIPLE or o == O.RUN123 or o == O.PAIR:
			got_better += 1
		if o == O.RUN123:
			got_run += 1
	check(absf(float(got_better) / n - exact_better) < 0.006, "held number tile: pair-or-better rate %.4f vs exact %.4f" % [float(got_better) / n, exact_better])
	check(absf(float(got_run) / n - exact_run) < 0.003, "held number tile: run rate %.4f vs exact %.4f" % [float(got_run) / n, exact_run])
	# A held Ghost can never make Dragons, a triple of numbers or a 1-2-3.
	var bad := 0
	for i in 20000:
		r.symbols = [7, 0, 0]
		var o := r.roll(0)
		if o == O.DRAGONS or o == O.TRIPLE or o == O.RUN123:
			bad += 1
		if r.symbols[0] != 7:
			bad += 1
	check(bad == 0, "a held Ghost stays a Ghost and never makes A, B or D (%d bad)" % bad)
	r.symbols = [3, 1, 2]
	r.roll(1)
	check(r.symbols[1] == 1, "the held reel keeps its symbol")


func costs() -> void:
	var run = RunScript.new()
	run.money = 100
	var r = ReelsScript.new(5)
	check(r.next_cost() == 0, "the first spin is free")
	var res: Dictionary = r.do_spin(run)
	check(res["ok"] and res["cost"] == 0 and r.spins == 1, "free spin taken")
	check(r.next_cost() == 2, "second spin costs $2")
	r.do_spin(run)
	check(r.next_cost() == 3 and r.spins == 2, "third spin costs $3")
	r.do_spin(run)
	check(r.next_cost() == 4, "fourth spin costs $4")
	r.do_spin(run)
	check(r.next_cost() == -1 and not r.can_spin(1000), "at most 3 paid spins (4 spins total)")
	var before: int = run.money
	var denied: Dictionary = r.do_spin(run)
	check(not denied["ok"] and run.money == before, "no spins left: refused, money unchanged")
	check(run.reel_spent == 9, "paid spins cost $9 in total (got %d)" % run.reel_spent)
	# Cannot afford.
	var poor = RunScript.new()
	poor.money = 1
	var r2 = ReelsScript.new(6)
	r2.do_spin(poor)
	var money_after_free: int = poor.money
	var no: Dictionary = r2.do_spin(poor)
	check(not no["ok"] and poor.money == money_after_free and r2.spins == 1, "a spin you cannot afford is refused: money and spins unchanged")
	# Hold is ignored on the first spin.
	var r3 = ReelsScript.new(7)
	r3.symbols = [3, 4, 5]
	var run3 = RunScript.new()
	r3.do_spin(run3, 1)
	check(r3.spins == 1, "hold on the first spin is allowed to be passed but ignored (no held reel)")


func apply_side() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# A: x2 temporary charm, last, no slot used.
	var run = RunScript.new()
	run.add_charm(load("res://scripts/core/hand_eval_charms.gd").mult_charm())
	ReelsScript.apply(O.DRAGONS, run, rng)
	check(run.charms.size() == 1 and run.reel_mods.get("xmult", 0.0) == 2.0, "A: the owned Charms are untouched, an x2 is queued")
	var t = run.new_table(3)
	check(t.charms.size() == 2 and t.charms[1].get("xmult", 0.0) == 2.0 and t.charms[1]["id"] == "reel_x2", "A: the table's charms end with an x2 entry")
	check(run.charms.size() == 1 and run.reel_mods.is_empty(), "A: the effect is used up by that table and run.charms is unchanged")
	var t_again = run.new_table(3)
	check(t_again.charms.size() == 1, "A: the next table has no x2")
	# x2 is exact.
	var hand := [11, 11]
	var plain: Dictionary = load("res://scripts/core/hand_eval.gd").evaluate(hand, {}, [])
	var doubled: Dictionary = load("res://scripts/core/hand_eval.gd").evaluate(hand, {}, [{"name": "x2", "xmult": 2.0}])
	check(doubled["total"] == plain["total"] * 2, "A: x2 mult exactly doubles a pair's score (%s vs %s)" % [plain["total"], doubled["total"]])
	# B
	var rb = RunScript.new()
	var mb: int = rb.money
	ReelsScript.apply(O.TRIPLE, rb, rng)
	check(rb.money == mb + 12, "B: +$12")
	# C and E: -1 hand, and the floor under Short Hand.
	var rc = RunScript.new()
	var mc: int = rc.money
	ReelsScript.apply(O.GHOSTS, rc, rng)
	check(rc.money == mc + 6 and rc.new_table(1).hands_left == 3, "C: +$6 and 3 hands")
	var re = RunScript.new()
	var me: int = re.money
	ReelsScript.apply(O.TWO_GHOSTS, re, rng)
	check(re.money == me + 3 and re.new_table(1).hands_left == 3, "E: +$3 and 3 hands")
	var rs = RunScript.new()
	rs.ante = 1
	rs.table_index = 2
	rs.seed_value = 0
	rs.ante = 2   # ante 2 boss is the Short Hand (fixed order with seed 0)
	check(rs.boss()["id"] == "short_hand", "ante 2 boss is Short Hand with the fixed order")
	ReelsScript.apply(O.TWO_GHOSTS, rs, rng)
	check(rs.new_table(1).hands_left == 2, "E under Short Hand: 2 hands (4 - 1 - 1)")
	var rs2 = RunScript.new()
	rs2.ante = 2
	rs2.table_index = 2
	rs2.reel_mods = {"hands_delta": -5}
	check(rs2.new_table(1).hands_left == 2, "hands are never below 2, however many penalties stack")
	# F: +1 discard
	var rf = RunScript.new()
	var mf: int = rf.money
	ReelsScript.apply(O.PAIR, rf, rng)
	var tf = rf.new_table(1)
	check(rf.money == mf + 2 and tf.discards_left == 5, "F: +$2 and 5 discards")
	check(tf.hands_left == 4, "F does not change hands")
	# D: exactly one hand levels by exactly 1
	var rd = RunScript.new()
	rd.plays = {"Pair": 3, "Run": 2}
	ReelsScript.apply(O.RUN123, rd, rng)
	var total_levels := 0
	for k in rd.levels:
		total_levels += int(rd.levels[k])
	check(rd.levels.size() == 1 and total_levels == 1 and (rd.levels.has("Pair") or rd.levels.has("Run")), "D: exactly one played hand levels by exactly 1")
	var rd2 = RunScript.new()
	ReelsScript.apply(O.RUN123, rd2, rng)
	check(rd2.levels.get("Pair", 0) == 1, "D with nothing played yet levels Pair")
	# G
	var rg = RunScript.new()
	var mg: int = rg.money
	ReelsScript.apply(O.NOTHING, rg, rng)
	check(rg.money == mg and rg.reel_mods.is_empty() and rg.levels.is_empty(), "G: nothing happens")
	# Effects add up (discards and hands) and stack with a boss rule without losing it.
	var rm = RunScript.new()
	rm.table_index = 2
	rm.reel_mods = {"discards_delta": 1, "hands_delta": -1}
	var tm = rm.new_table(1)
	check(tm.rule.has("dragons_zero") and tm.hands_left == 3 and tm.discards_left == 5, "reel effects merge with the boss rule (Honorless kept)")
