class_name Deck
extends RefCounted
## 52-card deck with a seeded RNG. Element defaults to the suit index.

const CardScript := preload("res://scripts/core/card.gd")

var rng := RandomNumberGenerator.new()
var draw_pile: Array = []
var discard_pile: Array = []


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	for suit in 4:
		for rank in range(2, 15):
			draw_pile.append(CardScript.new(rank, suit, suit))
	shuffle()


func shuffle() -> void:
	# Fisher-Yates using the seeded RNG so a seed always gives the same game.
	for i in range(draw_pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = draw_pile[i]
		draw_pile[i] = draw_pile[j]
		draw_pile[j] = tmp


## Draws up to n cards. Reshuffles the discard pile in if the draw pile runs out.
func draw(n: int) -> Array:
	var out: Array = []
	for i in n:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			draw_pile = discard_pile
			discard_pile = []
			shuffle()
		out.append(draw_pile.pop_back())
	return out


func discard(cards: Array) -> void:
	discard_pile.append_array(cards)
