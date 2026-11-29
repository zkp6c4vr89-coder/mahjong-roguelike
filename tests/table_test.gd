extends SceneTree
## Table and run rules: godot --headless -s tests/table_test.gd
const TableScript := preload("res://scripts/run/table_state.gd")
const RunScript := preload("res://scripts/run/ante_run.gd")
const CharmScript := preload("res://scripts/core/hand_eval_charms.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")
const BossScript := preload("res://scripts/run/ante_boss.gd")
const FortuneScript := preload("res://scripts/run/fortunes.gd")
const ShopScript := preload("res://scripts/run/ante_shop.gd")

var failures := 0
var checks := 0

func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)

func _init() -> void:
	var w := TableScript.starter_wall()
	check(w.size() == 84, "starter wall 84 tiles")
	var kinds := {}
	for t in w:
		kinds[t] = int(kinds.get(t, 0)) + 1
	check(kinds.size() == 21 and kinds.values().all(func(c): return c == 4), "21 kinds, 4 copies each")
	check(not kinds.has(0) and not kinds.has(27) and kinds.has(31) and kinds.has(33), "no Characters or Winds on the starter wall")

	var t = TableScript.new(1000, 3)
	check(t.hand.size() == 10 and t.wall.size() == 74, "deal 10 from 84")
	check(t.hands_left == 4 and t.discards_left == 4, "4 hands, 4 discards")
	check(t.play([]).is_empty() and t.play([0, 1, 2, 3, 4, 5]).is_empty(), "play needs 1 to 5 tiles")
	check(t.play([0, 0]).is_empty() and t.play([99]).is_empty(), "duplicate or bad index rejected")
	check(t.hands_left == 4, "rejected plays cost nothing")
	var before_wall: int = t.wall.size()
	check(t.discard([0, 1, 2]) and t.hand.size() == 10 and t.wall.size() == before_wall - 3 and t.discards_left == 3, "discard 3 refills to 10")
	check(not t.discard([]) and not t.discard([0, 1, 2, 3, 4, 5]), "discard needs 1 to 5 tiles")
	for i in 3:
		t.discard([0])
	check(t.discards_left == 0 and not t.discard([0]) and t.hand.size() == 10, "no discards left")
	# Play scores only the hand's tiles.
	var t2 = TableScript.new(10000, 4)
	t2.hand = [20, 20, 3, 12, 13, 31, 9, 10, 25, 26]
	var pv: Dictionary = t2.preview([0, 1, 2])
	check(pv["name"] == "Pair" and pv["chips"] == 10 + 3 + 3 and pv["total"] == 32, "preview: pair of bamboo 3s, leftover scores 0 (got %s)" % str(pv.get("total")))
	var res: Dictionary = t2.play([0, 1, 2])
	check(res["total"] == 32 and t2.total == 32 and t2.hands_left == 3 and t2.hand.size() == 10, "play scores, uses a hand, refills")
	# Win and fail.
	var t3 = TableScript.new(1, 5)
	t3.play([0])
	check(t3.phase == TableScript.Phase.WON and t3.hands_unused == 3, "reaching the target wins at once; unused hands counted")
	check(t3.play([0]).is_empty() and not t3.discard([0]), "nothing after the table is over")
	var t4 = TableScript.new(999999, 6)
	for i in 4:
		t4.play([0])
	check(t4.phase == TableScript.Phase.FAILED and t4.hands_left == 0, "failing after 4 hands")
	# Charms: left to right, order matters.
	var ch1: Array = [CharmScript.mult_charm(), CharmScript.x_charm()]
	var ch2: Array = [CharmScript.x_charm(), CharmScript.mult_charm()]
	var a: Dictionary = HandScript.evaluate([20, 20], {}, ch1)
	var b: Dictionary = HandScript.evaluate([20, 20], {}, ch2)
	# Pair of bamboo 3s: chips 10+3+3 = 16. mult 2: (2+4)x1.5 = 9 -> 144; 2x1.5+4 = 7 -> 112.
	check(a["total"] == 144 and b["total"] == 112, "Charm order matters (got %s and %s)" % [a["total"], b["total"]])
	var chip: Dictionary = HandScript.evaluate([20, 20], {}, [CharmScript.chip_charm()])
	check(chip["chips"] == 46 and chip["total"] == 92, "+30 chips charm")
	# Economy.
	check(RunScript.interest(4) == 0 and RunScript.interest(5) == 1 and RunScript.interest(25) == 5 and RunScript.interest(99) == 5, "interest $1 per $5 capped at $5")
	var co := RunScript.cash_out(0, 2, 12)
	check(co["base"] == 3 and co["hands"] == 2 and co["interest"] == 2 and co["total"] == 7, "small table cash-out")
	check(RunScript.cash_out(2, 0, 0)["total"] == 5, "boss pays $5")
	check(RunScript.target_for(1, 0) == 150 and RunScript.target_for(1, 1) == 450 and RunScript.target_for(1, 2) == 600, "ante 1: practice table 150, then 450 / 600")
	check(RunScript.target_for(2, 0) == 700, "ante 2 small table is 700")
	check(RunScript.target_for(8, 2) == 24000, "ante 8 boss 24,000")
	var run = RunScript.new()
	check(run.money == 4 and run.ante == 1 and run.alive and run.charms.is_empty(), "run starts with $4, one life")
	var tw = TableScript.new(1, 7)
	tw.play([0])
	var cash: Dictionary = run.finish_table(tw)
	check(cash["total"] == 3 + 3 + 0 and run.money == 4 + 6 and run.table_index == 1, "winning a table pays and advances")
	run.table_index = 2
	var tw2 = TableScript.new(1, 8)
	tw2.play([0])
	run.finish_table(tw2)
	check(run.ante == 2 and run.table_index == 0, "after the boss table, next ante")
	var tl = TableScript.new(99999, 9)
	for i in 4:
		tl.play([0])
	run.ante = 3
	check(run.finish_table(tl).is_empty() and not run.alive, "one life: a failed table ends the run (after ante 1)")
	# Free retry: only on ante 1, only once.
	var run2 = RunScript.new()
	var f1 = TableScript.new(99999, 21)
	for i in 4:
		f1.play([0])
	check(run2.finish_table(f1).is_empty() and run2.alive and run2.retry_used, "ante 1: first failure is a free retry (run stays alive)")
	var f2 = TableScript.new(99999, 22)
	for i in 4:
		f2.play([0])
	check(run2.finish_table(f2).is_empty() and not run2.alive, "ante 1: second failure ends the run")
	# The retry works on any ante-1 table, once.
	var run3 = RunScript.new()
	run3.table_index = 2
	var f3 = TableScript.new(99999, 23)
	for i in 4:
		f3.play([0])
	check(run3.finish_table(f3).is_empty() and run3.alive and run3.retry_used, "ante 1 boss table also gets the one free retry")
	# Coach never calls a lower score an upgrade.
	var CoachScript = load("res://scripts/core/coach.gd")
	var adv: Dictionary = CoachScript.advice([20, 20, 3, 12, 13, 31, 9, 10, 25, 26], TableScript.starter_wall(), {}, [])
	check(adv["now"]["name"] == "Pair", "coach names the best hand held")
	check(not adv["upgrade"].is_empty() and adv["upgrade"]["outs"] > 0, "coach finds an upgrade with outs")
	# Every named upgrade really is reachable: drawing one of its kinds makes at least that hand type.
	var ok := true
	for k in adv["upgrade"]["kinds"]:
		var rr: Dictionary = HandScript.best_play([20, 20, 3, 12, 13, 31, 9, 10, 25, 26, k])
		if int(rr["type"]) < int(adv["upgrade"]["type"]):
			ok = false
	check(ok, "every tile the coach names really makes that hand")
	var downgrade := true
	for k in adv["upgrade"].get("kinds", []):
		var up: Dictionary = HandScript.best_play([20, 20, 3, 12, 13, 31, 9, 10, 25, 26, k])
		if int(up["total"]) <= int(adv["now"]["total"]):
			downgrade = false
	check(downgrade, "every upgrade the coach names scores MORE than the current hand")
	var txt: String = CoachScript.text(adv)
	check(txt.contains("One tile from") and txt.contains("left in the wall"), "coach text names the upgrade and outs: %s" % txt)
	var none: Dictionary = CoachScript.advice([20, 20, 20, 20, 21], [], {}, [])
	check(none["upgrade"].is_empty() and CoachScript.text(none).contains("Kong"), "coach with an empty wall suggests nothing")
	# Sort changes display order, never the tiles.
	var ts = TableScript.new(1000, 31)
	var before: Array = ts.hand.duplicate()
	before.sort()
	ts.set_sort(1)
	var after: Array = ts.hand.duplicate()
	after.sort()
	check(before == after, "sort keeps the same tiles")
	var ranks_ok := true
	for i in range(1, ts.hand.size()):
		var ta = ts.hand[i - 1]
		var tb = ts.hand[i]
		var ra: int = (ta % 9 + 1) if ta < 27 else 10 + ta
		var rb: int = (tb % 9 + 1) if tb < 27 else 10 + tb
		if ra > rb:
			ranks_ok = false
	check(ranks_ok, "sort by rank orders by rank")
	for i in 5:
		run.add_charm(CharmScript.chip_charm())
	check(run.charms.size() == 5 and not run.add_charm(CharmScript.chip_charm()), "5 charm slots")
	charm_tests()
	boss_tests()
	fortune_tests()
	pack_tests()
	reorder_tests()
	best_play_tests()
	review_fix_tests()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func ev(tiles: Array, charms: Array, levels: Dictionary = {}) -> Dictionary:
	return HandScript.evaluate(tiles, levels, charms)


