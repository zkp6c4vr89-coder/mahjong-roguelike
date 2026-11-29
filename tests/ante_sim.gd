extends SceneTree
## Calibration sim for the Balatro-style loop: godot --headless -s tests/ante_sim.gd [-- none|stub]
## Reports what a bot actually scores per table, so ante bases can be set from data, not from memory.

const BotScript := preload("res://tests/ante_bot.gd")
const Bot2Script := preload("res://tests/ante_bot2.gd")
const RunScript := preload("res://scripts/run/ante_run.gd")
const TableScript := preload("res://scripts/run/table_state.gd")
const CharmScript := preload("res://scripts/core/hand_eval_charms.gd")
const HandScript := preload("res://scripts/core/hand_eval.gd")
const ShopScript := preload("res://scripts/run/ante_shop.gd")
const ReelsScript := preload("res://scripts/run/reels.gd")

const SEEDS := 100


func _init() -> void:
	var which: Array = OS.get_cmdline_user_args()
	if which.has("ghost=discard"):
		ReelsScript.ghost_penalty = "discard"
		which.erase("ghost=discard")
	for a in which.duplicate():
		if str(a).begins_with("bases="):
			var nums: Array = []
			for x in str(a).substr(6).split(","):
				nums.append(int(x))
			RunScript.ANTE_BASE = nums
			which.erase(a)
	for policy in ["none", "stub", "stub2", "none2", "shop", "build", "reels0", "reels1", "reelsp"]:
		if which.is_empty() or which.has(policy):
			report(policy)
	quit(0)


func median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var b: Array = a.duplicate()
	b.sort()
	return float(b[b.size() / 2])


func pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var b: Array = a.duplicate()
	b.sort()
	return float(b[mini(int(float(b.size()) * p), b.size() - 1)])


func report(policy: String) -> void:
	var by_ante := {}     # ante -> totals of 4-hand tables (win or lose, total scored)
	var reached := {}
	var cleared := {}
	var wins := 0
	var ends := {}
	var hand_counts := {}
	var total_hands := 0
	var charm_seen := {}    ## charm id -> runs that owned it at some point
	var charm_won := {}     ## charm id -> winning runs that owned it
	var fortune_used := 0
	var reel_spent_total := 0
	var reel_outcomes := {}
	var tables_total := 0
	var shops_total := 0
	var shops_empty := 0
	var money_at_shop := 0
	for s in SEEDS:
		var run = RunScript.new()
		var guard := 0
		while run.alive and run.ante <= RunScript.WIN_ANTE and guard < 40:
			guard += 1
			reached[run.ante] = int(reached.get(run.ante, 0)) + 1 if run.table_index == 0 else reached.get(run.ante, 0)
			if policy == "reels1" or policy == "reelsp":
				play_reels(run, s * 313 + guard, policy == "reelsp")
			var t = run.new_table(s * 1000 + guard)
			if policy.ends_with("2"):
				Bot2Script.play_table(t)
			else:
				BotScript.play_table(t)
			if not by_ante.has(run.ante):
				by_ante[run.ante] = []
			by_ante[run.ante].append(t.total)
			for r in t.played:
				hand_counts[r["name"]] = int(hand_counts.get(r["name"], 0)) + 1
				total_hands += 1
			var ante_before: int = run.ante
			var co: Dictionary = run.finish_table(t)
			if co.is_empty():
				if run.alive:
					continue   # free retry on ante 1
				ends[ante_before] = int(ends.get(ante_before, 0)) + 1
				break
			cleared[ante_before] = int(cleared.get(ante_before, 0)) + (1 if run.table_index == 0 else 0)
			if policy.begins_with("stub"):
				stub_shop(run)
			elif policy == "shop":
				real_shop(run, s * 77 + guard)
			elif policy == "build" or policy.begins_with("reels"):
				var before_money: int = run.money
				var before_n: int = run.charms.size() + run.fortunes.size() + run.levels.size()
				var res := build_shop(run, s * 77 + guard)
				fortune_used += int(res["fortunes_used"])
				shops_total += 1
				money_at_shop += before_money
				if run.charms.size() + run.fortunes.size() + run.levels.size() == before_n and int(res["fortunes_used"]) == 0:
					shops_empty += 1
		reel_spent_total += run.reel_spent
		for k in run.reel_stats:
			reel_outcomes[k] = int(reel_outcomes.get(k, 0)) + int(run.reel_stats[k])
		tables_total += run.tables_won
		for c in run.charms:
			charm_seen[c["id"]] = int(charm_seen.get(c["id"], 0)) + 1
			if run.won_run():
				charm_won[c["id"]] = int(charm_won.get(c["id"], 0)) + 1
		if run.won_run():
			wins += 1
	print("=== policy: %s (%d runs, current ante bases %s) ===" % [policy, SEEDS, str(RunScript.ANTE_BASE)])
	for a in range(1, 9):
		if by_ante.has(a):
			print("ante %d: reached %3d  cleared whole ante %3d  died here %3d | per-table total: median %6.0f  p90 %6.0f  (boss target %d)" % [
				a, reached.get(a, 0), cleared.get(a, 0), ends.get(a, 0), median(by_ante[a]), pct(by_ante[a], 0.9), RunScript.target_for(a, 2)])
	print("wins (cleared ante 8): %d / %d" % [wins, SEEDS])
	if policy.begins_with("reels"):
		print("reels: avg $%.1f spent per run (%.2f per table cleared); outcomes: %s" % [float(reel_spent_total) / SEEDS, float(reel_spent_total) / maxf(tables_total, 1), str(reel_outcomes)])
	if policy == "build" or policy.begins_with("reels"):
		print("fortunes used: %d | shops with nothing bought: %d of %d (%.0f%%) | avg money entering a shop: $%.1f" % [
				fortune_used, shops_empty, shops_total, 100.0 * shops_empty / maxf(shops_total, 1), float(money_at_shop) / maxf(shops_total, 1)])
		var parts2: Array = []
		for id in charm_seen:
			parts2.append("%s own %d win %d" % [id, charm_seen[id], charm_won.get(id, 0)])
		parts2.sort()
		print("charms (runs owning at end / of those won): " + "; ".join(parts2))
	var parts: Array = []
	for n in HandScript.NAMES:
		if hand_counts.has(n):
			parts.append("%s %.0f%%" % [n, 100.0 * hand_counts[n] / maxf(total_hands, 1)])
	print("hands played: " + ", ".join(parts))


