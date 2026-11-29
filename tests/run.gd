extends SceneTree
## Headless tests: godot --headless -s tests/run.gd

const TileScript := preload("res://scripts/core/tile.gd")
const WallScript := preload("res://scripts/core/wall.gd")
const ScoringScript := preload("res://scripts/core/scoring.gd")
const LevelScript := preload("res://scripts/run/level_state.gd")
const KarmaScript := preload("res://scripts/run/karma.gd")
const ModScript := preload("res://scripts/run/modifiers.gd")
const RunScript := preload("res://scripts/run/run_state.gd")
const ShopScript := preload("res://scripts/run/shop.gd")
const BossScript := preload("res://scripts/run/boss.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_tiles()
	test_wall()
	test_scoring()
	test_level_flow()
	test_karma()
	test_economy()
	test_shop()
	test_patterns()
	test_bosses()
	test_steps()
	simulate()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)


# Tile ids: char 1-9 = 0-8, circle = 9-17, bamboo = 18-26, winds 27-30, dragons 31-33.
func test_tiles() -> void:
	check(TileScript.suit(0) == 0 and TileScript.suit(9) == 1 and TileScript.suit(26) == 2, "number suits")
	check(TileScript.suit(27) == 3 and TileScript.suit(31) == 4, "honor suits")
	check(TileScript.rank(8) == 9 and TileScript.rank(9) == 1, "ranks")
	check(TileScript.is_honor(27) and not TileScript.is_honor(26), "is_honor")


func test_wall() -> void:
	var w = WallScript.new(5)
	check(w.remaining() == 136, "136 tiles")
	var all: Array = w.draw(136)
	var counts := {}
	for t in all:
		counts[t] = counts.get(t, 0) + 1
	var ok := counts.size() == 34
	for k in counts:
		if counts[k] != 4:
			ok = false
	check(ok, "4 copies of each kind")
	check(w.draw(1).is_empty(), "empty wall draws nothing")
	check(WallScript.new(9).draw(20) == WallScript.new(9).draw(20), "same seed same wall")
	check(WallScript.new(9).draw(20) != WallScript.new(10).draw(20), "different seed different wall")


