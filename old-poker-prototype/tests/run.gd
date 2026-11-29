extends SceneTree
## Headless tests: godot --headless -s tests/run.gd

const CardScript := preload("res://scripts/core/card.gd")
const DeckScript := preload("res://scripts/core/deck.gd")
const HandEvalScript := preload("res://scripts/core/hand_eval.gd")
const BoardScript := preload("res://scripts/grid/board.gd")
const LevelStateScript := preload("res://scripts/core/level_state.gd")
const LevelDefsScript := preload("res://scripts/levels/level_defs.gd")
const JokerDefsScript := preload("res://scripts/meta/joker_defs.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_hand_eval()
	test_scoring_indexes()
	test_deck()
	test_board_basics()
	test_hand_drives_hits_and_damage()
	test_jokers()
	test_level_rules()
	test_review_fixes()
	test_level1_solvable()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)


func hand(spec: Array) -> Array:
	# spec entries: [rank, suit]; element = suit
	var out: Array = []
	for s in spec:
		out.append(CardScript.new(s[0], s[1], s[1]))
	return out


func test_hand_eval() -> void:
	var T := HandEvalScript.HandType
	check(HandEvalScript.evaluate(hand([[2,0],[5,1],[9,2],[11,3],[13,0]])) == T.HIGH_CARD, "high card")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1],[9,2],[11,3],[13,0]])) == T.PAIR, "pair")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1],[9,2],[9,3],[13,0]])) == T.TWO_PAIR, "two pair")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1],[2,2],[9,3],[13,0]])) == T.THREE_KIND, "trips")
	check(HandEvalScript.evaluate(hand([[5,0],[6,1],[7,2],[8,3],[9,0]])) == T.STRAIGHT, "straight")
	check(HandEvalScript.evaluate(hand([[14,0],[2,1],[3,2],[4,3],[5,0]])) == T.STRAIGHT, "ace-low straight")
	check(HandEvalScript.evaluate(hand([[10,0],[11,1],[12,2],[13,3],[14,0]])) == T.STRAIGHT, "ace-high straight")
	check(HandEvalScript.evaluate(hand([[12,0],[13,1],[14,2],[2,3],[3,0]])) == T.HIGH_CARD, "no wraparound straight")
	check(HandEvalScript.evaluate(hand([[2,1],[5,1],[9,1],[11,1],[13,1]])) == T.FLUSH, "flush")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1],[2,2],[9,3],[9,0]])) == T.FULL_HOUSE, "full house")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1],[2,2],[2,3],[9,0]])) == T.FOUR_KIND, "quads")
	check(HandEvalScript.evaluate(hand([[5,2],[6,2],[7,2],[8,2],[9,2]])) == T.STRAIGHT_FLUSH, "straight flush")
	check(HandEvalScript.evaluate(hand([[2,0],[2,1]])) == T.PAIR, "2-card pair")
	check(HandEvalScript.evaluate(hand([[2,0],[3,0],[4,0]])) == T.HIGH_CARD, "3 cards never straight/flush")
	check(HandEvalScript.evaluate([]) == T.HIGH_CARD, "empty hand")


func test_scoring_indexes() -> void:
	check(HandEvalScript.scoring_indexes(hand([[2,0],[5,1],[9,2],[11,3],[13,0]])) == [3, 4], "high card scores the two highest")
	check(HandEvalScript.scoring_indexes(hand([[9,2]])) == [0], "single card high card scores itself")
	check(HandEvalScript.scoring_indexes(hand([[2,0],[2,1],[9,2],[11,3],[13,0]])) == [0, 1], "pair scores 2 cards")
	check(HandEvalScript.scoring_indexes(hand([[2,0],[2,1],[9,2],[9,3],[13,0]])) == [0, 1, 2, 3], "two pair scores 4 cards")
	check(HandEvalScript.scoring_indexes(hand([[2,0],[2,1],[2,2],[9,3],[13,0]])) == [0, 1, 2], "trips scores 3 cards")
	check(HandEvalScript.scoring_indexes(hand([[2,0],[2,1],[2,2],[2,3],[9,0]])) == [0, 1, 2, 3], "quads scores 4 cards")
	check(HandEvalScript.scoring_indexes(hand([[5,0],[6,1],[7,2],[8,3],[9,0]])) == [0, 1, 2, 3, 4], "straight scores 5")
	check(HandEvalScript.scoring_indexes(hand([[2,0],[2,1],[2,2],[9,3],[9,0]])) == [0, 1, 2, 3, 4], "full house scores 5")
	check(HandEvalScript.scoring_indexes([]) == [], "empty scores nothing")


