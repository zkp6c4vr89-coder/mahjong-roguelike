class_name Joker
extends RefCounted
## A joker modifies how a played hand hits the board. Data only; Board applies it.
## -1 means "any" for element and hand_type.

var joker_name := ""
var element := -1        ## cards of this element get bonus_damage (-1 = every card)
var bonus_damage := 0    ## extra damage per matching scoring card
var hand_type := -1      ## hand type that triggers hand_damage / extra_scoring (-1 = any)
var hand_damage := 0     ## extra damage per scoring card when the hand type matches
var extra_scoring := 0   ## this many non-scoring played cards also score (hit a crystal)
var steam_bonus := 0     ## extra damage dealt by the Steam splash


static func make(p_name: String, props: Dictionary):
	var j = (load("res://scripts/meta/joker.gd") as GDScript).new()
	j.joker_name = p_name
	for key in props:
		j.set(key, props[key])
	return j