func test_scoring() -> void:
	# 4 character runs + character pair, complete (14 tiles).
	var all_runs := [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8,8]
	var r: Dictionary = ScoringScript.best(all_runs)
	check(r["complete"], "all runs complete")
	# chips 4*10 + pair 6 + complete 30 = 76; mult 1 + runmaster 2 + allruns 3 + pure 3 + complete 1 = 10
	check(r["chips"] == 76 and r["mult"] == 10 and r["total"] == 760, "all runs pure suit = 76 x 10, got %d x %d" % [r["chips"], r["mult"]])

	# 13 tiles can never be complete.
	var thirteen := [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8]
	check(not ScoringScript.best(thirteen)["complete"], "13 tiles never complete")

	# Empty hand and junk score nothing.
	check(ScoringScript.best([])["total"] == 0, "empty hand scores 0")
	check(ScoringScript.best([0, 5, 10, 15, 20, 25, 27, 29, 31])["total"] == 0, "junk scores 0")

	# Runs do not wrap across ranks or suits: 8,9,1(circle) is not a run.
	check(ScoringScript.best([7, 8, 9])["melds"].is_empty(), "no run across suits")
	check(ScoringScript.best([27, 28, 29])["melds"].is_empty(), "winds do not form runs")

	# Triplets: 4 triplets + pair, one dragon triplet.
	var trips := [0,0,0, 9,9,9, 18,18,18, 31,31,31, 5,5]
	var t: Dictionary = ScoringScript.best(trips)
	check(t["complete"], "all triplets complete")
	var names := []
	for p in t["patterns"]:
		names.append(p["name"])
	check(names.has("All Triplets") and names.has("Dragon Set") and names.has("Complete Hand"), "triplet patterns")
	check(not names.has("Pure Suit") and not names.has("Half Flush"), "mixed suits are neither pure nor half flush")

	# Half flush: 3 circle sets + dragon triplet.
	var half := [9,9,9, 10,10,10, 11,11,11, 32,32,32]
	var hn := []
	for p in ScoringScript.best(half)["patterns"]:
		hn.append(p["name"])
	check(hn.has("Half Flush") and not hn.has("Pure Suit"), "half flush detected")

	# Best split is chosen: 1,1,1,2,2,2,3,3,3 = 3 triplets (16*3) vs 3 runs (10*3).
	var nine := ScoringScript.best([0,0,0,1,1,1,2,2,2])
	check(nine["melds"].size() == 3, "nine tiles make 3 melds")
	var trip_total := 0
	for m in nine["melds"]:
		trip_total += 1 if m[0] == 1 else 0
	check(trip_total == 3, "triplet split chosen when it scores higher")

	# Every pair scores: two pairs = 12 chips, three pairs = 18, still no melds / completion.
	check(ScoringScript.best([11,11, 23,23, 0, 5, 27, 29, 31])["chips"] == 12, "two pairs both score pair chips")
	check(ScoringScript.best([11,11, 23,23, 0,0, 5, 27, 29, 31])["chips"] == 18, "three pairs score three times")
	check(ScoringScript.best([11,11, 23,23, 0])["total"] == 12, "two pairs score 12")
	check(not ScoringScript.best([11,11, 23,23, 0,0, 5,5, 27,27,27, 29,29,29])["complete"], "four pairs and two triplets are not a complete hand")
	check(ScoringScript.best([0,0,0,0])["chips"] == 16, "four identical tiles score as a triplet (16) rather than two pairs (12)")
	var pair_mod: Dictionary = ScoringScript.best([11,11, 23,23], [{"pair_chips": 4}])
	check(pair_mod["chips"] == 20, "pair_chips modifier applies to every pair")
	var tax_pairs: Dictionary = ScoringScript.best([27,27, 29,29, 11,11], [], {"honor_zero": true})
	check(tax_pairs["chips"] == 6, "honor tax zeroes honor pairs but not number pairs")
	# Modifiers and Karma.
	var base: Dictionary = ScoringScript.best(all_runs)
	var with_charm: Dictionary = ScoringScript.best(all_runs, [ModScript.runners_charm()])
	check(with_charm["chips"] == base["chips"] + 24, "runner's charm +6 per run")
	var with_bamboo: Dictionary = ScoringScript.best([18,19,20, 18,19,20, 21,22,23, 21,22,23, 26,26], [ModScript.bamboo_banner()])
	check(with_bamboo["mult"] == 10 + 4, "bamboo banner +1 mult per bamboo set")
	var tax: Dictionary = ScoringScript.best(trips, [], {"honor_zero": true})
	var plain: Dictionary = ScoringScript.best(trips)
	check(tax["chips"] == plain["chips"] - 20, "honor tax zeroes the dragon triplet")
	var dboon: Dictionary = ScoringScript.best(trips, [], {"dragon_chip_mult": 2})
	check(dboon["chips"] == plain["chips"] + 20, "dragon boon doubles dragon set chips")


