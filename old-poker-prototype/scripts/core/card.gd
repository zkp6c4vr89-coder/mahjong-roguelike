class_name Card
extends RefCounted
## A playing card. Suit and element are separate tags so deck-edit effects can change either.

enum Element { FIRE, WATER, EARTH, AIR }

var rank: int      ## 2..14 (14 = ace)
var suit: int      ## 0..3
var element: int   ## Element value


func _init(p_rank: int, p_suit: int, p_element: int) -> void:
	rank = p_rank
	suit = p_suit
	element = p_element


func _to_string() -> String:
	return "%d/%d/%d" % [rank, suit, element]
