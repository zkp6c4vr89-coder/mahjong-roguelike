extends RefCounted
## Modifiers (plain Dictionaries so scoring stays easy to test). Suits: 0 char, 1 circle, 2 bamboo.
## Fields: run_chips, triplet_chips, pair_chips, honor_chips (per honor meld), suit_mult_suit +
## suit_mult (mult per meld of that suit), mult_add, extra_turns. "cost" is the shop price (rare = 6).


static func runners_charm() -> Dictionary:
	return {"id": "runners_charm", "name": "Runner's Charm", "desc": "Runs +6 chips", "run_chips": 6, "cost": 4}


static func triple_seal() -> Dictionary:
	return {"id": "triple_seal", "name": "Triple Seal", "desc": "Triplets +8 chips", "triplet_chips": 8, "cost": 4}


static func bamboo_banner() -> Dictionary:
	return {"id": "bamboo_banner", "name": "Bamboo Banner", "desc": "Each Bamboo set +1 mult",
		"suit_mult_suit": 2, "suit_mult": 1, "cost": 6}


static func circle_banner() -> Dictionary:
	return {"id": "circle_banner", "name": "Circle Banner", "desc": "Each Circle set +1 mult",
		"suit_mult_suit": 1, "suit_mult": 1, "cost": 6}


static func character_banner() -> Dictionary:
	return {"id": "character_banner", "name": "Character Banner", "desc": "Each Character set +1 mult",
		"suit_mult_suit": 0, "suit_mult": 1, "cost": 6}


static func dragon_scroll() -> Dictionary:
	return {"id": "dragon_scroll", "name": "Dragon Scroll", "desc": "Each honor set +10 chips", "honor_chips": 10, "cost": 4}


static func honor_charm() -> Dictionary:
	return {"id": "honor_charm", "name": "Honor Charm", "desc": "Each honor set +6 chips", "honor_chips": 6, "cost": 4}


static func pair_charm() -> Dictionary:
	return {"id": "pair_charm", "name": "Pair Charm", "desc": "Each pair +6 chips", "pair_chips": 6, "cost": 4}


static func patient_hourglass() -> Dictionary:
	return {"id": "patient_hourglass", "name": "Patient Hourglass", "desc": "+2 turns per attempt", "extra_turns": 2, "cost": 4}


static func twin_pairs() -> Dictionary:
	return {"id": "twin_pairs", "name": "Twin Pairs", "desc": "Seven Pairs +3 mult", "seven_pairs_mult": 3, "cost": 6}


## Grows with the run: +1 mult for every 3 levels cleared (LevelState fills mult_add from mult_per_3_levels).
static func rolling_stone() -> Dictionary:
	return {"id": "rolling_stone", "name": "Rolling Stone", "desc": "+1 mult per 3 levels cleared this run",
		"mult_per_3_levels": 1, "cost": 6}


static func all() -> Array:
	return [runners_charm(), triple_seal(), bamboo_banner(), dragon_scroll(), patient_hourglass()]


## Everything the shop can sell.
static func catalogue() -> Array:
	return [runners_charm(), triple_seal(), bamboo_banner(), circle_banner(), character_banner(),
		dragon_scroll(), honor_charm(), pair_charm(), patient_hourglass(), twin_pairs(), rolling_stone()]
