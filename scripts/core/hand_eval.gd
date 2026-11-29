extends RefCounted
## Balatro-style hand types for the Mahjong redesign. You play up to 5 tiles; the highest-ranked
## hand type found inside them scores, and ONLY the tiles forming that hand score their chips.
## Ladder order (low to high) is the enum order. Base chips x mult copied from the design doc.

const TileScript := preload("res://scripts/core/tile.gd")

enum T { HIGH_TILE, PAIR, RUN, TWO_PAIRS, SET_EYES, PURE_HAND, TRIPLET, FULL_HOUSE,
		PURE_STRAIGHT, PURE_HOUSE, KONG, FIVE_IDENTICAL }

const NAMES := ["High Tile", "Pair", "Run", "Two Pairs", "Set and Eyes", "Pure Hand", "Triplet",
		"Full House", "Pure Straight", "Pure House", "Kong", "Five Identical"]
const BASE := [[5, 1], [10, 2], [15, 2], [20, 2], [30, 2], [30, 3], [30, 4], [40, 4],
		[50, 5], [60, 6], [60, 7], [120, 12]]
## Per Scroll level: +chips, +mult. Five Identical is not in the design doc: +35/+3 is a guess (Balatro's).
const PER_LEVEL := [[10, 1], [15, 1], [15, 1], [20, 1], [20, 1], [15, 2], [20, 2], [25, 2],
		[30, 3], [30, 3], [30, 3], [35, 3]]
const SECRET := [T.FIVE_IDENTICAL]   ## hidden in the hand list until first played
const MAX_PLAY := 5


static func tile_chips(id: int, rule: Dictionary = {}) -> int:
	if rule.get("dragons_zero", false) and id >= 31:
		return 0
	if rule.has("suit_zero") and id < 27 and TileScript.suit(id) == int(rule["suit_zero"]):
		return 0
	return TileScript.rank(id) if id < 27 else 10   # numbers score their number, honors 10


## Dragons and winds count as one "honor suit" for the Pure hands (as in the design-doc simulation).
static func psuit(id: int) -> int:
	return TileScript.suit(id) if id < 27 else 3


static func _same_suit(tiles: Array) -> bool:
	for t in tiles:
		if psuit(t) != psuit(tiles[0]):
			return false
	return true


static func _is_run(a: int, b: int, c: int) -> bool:
	return a < 27 and a % 9 <= 6 and b == a + 1 and c == a + 2


## Reference implementation: the hand type of EXACTLY these tiles (1 to 5), or -1 if they form none.
## Slow but obviously correct; the fast search in candidates() is tested against it.
static func exact_type(tiles: Array) -> int:
	var n := tiles.size()
	if n == 0 or n > MAX_PLAY:
		return -1
	var s: Array = tiles.duplicate()
	s.sort()
	match n:
		1:
			return T.HIGH_TILE
		2:
			return T.PAIR if s[0] == s[1] else -1
		3:
			if s[0] == s[2]:
				return T.TRIPLET
			return T.RUN if _is_run(s[0], s[1], s[2]) else -1
		4:
			if s[0] == s[3]:
				return T.KONG
			return T.TWO_PAIRS if (s[0] == s[1] and s[2] == s[3]) else -1
		_:
			if s[0] == s[4]:
				return T.FIVE_IDENTICAL
			var same := _same_suit(s)
			if (s[0] == s[2] and s[3] == s[4]) or (s[0] == s[1] and s[2] == s[4]):
				return T.PURE_HOUSE if same else T.FULL_HOUSE
			if same and s[0] < 27 and s[1] == s[0] + 1 and s[2] == s[0] + 2 and s[3] == s[0] + 3 and s[4] == s[0] + 4 and s[0] % 9 <= 4:
				return T.PURE_STRAIGHT
			for i in 3:
				for j in range(i + 1, 4):
					for k in range(j + 1, 5):
						if _is_run(s[i], s[j], s[k]):
							var rest: Array = []
							for x in 5:
								if x != i and x != j and x != k:
									rest.append(s[x])
							if rest[0] == rest[1]:
								return T.PURE_HAND if same else T.SET_EYES
			return -1


