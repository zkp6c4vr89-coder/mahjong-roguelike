extends RefCounted
## A run in the Balatro-style loop: 8 antes x 3 tables (Small 1x, Big 1.5x, Boss 2x of the ante base).
## ONE life. Money, Charms (5 slots), Scroll levels per hand type. Pure data and rules, no UI.

const TableScript := preload("res://scripts/run/table_state.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")
const BossScript := preload("res://scripts/run/ante_boss.gd")

const FortuneScript := preload("res://scripts/run/fortunes.gd")

const MAX_CHARMS := 5
const MAX_FORTUNES := 2
const START_MONEY := 4
const WIN_ANTE := 8
const TABLE_MULT := [1.0, 1.5, 2.0]
const TABLE_NAMES := ["Small Table", "Big Table", "Boss Table"]
const TABLE_PAY := [3, 4, 5]
const INTEREST_PER := 5
const INTEREST_CAP := 5
## Ante base scores, calibrated with tests/ante_sim.gd (greedy bot, REAL random shop, 100 runs). Balatro's own
## numbers (300 .. 50000) were far too steep for this scoring scale: 0 of 100 runs won. Do not retune by feel.
static var ANTE_BASE := [300, 700, 1300, 2200, 3500, 5500, 8500, 12000]

var ante := 1
var table_index := 0          ## 0 small, 1 big, 2 boss
var money := START_MONEY
var charms: Array = []
var levels: Dictionary = {}   ## hand name -> Scroll level
var deck: Array = TableScript.starter_wall()   ## the run's tiles; Fortunes change it for the rest of the run
var alive := true
var tables_won := 0
var plays := {}               ## hand name -> times played (for balance)
var seed_value := 0           ## 0 = fixed boss order (tests); the UI sets a per-run seed
var reel_mods := {}           ## effects from the Spirit Reels, consumed by the next new_table()
var reel_stats := {}          ## outcome name -> times hit (balance sims)
var reel_spent := 0           ## money spent on paid spins
var victory_shown := false
var fortunes: Array = []      ## owned Fortune ids (2 slots)
var retry_used := false       ## one free retry during ante 1 (the run is one life, but the first ante is practice)


const SOFT_FIRST_TABLE := 150   ## the very first table is a practice table

static func target_for(p_ante: int, p_table: int) -> int:
	if p_ante == 1 and p_table == 0:
		return SOFT_FIRST_TABLE
	var base: int = ANTE_BASE[clampi(p_ante, 1, ANTE_BASE.size()) - 1]
	if p_ante > ANTE_BASE.size():   # endless: keep growing
		base = int(ANTE_BASE[ANTE_BASE.size() - 1] * pow(1.6, p_ante - ANTE_BASE.size()))
	return int(round(float(base) * TABLE_MULT[p_table]))


func boss() -> Dictionary:
	return BossScript.for_ante(ante, seed_value)


func target() -> int:
	return target_for(ante, table_index)


func is_boss() -> bool:
	return table_index == 2


static func interest(held: int) -> int:
	return mini(maxi(held, 0) / INTEREST_PER, INTEREST_CAP)


## Cash-out for a won table: base pay + $1 per unused hand + interest on money held before the payout.
static func cash_out(p_table: int, hands_unused: int, held: int) -> Dictionary:
	var base: int = TABLE_PAY[p_table]
	var hands_bonus: int = hands_unused
	var inter: int = interest(held)
	return {"base": base, "hands": hands_bonus, "interest": inter, "total": base + hands_bonus + inter}


func new_table(p_seed: int) -> TableScript:
	# Growing charms are filled in per table: mult_per_table x tables cleared so far.
	var live: Array = charms.duplicate(true)
	for c in live:
		if c.has("mult_per_table"):
			c["mult_add"] = int(c["mult_per_table"]) * tables_won
	var rule: Dictionary = boss() if is_boss() else {}
	# Spirit Reels effects last for this one table: hands/discards deltas add to the boss rule, x2 is a temporary Charm.
	if int(reel_mods.get("hands_delta", 0)) != 0:
		rule["hands_delta"] = int(rule.get("hands_delta", 0)) + int(reel_mods["hands_delta"])
	if int(reel_mods.get("discards_delta", 0)) != 0:
		rule["discards_delta"] = int(rule.get("discards_delta", 0)) + int(reel_mods["discards_delta"])
	if float(reel_mods.get("xmult", 1.0)) > 1.0:
		live.append({"id": "reel_x2", "name": "Spirit Reels", "desc": "x2 mult this table", "xmult": float(reel_mods["xmult"])})
	reel_mods = {}
	return TableScript.new(target(), p_seed, levels, live, deck, rule)