func test_level_flow() -> void:
	check(LevelScript.target_for(1) == 70 and LevelScript.target_for(2) == 95, "target curve")
	check(LevelScript.target_for(1, {"target_pct": 20}) == 84, "karma raises target")
	# Review fixes: no aliasing, levels get different deals, empty wall ends the attempt.
	var kd := {"mult_add": 0}
	var alias_level = LevelScript.new(1, 3, kd)
	kd["mult_add"] = 50
	check(alias_level.karma["mult_add"] == 0, "level copies karma")
	var rolled: Array = KarmaScript.roll_two(2)
	rolled[0]["turns_delta"] = 99
	check(KarmaScript.roll_two(2)[0].get("turns_delta", 0) != 99, "rolled karma does not alias the table")
	check(LevelScript.new(1, 5).hand != LevelScript.new(2, 5).hand, "levels with the same run seed get different deals")
	check(LevelScript.new(1, 5, {}).hand == LevelScript.new(1, 5, {"turns_delta": -1, "target_pct": 42}).hand,
			"the first hand does not depend on the Karma pick")
	var drain = LevelScript.new(1, 8, {}, [{"extra_turns": 200}])
	drain.target = 999999
	drain.wall.draw(drain.wall.remaining())  # empty the wall
	drain.draw()
	check(drain.attempts_left == 2, "empty wall ends the attempt instead of stalling")
	var cum = LevelScript.new(1, 6)
	cum.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	cum.target = 1000
	cum.score_attempt()
	check(cum.total == 760 and cum.phase == LevelScript.Phase.PLAYING, "total accumulates across attempts toward the target")
	var l = LevelScript.new(1, 11)
	check(l.hand.size() == 13 and l.turns_left == 5 and l.attempts_left == 3, "level start state")
	check(not l.discard(0), "cannot discard at 13 tiles")
	l.draw()
	check(l.hand.size() == 16 and l.turns_left == 4, "draw -> 16 tiles")
	check(l.draw().is_empty() and l.hand.size() == 16, "cannot draw twice in a row")
	check(l.discard(0) and l.hand.size() == 15, "first discard -> 15 tiles")
	check(l.draw().is_empty(), "cannot draw until back to 13 tiles")
	check(l.discard(0) and l.discard(0) and l.hand.size() == 13, "three discards -> 13 tiles")
	check(not l.discard(0), "cannot discard at 13 tiles")
	check(not l.discard(99), "bad discard index rejected")
	# Scoring ends the attempt and starts the next with a fresh hand and full turns.
	var first_hand: Array = l.hand.duplicate()
	l.score_attempt()
	check(l.attempts_left == 2 and l.turns_left == 5 and l.hand.size() == 13, "scoring starts next attempt")
	check(l.hand != first_hand, "fresh hand each attempt")
	# Running out of turns auto-scores on the last draw.
	var l2 = LevelScript.new(30, 3)  # huge target so it cannot be won
	for i in 5:
		while l2.hand.size() > 13:
			l2.discard(0)
		l2.draw()
	check(l2.attempts_left == 2, "last turn auto-scores")
	# Fail after 3 attempts; no further actions possible.
	l2.score_attempt()
	l2.score_attempt()
	check(l2.phase == LevelScript.Phase.FAILED and l2.attempts_left == 0, "fail after 3 attempts")
	check(l2.score_attempt().is_empty() and l2.attempts_left == 0, "no scoring after level over")
	# Minimum turns with harsh karma.
	var harsh = LevelScript.new(1, 1, {"turns_delta": -20})
	check(harsh.turns_budget == 3, "turn budget has a minimum")
	var patient = LevelScript.new(1, 1, {}, [ModScript.patient_hourglass()])
	check(patient.turns_budget == 7, "hourglass adds turns")
	# Win at once when target reached.
	var easy = LevelScript.new(1, 4)
	easy.target = 1
	easy.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	easy.score_attempt()
	check(easy.phase == LevelScript.Phase.WON and easy.coins_earned == 3 + 2 * 2, "win ends level, coins by attempts left")


