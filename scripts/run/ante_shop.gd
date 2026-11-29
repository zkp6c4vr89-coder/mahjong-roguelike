extends RefCounted
## Shop after each table: 2 Charms, 2 Scrolls (one hand type each), 1 Fortune and 2 booster packs, seeded.
## Reroll costs $3, +$1 each time, and replaces only the items (the packs stay). Talismans are not built.

const HandScript := preload("res://scripts/core/hand_eval.gd")
const CharmScript := preload("res://scripts/core/hand_eval_charms.gd")
const FortuneScript := preload("res://scripts/run/fortunes.gd")

const SCROLL_COST := 4
const REROLL_BASE := 3

var run
var seed_value: int
var charms: Array = []    ## Dictionaries from CharmScript
var scrolls: Array = []   ## hand names
## Booster packs: 2 per shop. Opening one shows 3 choices; you take 1 (or skip). Cost $4.
const PACK_COST := 4
const PACK_KINDS := ["scroll", "charm", "fortune"]
var packs: Array = []         ## [{"kind": "scroll"|"charm"|"fortune"}]
var open_pack_kind := ""      ## kind of the pack being opened, "" if none
var open_choices: Array = []  ## what the open pack offers (hand names, charm dicts or fortune dicts)
var fortune := {}          ## one Fortune for sale (a Dictionary from fortunes.gd) or {}
var rerolls := 0


func _init(p_run, p_seed: int) -> void:
	run = p_run
	seed_value = p_seed
	_roll()


func reroll_price() -> int:
	return REROLL_BASE + rerolls


## keep_packs: a reroll replaces the item offers only (Charms, Scrolls, Fortune), never the booster packs.
func _roll(keep_packs: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 131 + rerolls * 17
	var pool: Array = []
	for c in CharmScript.catalogue():
		var owned := false
		for o in run.charms:
			if o["id"] == c["id"]:
				owned = true
		if not owned:
			pool.append(c)
	charms.clear()
	while charms.size() < 2 and not pool.is_empty():
		charms.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	var hands: Array = range(0, HandScript.NAMES.size() - 1)   # not the secret Five Identical
	fortune = FortuneScript.CATALOGUE[rng.randi_range(0, FortuneScript.CATALOGUE.size() - 1)].duplicate(true)
	if not keep_packs:
		packs.clear()
		var kinds: Array = PACK_KINDS.duplicate()
		for n in 2:
			packs.append({"kind": kinds.pop_at(rng.randi_range(0, kinds.size() - 1))})
	scrolls.clear()
	while scrolls.size() < 2:
		scrolls.append(HandScript.NAMES[hands.pop_at(rng.randi_range(0, hands.size() - 1))])


func reroll() -> bool:
	if run.money < reroll_price():
		return false
	run.money -= reroll_price()
	rerolls += 1
	_roll(true)
	return true


func owns_charm(id: String) -> bool:
	for o in run.charms:
		if o["id"] == id:
			return true
	return false


func buy_charm(i: int) -> bool:
	if i < 0 or i >= charms.size() or not run.can_add_charm() or run.money < int(charms[i]["cost"]):
		return false
	if owns_charm(charms[i]["id"]):
		charms.remove_at(i)   # taken from a pack since the shop was rolled: it is no longer for sale
		return false
	run.money -= int(charms[i]["cost"])
	run.add_charm(charms[i])
	charms.remove_at(i)
	return true


## Buys pack i and opens it: the 3 choices are rolled now (seeded), so rerolling the shop cannot change them.
func buy_pack(i: int) -> bool:
	if open_pack_kind != "" or i < 0 or i >= packs.size() or run.money < PACK_COST:
		return false
	var kind: String = packs[i]["kind"]
	# Never sell a pack whose every pick would be impossible to take.
	if (kind == "charm" and not run.can_add_charm()) or (kind == "fortune" and not run.can_add_fortune()):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 977 + i * 31 + rerolls * 7 + run.tables_won
	var picks: Array = []
	if kind == "scroll":
		var hands: Array = range(0, HandScript.NAMES.size() - 1)
		while picks.size() < 3:
			picks.append(HandScript.NAMES[hands.pop_at(rng.randi_range(0, hands.size() - 1))])
	elif kind == "charm":
		var pool: Array = []
		for c in CharmScript.catalogue():
			var owned := false
			for o in run.charms:
				if o["id"] == c["id"]:
					owned = true
			if not owned:
				pool.append(c)
		while picks.size() < 3 and not pool.is_empty():
			picks.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	else:
		var pool2: Array = FortuneScript.CATALOGUE.duplicate(true)
		while picks.size() < 3:
			picks.append(pool2.pop_at(rng.randi_range(0, pool2.size() - 1)))
	if picks.is_empty():
		return false
	run.money -= PACK_COST
	packs.remove_at(i)
	open_pack_kind = kind
	open_choices = picks
	return true


## Takes choice j from the open pack (free). Returns false if it cannot be taken (e.g. no slot): the pack stays open.
func take_pack_choice(j: int) -> bool:
	if open_pack_kind == "" or j < 0 or j >= open_choices.size():
		return false
	var pick = open_choices[j]
	match open_pack_kind:
		"scroll":
			run.level_up(pick)
		"charm":
			if not run.can_add_charm() or owns_charm(pick["id"]):
				return false
			run.add_charm(pick)
			for i in range(charms.size() - 1, -1, -1):
				if charms[i]["id"] == pick["id"]:
					charms.remove_at(i)   # it is no longer for sale in this shop
		"fortune":
			if not run.can_add_fortune():
				return false
			run.fortunes.append(pick["id"])
	open_pack_kind = ""
	open_choices = []
	return true


func skip_pack() -> void:
	open_pack_kind = ""
	open_choices = []


func buy_fortune() -> bool:
	if fortune.is_empty() or not run.can_add_fortune() or run.money < int(fortune["cost"]):
		return false
	run.money -= int(fortune["cost"])
	run.fortunes.append(fortune["id"])
	fortune = {}
	return true


func buy_scroll(i: int) -> bool:
	if i < 0 or i >= scrolls.size() or run.money < SCROLL_COST:
		return false
	run.money -= SCROLL_COST
	run.level_up(scrolls[i])
	scrolls.remove_at(i)
	return true


func sell_charm(i: int) -> bool:
	if i < 0 or i >= run.charms.size():
		return false
	run.money += int(run.charms[i].get("cost", 0)) / 2
	run.charms.remove_at(i)
	return true
