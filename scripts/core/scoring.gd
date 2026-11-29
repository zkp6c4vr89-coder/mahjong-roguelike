extends RefCounted
## Chips x mult scoring. best() tries every way to split the tiles into runs, triplets and
## at most one pair, and returns the highest-scoring split (leftover tiles score nothing).
## Modifiers and Karma conditions are plain Dictionaries (see modifiers.gd, karma.gd).

const TileScript := preload("res://scripts/core/tile.gd")

const RUN_CHIPS := 10
const TRIPLET_CHIPS := 16
const HONOR_TRIPLET_CHIPS := 20
const PAIR_CHIPS := 6
const COMPLETE_CHIPS := 30
const MAX_MELDS := 4

## Pattern mult values.
const MULT_RUN_MASTER := 2     ## 3+ runs
const MULT_TRIPLET_TRIO := 2   ## 3+ triplets
const MULT_ALL_RUNS := 3       ## complete hand, 4 runs (adds to Run Master)
const MULT_ALL_TRIPLETS := 3   ## complete hand, 4 triplets (adds to Triplet Trio)
const MULT_DRAGON_SET := 2     ## per dragon triplet
const MULT_WIND_SET := 1       ## per wind triplet
const MULT_PURE_SUIT := 3      ## 3+ melds, all in one number suit, no honors
const MULT_HALF_FLUSH := 2     ## 3+ melds, one number suit plus honor melds
const MULT_COMPLETE := 1
const MULT_SEVEN_PAIRS := 3    ## 7 different pairs in a 14-tile hand (alternative to 4 sets + pair)
const LEVEL_CHIPS := 8         ## each pattern level: +1 mult and +8 chips whenever the pattern scores
## Pattern groups that can be levelled (see run_state.pattern_levels). Pure Suit and Half Flush share "Flush".
const LEVEL_GROUP := {"Run Master": "Run Master", "Triplet Trio": "Triplet Trio", "Dragon Set": "Dragon Set",
	"Pure Suit": "Flush", "Half Flush": "Flush", "Seven Pairs": "Seven Pairs"}


static func best(tiles: Array, mods: Array = [], karma: Dictionary = {}) -> Dictionary:
	var counts: Array = []
	counts.resize(TileScript.KINDS)
	counts.fill(0)
	for t in tiles:
		counts[t] += 1
	var state := {"best": _score_melds([], -1, false, mods, karma, []), "total": -1}
	_search(counts, 0, [], -1, [], tiles.size(), mods, karma, state)
	var sp := _seven_pairs(counts, tiles.size(), mods, karma)
	if not sp.is_empty() and sp["total"] > state["best"]["total"]:
		return sp
	return state["best"]


## melds: Array of [kind, start_tile] where kind 0 = run, 1 = triplet.
static func _search(counts: Array, i: int, melds: Array, pair: int, extra: Array, n_tiles: int,
		mods: Array, karma: Dictionary, state: Dictionary) -> void:
	while i < TileScript.KINDS and counts[i] == 0:
		i += 1
	if i >= TileScript.KINDS:
		# Complete = 4 sets and a pair; spare tiles beyond those 14 are ignored (a 16-tile hand can complete).
		var complete := melds.size() == MAX_MELDS and pair >= 0 and n_tiles >= 14
		var res := _score_melds(melds, pair, complete, mods, karma, extra)
		if res["total"] > state["total"]:
			state["total"] = res["total"]
			state["best"] = res
		return
	var c: int = counts[i]
	for t in range(c / 3 + 1):
		var after_t := c - 3 * t
		var run_max := 0
		if i < 27 and i % 9 <= 6:
			run_max = mini(after_t, mini(counts[i + 1], counts[i + 2]))
		for r in range(run_max + 1):
			if melds.size() + t + r > MAX_MELDS:
				continue
			var after_r := after_t - r
			var pair_options := 2 if (pair < 0 and after_r >= 2) else 1
			for p in range(pair_options):
				# Leftover copies of this tile (not in a meld, not the main pair) form extra pairs.
				var leftover: int = after_r - (2 if p == 1 else 0)
				var next_extra := extra.duplicate()
				for k in range(leftover / 2):
					next_extra.append(i)
				var next_counts := counts.duplicate()
				next_counts[i] = 0  # leftover copies of i cannot be used by later melds
				if r > 0:
					next_counts[i + 1] -= r
					next_counts[i + 2] -= r
				var next_melds := melds.duplicate()
				for k in t:
					next_melds.append([1, i])
				for k in r:
					next_melds.append([0, i])
				_search(next_counts, i + 1, next_melds, i if p == 1 else pair, next_extra,
						n_tiles, mods, karma, state)