func test_karma() -> void:
	for s in 200:
		var two: Array = KarmaScript.roll_two(s)
		check(two[0]["id"] != two[1]["id"], "two distinct karma conditions (seed %d)" % s)
		if failures > 0:
			break
	var a: Array = KarmaScript.roll_two(7)
	var b: Array = KarmaScript.roll_two(7)
	check(a[0]["id"] == b[0]["id"] and a[1]["id"] == b[1]["id"], "karma deterministic")
	var seen := {}
	for s in 300:
		seen[KarmaScript.roll_two(s)[0]["id"]] = true
	check(seen.size() == KarmaScript.CONDITIONS.size(), "every condition can be rolled")
	# Half flush with a pair, honor pair blocking Pure Suit, honor tax complete bonus.
	var hf: Dictionary = ScoringScript.best([9,10,11, 12,13,14, 15,16,17, 27,27,27, 9,9])
	var names := []
	for p in hf["patterns"]:
		names.append(p["name"])
	check(names.has("Half Flush"), "half flush with pair")
	var pure: Dictionary = ScoringScript.best([0,1,2, 3,4,5, 6,7,8, 27,27])
	var pn := []
	for p in pure["patterns"]:
		pn.append(p["name"])
	check(pn.has("Pure Suit") and pure["pair"] == -1, "honor pair is dropped to keep Pure Suit")
	var tax_complete: Dictionary = ScoringScript.best([0,1,2, 0,1,2, 3,4,5, 3,4,5, 8,8], [], {"honor_zero": true})
	check(tax_complete["mult"] == ScoringScript.best([0,1,2, 0,1,2, 3,4,5, 3,4,5, 8,8])["mult"] + 2, "honor tax complete bonus +2 mult")


## Greedy bot: draws, then discards the tile that keeps the preview score highest, and
## scores when the hand is complete or on the last turn. Reports clear rates per level.
func bot_score_attempt(l) -> void:
	while not l.is_over():
		var start_attempts: int = l.attempts_left
		var res: Dictionary = l.draw()
		if l.attempts_left != start_attempts or l.is_over():
			return
		if ScoringScript.best(l.hand, l.mods, l.karma)["complete"]:
			l.score_attempt()
			return
		var best_i := 0
		var best_val := -1
		var seen := {}
		for i in l.hand.size():
			if seen.has(l.hand[i]):
				continue
			seen[l.hand[i]] = true
			var trial: Array = l.hand.duplicate()
			trial.remove_at(i)
			var val := _hand_value(trial, l)
			if val > best_val:
				best_val = val
				best_i = i
		l.discard(best_i)


## Score of the hand plus a small bonus for tiles that pair up (progress toward melds).
func _hand_value(tiles: Array, l) -> int:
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


func simulate() -> void:
	var runs := 40
	print("--- bot sim: %d seeds per level, no modifiers, no karma ---" % runs)
	for level in [1, 2, 3, 4, 5, 6, 8]:
		var wins := 0
		var totals := 0
		for s in runs:
			var l = LevelScript.new(level, s + 1)
			while not l.is_over():
				bot_score_attempt(l)
			totals += l.total
			if l.phase == LevelScript.Phase.WON:
				wins += 1
		print("level %d (target %d): %d/%d cleared, avg total %d" % [level, LevelScript.target_for(level), wins, runs, totals / runs])


func test_economy() -> void:
	check(RunScript.payout(2, 0) == 7, "win on attempt 1 pays 7")
	check(RunScript.payout(0, 0) == 3, "win on attempt 3 pays 3")
	check(RunScript.payout(1, 4) == 9, "attempt 2 win with karma 4 pays 9")
	check(RunScript.interest(4) == 0, "interest at 4 coins")
	check(RunScript.interest(5) == 1, "interest at 5 coins")
	check(RunScript.interest(14) == 2, "interest at 14 coins")
	check(RunScript.interest(15) == 3, "interest at 15 coins")
	check(RunScript.interest(50) == 3, "interest capped at 3")
	check(RunScript.interest(-3) == 0, "no interest when negative")
	var r = RunScript.new()
	check(r.coins == 4 and r.lives == 3 and r.level == 1, "run starts with 4 coins, 3 lives")
	check(r.collect_win(2, 0) == 7 and r.coins == 11, "collect_win without interest")
	check(r.collect_win(0, 0) == 3 + 2 and r.coins == 16, "collect_win adds interest on banked 11")
	for i in 5:
		r.add_mod(ModScript.runners_charm())
	check(r.mods.size() == 5 and not r.add_mod(ModScript.runners_charm()), "mod slots capped at 5")
	check(RunScript.sell_price({"cost": 5}) == 2 and RunScript.sell_price({"cost": 4}) == 2, "sell = half, rounded down")


