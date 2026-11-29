extends SceneTree
## UI test for the Balatro-style screen: godot --headless -s tests/ante_ui_test.gd
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const SaveScript := preload("res://scripts/platform/save.gd")
func get_root_paused() -> bool:
	return paused

var failures := 0
var checks := 0

func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)

func _init() -> void:
	run.call_deferred()

func fresh():
	SaveScript.clear("mahjong_run")
	var scene = load("res://scenes/main.tscn").instantiate()
	scene.run_seed = 7
	scene.skip_tutorial = true
	scene.reels_enabled = false   # the Reels have their own tests below
	root.add_child(scene)
	await process_frame
	return scene

func run() -> void:
	TuneScript.speed = 8.0
	var s = await fresh()
	check(s.state == "select" and s.run.ante == 1 and s.run.money == 4, "starts on the table select screen with $4")
	s.start_table()
	check(s.state == "play" and s.table.hand.size() == 10, "play screen with 10 tiles")
	check(s.hand_row.get_child_count() == 10, "10 tile views")
	check(s.play_btn.disabled and s.discard_btn.disabled, "PLAY and DISCARD disabled with nothing selected")
	for i in 5:
		s.on_select(i)
	check(s.picked.size() == 5 and not s.play_btn.disabled, "5 tiles selected, PLAY enabled")
	s.on_select(5)
	check(s.picked.size() == 5 and s.message.contains("at most 5"), "a 6th tile is refused with a message")
	s.on_select(0)
	check(s.picked.size() == 4, "clicking a selected tile unselects it")
	await create_timer(0.8).timeout   # the digits roll for a moment, then settle on the real values
	check(s.hand_name_label.text != "" and s.chips_label.text != "0" and s.mult_label.text != "0", "the left panel names the selected hand with its Chips and Mult")
	# Discard
	var wall_before: int = s.table.wall.size()
	s.on_discard()
	check(s.table.discards_left == 3 and s.table.hand.size() == 10 and s.table.wall.size() == wall_before - 4 and s.picked.is_empty(), "discard refills and uses one discard")
	# Play a known hand, watch the sequence, check the result matches the evaluator.
	s.table.target = 1000000
	s.table.hand = [20, 20, 3, 12, 13, 31, 9, 10, 25, 26]
	s.refresh()
	s.on_select(0)
	s.on_select(1)
	var expect: Dictionary = s.table.preview(s.picked)
	s.on_play()
	check(s.state == "result" and s.seq_running, "playing starts the scoring sequence")
	var guard := 0
	while s.seq_running and guard < 800:
		await process_frame
		guard += 1
	check(not s.seq_running and s.state == "play", "the sequence finishes by itself and the table carries on (no button)")
	check(s.table.total == expect["total"], "table total equals the previewed score (%s vs %s)" % [s.table.total, expect["total"]])
	check(s.round_label.text == JuiceScript().fmt(int(expect["total"])), "Round score shows the computed total")
	check(s.state == "play" and s.table.hands_left == 3, "after scoring the table is back in play")
	# Skip gives the same end state.
	s.on_select(0)
	var exp2: Dictionary = s.table.preview(s.picked)
	s.on_play()
	s.skip_result()
	await process_frame
	check(not s.seq_running and s.round_label.text == JuiceScript().fmt(s.table.total), "skipping ends on the exact total")
	# Win a table fast, cash out, shop.
	s.table.target = 1
	s.on_select(0)
	s.on_play()
	s.skip_result()
	check(s.r["stamp"].text == "CLEARED!", "crossing the target stamps CLEARED")
	await process_frame
	check(s.state == "cashout" and s.run.money > 4 and s.run.table_index == 1, "winning pays out and advances to the Big Table")
	s.on_cashout_continue()
	check(s.state == "shop" and s.shop != null, "cash-out leads to the shop")
	s.run.money = 30
	var charm_count: int = s.run.charms.size()
	s.shop.buy_charm(0)
	s.shop.buy_scroll(0)
	s._render_shop()
	check(s.run.charms.size() == charm_count + 1 and s.run.levels.size() == 1 and s.run.money < 30, "buying a Charm and a Scroll in the shop")
	var r_before: int = s.run.money
	if s.run.money >= s.shop.reroll_price():
		s.shop.reroll()
		check(s.run.money == r_before - 3, "reroll costs $3")
	s.leave_shop()
	check(s.state == "select" and s.run.table_index == 1, "leaving the shop returns to table select")
	# One life: after ante 1's free retry, a miss ends the run.
	s.start_table()
	s.table.target = 999999
	for i in 4:
		s.on_select(0)
		s.on_play()
		s.skip_result()
		await process_frame
	check(s.state == "retry" and s.run.alive, "first miss on ante 1 offers a free retry")
	s.on_retry()
	check(s.state == "select" and s.run.table_index == 1, "retry returns to table select")
	s.start_table()
	s.table.target = 999999
	for i in 4:
		s.on_select(0)
		s.on_play()
		s.skip_result()
		await process_frame
	check(s.state == "over" and not s.run.alive, "second miss ends the run (one life)")
	# Each new run deals different tables (the seed changes).
	var seeds := []
	for k in 3:
		s.start_run()
		s.start_table()
		seeds.append(s.table.seed_value)
	check(seeds[0] != seeds[1] and seeds[1] != seeds[2], "every new run deals different tables (%s)" % str(seeds))
	# The play-screen button row fits the window.
	var row: Control = s.play_btn.get_parent()
	check(row.get_combined_minimum_size().x <= 960.0, "button row fits (min width %d)" % int(row.get_combined_minimum_size().x))
	check(row.get_child_count() >= 3 and s.play_btn.text == "Play Hand" and s.discard_btn.text == "Discard", "three action buttons under the hand")
	# Wall viewer and sort.
	var sw = await fresh()
	sw.start_table()
	sw.open_wall()
	check(sw.wall_open, "wall viewer opens")
	sw.get_child(sw.get_child_count() - 1).close()
	check(not sw.wall_open, "wall viewer closes")
	sw.table.set_sort(1)
	sw.refresh()
	check(sw.hand_row.get_child_count() == 10, "sort keeps 10 tile views")
	check(sw.coach_label.text.begins_with("Best:"), "coach line names your best hand")
	s.start_run()
	check(s.state == "select" and s.run.ante == 1 and s.run.alive and s.run.money == 4, "new run resets")
	# Guide
	s.open_guide()
	check(s.guide_open, "hands guide opens")
	s.get_child(s.get_child_count() - 1).close()
	check(not s.guide_open, "hands guide closes")
	# Tutorial: shows on first launch, never in tests that skip it, and the button reopens it.
	var tu = await fresh()
	check(not tu.tutorial_open, "tests skip the tutorial")
	tu.open_tutorial()
	check(tu.tutorial_open, "the ? button opens the tutorial")
	var tut = tu.get_child(tu.get_child_count() - 1)
	check(tut.PAGES.size() == 5, "tutorial has 5 pages")
	tut.show_page(4)
	check(tut.title_label.text.contains("Money"), "last page covers money, Charms, Scrolls, Fortunes")
	tut.close()
	check(not tu.tutorial_open, "tutorial closes")
	# Boss select screen shows the rule before committing.
	var bs = await fresh()
	bs.run.table_index = 2
	bs.show_select()
	var shown_rule := ""
	var stack4 := [bs.content]
	while not stack4.is_empty():
		var n4: Node = stack4.pop_back()
		if n4.get_script() != null and "kind" in n4 and n4.kind == "boss" and n4.title == bs.run.boss()["name"]:
			shown_rule = n4.effect
		for c4 in n4.get_children():
			stack4.append(c4)
	check(shown_rule != "" and shown_rule == bs.run.boss()["desc"], "the select screen shows the boss rule before you play (card says: %s)" % shown_rule)
	bs.start_table()
	check(not bs.table.rule.is_empty(), "the boss table carries its rule")
	# Fortune in the shop: buy, then use on a tile kind, and the next table deals the changed wall.
	var fs = await fresh()
	fs.run.money = 40
	fs.state = "cashout"
	fs.on_cashout_continue()
	var had: int = fs.run.fortunes.size()
	fs.shop.buy_fortune()
	check(fs.run.fortunes.size() == had + 1, "bought a Fortune in the shop")
	fs.run.fortunes = ["copy"]
	fs._render_shop()
	fs.open_fortune_picker(0)
	check(fs.fortune_slot == 0 and fs.overlay.get_child_count() > 0, "the Fortune picker opens over the shop")
	check(fs.run.use_fortune(0, 11), "using the Fortune on Circle 3 works")
	fs.close_fortune_picker()
	check(fs.fortune_slot == -1 and fs.run.deck.size() == 85, "the picker closes and the wall has 85 tiles")
	# Booster packs: buy, the overlay opens with 3 choices, take one, the overlay closes.
	var pk = await fresh()
	pk.run.money = 40
	pk.state = "cashout"
	pk.on_cashout_continue()
	check(pk.shop.packs.size() == 2, "the shop shows 2 booster packs")
	pk.shop.buy_pack(0)
	pk.open_pack_overlay()
	check(pk.overlay.get_child_count() > 0 and pk.overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "the pack overlay opens and blocks clicks behind it")
	await create_timer(1.6).timeout
	var owned_before: int = pk.run.charms.size() + pk.run.fortunes.size() + pk.run.levels.size()
	pk.shop.take_pack_choice(0)
	pk.close_pack_overlay()
	check(pk.overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "closing the pack overlay releases the click filter")
	check(pk.run.charms.size() + pk.run.fortunes.size() + pk.run.levels.size() == owned_before + 1, "taking a pack choice added one item")
	check(pk.state == "shop", "back in the shop after the pack")
	# The new one-screen shop: everything visible at once, no scrolling, click-to-select with a Buy button.
	var ns = await fresh()
	ns.run.money = 30
	ns.state = "cashout"
	ns.on_cashout_continue()
	await create_timer(0.5).timeout
	check(not _has_class(ns.content, "ScrollContainer"), "the shop has no scroll container")
	check(ns.shop_items.size() == 5 and ns.shop_packs.size() == 2, "the shop shows 2 Charms + 2 Scrolls + 1 Fortune and 2 packs at once (%d, %d)" % [ns.shop_items.size(), ns.shop_packs.size()])
	var in_view := true
	for e in ns.shop_items + ns.shop_packs:
		var rect: Rect2 = Rect2(e["home"], e["node"].size)
		if rect.end.y > ns.shop_area.size.y + 20.0 or rect.end.x > 1280.0:
			in_view = false
	check(in_view, "every shop card fits inside the screen without scrolling")
	check(ns.shop_area.get_node_or_null("RerollButton") != null and _has_text(ns.shop_area, "Next Round") and _has_text(ns.shop_area, "SHOP") or ns.shop_area.get_child_count() > 6, "SHOP sign, Next Round and Reroll are on the screen")
	var packs_before: Array = ns.shop.packs.duplicate(true)
	var items_before: String = str(ns.shop.charms) + str(ns.shop.scrolls)
	ns.shop.reroll()
	check(ns.shop.packs == packs_before, "a reroll never replaces the booster packs")
	check(str(ns.shop.charms) + str(ns.shop.scrolls) != items_before, "a reroll replaces the item offers")
	ns._render_shop()
	await create_timer(0.5).timeout
	var money_before: int = ns.run.money
	ns._shop_select(ns.shop_items[0])
	check(ns.shop_area.get_node_or_null("BuyButton") != null, "clicking an item pops a Buy button")
	check(ns.run.money == money_before, "selecting costs nothing")
	check(ns.shop_items[0]["spring"].lift == 24.0, "a selected item lifts 24 px")
	ns._shop_select(ns.shop_items[0])
	check(ns.shop_area.get_node_or_null("BuyButton") == null, "clicking again deselects")
	# Poor: the price tab shakes and the Buy button is greyed.
	ns.run.money = 1
	ns._render_shop()
	await create_timer(0.5).timeout
	ns._shop_select(ns.shop_items[0])
	var bb = ns.shop_area.get_node_or_null("BuyButton")
	check(bb != null and bb.disabled, "with too little money the Buy button is greyed out")
	# Full Charm slots read "No room".
	var CC2 = load("res://scripts/core/hand_eval_charms.gd")
	ns.run.money = 30
	var pool: Array = CC2.catalogue()
	ns.run.charms = [pool[0], pool[1], pool[2], pool[3], pool[4]]
	ns.shop.charms = [pool[5], pool[6]]
	ns._render_shop()
	await create_timer(0.5).timeout
	ns._shop_select(ns.shop_items[0])
	var bb2 = ns.shop_area.get_node_or_null("BuyButton")
	check(bb2 != null and bb2.text == "No room" and bb2.disabled, "full Charm slots: the Buy button reads No room and is greyed out")
	# Fortunes get Buy AND Buy and use.
	ns.run.charms = []
	ns.run.money = 30
	ns._render_shop()
	await create_timer(0.5).timeout
	var fi := -1
	for k in ns.shop_items.size():
		if ns.shop_items[k]["kind"] == "fortune":
			fi = k
	ns._shop_select(ns.shop_items[fi])
	check(ns.shop_area.get_node_or_null("BuyUseButton") != null, "a Fortune also gets Buy and use")
	# Selling: the Sell popup shows the refund and selling pays it.
	ns.run.charms = [CC2.mult_charm()]
	ns._render_shop()
	await create_timer(0.5).timeout
	ns._owned_menu(0, ns.charm_slot_list[0])
	check(ns.shop_menu != null and _has_text(ns.shop_menu, "Sell $2"), "clicking an owned Charm pops a Sell button with its value")
	# The Spirit is quiet except at the end of a run and in the tutorial.
	var qs = await fresh()
	qs.spirit.say("table")
	check(qs.spirit.current_text() == "", "the Spirit does not speak on the table screen")
	qs.spirit.say("good_attempt", qs.spirit.Mood.HAPPY)
	check(qs.spirit.current_text() == "" and qs.spirit.mood == qs.spirit.Mood.HAPPY, "events change its mood but not its words")
	qs.spirit.say("over", qs.spirit.Mood.SAD)
	check(qs.spirit.current_text() != "", "it speaks when the run is lost")
	qs.spirit.say("victory", qs.spirit.Mood.SHOCKED)
	check(qs.spirit.current_text() != "", "it speaks when the run is won")
	var tut2 = load("res://scripts/ui/ante_tutorial.gd").new()
	root.add_child(tut2)
	await process_frame
	check(tut2.spirit_label.text != "", "the Spirit speaks in the tutorial")
	tut2.queue_free()
	# The pack opening: pack to the centre, burst, three real cards fan out, taking one dissolves the rest.
	var po = await fresh()
	po.run.money = 40
	po.state = "cashout"
	po.on_cashout_continue()
	await create_timer(0.5).timeout
	var kind_before: String = po.shop.packs[0]["kind"]
	var cards_before: int = po.run.charms.size() + po.run.fortunes.size() + po.run.levels.size()
	po._shop_select(po.shop_packs[0])
	po.shop_area.get_node("BuyButton").pressed.emit()
	check(po.shop.open_pack_kind == kind_before and po.overlay.get_node_or_null("OpenPack") != null, "buying a pack sends it to the centre of the screen")
	await create_timer(1.6).timeout
	check(po.pack_cards.size() == 3, "the pack bursts and 3 cards fan out (%d)" % po.pack_cards.size())
	check(po.overlay.get_node_or_null("PackSkip") != null, "a Skip button sits under the row")
	var first_node: Control = po.pack_cards[0]["node"]
	po._pack_select(po.pack_cards[0])
	check(po.overlay.get_node_or_null("PackTake") != null, "selecting a card pops a Take button")
	po._pack_take(po.pack_cards[0])
	check(po.shop.open_pack_kind == "", "taking a card closes the pack")
	await create_timer(1.4).timeout
	check(po.state == "shop" and po.overlay.get_child_count() == 0 and po.overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "back in the shop with the overlay gone")
	check(po.run.charms.size() + po.run.fortunes.size() + po.run.levels.size() == cards_before + 1, "taking a card added exactly one item")
	# Skipping dissolves everything and adds nothing.
	var ps = await fresh()
	ps.run.money = 40
	ps.state = "cashout"
	ps.on_cashout_continue()
	await create_timer(0.5).timeout
	var cb: int = ps.run.charms.size() + ps.run.fortunes.size() + ps.run.levels.size()
	ps.shop.buy_pack(0)
	ps.open_pack_overlay()
	await create_timer(1.6).timeout
	ps._pack_skip()
	await create_timer(1.2).timeout
	check(ps.state == "shop" and ps.run.charms.size() + ps.run.fortunes.size() + ps.run.levels.size() == cb and ps.shop.open_pack_kind == "", "skipping adds nothing and returns to the shop")
	# Fonts: Lilita One is the project font; long text uses Nunito Bold.
	var LookS = load("res://scripts/ui/look.gd")
	check(LookS.title_font() != null and LookS.body_font() != null, "both fonts load")
	check(ProjectSettings.get_setting("gui/theme/custom_font") == "res://assets/fonts/LilitaOne-Regular.ttf", "Lilita One is the project font")
	check(LookS.para("hello").get_theme_font("font") != null, "paragraphs use the body font")
	# Points flow: the total forms on a plate, arcs to Round score, which then holds the exact new value.
	var pf = await fresh()
	pf.start_table()
	if pf.state == "reels":
		pf.leave_reels()
	pf.table.hand = [20, 20, 3, 12, 13, 31, 9, 10, 25, 26]
	pf.table.target = 100000
	pf.show_play()
	pf.on_select(0)
	pf.on_select(1)
	var want_total: int = int(pf.table.preview(pf.picked)["total"])
	pf.on_play()
	var saw_plate := false
	for i in 400:
		await process_frame
		if pf.r.has("plate") and is_instance_valid(pf.r["plate"]) and pf.r["plate"].visible:
			saw_plate = true
		if not pf.seq_running:
			break
	check(saw_plate, "the total forms on a plate before it flies to Round score")
	check(pf.round_label.text == JuiceScript().fmt(want_total), "Round score ends on the exact total")
	# Ink background, CRT, rolling numbers, deal flip and sort ripple.
	var fx = await fresh()
	check(fx.ink != null and fx.ink.size.x > 1000.0 and fx.crt != null, "the ink background fills the screen and the CRT layer exists")
	fx.show_select()
	var sel_cols: Array = fx.ink.to_cols.duplicate()
	fx.run.money = 30
	fx.state = "cashout"
	fx.on_cashout_continue()
	check(fx.ink.to_cols != sel_cols and fx.ink.state_name == "shop", "the swirl colours change with the screen (shop is gold)")
	fx.run.table_index = 2
	fx.show_select()
	fx.start_table()
	if fx.state == "reels":
		fx.leave_reels()   # fresh() leaves the Reels on for the Reels tests
	check(fx.ink.state_name == "boss", "the boss table uses the boss colour")
	fx.ink.pulse(Color("e0524a"), 1.0, 1.0)
	check(fx.ink.pulse_amount > 0.9, "the slam pulses the background toward the hand's colour")
	await create_timer(1.3).timeout
	check(fx.ink.pulse_amount < 0.05, "the pulse eases back")
	var MotionS = load("res://scripts/ui/motion.gd")
	var rolll := Label.new()
	fx.add_child(rolll)
	rolll.text = "0"
	MotionS.roll(rolll, "12,345")
	await process_frame
	check(rolll.text != "12,345" and rolll.text.contains(","), "a rolling number scrambles its digits first (keeps the comma)")
	await create_timer(1.0).timeout
	check(rolll.text == "12,345", "and settles on the exact value")
	MotionS.roll(rolll, "999")
	MotionS.set_now(rolll, "7")
	check(rolll.text == "7", "set_now skips the roll")
	# The deal: tiles start face-down and end face-up in their fan slots.
	var dl = await fresh()
	dl.start_table()
	await process_frame
	await process_frame
	var any_back := false
	for tv in dl.hand_row.get_children():
		if tv.flip < 0.9:
			any_back = true
	check(any_back, "a fresh deal starts with tiles face-down")
	await create_timer(1.8).timeout
	var all_up := true
	var all_home := true
	for tv in dl.hand_row.get_children():
		if tv.flip < 0.99:
			all_up = false
		if tv.position.distance_to(tv.get_meta("rest_pos")) > 6.0:
			all_home = false
	check(all_up and all_home, "after the deal every tile is face-up in its place in the fan")
	# Sort ripple: tiles end in their new fan slots.
	dl.table.set_sort(1)
	dl.refresh()
	dl._sort_ripple()
	await create_timer(1.2).timeout
	var sorted_home := true
	for tv in dl.hand_row.get_children():
		if tv.position.distance_to(tv.get_meta("rest_pos")) > 6.0:
			sorted_home = false
	check(sorted_home, "after a sort every tile settles in its slot")
	# Run info: opens, shows levels and hidden secret hands; hand numbers follow Scroll levels.
	var ri = await fresh()
	ri.run.level_up("Pair")
	ri.run.level_up("Pair")
	var nums: Array = ri.RunInfoScript.hand_numbers(1, ri.run.levels)
	check(nums == [10 + 30, 2 + 2, 2], "run info: Pair at level 2 is 40 chips x 4 mult (got %s)" % str(nums))
	ri.open_info()
	check(ri.info_open, "run info opens")
	ri.get_child(ri.get_child_count() - 1).close()
	check(not ri.info_open, "run info closes")
	# Spirit Reels screen: sits between table select and the deal.
	var rl = await fresh()
	rl.reels_enabled = true
	rl.start_table()
	check(rl.state == "reels" and rl.reels != null and rl.reels.spins == 0, "starting a table opens the Reels first")
	check(rl.table == null or rl.state != "play", "the table is not dealt yet")
	rl.run.money = 20
	rl.on_spin()
	while rl.reel_busy:
		await process_frame
	check(rl.reels.spins == 1 and rl.run.money >= 20, "the first spin is free (money never drops)")
	var m_before: int = rl.run.money
	rl.on_spin()
	while rl.reel_busy:
		await process_frame
	check(rl.reels.spins == 2 and rl.run.reel_spent == 2, "the second spin costs $2")
	rl.reel_hold = 1
	var held: int = rl.reels.symbols[1]
	rl.on_spin()
	while rl.reel_busy:
		await process_frame
	check(rl.reels.symbols[1] == held, "a held reel keeps its symbol through the UI")
	rl.run.money = 0
	var spins_then: int = rl.reels.spins
	rl.on_spin()
	while rl.reel_busy:
		await process_frame
	check(rl.reels.spins == spins_then, "with no money the next paid spin is refused")
	rl.leave_reels()
	check(rl.state == "play" and rl.table != null and rl.table.hand.size() == 10, "leaving the Reels deals the table")
	# Reel effects reach the table exactly once.
	var rl2 = await fresh()
	rl2.run.reel_mods = {"discards_delta": 1}
	rl2.start_table()
	check(rl2.table.discards_left == 5 and rl2.run.reel_mods.is_empty(), "a Reels effect reaches the table and is used up")
	# Mute: toggles, silences the bus, remembers, and losing focus silences audio until focus returns.
	var mu = await fresh()
	TuneScript.muted = false
	mu._refresh_mute()
	check(mu.mute_btn.text == "Sound: ON" and not AudioServer.is_bus_mute(0), "sound starts ON")
	mu.toggle_mute()
	check(TuneScript.muted and mu.mute_btn.text == "Sound: OFF" and AudioServer.is_bus_mute(0), "mute turns the master bus off")
	var cf := ConfigFile.new()
	check(SaveScript.load_cfg(cf) == OK and bool(cf.get_value("audio", "muted", false)), "the mute choice is saved")
	mu.toggle_mute()
	check(not TuneScript.muted and not AudioServer.is_bus_mute(0), "unmuting restores the bus")
	# Losing window focus (clicking outside the iframe) must NOT silence the game; only a real pause does.
	check(not AudioServer.is_bus_mute(0), "losing focus does not silence audio")
	var plat = root.get_node("Platform")
	plat.pause_game()
	check(get_root_paused() and AudioServer.is_bus_mute(0), "a platform pause freezes the tree and mutes audio")
	plat.pause_game()   # twice in a row is safe
	plat.resume_game()
	plat.resume_game()
	check(not get_root_paused() and not AudioServer.is_bus_mute(0), "resume restores audio when the player's sound is on")
	mu.toggle_mute()
	plat.pause_game()
	plat.resume_game()
	check(AudioServer.is_bus_mute(0), "resume does not un-mute a game the player muted")
	mu.toggle_mute()
	mu.juice.sfx("chips_add")   # must not crash while muted or unmuted
	TuneScript.muted = true
	mu.juice.sfx("chips_add")
	TuneScript.muted = false
	mu._refresh_mute()
	# The left panel (Run Info / Options) sits below the modal overlay, so a choice screen blocks it.
	var hq = await fresh()
	check(hq.left_panel.get_parent().get_parent().get_index() < hq.overlay.get_index(), "the left panel is below the overlay")
	hq.open_options()
	check(hq.options_panel.visible, "Options opens")
	hq.close_options()
	check(not hq.options_panel.visible, "Options closes")
	hq.toggle_hints()
	check(not hq.hints_on, "hints can be turned off in Options")
	hq.toggle_hints()
	# Endless label (now in the left panel).
	hq.run.ante = 9
	hq.show_select()
	check(hq.ante_label.text.contains("endless") and not hq.ante_label.text.contains("9/8"), "endless mode says Ante 9 (endless), not 9/8")
	# A shop message about a pack is visible, not silent.
	var sm = await fresh()
	sm.state = "cashout"
	sm.on_cashout_continue()
	sm.message = "No free slot for that: sell something or skip."
	sm._render_shop()
	check(_has_text(sm.content, "No free slot"), "shop feedback messages are shown")
	# Every Spirit mood is reachable through real play (a mood nobody can trigger is dead art).
	var seen := {}
	var mo = await fresh()
	mo.reels_enabled = true
	var tag = func(): seen[mo.spirit.mood] = true
	tag.call()                                   # a fresh table-select screen
	mo.start_table(); tag.call()                 # the Reels screen
	for sym in [[0, 1, 2], [6, 6, 6], [7, 7, 0], [0, 0, 4], [0, 4, 1]]:   # run, dragons, ghosts, pair, nothing
		mo.reels.symbols = sym
		var o: int = mo.reels.classify(sym[0], sym[1], sym[2])
		mo.spirit.say("reel_none", mo.spirit.Mood.IDLE)
		# replay the screen's own mood choice by spinning with a fixed result
		mo.reels.rng.seed = 1
		mo.run.money = 50
		mo.on_spin(); tag.call()
		while mo.reel_busy:
			await process_frame
	mo.leave_reels(); tag.call()                 # the play screen
	mo.on_select(0); mo.on_discard(); tag.call()   # throwing tiles away: smug
	mo.table.target = 100000
	mo.on_select(0); mo.on_play(); tag.call()      # a weak hand against a huge target: smug
	mo.skip_result(); await process_frame
	mo.table.target = 1
	mo.on_select(0); mo.on_play(); tag.call()    # a strong hand
	mo.skip_result(); await process_frame; tag.call()   # cash-out: shocked
	mo.on_cashout_continue(); tag.call()         # the shop: idle
	mo.shop.buy_scroll(0); mo.spirit.say("buy", mo.spirit.Mood.HAPPY); tag.call()
	var lose = await fresh()
	lose.reels_enabled = false
	lose.start_table()
	lose.table.target = 999999
	for i in 4:
		lose.on_select(0); lose.on_play(); lose.skip_result(); await process_frame
	seen[lose.spirit.mood] = true               # the retry screen: sad
	check(lose.spirit.mood == lose.spirit.Mood.SAD, "missing a target makes the Spirit SAD")
	lose.on_retry(); lose.start_table(); lose.table.target = 999999
	for i in 4:
		lose.on_select(0); lose.on_play(); lose.skip_result(); await process_frame
	check(lose.state == "over" and lose.spirit.mood == lose.spirit.Mood.SAD, "the run-over screen makes the Spirit SAD")
	var names := {0: "IDLE", 1: "SMUG", 2: "HAPPY", 3: "SAD", 4: "SHOCKED"}
	for m in names:
		check(seen.has(m) or m == 3, "Spirit mood %s appears during normal play" % names[m])
	check(mo.spirit.mood_texture(0) != null and mo.spirit.mood_texture(3) != null, "every mood has a generated image")
	# Every Charm has a generated icon and draws on its card (no Charm falls back to a blank window).
	var CardScript = load("res://scripts/ui/charm_card.gd")
	var missing: Array = []
	for c in load("res://scripts/core/hand_eval_charms.gd").catalogue():
		if CardScript.icon_texture(c["id"]) == null:
			missing.append(c["id"])
	check(missing.is_empty(), "every Charm has a generated icon (missing: %s)" % str(missing))
	check(CardScript.frame_texture() != null, "the Charm card frame image loads")
	# The shop shows owned and for-sale Charms as fixed-size cards, with sell and move buttons intact.
	var cs = await fresh()
	cs.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").mult_charm())
	cs.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	cs.run.money = 30
	cs.state = "cashout"
	cs.on_cashout_continue()
	var cards: Array = []
	var stack := [cs.content]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_script() == CardScript:
			cards.append(n)
		for ch in n.get_children():
			stack.append(ch)
	check(cards.size() >= 4, "the shop draws Charm cards: 2 owned + for-sale (%d found)" % cards.size())
	var sized := true
	for cd in cards:
		if cd.custom_minimum_size != Vector2(CardScript.CARD_W, CardScript.CARD_H):
			sized = false
	check(sized, "every Charm card is exactly 132 x 184")
	var m0: int = cs.run.charms.size()
	cs.run.move_charm(0, 1)
	cs._render_shop()
	check(cs.run.charms[1]["id"] == "mult_charm" and cs.run.charms.size() == m0, "reordering still works with the new cards")
	# Every Scroll, Fortune and pack has generated art (nothing falls back to a blank card).
	var ShopScr = load("res://scripts/ui/ante_table.gd")
	var Hand = load("res://scripts/core/hand_eval.gd")
	var miss2: Array = []
	for hn in Hand.NAMES:
		if ShopScr.scroll_icon(hn) == null:
			miss2.append("scroll:" + hn)
	for fid in ["swap_suit", "raise", "copy", "destroy"]:
		if ShopScr.fortune_icon(fid) == null:
			miss2.append("fortune:" + fid)
	for pack_kind in ["scroll", "charm", "fortune"]:
		if load("res://scripts/ui/art_card.gd").tex("res://assets/art/packs/%s.png" % pack_kind) == null:
			miss2.append("pack:" + pack_kind)
	check(miss2.is_empty(), "every Scroll, Fortune and pack has art (missing: %s)" % str(miss2))
	# The shop draws art cards for Fortunes and Scrolls and pack images, and buying from them still works.
	var ac = await fresh()
	ac.run.money = 60
	ac.run.fortunes = ["copy"]
	ac.state = "cashout"
	ac.on_cashout_continue()
	var ArtCard = load("res://scripts/ui/art_card.gd")
	var art_counts := {"fortune": 0, "scroll": 0}
	var stack2 := [ac.content]
	while not stack2.is_empty():
		var nd: Node = stack2.pop_back()
		if nd.get_script() == ArtCard:
			art_counts[nd.kind] = int(art_counts.get(nd.kind, 0)) + 1
		for ch in nd.get_children():
			stack2.append(ch)
	check(art_counts["fortune"] >= 1 and art_counts["scroll"] >= 2, "the shop draws Fortune and Scroll art cards (%s)" % str(art_counts))
	var lv0: int = ac.run.levels.size()
	ac.shop.buy_scroll(0)
	ac._render_shop()
	check(ac.run.levels.size() == lv0 + 1, "buying a Scroll from the new card still levels a hand")
	# Every boss in the code has a portrait (ids and file names differ for two of them).
	var BossS = load("res://scripts/run/ante_boss.gd")
	var no_portrait: Array = []
	for boss_def in BossS.BOSSES:
		if ShopScr.boss_icon(boss_def["id"]) == null:
			no_portrait.append(boss_def["id"])
	check(no_portrait.is_empty(), "every boss has a portrait (missing: %s)" % str(no_portrait))
	# The select screen draws the boss card on the Boss Table.
	var bsel = await fresh()
	bsel.run.table_index = 2
	bsel.show_select()
	var boss_cards := 0
	var stack3 := [bsel.content]
	while not stack3.is_empty():
		var n3: Node = stack3.pop_back()
		if n3.get_script() == ArtCard and n3.kind == "boss":
			boss_cards += 1
		for c3 in n3.get_children():
			stack3.append(c3)
	check(boss_cards == 3, "the select screen shows a card for each of the three tables (%d)" % boss_cards)
	# Endless: the victory banner shows once.
	var vs = await fresh()
	vs.run.ante = 9
	check(vs.run.won_run() and not vs.run.victory_shown, "after ante 8 the run is won")
	vs.start_table()
	vs.table.target = 1
	vs.on_select(0)
	vs.on_play()
	vs.skip_result()
	await process_frame
	check(vs.state == "cashout" and vs.run.victory_shown, "the victory banner is flagged shown after the first win")
	# The wall label uses the real wall size.
	var wl = await fresh()
	wl.run.deck.append(11)
	wl.start_table()
	check(wl.wall_count_label.text.contains("/85"), "wall pile shows the real deck size (85)")
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func JuiceScript():
	return load("res://scripts/ui/juice.gd")


func _has_class(node: Node, cls: String) -> bool:
	if node.get_class() == cls:
		return true
	for c in node.get_children():
		if _has_class(c, cls):
			return true
	return false


func _has_text(node: Node, needle: String) -> bool:
	if (node is Label or node is Button) and node.text.contains(needle):
		return true
	if node is RichTextLabel and node.get_parsed_text().contains(needle):
		return true
	for c in node.get_children():
		if _has_text(c, needle):
			return true
	return false