func charm_tests() -> void:
	# ids: 9-17 Circles 1-9, 18-26 Bamboo 1-9, 31-33 Dragons (10 chips each)
	# Pair of Circle 3s (id 11): chips 10+3+3 = 16, mult 2 -> 32 with no charm.
	check(ev([11, 11], [])["total"] == 32, "baseline pair of Circle 3s = 32")
	# Circle Banner: 2 scoring Circle tiles x +2 mult = +4 -> 16 x 6 = 96
	check(ev([11, 11], [CharmScript.circle_banner()])["total"] == 96, "Circle Banner: +2 mult per scoring Circle tile")
	# Leftover tiles do not count: a pair of Circles plus a leftover Circle still has 2 scoring tiles.
	check(ev([11, 11, 12], [CharmScript.circle_banner()])["total"] == 96, "Circle Banner ignores non-scoring tiles")
	# Wrong suit: Bamboo Banner on Circles does nothing.
	check(ev([11, 11], [CharmScript.bamboo_banner()])["total"] == 32, "Bamboo Banner does nothing on Circles")
	# Twin Charm: Pair gets +8 mult -> 16 x 10 = 160; a Triplet is untouched.
	check(ev([11, 11], [CharmScript.pair_charm()])["total"] == 160, "Twin Charm: pair +8 mult")
	check(ev([11, 11, 11], [CharmScript.pair_charm()])["total"] == ev([11, 11, 11], [])["total"], "Twin Charm does not fire on a Triplet")
	# Runner's Charm: Run +50 chips. Run of 3-4-5 Circles: chips 15+3+4+5 = 27, mult 2 = 54; with charm 77 x 2 = 154.
	check(ev([11, 12, 13], [])["total"] == 54 and ev([11, 12, 13], [CharmScript.run_charm()])["total"] == 154, "Runner's Charm: Run +50 chips")
	check(ev([11, 11], [CharmScript.run_charm()])["total"] == 32, "Runner's Charm does not fire on a Pair")
	# Triplet Seal: x2 on Triplet. Triplet of Circle 3s: chips 30+9 = 39, mult 4 -> 156; with seal mult 8 -> 312.
	check(ev([11, 11, 11], [])["total"] == 156 and ev([11, 11, 11], [CharmScript.triplet_seal()])["total"] == 312, "Triplet Seal: x2 mult on Triplet")
	# Dragon Scroll: each scoring Dragon +25 chips. Pair of Dragons: 10+20 = 30 chips x2 = 60; +50 chips -> 80 x 2 = 160.
	check(ev([31, 31], [])["total"] == 60 and ev([31, 31], [CharmScript.dragon_scroll()])["total"] == 160, "Dragon Scroll: +25 chips per scoring Dragon")
	# Pure Heart: x1.8 on a Pure Hand. Circles 1-2-3 + pair of 8s.
	var pure: Dictionary = ev([9, 10, 11, 16, 16], [])
	var pure_h: Dictionary = ev([9, 10, 11, 16, 16], [CharmScript.pure_heart()])
	check(pure["name"] == "Pure Hand" and pure_h["total"] == int(round(float(pure["chips"]) * float(pure["mult"]) * 1.8)), "Pure Heart: x1.8 on a Pure Hand")
	check(ev([9, 10, 11, 31, 31], [CharmScript.pure_heart()])["total"] == ev([9, 10, 11, 31, 31], [])["total"], "Pure Heart: a run plus Dragons is not Pure")
	# Order matters: +mult then xmult beats xmult then +mult.
	var a1: Dictionary = ev([11, 11], [CharmScript.mult_charm(), CharmScript.x_charm()])
	var b1: Dictionary = ev([11, 11], [CharmScript.x_charm(), CharmScript.mult_charm()])
	check(a1["total"] > b1["total"], "order matters: +4 before x1.5 beats x1.5 before +4 (%s vs %s)" % [a1["total"], b1["total"]])
	# Growing Rolling Stone: +1 mult per table cleared, filled in by the run.
	var run = RunScript.new()
	run.add_charm(CharmScript.rolling_stone())
	var t0 = run.new_table(1)
	check(t0.charms[0]["mult_add"] == 0, "Rolling Stone +0 mult with no tables cleared")
	run.tables_won = 5
	var t5 = run.new_table(1)
	check(t5.charms[0]["mult_add"] == 5, "Rolling Stone +5 mult after 5 tables")
	check(run.charms[0].get("mult_add", 0) == 0, "growing charm does not mutate the owned charm")
	# Coin Purse pays $3 at cash-out on top of the normal payout.
	var run2 = RunScript.new()
	run2.add_charm(CharmScript.coin_purse())
	var w = TableScript.new(1, 3)
	w.play([0])
	var cash: Dictionary = run2.finish_table(w)
	check(cash["charms"] == 3 and cash["total"] == 3 + 3 + 3 and run2.money == 4 + 9, "Coin Purse: +$3 after every table")
	# Catalogue sanity.
	var ids := {}
	for c in CharmScript.catalogue():
		ids[c["id"]] = true
		check(c.has("name") and c.has("desc") and int(c["cost"]) > 0, "charm %s has name, desc, cost" % c["id"])
	check(ids.size() == 12 and CharmScript.by_id("pure_heart")["name"] == "Pure Heart" and CharmScript.by_id("nope").is_empty(), "12 distinct charms; by_id works")