static func _offer(best: Dictionary, type: int, tiles: Array, rule: Dictionary = {}) -> void:
	var chips := 0
	for t in tiles:
		chips += tile_chips(t, rule)
	if not best.has(type):
		best[type] = {"tiles": tiles, "chips": chips, "all": [tiles]}
		return
	best[type]["all"].append(tiles)   # keep EVERY example: Charms can make a lower-chip one score more
	if chips > best[type]["chips"]:
		best[type]["tiles"] = tiles
		best[type]["chips"] = chips


## Every hand type available inside `tiles` (any number of tiles), found from tile counts.
## Returns {type: {"tiles": [...], "chips": tile chips}}, keeping the highest-chip example per type.
static func candidates(tiles: Array, rule: Dictionary = {}) -> Dictionary:
	var counts := {}
	for t in tiles:
		counts[t] = int(counts.get(t, 0)) + 1
	var kinds: Array = counts.keys()
	kinds.sort()
	var best := {}
	for k in kinds:
		var c: int = counts[k]
		_offer(best, T.HIGH_TILE, [k], rule)
		if c >= 2:
			_offer(best, T.PAIR, [k, k], rule)
		if c >= 3:
			_offer(best, T.TRIPLET, [k, k, k], rule)
		if c >= 4:
			_offer(best, T.KONG, [k, k, k, k], rule)
		if c >= 5:
			_offer(best, T.FIVE_IDENTICAL, [k, k, k, k, k], rule)
	for i in kinds.size():
		var a: int = kinds[i]
		if counts[a] >= 2:
			for j in range(i + 1, kinds.size()):
				if counts[kinds[j]] >= 2:
					_offer(best, T.TWO_PAIRS, [a, a, kinds[j], kinds[j]], rule)
		if counts[a] >= 3:
			for b in kinds:
				if b != a and counts[b] >= 2:
					var five: Array = [a, a, a, b, b]
					_offer(best, T.PURE_HOUSE if _same_suit(five) else T.FULL_HOUSE, five, rule)
	for k in kinds:
		if k < 27 and k % 9 <= 6 and counts.has(k + 1) and counts.has(k + 2):
			var run: Array = [k, k + 1, k + 2]
			_offer(best, T.RUN, run, rule)
			for b in kinds:
				var used := 1 if (b >= k and b <= k + 2) else 0
				if int(counts[b]) - used >= 2:
					var five2: Array = [k, k + 1, k + 2, b, b]
					_offer(best, T.PURE_HAND if _same_suit(five2) else T.SET_EYES, five2, rule)
		if k < 27 and k % 9 <= 4 and counts.has(k + 1) and counts.has(k + 2) and counts.has(k + 3) and counts.has(k + 4):
			_offer(best, T.PURE_STRAIGHT, [k, k + 1, k + 2, k + 3, k + 4], rule)
	return best


## Scores the tiles you played (up to 5). `levels` maps hand name -> Scroll level.
## Returns {} for an empty play. Result: type, name, level, chips, mult, total, tiles (the scoring
## tiles), and steps (a base step then one chips step per scoring tile) for the scoring sequence.
static func evaluate(played: Array, levels: Dictionary = {}, charms: Array = [], rule: Dictionary = {}) -> Dictionary:
	if played.is_empty() or played.size() > MAX_PLAY:
		return {}
	var cands := candidates(played, rule)
	var banned: Array = rule.get("banned_hands", [])
	var type := T.HIGH_TILE
	for t in cands:
		if not banned.has(NAMES[int(t)]):
			type = maxi(type, int(t))   # a banned hand type is skipped: the best ALLOWED hand in your tiles scores
	return _best_example(type, cands[type], levels, charms, rule)


