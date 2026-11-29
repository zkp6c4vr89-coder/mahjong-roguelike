extends SceneTree
## Full-run balance sim: godot --headless -s tests/run_sim.gd
## Policies: "none" (never shop), "random" (buys random affordable mod), "best" (buys the priciest affordable).

const BotScript := preload("res://tests/bot.gd")
const LevelScript := preload("res://scripts/run/level_state.gd")
const KarmaScript := preload("res://scripts/run/karma.gd")
const ModScript := preload("res://scripts/run/modifiers.gd")
const RunScript := preload("res://scripts/run/run_state.gd")
const ShopScript := preload("res://scripts/run/shop.gd")
const BossScript := preload("res://scripts/run/boss.gd")

const SEEDS := 200
## Builder policies: bot strategy, mods it wants (bought first), pattern group its scrolls level.
const BUILDERS := {
	"pairs": {"strat": "pairs", "want": ["twin_pairs", "pair_charm"], "scroll": "Seven Pairs"},
	"triplets": {"strat": "triplets", "want": ["triple_seal"], "scroll": "Triplet Trio"},
	"onesuit": {"strat": "onesuit", "want": ["bamboo_banner"], "scroll": "Flush"},
}
const MAX_LEVEL := 12


func _init() -> void:
	# Optional policy filter: godot --headless --script tests/run_sim.gd -- mixed
	var wanted: Array = OS.get_cmdline_user_args()
	for policy in ["none", "random", "scrolls", "mixed", "pairs", "triplets", "onesuit"]:
		if wanted.is_empty() or wanted.has(policy):
			report(policy)
	quit(0)


func report(policy: String) -> void:
	var reached := {}   # level -> runs that reached it
	var cleared := {}   # level -> runs that cleared it
	var wins := 0
	var final_levels := 0
	var ends := {}   # level a run ended on (died there), for runs that did not win
	var sp_all: Array = []
	var other_all: Array = []
	var pattern_levels_won := {}   # pattern name -> cleared levels where any attempt scored it
	var cleared_total := 0
	var lives_lost_boss := 0
	var lives_lost_all := 0
	for s in SEEDS:
		var res := play_run(policy, s + 1)
		for k in res["patterns"]:
			pattern_levels_won[k] = pattern_levels_won.get(k, 0) + res["patterns"][k]
		cleared_total += res["cleared"].size()
		sp_all.append_array(res["sp_totals"])
		other_all.append_array(res["other_totals"])
		if not res["won"]:
			ends[res["end_level"]] = ends.get(res["end_level"], 0) + 1
		lives_lost_boss += res["boss_fails"]
		lives_lost_all += res["fails"]
		for lv in res["reached"]:
			reached[lv] = reached.get(lv, 0) + 1
		for lv in res["cleared"]:
			cleared[lv] = cleared.get(lv, 0) + 1
		if res["won"]:
			wins += 1
		final_levels += res["final_level"]
	var parts: Array = []
	for lv in range(1, MAX_LEVEL + 1):
		parts.append("L%d %d" % [lv, cleared.get(lv, 0)])
	print("%-7s cleared per level (of %d runs): %s" % [policy, SEEDS, "  ".join(parts)])
	print("        wins L12: %d/%d   avg final level: %.1f" % [wins, SEEDS, float(final_levels) / SEEDS])
	var sp_share: float = 100.0 * float(pattern_levels_won.get("Seven Pairs", 0)) / maxf(cleared_total, 1)
	var top: Array = []
	for k in ["Seven Pairs", "Run Master", "Triplet Trio", "Dragon Set", "Pure Suit", "Half Flush", "All Runs", "All Triplets", "Complete Hand"]:
		top.append("%s %.0f%%" % [k, 100.0 * float(pattern_levels_won.get(k, 0)) / maxf(cleared_total, 1)])
	print("        cleared levels using each pattern: %s" % ", ".join(top))
	var end_parts: Array = []
	for lv in range(1, MAX_LEVEL + 1):
		if ends.has(lv):
			end_parts.append("L%d %d" % [lv, ends[lv]])
	print("        runs ended on level: %s" % "  ".join(end_parts))
	print("        complete hands: seven pairs n=%d avg %.0f | basic n=%d avg %.0f" % [sp_all.size(), avg(sp_all), other_all.size(), avg(other_all)])
	print("        failed attempts at boss levels: %d of %d (%.0f%%)" % [lives_lost_boss, lives_lost_all, 100.0 * float(lives_lost_boss) / maxf(lives_lost_all, 1)])