func boss_tests() -> void:
	var honorless: Dictionary = BossScript.BOSSES[0]
	var circle: Dictionary = BossScript.BOSSES[2]
	var plain: Dictionary = BossScript.BOSSES[4]
	# Pair of Dragons: 10 + 10 + 10 = 30 x 2 = 60 normally; Honorless: 10 chips x 2 = 20.
	check(HandScript.evaluate([31, 31], {}, [], {})["total"] == 60, "baseline pair of Dragons = 60")
	check(HandScript.evaluate([31, 31], {}, [], honorless)["total"] == 20, "Honorless: Dragon tiles score 0 chips (20)")
	check(HandScript.evaluate([11, 11], {}, [], honorless)["total"] == 32, "Honorless does not touch Circles")
	# Circle Ban: pair of Circle 3s = 10 x 2 = 20; Bamboo unaffected.
	check(HandScript.evaluate([11, 11], {}, [], circle)["total"] == 20, "Circle Ban: Circle tiles score 0 chips")
	check(HandScript.evaluate([20, 20], {}, [], circle)["total"] == 32, "Circle Ban does not touch Bamboo")
	# Plain: Pair and Two Pairs score 0; a Triplet is fine.
	# Plain bans Pair and Two Pairs: the best ALLOWED hand in the played tiles scores instead.
	var pl_pair: Dictionary = HandScript.evaluate([11, 11], {}, [], plain)
	check(pl_pair["name"] == "High Tile" and pl_pair["total"] == 5 + 3, "Plain: a lone Pair falls back to a High Tile (5 + 3 = 8, got %s)" % pl_pair["total"])
	var pl_two: Dictionary = HandScript.evaluate([11, 11, 14, 14, 17], {}, [], plain)
	check(pl_two["name"] == "High Tile" and pl_two["total"] > 0, "Plain: Two Pairs falls back to the best allowed hand (got %s)" % pl_two["name"])
	var pl_mixed: Dictionary = HandScript.evaluate([11, 11, 12, 13], {}, [], plain)
	check(pl_mixed["name"] == "Run", "Plain: pair plus a run scores the Run, not 0 (got %s)" % pl_mixed["name"])
	check(HandScript.evaluate([11, 11, 11], {}, [], plain)["total"] == HandScript.evaluate([11, 11, 11])["total"], "Plain: a Triplet is untouched")
	# The coach and best_play obey the boss rule, like preview and play.
	var CoachScript2 = load("res://scripts/core/coach.gd")
	var hand_plain: Array = [11, 11, 14, 15, 20, 22, 25, 31, 32, 33]
	var adv_plain: Dictionary = CoachScript2.advice(hand_plain, TableScript.starter_wall(), {}, [], plain)
	check(adv_plain["now"]["name"] != "Pair" and adv_plain["now"]["name"] != "Two Pairs", "coach under Plain never names a banned hand (got %s)" % adv_plain["now"]["name"])
	var hand_dr: Array = [31, 31, 31, 17, 17, 17, 3, 4, 5, 6]
	# Which triplet represents the "Triplet" hand: without the rule the Dragons (30 chips) win over 9s (27);
	# under Honorless the Dragons are worth 0, so the 9s must be chosen.
	var free_c: Dictionary = HandScript.candidates([31, 31, 31, 26, 26, 26])
	var hon_c: Dictionary = HandScript.candidates([31, 31, 31, 26, 26, 26], honorless)
	check(free_c[HandScript.T.TRIPLET]["tiles"] == [31, 31, 31], "no rule: the Dragon triplet is the higher-chip example")
	check(hon_c[HandScript.T.TRIPLET]["tiles"] == [26, 26, 26], "Honorless: the 9s triplet is the example (got %s)" % str(hon_c[HandScript.T.TRIPLET]["tiles"]))
	var circ_c: Dictionary = HandScript.candidates([11, 11, 11, 26, 26, 26], circle)
	check(circ_c[HandScript.T.TRIPLET]["tiles"] == [26, 26, 26], "Circle Ban: the Bamboo triplet is the example (got %s)" % str(circ_c[HandScript.T.TRIPLET]["tiles"]))
	# The full best play under Honorless is the Full House: 9s triplet + 2 Dragons as the pair (67 chips x 4).
	var bp: Dictionary = HandScript.best_play([31, 31, 31, 26, 26, 26], {}, [], honorless)
	check(bp["name"] == "Full House" and bp["total"] == 268, "Honorless: best_play of 3 Dragons + 3 nines is a Full House worth 268 (got %s %s)" % [bp["name"], bp["total"]])
	# Table-level rules.
	var short = TableScript.new(1000, 5, {}, [], [], BossScript.BOSSES[1])
	check(short.hands_left == 3 and short.discards_left == 4, "Short Hand: 3 hands")
	var thrifty = TableScript.new(1000, 5, {}, [], [], BossScript.BOSSES[3])
	check(thrifty.hands_left == 4 and thrifty.discards_left == 2, "Thrifty: 2 discards")
	var normal = TableScript.new(1000, 5)
	check(normal.hands_left == 4 and normal.discards_left == 4 and normal.rule.is_empty(), "normal table has no rule")
	# The run applies the boss rule only on the Boss Table, and cycles by ante.
	var run = RunScript.new()
	check(run.new_table(1).rule.is_empty(), "small table: no rule")
	run.table_index = 2
	check(run.new_table(1).rule.has("dragons_zero"), "ante 1 boss table: Honorless")
	run.ante = 3
	check(run.new_table(1).rule.has("suit_zero"), "ante 3 boss table: Circle Ban")
	check(BossScript.for_ante(6)["id"] == BossScript.for_ante(1)["id"] and BossScript.for_ante(1)["name"] == "The Honorless", "bosses cycle after 5 antes")
	# Preview matches the play (rule applies to both).
	var t = TableScript.new(100000, 9, {}, [], [], circle)
	t.hand = [11, 11, 20, 20, 5, 6, 7, 8, 31, 33]
	var pv: Dictionary = t.preview([0, 1])
	var pl: Dictionary = t.play([0, 1])
	check(pv["total"] == pl["total"] and pl["total"] == 20, "boss rule applies identically to preview and play")
	# Steps still add up under a rule.
	var res: Dictionary = HandScript.evaluate([31, 31, 31, 11, 11], {}, [CharmScript.dragon_scroll()], honorless)
	var c := 0
	for st in res["steps"]:
		if st["kind"] == "chips" or st["kind"] == "charm_chips" or st["kind"] == "base":
			c += int(st["chips"])
	check(c == res["chips"], "steps add up to chips under a boss rule")


