extends SceneTree
## Scoring-sequence test: godot --headless -s tests/seq_test.gd
## Checks: watching it through and skipping end on the same numbers; skip works at several moments;
## the animation never changes the score; reduced motion removes shake; speed divides durations.

const TuneScript := preload("res://scripts/ui/juice_tuning.gd")

var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	run.call_deferred()


func fresh(target_value: int):
	var scene = load("res://scenes/v1_main.tscn").instantiate()
	scene.run_seed = 7
	scene.skip_tutorial = true
	root.add_child(scene)
	await process_frame
	scene.pick_karma(scene.karma_choices[0])
	scene.lvl.target = target_value
	scene.lvl.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	return scene


func final_state(scene) -> Array:
	return [scene.r["chips"]["val"].text, scene.r["mult"]["val"].text, scene.r["big"].text,
		scene.r["total_line"].text, scene.r["stamp"].text, scene.r["button"].disabled]


func run() -> void:
	TuneScript.speed = 8.0   # fast, but the same code path
	# 1. Watch it through.
	var a = await fresh(1000)
	a.on_score()
	check(a.state == "result" and a.seq_running, "sequence starts on scoring")
	var guard := 0
	while a.seq_running and guard < 600:
		await process_frame
		guard += 1
	check(not a.seq_running and not a.r["button"].disabled, "sequence ends and shows the button on its own")
	var watched := final_state(a)
	var total_score: int = a.r_res["total"]
	check(a.r["big"].text == str(total_score) or a.r["big"].text.replace(",", "") == str(total_score), "slam shows the computed total")
	a.queue_free()
	await process_frame
	# 2. Skip at several moments: same final state as watching.
	for frames in [0, 3, 10, 25]:
		var b = await fresh(1000)
		b.on_score()
		for k in frames:
			await process_frame
		b.skip_result()
		check(not b.seq_running and not b.r["button"].disabled, "skip after %d frames ends the sequence" % frames)
		check(final_state(b) == watched, "skip after %d frames equals watching it through" % frames)
		b.queue_free()
		await process_frame
	# 3. A click (input event) skips too.
	var c = await fresh(1000)
	c.on_score()
	await process_frame
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	c._input(ev)
	check(not c.seq_running and not c.r["button"].disabled, "a click skips the sequence")
	c.queue_free()
	await process_frame
	# 4. Crossing the target: stamp appears, both ways.
	var d = await fresh(1)
	d.on_score()
	while d.seq_running:
		await process_frame
	check(d.r["stamp"].text == "CLEARED!" and d.r_crossed, "crossing the target stamps CLEARED (watched)")
	d.queue_free()
	await process_frame
	var e = await fresh(1)
	e.on_score()
	e.skip_result()
	check(e.r["stamp"].text == "CLEARED!", "crossing the target stamps CLEARED (skipped)")
	e.on_result_continue()
	check(e.state == "end" and e.lvl.phase == 1, "continuing after skip reaches the end screen")
	e.queue_free()
	await process_frame
	# 5. The animation never changes the score.
	var f = await fresh(1000)
	var expected: int = f.lvl.preview()["total"]
	f.on_score()
	check(f.lvl.total == expected, "score total is computed before the animation and unchanged by it")
	f.skip_result()
	check(f.lvl.total == expected, "skipping does not change the total")
	f.queue_free()
	await process_frame
	# 6. Continue mid-animation never leaves the sequence running.
	var g = await fresh(1000)
	g.on_score()
	g.on_result_continue()
	check(not g.seq_running, "continuing mid-sequence stops it")
	g.queue_free()
	await process_frame
	# 7. Settings: reduced motion removes shake; speed divides durations.
	TuneScript.reduced_motion = true
	var h = await fresh(1000)
	h.juice.shake(1.0)
	check(h.juice.trauma == 0.0, "reduced motion: no shake")
	TuneScript.reduced_motion = false
	h.juice.shake(0.5)
	check(h.juice.trauma == 0.5, "shake adds trauma")
	TuneScript.speed = 2.0
	check(is_equal_approx(TuneScript.t(1.0), 0.5), "speed 2x halves durations")
	TuneScript.speed = 1.0
	check(h.JuiceScript.fmt(1234567) == "1.2M" and h.JuiceScript.fmt(12345) == "12,345" and h.JuiceScript.fmt(999) == "999", "number formatting")
	h.queue_free()
	await process_frame
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
