extends SceneTree
## UI smoke test: godot --headless -s tests/ui_smoke.gd
## Drives the real table scene through Karma choice, play, result screens, win, fail, retry and
## game over, and the tutorial overlay.

var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var scene = load("res://scenes/v1_main.tscn").instantiate()
	scene.run_seed = 7
	scene.skip_tutorial = true
	root.add_child(scene)
	await process_frame

	check(scene.state == "karma", "starts on the Karma choice")
	check(scene.karma_choices.size() == 2, "two Karma choices shown")
	check(scene.content.get_child_count() > 0, "Karma screen has UI")
	check(scene.karma_hand.size() == 13, "Karma screen shows the first 13 tiles")
	check(scene.spirit.current_text() == "", "the Dice Spirit is quiet on the Karma screen")
	var shown: Array = scene.karma_hand.duplicate()

	scene.pick_karma(scene.karma_choices[0])
	check(scene.state == "play" and scene.lvl != null, "play state after choosing Karma")
	check(scene.lvl.hand == shown, "the first hand is the one shown on the Karma screen")
	check(_count_tiles(scene.hand_row) == 13, "13 tile views at attempt start")
	check(not scene.draw_btn.disabled, "draw enabled with 13 tiles")
	check(scene.coach_label.text.begins_with("Press DRAW") or scene.coach_label.text.begins_with("COMPLETE"), "coach tells you what to do")
	scene.on_draw()
	check(_count_tiles(scene.hand_row) == 16, "16 tile views after drawing 3")
	check(scene.draw_btn.disabled, "draw disabled with 16 tiles")
	check(scene.message.begins_with("You drew:"), "message names the drawn tile")
	check(scene.discard_btn.disabled, "DISCARD is disabled until 3 tiles are selected")
	scene.on_select(0)
	check(_count_tiles(scene.hand_row) == 16 and scene.picked == [0], "clicking a tile only selects it")
	check(scene.discard_btn.disabled, "DISCARD still disabled with 1 of 3 selected")
	scene.on_select(0)
	check(scene.picked.is_empty(), "clicking a selected tile again unselects it")
	scene.on_select(0)
	scene.on_select(1)
	scene.on_discard_selected()
	check(_count_tiles(scene.hand_row) == 16, "DISCARD does nothing until exactly 3 are selected")
	scene.on_select(2)
	check(not scene.discard_btn.disabled and scene.discard_btn.text == "DISCARD 3", "DISCARD enabled with exactly 3 selected")
	scene.on_select(3)
	check(scene.picked.size() == 3 and not scene.picked.has(0), "a 4th pick replaces the oldest pick")
	scene.on_discard_selected()
	check(_count_tiles(scene.hand_row) == 13 and scene.picked.is_empty(), "DISCARD throws the 3 selected tiles away")
	check(scene.preview_label.text.length() > 0, "preview text shown")
	check(scene.attempts_pips.filled == 3 and scene.turns_pips.filled == scene.lvl.turns_left, "pips show attempts and turns")

	# Win path: a nearly free target. Scoring shows a result screen first.
	scene.lvl.target = 1
	scene.lvl.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	scene.on_score()
	check(scene.state == "result", "scoring shows the result screen")
	check(scene.overlay.get_child_count() > 0, "result overlay has content")
	scene.on_result_continue()
	check(scene.state == "end" and scene.lvl.phase == 1, "winning ends the level")
	check(scene.coins > 0, "coins awarded on win")
	scene.on_end_continue()
	check(scene.state == "shop" and scene.shop != null, "winning leads to the shop")
	scene.run.coins = 50
	scene.shop.buy(0)
	scene._render_shop()
	check(scene.mods.size() == 2 and scene.coins < 50, "buying in the shop adds a mod and spends coins")
	scene.leave_shop()
	check(scene.state == "karma" and scene.level_num == 2, "next level shows Karma choice")

	# Fail path x3: lives drop and the run ends.
	for life in 3:
		scene.pick_karma(scene.karma_choices[0])
		scene.lvl.target = 999999
		for a in 3:
			if scene.state != "play":
				break
			scene.on_score()
			scene.on_result_continue()
		check(scene.state == "end" or scene.state == "over", "failing all attempts ends the level (life %d)" % life)
		if scene.state == "end":
			scene.on_end_continue()
			check(scene.state == "karma", "retry shows a new Karma choice")
	check(scene.state == "over" and scene.lives == 0, "run over at zero lives")
	scene.on_end_continue()
	check(scene.state == "karma" and scene.level_num == 1 and scene.lives == 3, "new run resets")

	# Auto-score when the turns run out (no manual score).
	scene.pick_karma(scene.karma_choices[0])
	scene.lvl.target = 999999
	var guard := 0
	while scene.state == "play" and scene.lvl.attempts_left == 3 and guard < 60:
		guard += 1
		if scene.lvl.hand.size() == 13:
			scene.on_draw()
		else:
			for k in scene.lvl.hand.size() - 13:
				scene.on_select(k)
			scene.on_discard_selected()
	check(scene.state == "result" and scene.lvl.attempts_left == 2, "out of turns auto-scores and shows the result")
	scene.on_result_continue()
	check(scene.state == "play", "continuing after the result returns to play")

	# Tutorial overlay.
	var count_before: int = scene.get_child_count()
	scene.open_tutorial()
	check(scene.tutorial_open and scene.get_child_count() == count_before + 1, "tutorial opens")
	var tut = scene.get_child(scene.get_child_count() - 1)
	for p in 5:
		check(tut.title_label.text.length() > 0, "tutorial page %d has a title" % (p + 1))
		tut.show_page(tut.page + 1)
	await process_frame
	check(not scene.tutorial_open, "tutorial closes after the last page")

	scene.open_guide()
	check(scene.guide_open, "pattern guide opens")
	scene.get_child(scene.get_child_count() - 1).close()
	check(not scene.guide_open, "pattern guide closes")
	for g in ["Run Master", "Triplet Trio", "Dragon Set", "Flush", "Seven Pairs"]:
		check(scene.GuideScript.short_for(g) != "", "guide explains scroll pattern %s" % g)

	# Boss level: one forced rule, no choice. Level 12 win offers endless or a new run.
	scene.start_run()
	scene.level_num = 4
	scene.show_karma()
	check(scene.karma_choices.size() == 1 and scene.karma_choices[0].get("boss", false), "level 4 is a boss with one forced rule")
	scene.level_num = 5
	scene.show_karma()
	check(scene.karma_choices.size() == 2, "level 5 offers two Karma cards")
	scene.level_num = 12
	scene.pick_karma(scene.karma_choices[0])
	scene.lvl.target = 1
	scene.lvl.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	scene.on_score()
	scene.on_result_continue()
	check(scene.state == "end" and scene.lvl.phase == 1, "level 12 can be won")
	scene.on_end_continue()
	check(scene.state == "karma" and scene.level_num == 13, "continuing after the final level goes to endless")
	var shop_lives_before: int = scene.lives
	scene.start_run()
	check(scene.run.coins == 4 and scene.mods.size() == 1 and scene.lives == 3 and shop_lives_before == 3, "new run: 4 coins, one starting mod")

	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _count_tiles(row: Node) -> int:
	var n := 0
	for col in row.get_children():
		var tiles: Node = col.get_child(1)
		n += tiles.get_child_count()
	return n