## Seven Pairs: exactly 14 tiles forming 7 different pairs. Returns {} if the hand is not one.
static func _seven_pairs(counts: Array, n_tiles: int, mods: Array, karma: Dictionary) -> Dictionary:
	if n_tiles < 14:
		return {}
	# Seven different kinds held at least twice; spare tiles are ignored. Honors go last when they score 0.
	var pairs: Array = []
	var honors: Array = []
	for k in TileScript.KINDS:
		if counts[k] >= 2:
			if TileScript.is_honor(k) and karma.get("honor_zero", false):
				honors.append(k)
			else:
				pairs.append(k)
	pairs.append_array(honors)
	if pairs.size() < 7:
		return {}
	pairs = pairs.slice(0, 7)
	var res := _score_melds([], pairs[0], false, mods, karma, pairs.slice(1))
	var chips: int = res["chips"] + COMPLETE_CHIPS
	var mult: int = res["mult"] + MULT_COMPLETE + MULT_SEVEN_PAIRS
	var sp_steps: Array = res["steps"].duplicate()
	sp_steps.append({"kind": "chips", "label": "Complete Hand", "chips": COMPLETE_CHIPS, "tiles": []})
	sp_steps.append({"kind": "mult", "label": "Seven Pairs", "mult": MULT_SEVEN_PAIRS, "source": "pattern"})
	sp_steps.append({"kind": "mult", "label": "Complete Hand", "mult": MULT_COMPLETE, "source": "pattern"})
	var patterns: Array = res["patterns"].duplicate()
	patterns.append({"name": "Seven Pairs", "mult": MULT_SEVEN_PAIRS})
	patterns.append({"name": "Complete Hand", "mult": MULT_COMPLETE})
	for mod in mods:
		mult += int(mod.get("seven_pairs_mult", 0))
		if int(mod.get("seven_pairs_mult", 0)) != 0:
			sp_steps.append({"kind": "mult", "label": mod.get("name", "Modifier"), "mult": int(mod.get("seven_pairs_mult", 0)), "source": "mod"})
	var lv := _group_level("Seven Pairs", mods)
	chips += LEVEL_CHIPS * lv
	mult += lv
	if lv > 0:
		sp_steps.append({"kind": "chips", "label": "Seven Pairs Lv %d" % lv, "chips": LEVEL_CHIPS * lv, "tiles": []})
		sp_steps.append({"kind": "mult", "label": "Seven Pairs Lv %d" % lv, "mult": lv, "source": "pattern"})
	return {"chips": chips, "mult": mult, "total": chips * mult, "melds": [], "pair": pairs[0],
			"extra_pairs": pairs.slice(1), "patterns": patterns, "complete": true, "seven_pairs": true, "steps": sp_steps}


## Sum of levels for a pattern group over all mods that carry a "pattern_levels" dictionary.
static func _group_level(group: String, mods: Array) -> int:
	var lv := 0
	for mod in mods:
		lv += int(mod.get("pattern_levels", {}).get(group, 0))
	return lv


static func _meld_suit(meld: Array) -> int:
	return TileScript.suit(meld[1])


