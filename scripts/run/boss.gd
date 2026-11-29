extends RefCounted
## Bosses replace the Karma choice on levels 4, 8 and 12 with one forced rule (same fields as Karma).

const BOSSES := {
	4: {"id": "honorless", "name": "The Honorless", "boss": true,
		"desc": "Honor tiles score 0 chips. A complete hand gives +2 extra mult.",
		"honor_zero": true, "coin_bonus": 3},
	8: {"id": "narrow_wall", "name": "The Narrow Wall", "boss": true,
		"desc": "1 fewer turn per attempt.", "turns_delta": -1, "coin_bonus": 4},
	12: {"id": "dice_spirit", "name": "The Dice Spirit", "boss": true,
		"desc": "All scores -1 mult. Target +30%.", "mult_add": -1, "target_pct": 30, "coin_bonus": 5},
}


static func is_boss_level(level: int) -> bool:
	return BOSSES.has(level)


static func for_level(level: int) -> Dictionary:
	return BOSSES.get(level, {}).duplicate(true)
