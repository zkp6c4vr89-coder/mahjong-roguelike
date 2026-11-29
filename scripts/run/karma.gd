extends RefCounted
## Karma: at level start two conditions are rolled and the player picks one.
## Each condition lists its exact numbers so the UI can show effect and reward before choosing.
## Fields: turns_delta, target_pct (+% on target), coin_bonus, dragon_chip_mult, honor_zero,
## suit_mult_suit + suit_mult, mult_add.

const CONDITIONS := [
	{"id": "dragon_boon", "name": "Dragon Boon", "desc": "Dragon sets give x2 chips. 1 fewer turn.",
		"turns_delta": -1, "dragon_chip_mult": 2, "coin_bonus": 3},
	{"id": "bamboo_blessing", "name": "Bamboo Blessing", "desc": "Each Bamboo set +1 mult. Target +42%.",
		"suit_mult_suit": 2, "suit_mult": 1, "target_pct": 42, "coin_bonus": 3},
	{"id": "steady_hands", "name": "Steady Hands", "desc": "+2 turns per attempt. Target +40%.",
		"turns_delta": 2, "target_pct": 40, "coin_bonus": 2},
	{"id": "honor_tax", "name": "Honor Tax", "desc": "Honor tiles score 0 chips. A complete hand gives +2 extra mult.",
		"honor_zero": true, "coin_bonus": 4},
	{"id": "short_fuse", "name": "Short Fuse", "desc": "1 fewer turn per attempt. +4 coins.",
		"turns_delta": -1, "coin_bonus": 4},
	{"id": "heavy_hand", "name": "Heavy Hand", "desc": "All scores +1 mult. Target +70%.",
		"mult_add": 1, "target_pct": 70, "coin_bonus": 2},
]


## Rolls two distinct conditions from a seed. Returns [condition, condition].
static func roll_two(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var a := rng.randi_range(0, CONDITIONS.size() - 1)
	var b := rng.randi_range(0, CONDITIONS.size() - 2)
	if b >= a:
		b += 1
	return [CONDITIONS[a].duplicate(true), CONDITIONS[b].duplicate(true)]