func test_shop() -> void:
	var r = RunScript.new()
	var a = ShopScript.new(r, 5)
	var b = ShopScript.new(RunScript.new(), 5)
	var ids_a: Array = []
	var ids_b: Array = []
	for m in a.stock:
		ids_a.append(m["id"])
	for m in b.stock:
		ids_b.append(m["id"])
	check(ids_a == ids_b and ids_a.size() == 3, "stock is deterministic for a seed, 3 items")
	var uniq := {}
	for id in ids_a:
		uniq[id] = true
	check(uniq.size() == 3, "no duplicates in one stock")
	r.coins = 10
	var first_cost: int = int(a.stock[0]["cost"])
	var n_before: int = a.stock.size()
	check(a.buy(0) and r.coins == 10 - first_cost and r.mods.size() == 1 and a.stock.size() == n_before - 1, "buy deducts coins, adds mod")
	r.coins = 0
	check(not a.buy(0) and r.mods.size() == 1, "cannot buy without coins")
	r.coins = 100
	var full = RunScript.new()
	full.coins = 100
	for i in 5:
		full.add_mod(ModScript.runners_charm())
	var fs = ShopScript.new(full, 9)
	check(not fs.buy(0) and full.coins == 100, "cannot buy with all 5 slots full")
	var owned_id: String = r.mods[0]["id"]
	var sold_before: int = r.coins
	check(a.sell(0) and r.coins == sold_before + int(first_cost / 2) and r.mods.is_empty(), "sell refunds half")
	var rs = ShopScript.new(RunScript.new(), 3)
	rs.run.coins = 10
	check(rs.reroll_price() == 2 and rs.reroll() and rs.run.coins == 8, "first reroll costs 2")
	check(rs.reroll_price() == 3 and rs.reroll() and rs.run.coins == 5, "second reroll costs 3")
	var rich = RunScript.new()
	rich.add_mod(ModScript.pair_charm())
	var own_shop = ShopScript.new(rich, 11)
	var dup := false
	for m in own_shop.stock:
		if m["id"] == "pair_charm":
			dup = true
	check(not dup, "owned mod never appears in stock")


func test_patterns() -> void:
	# Seven Pairs: seven spaced-out kinds (no runs possible), 14 tiles.
	var sp: Array = []
	for k in [0, 3, 6, 9, 12, 15, 18]:
		sp.append(k)
		sp.append(k)
	var r: Dictionary = ScoringScript.best(sp)
	# 7 pairs x 6 chips = 42 + 30 complete = 72 chips; mult 1 + 1 complete + 3 seven pairs = 5.
	check(r.get("seven_pairs", false) and r["chips"] == 72 and r["mult"] == 5 and r["total"] == 360, "seven pairs exact score")
	var sp13: Array = sp.duplicate()
	sp13.pop_back()
	check(not ScoringScript.best(sp13).get("seven_pairs", false), "13 tiles is never seven pairs")
	var sp_four: Array = sp.duplicate()
	sp_four[13] = 0  # kind 0 now appears 3 times, so not 7 different pairs
	check(not ScoringScript.best(sp_four).get("seven_pairs", false), "needs 7 different pairs")
	var twin: Array = [ModScript.twin_pairs()]
	check(ScoringScript.best(sp, twin)["mult"] == 8, "Twin Pairs adds 3 mult")
	var lv := {"pattern_levels": {"Seven Pairs": 2}}
	var rl: Dictionary = ScoringScript.best(sp, [lv])
	check(rl["chips"] == 72 + 16 and rl["mult"] == 5 + 2, "Seven Pairs level 2: +16 chips, +2 mult")
	# Run Master level: hand with 3 runs.
	var runs: Array = [0, 1, 2, 3, 4, 5, 9, 10, 11, 18, 19, 20, 27]
	var base: Dictionary = ScoringScript.best(runs)
	var up: Dictionary = ScoringScript.best(runs, [{"pattern_levels": {"Run Master": 1}}])
	check(up["chips"] == base["chips"] + 8 and up["mult"] == base["mult"] + 1, "Run Master level 1 adds 8 chips and 1 mult")
	var unrelated: Dictionary = ScoringScript.best(runs, [{"pattern_levels": {"Dragon Set": 3}}])
	check(unrelated["total"] == base["total"], "levels of an absent pattern change nothing")
	# Rolling Stone grows with level cleared.
	var stone: Array = [ModScript.rolling_stone()]
	check(LevelScript.new(1, 1, {}, stone).mods[0]["mult_add"] == 0, "Rolling Stone +0 at level 1")
	check(LevelScript.new(4, 1, {}, stone).mods[0]["mult_add"] == 1, "Rolling Stone +1 at level 4")
	check(LevelScript.new(10, 1, {}, stone).mods[0]["mult_add"] == 3, "Rolling Stone +3 at level 10")
	var run = RunScript.new()
	run.coins = 7
	check(run.level_up("Flush") and run.coins == 4 and run.pattern_levels["Flush"] == 1, "scroll levels a pattern for 3")
	check(not run.level_up("Nonsense") and run.coins == 4, "unknown pattern rejected")
	run.coins = 2
	check(not run.level_up("Flush"), "scroll needs 3 coins")
	check(run.effective_mods().size() == 1 and run.effective_mods()[0]["pattern_levels"]["Flush"] == 1, "effective_mods carries levels")