static func score_play(type: int, scoring: Array, levels: Dictionary = {}, charms: Array = [], rule: Dictionary = {}) -> Dictionary:
	var lv: int = int(levels.get(NAMES[type], 0))
	var base_chips: int = BASE[type][0] + PER_LEVEL[type][0] * lv
	var base_mult: int = BASE[type][1] + PER_LEVEL[type][1] * lv
	var chips := base_chips
	var mult := float(base_mult)
	var steps: Array = [{"kind": "base", "label": NAMES[type] + ("  Lv %d" % lv if lv > 0 else ""),
			"chips": base_chips, "mult": base_mult}]
	for t in scoring:
		var c := tile_chips(t, rule)
		chips += c
		steps.append({"kind": "chips", "label": TileScript.tile_name(t), "chips": c, "tiles": [t]})
	# Boss rule: banned hands score nothing.
	if rule.get("banned_hands", []).has(NAMES[type]):
		steps.append({"kind": "banned", "label": "%s scores 0 here" % NAMES[type]})
		return {"type": type, "name": NAMES[type], "level": lv, "chips": chips, "mult": 0.0,
				"total": 0, "tiles": scoring.duplicate(), "steps": steps, "banned": true}
	# Charms, left to right: order matters (an x mult after a +mult is worth more).
	for ch in charms:
		var only: Array = ch.get("hands", [])
		if not only.is_empty() and not only.has(NAMES[type]):
			continue
		# Per scoring tile effects (only the tiles that form the hand count).
		if ch.has("tile_suit"):
			var n := 0
			for t in scoring:
				if t < 27 and psuit(t) == int(ch["tile_suit"]):
					n += 1
			if n > 0 and int(ch.get("per_tile_mult", 0)) != 0:
				mult += float(int(ch["per_tile_mult"]) * n)
				steps.append({"kind": "charm_mult", "label": "%s (%d tiles)" % [ch["name"], n], "mult": float(int(ch["per_tile_mult"]) * n)})
			if n > 0 and int(ch.get("per_tile_chips", 0)) != 0:
				chips += int(ch["per_tile_chips"]) * n
				steps.append({"kind": "charm_chips", "label": "%s (%d tiles)" % [ch["name"], n], "chips": int(ch["per_tile_chips"]) * n})
		if int(ch.get("dragon_chips", 0)) != 0:
			var d := 0
			for t in scoring:
				if t >= 31:
					d += 1
			if d > 0:
				chips += int(ch["dragon_chips"]) * d
				steps.append({"kind": "charm_chips", "label": "%s (%d dragons)" % [ch["name"], d], "chips": int(ch["dragon_chips"]) * d})
		if int(ch.get("chips_add", 0)) != 0:
			chips += int(ch["chips_add"])
			steps.append({"kind": "charm_chips", "label": ch["name"], "chips": int(ch["chips_add"])})
		if int(ch.get("mult_add", 0)) != 0:
			mult += float(ch["mult_add"])
			steps.append({"kind": "charm_mult", "label": ch["name"], "mult": float(ch["mult_add"])})
		if float(ch.get("xmult", 1.0)) != 1.0:
			mult *= float(ch["xmult"])
			steps.append({"kind": "charm_xmult", "label": ch["name"], "xmult": float(ch["xmult"])})
	return {"type": type, "name": NAMES[type], "level": lv, "chips": chips, "mult": mult,
			"total": int(round(float(chips) * mult)), "tiles": scoring.duplicate(), "steps": steps}


## Of all the example tile sets of one hand type, the one that scores most with these Charms and this rule.
static func _best_example(type: int, entry: Dictionary, levels: Dictionary, charms: Array, rule: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for ex in entry["all"]:
		var r := score_play(type, ex, levels, charms, rule)
		if best.is_empty() or r["total"] > best["total"]:
			best = r
	return best


## Best play inside a whole hand by total score (what a bot would pick). Returns the evaluate()-style result.
static func best_play(hand: Array, levels: Dictionary = {}, charms: Array = [], rule: Dictionary = {}) -> Dictionary:
	var cands := candidates(hand, rule)
	var banned: Array = rule.get("banned_hands", [])
	var best: Dictionary = {}
	for t in cands:
		if banned.has(NAMES[int(t)]):
			continue
		var r := _best_example(int(t), cands[t], levels, charms, rule)
		if best.is_empty() or r["total"] > best["total"]:
			best = r
	return best
