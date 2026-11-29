extends RefCounted
## Tile helpers. A tile is an int id 0..33:
##   0-8 characters 1-9, 9-17 circles 1-9, 18-26 bamboo 1-9, 27-30 winds E S W N, 31-33 dragons R G W.
## Suit: 0 characters, 1 circles, 2 bamboo, 3 winds, 4 dragons.

const KINDS := 34
const COPIES := 4
const SUIT_NAMES := ["Char", "Circle", "Bamboo", "Wind", "Dragon"]
const WIND_NAMES := ["East", "South", "West", "North"]
const DRAGON_NAMES := ["Red", "Green", "White"]


static func suit(id: int) -> int:
	if id < 27:
		return id / 9
	return 3 if id < 31 else 4


## Rank 1-9 for number suits, 1-4 for winds, 1-3 for dragons.
static func rank(id: int) -> int:
	if id < 27:
		return id % 9 + 1
	if id < 31:
		return id - 27 + 1
	return id - 31 + 1


static func is_number(id: int) -> bool:
	return id < 27


static func is_honor(id: int) -> bool:
	return id >= 27


static func is_wind(id: int) -> bool:
	return id >= 27 and id < 31


static func is_dragon(id: int) -> bool:
	return id >= 31


static func tile_name(id: int) -> String:
	if id < 27:
		return "%d %s" % [rank(id), SUIT_NAMES[suit(id)]]
	if id < 31:
		return WIND_NAMES[id - 27]
	return DRAGON_NAMES[id - 31] + " Dragon"
