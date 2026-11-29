extends RefCounted
## One run: level number, lives, coins, owned modifiers, pattern levels. Pure data + economy rules.

const MAX_MODS := 5
const START_COINS := 4
const START_LIVES := 3
const WIN_LEVEL := 12
const INTEREST_PER := 5
const INTEREST_CAP := 3

var level := 1
var lives := START_LIVES
var coins := START_COINS
var mods: Array = []
var pattern_levels: Dictionary = {}
var removed_kinds: Array = []


## Win payout: 3 base + 2 per attempt still unused + Karma bonus.
static func payout(attempts_left: int, karma_bonus: int) -> int:
	return 3 + 2 * attempts_left + karma_bonus


## Interest on banked coins: +1 per 5, capped at +3.
static func interest(banked: int) -> int:
	return mini(maxi(banked, 0) / INTEREST_PER, INTEREST_CAP)


func can_add_mod() -> bool:
	return mods.size() < MAX_MODS


func add_mod(m: Dictionary) -> bool:
	if not can_add_mod():
		return false
	mods.append(m.duplicate(true))
	return true


static func sell_price(m: Dictionary) -> int:
	return int(m.get("cost", 0)) / 2


## Pays the level reward plus interest on what was banked before it. Returns total gained.
func collect_win(attempts_left: int, karma_bonus: int) -> int:
	var gain := interest(coins) + payout(attempts_left, karma_bonus)
	coins += gain
	return gain


## Mods as the scorer should see them: owned mods plus a carrier for the levelled patterns.
func effective_mods() -> Array:
	var out: Array = mods.duplicate(true)
	if not pattern_levels.is_empty():
		out.append({"pattern_levels": pattern_levels.duplicate()})
	return out


const LEVELLABLE := ["Run Master", "Triplet Trio", "Dragon Set", "Flush", "Seven Pairs"]
const SCROLL_COST := 3


func level_up(group: String) -> bool:
	if not LEVELLABLE.has(group) or coins < SCROLL_COST:
		return false
	coins -= SCROLL_COST
	pattern_levels[group] = int(pattern_levels.get(group, 0)) + 1
	return true