## Stub shop: money buys Charms (x mult first, then +mult, then +chips) while slots remain, then Scrolls on the
## most-played hand. Prices: Charm 4/4/8, Scroll 4. Not the real shop; only enough to give the run some scaling.
func stub_shop(run) -> void:
	var order: Array = [CharmScript.x_charm(), CharmScript.mult_charm(), CharmScript.chip_charm()]
	for c in order:
		if run.can_add_charm() and run.money >= int(c["cost"]) and not _owns(run, c["id"]):
			run.money -= int(c["cost"])
			run.add_charm(c)
	while run.money >= 4 and not run.plays.is_empty():
		var best_name := ""
		var best_n := -1
		for n in run.plays:
			if int(run.plays[n]) > best_n:
				best_n = int(run.plays[n])
				best_name = n
		run.money -= 4
		run.level_up(best_name)


func _owns(run, id: String) -> bool:
	for c in run.charms:
		if c["id"] == id:
			return true
	return false


## The REAL shop (random stock, real prices). Rule: buy the affordable Charm that scores most on the hand
## types the run has played most; else a Scroll on the most-played hand. Always keep $5 if nothing good is affordable.
func real_shop(run, seed_value: int) -> void:
	var shop = ShopScript.new(run, seed_value)
	var guard := 0
	while guard < 6:
		guard += 1
		var bought := false
		# Charms first, cheapest effective: prefer any charm whose hands match what we play, else any "any" charm.
		for i in range(shop.charms.size() - 1, -1, -1):
			var c: Dictionary = shop.charms[i]
			if run.money < int(c["cost"]) or not run.can_add_charm():
				continue
			if _fits(run, c):
				shop.buy_charm(i)
				bought = true
				break
		if bought:
			continue
		if run.money >= ShopScript.SCROLL_COST + 2 and not run.plays.is_empty():
			var best_name := ""
			var best_n := -1
			for n in run.plays:
				if int(run.plays[n]) > best_n:
					best_n = int(run.plays[n])
					best_name = n
			var idx: int = shop.scrolls.find(best_name)
			if idx >= 0:
				shop.buy_scroll(idx)
				continue
		break