func count_of(deck: Array, kind: int) -> int:
	var n := 0
	for t in deck:
		if t == kind:
			n += 1
	return n


func fortune_tests() -> void:
	var run = RunScript.new()
	check(run.deck.size() == 84 and run.fortunes.is_empty(), "a run starts with the 84-tile wall and no Fortunes")
	# Change Suit: Circle 3 (id 11) -> Bamboo 3 (id 20). 4 copies move.
	var d: Array = TableScript.starter_wall()
	check(FortuneScript.apply("swap_suit", d, 11) and count_of(d, 11) == 0 and count_of(d, 20) == 8 and d.size() == 84, "Change Suit: 4 Circle 3s become Bamboo 3s (size unchanged)")
	check(FortuneScript.apply("swap_suit", d, 20) and count_of(d, 20) == 0 and count_of(d, 11) == 8, "Change Suit works from Bamboo back to Circles")
	check(not FortuneScript.apply("swap_suit", d, 31), "Change Suit refuses Dragons")
	check(not FortuneScript.apply("swap_suit", d, 0), "Change Suit refuses a tile not in the wall")
	# Raise: Circle 3 -> Circle 4; 9 stays.
	var r: Array = TableScript.starter_wall()
	check(FortuneScript.apply("raise", r, 11) and count_of(r, 11) == 0 and count_of(r, 12) == 8, "Raise: Circle 3s become Circle 4s")
	check(not FortuneScript.apply("raise", r, 17) and not FortuneScript.apply("raise", r, 26), "Raise refuses 9s (no wrapping into the next suit)")
	check(not FortuneScript.apply("raise", r, 31), "Raise refuses Dragons")
	# Duplicate: +1 copy.
	var c: Array = TableScript.starter_wall()
	check(FortuneScript.apply("copy", c, 11) and count_of(c, 11) == 5 and c.size() == 85, "Duplicate adds one copy")
	for i in 3:
		FortuneScript.apply("copy", c, 11)
	check(count_of(c, 11) == 6 and not FortuneScript.can_use("copy", c, 11), "Duplicate stops at 6 copies of a kind")
	check(FortuneScript.can_use("copy", c, 12), "Duplicate still works on other kinds")
	# Destroy: -1 copy, never below the minimum wall.
	var x: Array = TableScript.starter_wall()
	check(FortuneScript.apply("destroy", x, 11) and count_of(x, 11) == 3 and x.size() == 83, "Destroy removes one copy")
	var tiny: Array = []
	for i in 40:
		tiny.append(11)
	check(not FortuneScript.apply("destroy", tiny, 11) and tiny.size() == 40, "Destroy refuses to shrink the wall below 40")
	# The run's deck is what a table deals from, and a Fortune changes it for the rest of the run.
	run.fortunes = ["copy"]
	check(run.use_fortune(0, 11) and run.fortunes.is_empty() and count_of(run.deck, 11) == 5, "run.use_fortune changes the run's wall and uses up the card")
	var t = run.new_table(3)
	check(t.wall.size() + t.hand.size() == 85, "the next table deals from the changed wall (85 tiles)")
	var all: Array = t.wall + t.hand
	check(count_of(all, 11) == 5, "the changed wall really has 5 copies of Circle 3")
	check(not run.use_fortune(0, 11) and not run.use_fortune(-1, 11), "no Fortune left or bad slot does nothing")
	# Failed use keeps the card.
	run.fortunes = ["raise"]
	check(not run.use_fortune(0, 17) and run.fortunes.size() == 1, "an invalid target keeps the Fortune")
	# Shop: buying a Fortune, 2 slots.
	var r2 = RunScript.new()
	r2.money = 50
	var shop = ShopScript.new(r2, 4)
	check(not shop.fortune.is_empty(), "the shop offers a Fortune")
	check(shop.buy_fortune() and r2.fortunes.size() == 1 and r2.money == 46 and shop.fortune.is_empty(), "buying a Fortune costs $4 and fills a slot")
	check(not shop.buy_fortune(), "nothing left to buy")
	r2.fortunes = ["copy", "copy"]
	var shop2 = ShopScript.new(r2, 5)
	check(not shop2.buy_fortune() and r2.money == 46, "no free Fortune slot: cannot buy")
	# Merges never push any kind past 8 copies.
	var m1: Array = TableScript.starter_wall()
	check(FortuneScript.apply("raise", m1, 11) and count_of(m1, 12) == 8, "Raise on the starter wall merges 4 + 4 = 8")
	check(not FortuneScript.apply("raise", m1, 12), "Raise of an 8-copy kind onto a 4-copy kind (12 copies) is refused")
	check(not FortuneScript.can_use("raise", m1, 12) and not FortuneScript.apply("swap_suit", m1, 12) or count_of(m1, 12) <= 8, "no merge exceeds 8 copies")
	var m2: Array = TableScript.starter_wall()
	check(FortuneScript.apply("swap_suit", m2, 11) and count_of(m2, 20) == 8, "Change Suit merges 4 + 4 = 8")
	# An 8-copy kind (Bamboo 3) swapped onto a 4-copy kind (Circle 3) would make 12: build exactly that.
	var m3: Array = TableScript.starter_wall()
	for i in 4:
		m3.append(20)   # 8 copies of Bamboo 3 (some are Duplicates), 4 of Circle 3
	check(count_of(m3, 20) == 8 and count_of(m3, 11) == 4, "setup: 8 Bamboo 3s and 4 Circle 3s")
	check(not FortuneScript.can_use("swap_suit", m3, 20) and not FortuneScript.apply("swap_suit", m3, 20) and count_of(m3, 11) == 4, "Change Suit that would make 12 copies is refused and changes nothing")
	check(FortuneScript.can_use("swap_suit", m2, 20), "swapping back onto an empty kind is allowed")
	var biggest := 0
	var mrng := RandomNumberGenerator.new()
	mrng.seed = 4
	var mm: Array = TableScript.starter_wall()
	for i in 400:
		var ids: Array = ["swap_suit", "raise", "copy", "destroy"]
		FortuneScript.apply(ids[mrng.randi_range(0, 3)], mm, mrng.randi_range(9, 33))
		for k in range(0, 34):
			biggest = maxi(biggest, count_of(mm, k))
	check(biggest <= 8 and mm.size() >= 40, "400 random Fortunes never push a kind past 8 copies (max %d) or the wall below 40" % biggest)
	# Wall viewer inputs: ids stay in range.
	for f in FortuneScript.CATALOGUE:
		check(FortuneScript.by_id(f["id"])["name"] == f["name"], "fortune %s in catalogue" % f["id"])