func play_run(policy: String, seed_value: int) -> Dictionary:
	var run = RunScript.new()
	run.add_mod(ModScript.runners_charm())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 977
	var reached: Array = []
	var cleared: Array = []
	var patterns := {}
	var sp_totals: Array = []
	var other_totals: Array = []
	var fails := 0
	var boss_fails := 0
	var level := 1
	var tries := 0
	while level <= MAX_LEVEL and run.lives > 0:
		reached.append(level)
		tries += 1
		var karma: Dictionary = BossScript.for_level(level)
		if karma.is_empty():
			var pair: Array = KarmaScript.roll_two(seed_value * 53 + level * 7 + tries)
			karma = pair[0] if int(pair[0].get("target_pct", 0)) <= int(pair[1].get("target_pct", 0)) else pair[1]
		var strat: String = BUILDERS[policy]["strat"] if BUILDERS.has(policy) else "greedy"
		var l = BotScript.play_level(LevelScript, level, seed_value * 100 + tries, karma, run.effective_mods(), strat)
		for r in l.attempt_results:
			if r.get("seven_pairs", false):
				sp_totals.append(r["total"])
			elif r["complete"]:
				other_totals.append(r["total"])
		if l.phase == LevelScript.Phase.WON:
			cleared.append(level)
			var seen := {}
			for r in l.attempt_results:
				for pat in r["patterns"]:
					seen[pat["name"]] = true
				if r.get("seven_pairs", false):
					seen["Seven Pairs"] = true
			for k in seen:
				patterns[k] = patterns.get(k, 0) + 1
			run.collect_win(l.attempts_left, int(karma.get("coin_bonus", 0)))
			level += 1
			if level <= MAX_LEVEL:
				shop_phase(run, policy, seed_value * 31 + level, rng)
		else:
			run.lives -= 1
			fails += 1
			if BossScript.is_boss_level(level):
				boss_fails += 1
	return {"reached": reached, "cleared": cleared, "won": level > MAX_LEVEL, "final_level": mini(level, MAX_LEVEL), "end_level": level, "sp_totals": sp_totals, "other_totals": other_totals,
		"patterns": patterns, "fails": fails, "boss_fails": boss_fails}


func shop_phase(run, policy: String, seed_value: int, rng: RandomNumberGenerator) -> void:
	if policy == "none":
		return
	var shop = ShopScript.new(run, seed_value)
	if policy == "mixed":
		mixed_shop(run, shop, rng)
		return
	if BUILDERS.has(policy):
		builder_shop(run, shop, rng, BUILDERS[policy])
		return
	# Scrolls: level the pattern the owned mods favour (flush if a suit banner, else Run Master).
	while run.coins >= 6 and policy == "scrolls":
		run.level_up("Run Master" if run.pattern_levels.get("Run Master", 0) <= run.pattern_levels.get("Triplet Trio", 0) else "Triplet Trio")
	while true:
		var options: Array = []
		for i in shop.stock.size():
			if int(shop.stock[i]["cost"]) <= run.coins and run.can_add_mod():
				options.append(i)
		if options.is_empty():
			return
		var pick: int = options[rng.randi_range(0, options.size() - 1)]
		if policy == "scrolls":
			pick = options[0]
			for i in options:
				if int(shop.stock[i]["cost"]) > int(shop.stock[pick]["cost"]):
					pick = i
		shop.buy(pick)


## Mods first until 3 are owned, then every spare coin goes into scrolls for the pattern the mods favour.
func mixed_shop(run, shop, rng: RandomNumberGenerator) -> void:
	while run.mods.size() < 3:
		var options: Array = []
		for i in shop.stock.size():
			if int(shop.stock[i]["cost"]) <= run.coins:
				options.append(i)
		if options.is_empty():
			break
		shop.buy(options[rng.randi_range(0, options.size() - 1)])
	if run.mods.size() < 3:
		return
	while run.coins >= RunScript.SCROLL_COST:
		run.level_up(favoured_group(run))


## The greedy bot mostly scores runs (Run Master in about half of cleared levels, Flush in about 10%),
## so scrolls go into Run Master. Levelling Flush for a bot that rarely makes flushes wasted them.
func favoured_group(_run) -> String:
	return "Run Master"


func avg(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0.0
	for v in a:
		t += float(v)
	return t / a.size()


## Buys wanted mods first, fills up to 3 mods with random affordable ones, then scrolls the build's pattern.
func builder_shop(run, shop, rng: RandomNumberGenerator, plan: Dictionary) -> void:
	for i in range(shop.stock.size() - 1, -1, -1):
		if plan["want"].has(shop.stock[i]["id"]) and int(shop.stock[i]["cost"]) <= run.coins:
			shop.buy(i)
	while run.mods.size() < 3:
		var options: Array = []
		for i in shop.stock.size():
			if int(shop.stock[i]["cost"]) <= run.coins:
				options.append(i)
		if options.is_empty():
			break
		shop.buy(options[rng.randi_range(0, options.size() - 1)])
	while run.coins >= RunScript.SCROLL_COST:
		run.level_up(plan["scroll"])