static func _score_melds(melds: Array, pair: int, complete: bool, mods: Array,
		karma: Dictionary, extra_pairs: Array = []) -> Dictionary:
	var chips := 0
	var mult := 1
	var patterns: Array = []
	var runs := 0
	var triplets := 0
	var honor_melds := 0
	var number_suits := {}  # suits of number melds (and the pair if a number tile)
	var dragon_triplets := 0
	var wind_triplets := 0
	var honor_zero: bool = karma.get("honor_zero", false)
	# steps: what the total is made of, in display order. Sum of "chips" = chips, 1 + sum of "mult" = mult.
	var steps: Array = []
	var mod_steps: Array = []

	for m in melds:
		var start: int = m[1]
		var is_run: bool = m[0] == 0
		var honor := TileScript.is_honor(start)
		var c := 0
		if is_run:
			runs += 1
			c = RUN_CHIPS
			for mod in mods:
				c += mod.get("run_chips", 0)
		else:
			triplets += 1
			c = HONOR_TRIPLET_CHIPS if honor else TRIPLET_CHIPS
			for mod in mods:
				c += mod.get("triplet_chips", 0)
		if honor:
			honor_melds += 1
			for mod in mods:
				c += mod.get("honor_chips", 0)
			if TileScript.is_dragon(start):
				dragon_triplets += 1
				c = c * karma.get("dragon_chip_mult", 1)
			else:
				wind_triplets += 1
			if honor_zero:
				c = 0
		else:
			number_suits[_meld_suit(m)] = true
		chips += c
		var tiles_of: Array = [start, start + 1, start + 2] if is_run else [start, start, start]
		steps.append({"kind": "chips", "label": "Run" if is_run else "Triplet", "chips": c, "tiles": tiles_of})
		for mod in mods:
			if mod.get("suit_mult_suit", -1) == _meld_suit(m):
				mult += mod.get("suit_mult", 0)
				mod_steps.append({"kind": "mult", "label": mod.get("name", "Modifier"), "mult": int(mod.get("suit_mult", 0)), "source": "mod"})
		if karma.get("suit_mult_suit", -1) == _meld_suit(m):
			mult += karma.get("suit_mult", 0)
			mod_steps.append({"kind": "mult", "label": karma.get("name", "Karma"), "mult": int(karma.get("suit_mult", 0)), "source": "karma"})

	if pair >= 0:
		var pc := PAIR_CHIPS
		for mod in mods:
			pc += mod.get("pair_chips", 0)
		if TileScript.is_honor(pair) and honor_zero:
			pc = 0
		chips += pc
		steps.append({"kind": "chips", "label": "Pair", "chips": pc, "tiles": [pair, pair]})
		if not TileScript.is_honor(pair):
			number_suits[TileScript.suit(pair)] = true

	# Every other pair also scores pair chips (it does not count toward a complete hand or patterns).
	for ep in extra_pairs:
		var ec := PAIR_CHIPS
		for mod in mods:
			ec += mod.get("pair_chips", 0)
		if TileScript.is_honor(ep) and honor_zero:
			ec = 0
		chips += ec
		steps.append({"kind": "chips", "label": "Pair", "chips": ec, "tiles": [ep, ep]})

	var meld_count := melds.size()
	var pat_steps_from := steps.size()
	if runs >= 3:
		mult += MULT_RUN_MASTER
		patterns.append({"name": "Run Master", "mult": MULT_RUN_MASTER})
	if triplets >= 3:
		mult += MULT_TRIPLET_TRIO
		patterns.append({"name": "Triplet Trio", "mult": MULT_TRIPLET_TRIO})
	if complete and runs == MAX_MELDS:
		mult += MULT_ALL_RUNS
		patterns.append({"name": "All Runs", "mult": MULT_ALL_RUNS})
	if complete and triplets == MAX_MELDS:
		mult += MULT_ALL_TRIPLETS
		patterns.append({"name": "All Triplets", "mult": MULT_ALL_TRIPLETS})
	if dragon_triplets > 0:
		mult += MULT_DRAGON_SET * dragon_triplets
		patterns.append({"name": "Dragon Set", "mult": MULT_DRAGON_SET * dragon_triplets})
	if wind_triplets > 0:
		mult += MULT_WIND_SET * wind_triplets
		patterns.append({"name": "Wind Set", "mult": MULT_WIND_SET * wind_triplets})
	if meld_count >= 3 and number_suits.size() == 1:
		if honor_melds == 0 and (pair < 0 or not TileScript.is_honor(pair)):
			mult += MULT_PURE_SUIT
			patterns.append({"name": "Pure Suit", "mult": MULT_PURE_SUIT})
		elif honor_melds > 0:
			mult += MULT_HALF_FLUSH
			patterns.append({"name": "Half Flush", "mult": MULT_HALF_FLUSH})
	if complete:
		chips += COMPLETE_CHIPS
		var cm := MULT_COMPLETE + (2 if honor_zero else 0)
		mult += cm
		patterns.append({"name": "Complete Hand", "mult": cm})
		steps.append({"kind": "chips", "label": "Complete Hand", "chips": COMPLETE_CHIPS, "tiles": []})

	for pat in patterns:
		steps.append({"kind": "mult", "label": pat["name"], "mult": int(pat["mult"]), "source": "pattern"})
		var grp: String = LEVEL_GROUP.get(pat["name"], "")
		if grp != "":
			var lv := _group_level(grp, mods)
			chips += LEVEL_CHIPS * lv
			mult += lv
			if lv > 0:
				steps.append({"kind": "chips", "label": "%s Lv %d" % [pat["name"], lv], "chips": LEVEL_CHIPS * lv, "tiles": []})
				steps.append({"kind": "mult", "label": "%s Lv %d" % [pat["name"], lv], "mult": lv, "source": "pattern"})
	steps.append_array(mod_steps)

	for mod in mods:
		mult += mod.get("mult_add", 0)
		if int(mod.get("mult_add", 0)) != 0:
			steps.append({"kind": "mult", "label": mod.get("name", "Modifier"), "mult": int(mod.get("mult_add", 0)), "source": "mod"})
	mult += karma.get("mult_add", 0)
	if int(karma.get("mult_add", 0)) != 0:
		steps.append({"kind": "mult", "label": karma.get("name", "Karma"), "mult": int(karma.get("mult_add", 0)), "source": "karma"})

	return {"chips": chips, "mult": mult, "total": chips * mult, "melds": melds,
			"pair": pair, "extra_pairs": extra_pairs, "patterns": patterns, "complete": complete, "steps": steps}