func pack_tests() -> void:
	var run = RunScript.new()
	run.money = 50
	var shop = ShopScript.new(run, 12)
	check(shop.packs.size() == 2 and shop.packs[0]["kind"] != shop.packs[1]["kind"], "the shop sells 2 packs of different kinds")
	# Deterministic by seed.
	var shop_b = ShopScript.new(RunScript.new(), 12)
	check(shop_b.packs[0]["kind"] == shop.packs[0]["kind"] and shop_b.packs[1]["kind"] == shop.packs[1]["kind"], "pack kinds are deterministic for a seed")
	var kind: String = shop.packs[0]["kind"]
	var money_before: int = run.money
	check(shop.buy_pack(0) and run.money == money_before - 4 and shop.packs.size() == 1, "buying a pack costs $4 and removes it from the shop")
	check(shop.open_pack_kind == kind and shop.open_choices.size() == 3, "an opened pack offers 3 choices")
	check(not shop.buy_pack(0), "cannot open a second pack while one is open")
	# Choices are unique.
	var names := {}
	for c in shop.open_choices:
		names[c if typeof(c) == TYPE_STRING else c.get("name", "")] = true
	check(names.size() == 3, "the 3 choices are different")
	# Take one: it is applied and the pack closes.
	var before_levels: int = run.levels.size()
	var before_charms: int = run.charms.size()
	var before_fort: int = run.fortunes.size()
	check(shop.take_pack_choice(1) and shop.open_pack_kind == "" and shop.open_choices.is_empty(), "taking a choice closes the pack")
	var gained: int = (run.levels.size() - before_levels) + (run.charms.size() - before_charms) + (run.fortunes.size() - before_fort)
	check(gained == 1, "taking a choice gives exactly one item")
	check(not shop.take_pack_choice(0), "nothing to take after the pack is closed")
	# Skip: costs nothing more, gives nothing.
	var run2 = RunScript.new()
	run2.money = 20
	var s2 = ShopScript.new(run2, 40)
	s2.buy_pack(0)
	var m2: int = run2.money
	s2.skip_pack()
	check(s2.open_pack_kind == "" and run2.money == m2 and run2.charms.is_empty() and run2.levels.is_empty() and run2.fortunes.is_empty(), "skipping a pack gives nothing and costs nothing more")
	# Not enough money.
	var poor = RunScript.new()
	poor.money = 3
	check(not ShopScript.new(poor, 12).buy_pack(0) and poor.money == 3, "cannot buy a pack without $4")
	# A pack that is open when the slots fill up keeps its choices (no free loss): fill the slots AFTER buying.
	for seed_try in range(1, 60):
		var r3 = RunScript.new()
		r3.money = 50
		var s3 = ShopScript.new(r3, seed_try)
		var idx := -1
		for i in s3.packs.size():
			if s3.packs[i]["kind"] == "charm":
				idx = i
		if idx < 0:
			continue
		check(s3.buy_pack(idx), "a Charm pack can be bought while a slot is free")
		for i in 5:
			r3.add_charm(CharmScript.chip_charm() if i else CharmScript.run_charm())
		check(not s3.take_pack_choice(0) and s3.open_pack_kind == "charm", "slots filled while the pack is open: the pick is refused and the pack stays open")
		break
	# A Scroll pack levels a hand.
	for seed_try in range(1, 60):
		var r4 = RunScript.new()
		r4.money = 50
		var s4 = ShopScript.new(r4, seed_try)
		var idx2 := -1
		for i in s4.packs.size():
			if s4.packs[i]["kind"] == "scroll":
				idx2 = i
		if idx2 < 0:
			continue
		s4.buy_pack(idx2)
		var hand_name: String = s4.open_choices[0]
		s4.take_pack_choice(0)
		check(r4.levels.get(hand_name, 0) == 1, "a Scroll pack choice levels that hand by 1")
		break
	# Rerolling the shop does not change the contents of a pack already opened.
	var r5 = RunScript.new()
	r5.money = 60
	var s5 = ShopScript.new(r5, 77)
	s5.buy_pack(0)
	var snapshot: String = str(s5.open_choices)
	s5.reroll()
	check(str(s5.open_choices) == snapshot, "rerolling the shop does not change an open pack")