func test_deck() -> void:
	var a = DeckScript.new(42)
	var b = DeckScript.new(42)
	var da: Array = a.draw(10)
	var db: Array = b.draw(10)
	var same := true
	for i in 10:
		if da[i].rank != db[i].rank or da[i].suit != db[i].suit:
			same = false
	check(same, "same seed same draw")
	var d = DeckScript.new(7)
	check(d.draw(52).size() == 52, "draw all 52")
	check(d.draw(1).size() == 0, "empty deck with empty discard draws nothing")
	d.discard([CardScript.new(2, 0, 0)])
	check(d.draw(1).size() == 1, "reshuffle from discard")


func test_board_basics() -> void:
	var F := CardScript.Element.FIRE
	var b = BoardScript.new(LevelDefsScript.FULL_TEST)
	var fire = CardScript.new(5, 0, F)
	check(not b.can_hit(fire, 1), "fire cannot hit water crystal")
	var bad: Dictionary = b.resolve([fire], [1])
	check(not bad["valid"] and b.alive_count() == 16, "invalid play changes nothing")
	var r: Dictionary = b.resolve([fire], [0])
	check(r["valid"] and not r["steam"] and b.alive_count() == 15, "fire alone: one kill, no steam")
	check(b.clone().alive_count() == 15, "clone copies state")