## Call after a table ends. Returns the cash-out dictionary on a win, {} on a loss.
func finish_table(t: TableScript) -> Dictionary:
	if t.phase == TableScript.Phase.WON:
		var co := cash_out(table_index, t.hands_unused, money)
		var charm_money := 0
		for c in charms:
			charm_money += int(c.get("money_per_table", 0))
		co["charms"] = charm_money
		co["total"] = int(co["total"]) + charm_money
		money += int(co["total"])
		tables_won += 1
		for r in t.played:
			plays[r["name"]] = int(plays.get(r["name"], 0)) + 1
		table_index += 1
		if table_index > 2:
			table_index = 0
			ante += 1
		return co
	if ante == 1 and not retry_used:
		retry_used = true      # ONE free retry on any ante-1 table (Small, Big or Boss); the table is replayed
		return {}
	alive = false
	return {}


func won_run() -> bool:
	return alive and ante > WIN_ANTE


func can_add_charm() -> bool:
	return charms.size() < MAX_CHARMS


func add_charm(c: Dictionary) -> bool:
	if not can_add_charm():
		return false
	charms.append(c.duplicate(true))
	return true


func can_add_fortune() -> bool:
	return fortunes.size() < MAX_FORTUNES


## Uses the Fortune at slot index on a tile kind. Changes the run's wall for the rest of the run.
func use_fortune(slot: int, kind: int) -> bool:
	if slot < 0 or slot >= fortunes.size():
		return false
	if not FortuneScript.apply(fortunes[slot], deck, kind):
		return false
	fortunes.remove_at(slot)
	return true


## Moves the Charm at index `from` one place left (-1) or right (+1). Order changes the score (Charms apply left to right).
func move_charm(from: int, dir: int) -> bool:
	var to: int = from + dir
	if from < 0 or from >= charms.size() or to < 0 or to >= charms.size() or absi(dir) != 1:
		return false
	var c = charms[from]
	charms[from] = charms[to]
	charms[to] = c
	return true


func level_up(hand_name: String) -> void:
	levels[hand_name] = int(levels.get(hand_name, 0)) + 1


func to_dict() -> Dictionary:
	return {
		"ante": ante,
		"table_index": table_index,
		"money": money,
		"charms": charms.duplicate(true),
		"levels": levels.duplicate(),
		"deck": deck.duplicate(),
		"alive": alive,
		"tables_won": tables_won,
		"plays": plays.duplicate(),
		"seed_value": seed_value,
		"reel_mods": reel_mods.duplicate(),
		"reel_spent": reel_spent,
		"victory_shown": victory_shown,
		"fortunes": fortunes.duplicate(),
		"retry_used": retry_used
	}


static func from_dict(d: Dictionary) -> RefCounted:
	var r = load("res://scripts/run/ante_run.gd").new()
	r.ante = int(d.get("ante", 1))
	r.table_index = int(d.get("table_index", 0))
	r.money = int(d.get("money", START_MONEY))
	r.charms = d.get("charms", []).duplicate(true)
	r.levels = d.get("levels", {}).duplicate()
	r.deck = d.get("deck", TableScript.starter_wall()).duplicate()
	r.alive = bool(d.get("alive", true))
	r.tables_won = int(d.get("tables_won", 0))
	r.plays = d.get("plays", {}).duplicate()
	r.seed_value = int(d.get("seed_value", 0))
	r.reel_mods = d.get("reel_mods", {}).duplicate()
	r.reel_spent = int(d.get("reel_spent", 0))
	r.victory_shown = bool(d.get("victory_shown", false))
	r.fortunes = d.get("fortunes", []).duplicate()
	r.retry_used = bool(d.get("retry_used", false))
	return r
