extends RefCounted
## Spirit Reels: the Dice Spirit's slot machine, played once per table before the deal.
## 3 identical reels, 8 symbols each: Circle 1-3, Bamboo 1-3, Dragon, Ghost (512 equally likely outcomes).
## The first spin of a table is free; paid spins cost $2, $3, $4 (max 3 paid). After a spin you may HOLD one
## reel and re-spin the other two. Effects last for THIS table only (or are money / a Scroll level).

const SYMBOLS := 8
const DRAGON := 6
const GHOST := 7
const MAX_PAID := 3
const PRICES := [2, 3, 4]
## What a Ghost costs this table: "hand" (-1 hand) or "discard" (-1 discard). Measured in tests/ante_sim.gd.
static var ghost_penalty := "hand"

enum O { DRAGONS, TRIPLE, GHOSTS, RUN123, TWO_GHOSTS, PAIR, NOTHING }
const NAMES := ["Three Dragons", "Three of a kind", "Three Ghosts", "Same-suit 1-2-3", "Two Ghosts", "A pair", "Nothing"]
## Exact counts out of 512 (checked by enumeration in tests/reels_test.gd).
const COUNTS := [1, 6, 1, 12, 21, 147, 324]
const PAYOUT_TEXT := ["x2 mult this table", "+$12", "+$6, but -1 hand this table", "level up a hand", "+$3, but -1 hand this table", "+$2 and +1 discard this table", "nothing"]

var rng := RandomNumberGenerator.new()
var symbols: Array = [0, 1, 2]
var spins := 0       ## spins taken this table (the first is free)


func _init(p_seed: int = 1) -> void:
	rng.seed = p_seed


static func is_number(s: int) -> bool:
	return s >= 0 and s < 6


static func suit_of(s: int) -> int:
	return s / 3


static func rank_of(s: int) -> int:
	return s % 3 + 1


## Tile id to draw a symbol with (Circle 1-3 = 9-11, Bamboo 1-3 = 18-20, Dragon = 31), -1 for the Ghost.
static func tile_id(s: int) -> int:
	if s < 3:
		return 9 + s
	if s < 6:
		return 18 + (s - 3)
	return 31 if s == DRAGON else -1


static func symbol_name(s: int) -> String:
	if s < 3:
		return "Circle %d" % (s + 1)
	if s < 6:
		return "Bamboo %d" % (s - 2)
	return "Dragon" if s == DRAGON else "Ghost"


## Outcome of three symbols. Checked in this order, so outcomes never overlap.
static func classify(a: int, b: int, c: int) -> int:
	if a == DRAGON and b == DRAGON and c == DRAGON:
		return O.DRAGONS
	if a == b and b == c and is_number(a):
		return O.TRIPLE
	if a == GHOST and b == GHOST and c == GHOST:
		return O.GHOSTS
	if is_number(a) and is_number(b) and is_number(c) and suit_of(a) == suit_of(b) and suit_of(b) == suit_of(c):
		var seen := {}
		seen[rank_of(a)] = true
		seen[rank_of(b)] = true
		seen[rank_of(c)] = true
		if seen.size() == 3:
			return O.RUN123
	var ghosts := 0
	for s in [a, b, c]:
		if s == GHOST:
			ghosts += 1
	if ghosts == 2:
		return O.TWO_GHOSTS
	if ghosts <= 1 and (a == b or b == c or a == c):
		return O.PAIR   # exactly two identical non-Ghost symbols (three identical were handled above)
	return O.NOTHING


func outcome() -> int:
	return classify(symbols[0], symbols[1], symbols[2])


## Price of the next spin: 0 for the first, then $2, $3, $4; -1 when no spins remain.
func next_cost() -> int:
	if spins == 0:
		return 0
	var paid: int = spins - 1
	return PRICES[paid] if paid < MAX_PAID else -1


func can_spin(money: int) -> bool:
	var c: int = next_cost()
	return c >= 0 and money >= c


## Rolls the reels (a held reel keeps its symbol) and returns the outcome. Cost is NOT handled here.
func roll(hold: int = -1) -> int:
	for i in 3:
		if i != hold:
			symbols[i] = rng.randi_range(0, SYMBOLS - 1)
	spins += 1
	return outcome()


## Takes a spin for real: checks the price against the run's money, pays it, rolls and applies the payout.
## hold: reel index 0..2 to keep, only allowed after the first spin. Returns {ok, outcome, text, cost}.
func do_spin(run, hold: int = -1) -> Dictionary:
	if not can_spin(run.money):
		return {"ok": false, "text": "You cannot afford another spin." if next_cost() >= 0 else "No spins left this table."}
	var cost: int = next_cost()
	run.money -= cost
	var h: int = hold if (spins > 0 and hold >= 0 and hold < 3) else -1
	var o: int = roll(h)
	var text: String = apply(o, run, rng)
	run.reel_spent += cost
	run.reel_stats[NAMES[o]] = int(run.reel_stats.get(NAMES[o], 0)) + 1
	return {"ok": true, "outcome": o, "text": text, "cost": cost}


static func _ghost(run) -> void:
	if ghost_penalty == "discard":
		run.reel_mods["discards_delta"] = int(run.reel_mods.get("discards_delta", 0)) - 1
	else:
		run.reel_mods["hands_delta"] = int(run.reel_mods.get("hands_delta", 0)) - 1


## Applies the payout of an outcome to the run. Table effects go into run.reel_mods (used by the next table).
static func apply(o: int, run, rng: RandomNumberGenerator) -> String:
	match o:
		O.DRAGONS:
			run.reel_mods["xmult"] = 2.0
			return "Three Dragons! x2 mult on your next table."
		O.TRIPLE:
			run.money += 12
			return "Three of a kind! +$12."
		O.GHOSTS:
			run.money += 6
			_ghost(run)
			return "Three Ghosts! +$6, but -1 %s next table." % ghost_penalty
		O.RUN123:
			var keys: Array = run.plays.keys()
			var name := "Pair"
			if not keys.is_empty():
				keys.sort()
				name = keys[rng.randi_range(0, keys.size() - 1)]
			run.level_up(name)
			return "A 1-2-3! %s levels up." % name
		O.TWO_GHOSTS:
			run.money += 3
			_ghost(run)
			return "Two Ghosts. +$3, but -1 %s next table." % ghost_penalty
		O.PAIR:
			run.money += 2
			run.reel_mods["discards_delta"] = int(run.reel_mods.get("discards_delta", 0)) + 1
			return "A pair. +$2 and +1 discard next table."
	return "Nothing. The Spirit giggles."
