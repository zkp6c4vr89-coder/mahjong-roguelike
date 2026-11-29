extends RefCounted
## Fortunes (Balatro's tarot cards): change the tiles in your run's wall for the rest of the run.
## Each Fortune needs a target tile KIND (picked in the UI) and, for change-suit, a suit.
## All functions mutate the deck Array (the run's persistent wall) and return true if it did something.

const TileScript := preload("res://scripts/core/tile.gd")

const CATALOGUE := [
	{"id": "swap_suit", "name": "Change Suit", "desc": "All copies of a tile switch to the other suit.", "cost": 4},
	{"id": "raise", "name": "Raise", "desc": "All copies of a number tile go up by one.", "cost": 4},
	{"id": "copy", "name": "Duplicate", "desc": "Add one more copy of a tile (max 6).", "cost": 6},
	{"id": "destroy", "name": "Destroy", "desc": "Remove one copy of a tile from your wall.", "cost": 4},
]
const MIN_WALL := 40
const MAX_COPIES := 6    ## Duplicate stops here
const MAX_MERGED := 8    ## Raise / Change Suit may merge two kinds, but never past this (two starter kinds = 8)


static func by_id(id: String) -> Dictionary:
	for f in CATALOGUE:
		if f["id"] == id:
			return f.duplicate(true)
	return {}


## Is this Fortune usable on this tile kind right now?
static func can_use(id: String, deck: Array, kind: int) -> bool:
	if not deck.has(kind):
		return false
	match id:
		"swap_suit":
			if kind >= 27 or kind < 9:
				return false   # Circles <-> Bamboo only on the starter wall
			return deck.count(kind) + deck.count(kind + 9 if kind < 18 else kind - 9) <= MAX_MERGED
		"raise":
			if kind < 9 or kind >= 27 or kind % 9 == 8:
				return false
			return deck.count(kind) + deck.count(kind + 1) <= MAX_MERGED
		"copy":
			return deck.count(kind) < MAX_COPIES
		"destroy":
			return deck.size() > MIN_WALL
	return false


static func apply(id: String, deck: Array, kind: int) -> bool:
	if not can_use(id, deck, kind):
		return false
	match id:
		"swap_suit":
			var target: int = kind + 9 if kind < 18 else kind - 9
			for i in deck.size():
				if deck[i] == kind:
					deck[i] = target
			return true
		"raise":
			for i in deck.size():
				if deck[i] == kind:
					deck[i] = kind + 1
			return true
		"copy":
			deck.append(kind)
			return true
		"destroy":
			deck.remove_at(deck.find(kind))
			return true
	return false