func reorder_tests() -> void:
	var run = RunScript.new()
	run.add_charm(CharmScript.mult_charm())
	run.add_charm(CharmScript.x_charm())
	run.add_charm(CharmScript.chip_charm())
	check(run.charms[0]["id"] == "mult_charm" and run.charms[1]["id"] == "x_charm", "charms keep their bought order")
	var before: int = HandScript.evaluate([11, 11], {}, run.charms)["total"]
	check(run.move_charm(1, -1) and run.charms[0]["id"] == "x_charm" and run.charms[1]["id"] == "mult_charm", "move a Charm left")
	var after: int = HandScript.evaluate([11, 11], {}, run.charms)["total"]
	check(before > after, "moving x mult before +mult lowers the score (%d -> %d)" % [before, after])
	check(run.move_charm(0, 1) and HandScript.evaluate([11, 11], {}, run.charms)["total"] == before, "moving it back restores the score")
	check(not run.move_charm(0, -1) and not run.move_charm(2, 1), "cannot move past either end")
	check(not run.move_charm(0, 2) and not run.move_charm(-1, 1) and not run.move_charm(9, -1), "bad moves are refused")
	check(run.charms.size() == 3, "reordering never adds or removes Charms")


## best_play must match the true best play: try every subset of up to 5 tiles with evaluate().
func best_play_tests() -> void:
	# The counterexample from review: Character 1 (id 0) and Circle 1 (id 9) with a Circle Banner.
	var bp: Dictionary = HandScript.best_play([0, 9], {}, [CharmScript.circle_banner()])
	check(bp["tiles"] == [9] and bp["total"] == 18, "Circle Banner: best_play picks the Circle tile (got %s, %s)" % [str(bp["tiles"]), bp["total"]])
	check(HandScript.evaluate([0, 9], {}, [CharmScript.circle_banner()])["total"] == 18, "evaluate of the same tiles agrees (18)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var wall: Array = TableScript.starter_wall()
	var catalogue: Array = CharmScript.catalogue()
	var wrong := 0
	for n in 60:
		var pool: Array = wall.duplicate()
		var hand: Array = []
		for i in 10:
			hand.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		if n % 4 == 0:
			hand[0] = hand[1]
			hand[2] = hand[1]
		var charms: Array = []
		for k in rng.randi_range(0, 3):
			charms.append(catalogue[rng.randi_range(0, catalogue.size() - 1)])
		var rule: Dictionary = {} if n % 3 else BossScript.BOSSES[rng.randi_range(0, 4)]
		var truth := -1
		for mask in range(1, 1 << 10):
			var bits := 0
			var x := mask
			while x > 0:
				bits += x & 1
				x >>= 1
			if bits > 5:
				continue
			var sub: Array = []
			for i in 10:
				if mask & (1 << i):
					sub.append(hand[i])
			var r: Dictionary = HandScript.evaluate(sub, {}, charms, rule)
			truth = maxi(truth, int(r["total"]))
		var got: Dictionary = HandScript.best_play(hand, {}, charms, rule)
		if int(got["total"]) != truth:
			wrong += 1
			if wrong <= 2:
				print("  best_play mismatch: hand ", hand, " charms ", charms.map(func(c): return c["id"]), " rule ", rule.get("id", "-"), " best_play ", got["total"], " truth ", truth)
	check(wrong == 0, "best_play equals the true best play on 60 random hands with random Charms and boss rules (%d wrong)" % wrong)


## Regression tests for the three bugs the code review found (each was reproduced before the fix).
func review_fix_tests() -> void:
	# 1. A Charm taken from a pack can no longer also be bought from the shop list.
	var dup_found := false
	var checked := 0
	for seed_try in range(1, 300):
		var run = RunScript.new()
		run.money = 100
		var shop = ShopScript.new(run, seed_try)
		var idx := -1
		for i in shop.packs.size():
			if shop.packs[i]["kind"] == "charm":
				idx = i
		if idx < 0 or shop.charms.is_empty():
			continue
		shop.buy_pack(idx)
		var wanted: String = shop.charms[0]["id"]
		var j := -1
		for k in shop.open_choices.size():
			if shop.open_choices[k]["id"] == wanted:
				j = k
		if j < 0:
			continue
		checked += 1
		shop.take_pack_choice(j)
		check(not shop.charms.any(func(c): return c["id"] == wanted), "a Charm taken from a pack leaves the shop list (seed %d)" % seed_try)
		shop.buy_charm(0)
		var n := 0
		for c in run.charms:
			if c["id"] == wanted:
				n += 1
		if n > 1:
			dup_found = true
		if checked >= 6:
			break
	check(checked >= 3 and not dup_found, "no run ever holds two copies of a Charm (%d cases)" % checked)
	# Directly: buying a Charm you already own is refused and removes it from sale.
	var r1 = RunScript.new()
	r1.money = 50
	r1.add_charm(CharmScript.chip_charm())
	var s1 = ShopScript.new(r1, 3)
	s1.charms = [CharmScript.chip_charm()]
	var m1: int = r1.money
	check(not s1.buy_charm(0) and r1.money == m1 and s1.charms.is_empty() and r1.charms.size() == 1, "buying an owned Charm is refused, costs nothing, and delists it")
	# A pack choice for an owned Charm cannot be taken.
	var r1b = RunScript.new()
	var s1b = ShopScript.new(r1b, 4)
	r1b.add_charm(CharmScript.chip_charm())
	s1b.open_pack_kind = "charm"
	s1b.open_choices = [CharmScript.chip_charm()]
	check(not s1b.take_pack_choice(0) and r1b.charms.size() == 1 and s1b.open_pack_kind == "charm", "an owned Charm cannot be taken from a pack either")
	# 2. No pack is sold when every pick would be impossible.
	var r2 = RunScript.new()
	r2.money = 50
	for i in 5:
		r2.add_charm(CharmScript.circle_banner() if i == 0 else CharmScript.chip_charm())
	var sold := 0
	var refused := 0
	for seed_try in range(1, 80):
		var s2 = ShopScript.new(r2, seed_try)
		for i in s2.packs.size():
			if s2.packs[i]["kind"] == "charm":
				var m2: int = r2.money
				if s2.buy_pack(i):
					sold += 1
				else:
					refused += 1
					if r2.money != m2:
						check(false, "a refused pack must not cost money")
				break
	check(sold == 0 and refused > 0, "with 5/5 Charm slots a Charm pack cannot be bought (%d sold, %d refused)" % [sold, refused])
	var r3 = RunScript.new()
	r3.money = 50
	r3.fortunes = ["copy", "copy"]
	var refused_f := 0
	for seed_try in range(1, 80):
		var s3 = ShopScript.new(r3, seed_try)
		for i in s3.packs.size():
			if s3.packs[i]["kind"] == "fortune" and not s3.buy_pack(i):
				refused_f += 1
	check(refused_f > 0, "with 2/2 Fortune slots a Fortune pack cannot be bought")
	# 3. A table with no tiles left fails instead of hanging.
	var small: Array = []
	for i in 12:
		small.append(9 + i % 9)
	var t = TableScript.new(999999, 3, {}, [], small)
	for i in 6:
		if not t.is_over() and not t.hand.is_empty():
			t.play(range(mini(5, t.hand.size())))
	check(t.hand.is_empty() and t.wall.is_empty() and t.is_over() and t.phase == TableScript.Phase.FAILED, "a table with no tiles left fails (hand %d, wall %d, over %s)" % [t.hand.size(), t.wall.size(), t.is_over()])
	var t2 = TableScript.new(999999, 5, {}, [], small)
	var guard := 0
	while not t2.is_over() and guard < 20:
		guard += 1
		t2.discard(range(mini(5, t2.hand.size())))
	check(t2.is_over() and t2.phase == TableScript.Phase.FAILED, "discarding the wall dry also ends the table")
	# Every normal table still plays as before (84 tiles never runs dry in 4 hands).
	var t3 = TableScript.new(999999, 6)
	for i in 4:
		t3.play([0, 1, 2, 3, 4])
	check(t3.hands_left == 0 and t3.phase == TableScript.Phase.FAILED and t3.hand.size() == 10, "a normal table ends by hands, with a full hand")