func _fits(run, c: Dictionary) -> bool:
	if c.get("build", "any") == "any" or c.get("build") == "scaling" or c.get("build") == "economy":
		return true
	var hands: Array = c.get("hands", [])
	if hands.is_empty():
		return true   # suit / dragon charms: fire on many hands
	var played := 0
	var total := 0
	for n in run.plays:
		total += int(run.plays[n])
		if hands.has(n):
			played += int(run.plays[n])
	return total == 0 or float(played) / float(total) >= 0.25


## Build policy: pick a suit from the first shop (Circles or Bamboo by seed), buy that suit's Banner and any
## Charm that fits the hands played, use Fortunes to turn the other suit's tiles into the chosen suit
## (Change Suit) or add copies (Duplicate), then Scrolls on the most-played hand. The bot also discards toward the suit.
func build_shop(run, seed_value: int) -> Dictionary:
	var suit: int = 1 + (seed_value % 2)    # 1 Circles, 2 Bamboo
	BotScript.prefer_suit = suit
	var used := 0
	var shop = ShopScript.new(run, seed_value)
	# Fortunes first: a held Fortune is used right away on the most useful tile kind.
	if not shop.fortune.is_empty() and run.can_add_fortune() and run.money >= int(shop.fortune["cost"]) + 4:
		shop.buy_fortune()
	for slot in range(run.fortunes.size() - 1, -1, -1):
		var id: String = run.fortunes[slot]
		var kind := -1
		if id == "swap_suit":
			# turn a mid Bamboo/Circle tile of the OTHER suit into the chosen suit
			for r in [5, 4, 6, 3, 7]:
				var k: int = (3 - suit) * 9 + (r - 1)
				if run.deck.has(k):
					kind = k
					break
		elif id == "copy":
			kind = suit * 9 + 4 if run.deck.has(suit * 9 + 4) else -1
		elif id == "raise":
			kind = suit * 9 + 3 if run.deck.has(suit * 9 + 3) else -1
		elif id == "destroy":
			for k in [31, 32, 33]:
				if run.deck.has(k):
					kind = k
					break
		if kind >= 0 and run.use_fortune(slot, kind):
			used += 1
	# Packs: open any affordable one and take the first choice that is useful.
	for pi in range(shop.packs.size() - 1, -1, -1):
		if run.money >= ShopScript.PACK_COST + 6 and shop.buy_pack(pi):
			var taken := false
			for j in shop.open_choices.size():
				if shop.take_pack_choice(j):
					taken = true
					break
			if not taken:
				shop.skip_pack()
	var guard := 0
	while guard < 6:
		guard += 1
		var bought := false
		for i in range(shop.charms.size() - 1, -1, -1):
			var c: Dictionary = shop.charms[i]
			if run.money < int(c["cost"]) or not run.can_add_charm():
				continue
			var good: bool = c.get("tile_suit", -1) == suit or c.get("build", "any") in ["any", "scaling", "economy"] or (not c.get("hands", []).is_empty() and _fits(run, c))
			if good:
				shop.buy_charm(i)
				bought = true
				break
		if bought:
			continue
		if run.money >= ShopScript.SCROLL_COST + 2 and not run.plays.is_empty():
			var best_name := ""
			var best_n := -1
			for n in run.plays:
				if int(run.plays[n]) > best_n:
					best_n = int(run.plays[n])
					best_name = n
			var idx: int = shop.scrolls.find(best_name)
			if idx >= 0:
				shop.buy_scroll(idx)
				continue
		break
	return {"fortunes_used": used}


## Spirit Reels bot. Always keeps a number tile or a Dragon (never a Ghost) when it holds. Free spin always;
## paid spins only if the money left keeps floor(money/5) (interest) unchanged AND stays at or above $4.
func play_reels(run, seed_value: int, paid: bool) -> void:
	var reels = ReelsScript.new(seed_value)
	reels.do_spin(run)
	var guard := 0
	while paid and guard < 4:
		guard += 1
		var cost: int = reels.next_cost()
		if cost < 0 or run.money - cost < 4 or (run.money - cost) / 5 != run.money / 5:
			break
		# hold the best reel: a Dragon or a number tile that has a pair or run neighbour
		var hold := -1
		var best := -1
		for i in 3:
			var sym: int = reels.symbols[i]
			if sym == ReelsScript.GHOST:
				continue
			var score := 1
			if sym == ReelsScript.DRAGON:
				score = 3
			for j in 3:
				if j != i and reels.symbols[j] == sym:
					score += 4
			if score > best:
				best = score
				hold = i
		reels.do_spin(run, hold)
