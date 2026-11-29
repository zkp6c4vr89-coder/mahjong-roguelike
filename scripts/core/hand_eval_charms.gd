extends RefCounted
## Charms (Balatro's jokers). Applied LEFT TO RIGHT to a played hand, so order matters:
## an x mult placed after a +mult is worth more. Plain Dictionaries. Fields:
##   chips_add, mult_add, xmult            flat effects
##   hands: [names]                        only fires for these hand types (omit = every hand)
##   tile_suit + per_tile_chips/per_tile_mult   per SCORING tile of that suit (1 Circles, 2 Bamboo)
##   dragon_chips                          per scoring Dragon tile
##   mult_per_table                        grows: filled in by the run (tables cleared so far)
##   money_per_table                       paid at cash-out
## "build" is only a label used by sims and the shop text.

const PAIRS := ["Pair", "Two Pairs"]
const RUNS := ["Run", "Set and Eyes", "Pure Hand", "Pure Straight"]
const TRIPLETS := ["Triplet", "Full House", "Pure House", "Kong"]
const PURE := ["Pure Hand", "Pure Straight", "Pure House"]


static func chip_charm() -> Dictionary:
	return {"id": "chip_charm", "name": "Jade Coin", "desc": "+30 chips", "chips_add": 30, "cost": 4, "build": "any"}

static func mult_charm() -> Dictionary:
	return {"id": "mult_charm", "name": "Red Lantern", "desc": "+4 mult", "mult_add": 4, "cost": 4, "build": "any"}

static func x_charm() -> Dictionary:
	return {"id": "x_charm", "name": "Dragon Seal", "desc": "x1.5 mult", "xmult": 1.5, "cost": 8, "build": "any"}

static func circle_banner() -> Dictionary:
	return {"id": "circle_banner", "name": "Circle Banner", "desc": "Each scoring Circle tile +2 mult", "tile_suit": 1, "per_tile_mult": 2, "cost": 5, "build": "suit"}

static func bamboo_banner() -> Dictionary:
	return {"id": "bamboo_banner", "name": "Bamboo Banner", "desc": "Each scoring Bamboo tile +2 mult", "tile_suit": 2, "per_tile_mult": 2, "cost": 5, "build": "suit"}

static func pair_charm() -> Dictionary:
	return {"id": "pair_charm", "name": "Twin Charm", "desc": "Pair and Two Pairs: +8 mult", "hands": PAIRS, "mult_add": 8, "cost": 5, "build": "pairs"}

static func run_charm() -> Dictionary:
	return {"id": "run_charm", "name": "Runner's Charm", "desc": "Run hands: +50 chips", "hands": RUNS, "chips_add": 50, "cost": 5, "build": "runs"}

static func triplet_seal() -> Dictionary:
	return {"id": "triplet_seal", "name": "Triplet Seal", "desc": "Triplet, Full House, Kong hands: x2 mult", "hands": TRIPLETS, "xmult": 2.0, "cost": 7, "build": "triplets"}

static func dragon_scroll() -> Dictionary:
	return {"id": "dragon_scroll", "name": "Dragon Scroll", "desc": "Each scoring Dragon tile +25 chips", "dragon_chips": 25, "cost": 4, "build": "dragons"}

static func pure_heart() -> Dictionary:
	return {"id": "pure_heart", "name": "Pure Heart", "desc": "Pure hands (one suit): x1.8 mult", "hands": PURE, "xmult": 1.8, "cost": 6, "build": "suit"}

static func rolling_stone() -> Dictionary:
	return {"id": "rolling_stone", "name": "Rolling Stone", "desc": "+1 mult per table cleared this run", "mult_per_table": 1, "cost": 6, "build": "scaling"}

static func coin_purse() -> Dictionary:
	return {"id": "coin_purse", "name": "Coin Purse", "desc": "+$3 after every table", "money_per_table": 3, "cost": 5, "build": "economy"}


static func catalogue() -> Array:
	return [chip_charm(), mult_charm(), x_charm(), circle_banner(), bamboo_banner(), pair_charm(), run_charm(),
		triplet_seal(), dragon_scroll(), pure_heart(), rolling_stone(), coin_purse()]


static func by_id(id: String) -> Dictionary:
	for c in catalogue():
		if c["id"] == id:
			return c
	return {}
