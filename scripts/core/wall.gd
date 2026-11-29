extends RefCounted
## The wall: 136 tiles (4 of each of 34 kinds), shuffled with a seeded RNG.

const TileScript := preload("res://scripts/core/tile.gd")

var rng := RandomNumberGenerator.new()
var tiles: Array = []


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	for kind in TileScript.KINDS:
		for c in TileScript.COPIES:
			tiles.append(kind)
	for i in range(tiles.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = tiles[i]
		tiles[i] = tiles[j]
		tiles[j] = tmp


func remaining() -> int:
	return tiles.size()


## Draws up to n tiles (fewer if the wall runs out).
func draw(n: int) -> Array:
	var out: Array = []
	for i in n:
		if tiles.is_empty():
			break
		out.append(tiles.pop_back())
	return out
