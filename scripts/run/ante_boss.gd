extends RefCounted
## Boss Table rules (one per ante, shown on the table select screen before you commit).
## Rule fields: dragons_zero (Dragons score 0 chips), suit_zero (tiles of this suit score 0 chips),
## banned_hands (these hand types score 0), hands_delta, discards_delta.

const BOSSES := [
	{"id": "honorless", "name": "The Honorless", "desc": "Dragon tiles score 0 chips.", "dragons_zero": true},
	{"id": "short_hand", "name": "The Short Hand", "desc": "Only 3 hands this table.", "hands_delta": -1},
	{"id": "circle_ban", "name": "The Circle Ban", "desc": "Circle tiles score 0 chips.", "suit_zero": 1},
	{"id": "thrifty", "name": "The Thrifty", "desc": "Only 2 discards this table.", "discards_delta": -2},
	{"id": "plain", "name": "The Plain", "desc": "Pair and Two Pairs cannot score: your best other hand counts.", "banned_hands": ["Pair", "Two Pairs"]},
]


## The boss of an ante. seed 0 = fixed order (tests); any other seed shuffles the order for that run,
## so two runs do not meet the same boss at the same ante.
static func for_ante(ante: int, seed_value: int = 0) -> Dictionary:
	var order: Array = range(BOSSES.size())
	if seed_value != 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = order[i]
			order[i] = order[j]
			order[j] = tmp
	return BOSSES[order[(maxi(ante, 1) - 1) % BOSSES.size()]].duplicate(true)
