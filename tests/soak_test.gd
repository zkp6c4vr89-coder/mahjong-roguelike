extends SceneTree
## Soak test: plays whole runs through the REAL screen with random but legal clicks, looking for crashes,
## softlocks and broken invariants. godot --headless -s tests/soak_test.gd
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")

var failures := 0
var checks := 0
var screens_seen := {}

func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	TuneScript.speed = 16.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for r in 12:
		await one_run(r, rng)
	print("screens visited: ", screens_seen.keys())
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func one_run(r: int, rng: RandomNumberGenerator) -> void:
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 500 + r
	s.skip_tutorial = true
	root.add_child(s)
	await process_frame
	var steps := 0
	while steps < 400 and s.state != "over":
		steps += 1
		screens_seen[s.state] = true
		if s.state == "play" and s.table.hand.is_empty():
			check(false, "play state with an empty hand (softlock)")
			break
		# invariants every step
		check(s.run.money >= 0, "money never negative (run %d, state %s, $%d)" % [r, s.state, s.run.money])
		check(s.run.charms.size() <= 5 and s.run.fortunes.size() <= 2, "slot limits hold")
		check(s.run.deck.size() >= 40, "wall never below 40 (%d)" % s.run.deck.size())
		match s.state:
			"select":
				s.start_table()
			"reels":
				var k := rng.randi_range(0, 3)
				for i in k:
					if s.reels.can_spin(s.run.money):
						s.reel_hold = rng.randi_range(-1, 2) if s.reels.spins > 0 else -1
						s.on_spin()
				s.leave_reels()
			"play":
				if s.table.hands_left <= 0:
					check(false, "play state with no hands left (softlock)")
					break
				var n := rng.randi_range(1, 5)
				s.picked.clear()
				var order: Array = range(s.table.hand.size())
				order.shuffle()
				for i in n:
					s.on_select(order[i])
				if rng.randf() < 0.3 and s.table.discards_left > 0:
					s.on_discard()
				else:
					# usually play the best hand, so runs get somewhere
					s.picked.clear()
					var best: Dictionary = s.HandScript.best_play(s.table.hand, s.table.levels, s.table.charms, s.table.rule)
					var want: Array = best["tiles"].duplicate()
					for i in s.table.hand.size():
						var kk: int = want.find(s.table.hand[i])
						if kk >= 0:
							want.remove_at(kk)
							s.picked.append(i)
					if s.picked.is_empty():
						s.picked.append(0)
					s.on_play()
			"result":
				s.skip_result()
				s.on_result_continue()
			"cashout":
				s.on_cashout_continue()
			"shop":
				shop_actions(s, rng)
				if s.state == "shop":
					s.leave_shop()
			"retry":
				s.on_retry()
			_:
				check(false, "unknown state %s" % s.state)
				break
		await process_frame
	print("  run %d: ended in state %s after %d steps, ante %d, tables cleared %d, money $%d" % [r, s.state, steps, s.run.ante, s.run.tables_won, s.run.money])
	screens_seen[s.state] = true
	check(steps < 400, "run %d finished or looped %d steps" % [r, steps])
	check(s.overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE or s.state == "result", "overlay not stuck blocking clicks at the end (run %d, %s)" % [r, s.state])
	s.queue_free()
	await process_frame

func shop_actions(s, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(0, 6):
		match rng.randi_range(0, 8):
			0:
				s.shop.buy_charm(rng.randi_range(0, 2))
			1:
				s.shop.buy_scroll(rng.randi_range(0, 2))
			2:
				s.shop.buy_fortune()
			3:
				s.shop.reroll()
			4:
				s.shop.sell_charm(rng.randi_range(0, 4))
			5:
				if s.shop.buy_pack(rng.randi_range(0, 1)):
					s.open_pack_overlay()
					if rng.randf() < 0.5:
						s.shop.take_pack_choice(rng.randi_range(0, 2))
					else:
						s.shop.skip_pack()
					s.close_pack_overlay()
			6:
				if not s.run.fortunes.is_empty():
					var kinds: Array = s.run.deck.duplicate()
					s.run.use_fortune(0, kinds[rng.randi_range(0, kinds.size() - 1)])
			7:
				s.run.move_charm(rng.randi_range(0, 4), [-1, 1][rng.randi_range(0, 1)])
			8:
				s._render_shop()
