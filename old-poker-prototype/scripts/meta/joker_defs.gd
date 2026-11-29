class_name JokerDefs
extends RefCounted
## Starter jokers. Elements: 0 fire, 1 water, 2 earth, 3 air. Hand types: see HandEval.HandType.

const JokerScript := preload("res://scripts/meta/joker.gd")


static func ember_charm():
	return JokerScript.make("Ember Charm", {"element": 0, "bonus_damage": 1})


static func tide_charm():
	return JokerScript.make("Tide Charm", {"element": 1, "bonus_damage": 1})


## Any played hand gets one more scoring card, so one more crystal is hit.
static func wide_net():
	return JokerScript.make("Wide Net", {"extra_scoring": 1})


## Pairs deal +2 damage per scoring card.
static func pair_prodigy():
	return JokerScript.make("Pair Prodigy", {"hand_type": 1, "hand_damage": 2})


static func steam_engine():
	return JokerScript.make("Steam Engine", {"steam_bonus": 1})