func test_bosses() -> void:
	for lv in [4, 8, 12]:
		check(BossScript.is_boss_level(lv) and BossScript.for_level(lv).get("boss", false), "level %d is a boss level" % lv)
	for lv in [1, 2, 3, 5, 6, 7, 9, 10, 11, 13]:
		check(not BossScript.is_boss_level(lv) and BossScript.for_level(lv).is_empty(), "level %d is not a boss level" % lv)
	var b: Dictionary = BossScript.for_level(12)
	check(LevelScript.target_for(12, b) == int(round(70.0 * pow(1.35, 5) * pow(1.42, 6) * 1.3)), "final boss target +30%")
	check(LevelScript.target_for(6) == int(round(70.0 * pow(1.35, 5))), "level 6 target unchanged by late growth")
	check(LevelScript.target_for(7) == int(round(70.0 * pow(1.35, 5) * 1.42)), "level 7 is the first late step")
	check(LevelScript.new(8, 1, BossScript.for_level(8)).turns_budget == 4, "Narrow Wall leaves 4 turns")
	var boss_copy: Dictionary = BossScript.for_level(4)
	boss_copy["name"] = "changed"
	check(BossScript.for_level(4)["name"] == "The Honorless", "for_level returns a copy")


## The scoring sequence replays res["steps"], so they must add up to the exact chips and mult.
func test_steps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var mods_list: Array = [[], [ModScript.runners_charm(), ModScript.bamboo_banner(), ModScript.pair_charm()],
		[{"pattern_levels": {"Run Master": 2, "Flush": 1, "Seven Pairs": 1}}, ModScript.twin_pairs()]]
	var karmas: Array = [{}, {"honor_zero": true, "mult_add": 1}, {"suit_mult_suit": 2, "suit_mult": 1, "mult_add": -1}]
	var bad := 0
	for n in 300:
		var tiles: Array = []
		var size := 13 + rng.randi_range(0, 3)
		var wall = WallScript.new(n * 31 + 5)
		tiles = wall.draw(size)
		if n % 5 == 0:
			tiles = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
		if n % 7 == 0:
			tiles = [0,0,3,3,6,6,9,9,12,12,15,15,18,18]
		var res: Dictionary = ScoringScript.best(tiles, mods_list[n % 3], karmas[n % 3])
		var c := 0
		var m := 1
		for st in res["steps"]:
			if st["kind"] == "chips":
				c += int(st["chips"])
			else:
				m += int(st["mult"])
		if c != res["chips"] or m != res["mult"]:
			bad += 1
	check(bad == 0, "steps add up to chips and mult on 300 random hands (%d wrong)" % bad)