## Hand type decides how many crystals are hit and how hard.
func test_hand_drives_hits_and_damage() -> void:
	var F := CardScript.Element.FIRE
	# Pair of fire 7s (2 scoring cards, 1 damage each) + 3 kickers that must NOT hit anything.
	var cards := [CardScript.new(7, 0, F), CardScript.new(7, 1, F),
			CardScript.new(2, 2, 2), CardScript.new(4, 3, 3), CardScript.new(9, 2, 2)]
	var elements := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var hp2 := [3, 1, 3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var b = BoardScript.new(elements, hp2)
	var r: Dictionary = b.resolve(cards, [0, 1, -1, -1, -1])
	check(r["valid"] and r["hand_type"] == HandEvalScript.HandType.PAIR, "pair resolves")
	check(b.hp[0] == 2 and b.hp[1] == 0, "pair: 1 damage per scoring card, kicker targets ignored")
	# Flush of 5 fire cards: 5 hits at 2 damage.
	var flush := []
	for rank in [2, 5, 7, 9, 12]:
		flush.append(CardScript.new(rank, 0, F))
	var hp5 := [3, 3, 3, 3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var b2 = BoardScript.new(elements, hp5)
	var r2: Dictionary = b2.resolve(flush, [0, 1, 2, 3, 4])
	check(r2["valid"] and r2["scoring"].size() == 5, "flush hits 5 crystals")
	check(b2.hp[0] == 1 and b2.hp[4] == 1, "flush deals 2 damage each")
	# A scoring card without a legal target invalidates the play.
	var b3 = BoardScript.new(elements, hp2)
	check(not b3.resolve(cards, [0, -1, -1, -1, -1])["valid"], "scoring card needs a target")


func test_jokers() -> void:
	var F := CardScript.Element.FIRE
	var W := CardScript.Element.WATER
	var elements := [0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var high := [CardScript.new(14, 0, F), CardScript.new(2, 1, 3), CardScript.new(3, 2, 2),
			CardScript.new(4, 3, 3), CardScript.new(6, 2, 2)]
	# Ember Charm: fire cards +1 damage. High card scores ace (fire) and 6 (earth).
	# Ace of fire deals 1 + 1 = 2; the earth 6 deals 1.
	var el_e := [0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var b = BoardScript.new(el_e, [3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	b.resolve(high, [0, -1, -1, -1, 1], [JokerDefsScript.ember_charm()])
	check(b.hp[0] == 1 and b.hp[1] == 2, "ember charm: +1 to fire card only")
	# Wide Net: one extra scoring card on top of the two high-card scorers.
	var net := [JokerDefsScript.wide_net()]
	var b2 = BoardScript.new(elements, [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	check(b2.scoring_for(high, net).size() == 3, "wide net: high card scores 3 cards")
	# Steam Engine: splash deals 2 instead of 1.
	var pair := [CardScript.new(8, 0, F), CardScript.new(8, 1, W), CardScript.new(2, 2, 2),
			CardScript.new(3, 3, 3), CardScript.new(5, 2, 2)]
	var el3 := [0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2]
	var b3 = BoardScript.new(el3, [1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var b4 = BoardScript.new(el3, [1, 1, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	b4.resolve(pair, [0, 1, -1, -1, -1], [JokerDefsScript.steam_engine()])
	check(b4.hp[4] == 1, "steam engine: splash deals 2 to neighbour (3 -> 1)")
	var b5 = BoardScript.new(el3, [1, 1, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	b5.resolve(pair, [0, 1, -1, -1, -1])
	check(b5.hp[4] == 2, "no joker: splash deals 1 (3 -> 2)")
	check(b3.alive_count() == 2, "unused board untouched")
	# Pair Prodigy: pairs +2 per scoring card.
	var b6 = BoardScript.new(elements, [4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var fpair := [CardScript.new(8, 0, F), CardScript.new(8, 1, F), CardScript.new(2, 2, 2),
			CardScript.new(3, 3, 3), CardScript.new(5, 2, 2)]
	var b7 = BoardScript.new([0, 0, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2], [4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	b7.resolve(fpair, [0, 1, -1, -1, -1], [JokerDefsScript.pair_prodigy()])
	check(b7.hp[0] == 1 and b7.hp[1] == 1, "pair prodigy: pair deals 1+2 per card (4 -> 1)")
	check(b6.alive_count() == 1, "unused board untouched (2)")


func test_level_rules() -> void:
	var s = LevelStateScript.new(LevelDefsScript.LEVEL_1_ELEMENTS, 3, LevelDefsScript.LEVEL_1_HP)
	check(s.hand.size() == 5, "starts with 5 cards")
	check(s.discard([0, 1, 2]), "discard works")
	check(s.discards_left == 2 and s.hand.size() == 5, "discard uses one discard and refills")
	check(not s.discard([0, 0]), "duplicate indexes rejected")
	check(not s.discard([]), "empty discard rejected")
	check(not s.discard([9]), "out of range rejected")
	s.discard([0]); s.discard([0])
	check(s.discards_left == 0 and not s.discard([0]), "only 3 discards per level")


func test_review_fixes() -> void:
	var F := CardScript.Element.FIRE
	var b = BoardScript.new(LevelDefsScript.FULL_TEST)
	# Two fire cards (a pair) targeting the same crystal: rejected, nothing changes.
	var r: Dictionary = b.resolve([CardScript.new(5, 0, F), CardScript.new(5, 1, F)], [0, 0])
	check(not r["valid"] and b.alive_count() == 16, "duplicate targets rejected, nothing changes")
	check(not b.resolve([CardScript.new(5, 0, F)], [0.0])["valid"], "non-int target rejected")
	# Stuck state: only earth cards in hand, earth crystals all dead, no discards -> lost.
	var s = LevelStateScript.new(LevelDefsScript.FULL_TEST, 1)
	for cell in [8, 10, 13, 15]:
		s.board.hp[cell] = 0
	s.hand = [CardScript.new(5, 2, 2), CardScript.new(6, 2, 2)]
	s.discards_left = 0
	check(not s.has_legal_play() and s.is_lost() and s.is_over(), "stuck level counts as lost")
	s.discards_left = 1
	check(not s.is_lost(), "not lost while a discard remains")


## Solver bot: tries every subset of the hand, greedily assigns targets, plays the subset that
## removes the most HP. Discards when no legal play exists.
func test_level1_solvable() -> void:
	var wins := 0
	var total_seeds := 400
	for seed_value in total_seeds:
		var s = LevelStateScript.new(LevelDefsScript.LEVEL_1_ELEMENTS, seed_value,
				LevelDefsScript.LEVEL_1_HP, LevelDefsScript.LEVEL_1_JOKERS)
		var guard := 0
		while not s.is_over() and guard < 20:
			guard += 1
			var plan := _best_play(s)
			if plan.is_empty():
				if s.discards_left > 0:
					s.discard([0, 1, 2, 3, 4])
					continue
				break
			s.play(plan["idx"], plan["targets"])
		if s.is_won():
			wins += 1
	print("level 1: %d/%d solver wins" % [wins, total_seeds])
	check(wins > 0, "level 1 is winnable")
	check(wins < total_seeds, "level 1 is not trivially won every time")


func _best_play(s) -> Dictionary:
	var best := {}
	var best_removed := 0
	for mask in range(1, 32):
		var idx: Array = []
		for i in s.hand.size():
			if mask & (1 << i):
				idx.append(i)
		var cards: Array = []
		for i in idx:
			cards.append(s.hand[i])
		var scoring: Array = s.board.scoring_for(cards, s.jokers)
		var targets: Array = []
		targets.resize(cards.size())
		targets.fill(-1)
		var used := {}
		var ok := true
		for i in scoring:
			var pick := -1
			var pick_hp := -1
			for cell in 16:
				if used.has(cell) or not s.board.can_hit(cards[i], cell):
					continue
				if s.board.hp[cell] > pick_hp:
					pick_hp = s.board.hp[cell]
					pick = cell
			if pick < 0:
				ok = false
				break
			used[pick] = true
			targets[i] = pick
		if not ok:
			continue
		var trial = s.board.clone()
		var before := 0
		for h in trial.hp:
			before += maxi(h, 0)
		var r: Dictionary = trial.resolve(cards, targets, s.jokers)
		if not r["valid"]:
			continue
		var after := 0
		for h in trial.hp:
			after += maxi(h, 0)
		if before - after > best_removed:
			best_removed = before - after
			best = {"idx": idx, "targets": targets}
	return best
