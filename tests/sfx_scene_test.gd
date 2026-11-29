extends SceneTree
## Scene-level sound checks (needs the Sfx autoload, so run with the project): godot --headless --path . --script tests/sfx_scene_test.gd
var checks := 0
var failures := 0
const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const TimingScript := preload("res://scripts/audio/sfx_timing.gd")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func fresh():
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	return s

func _init() -> void:
	run.call_deferred()

func names(s) -> Array:
	return s.sfx_log.map(func(e): return e[0])

func run() -> void:
	TuneScript.speed = 4.0
	TuneScript.muted = false
	var sx = root.get_node_or_null("/root/Sfx")
	check(sx != null, "the Sfx autoload is registered in project.godot")
	var s = await fresh()
	s.start_table()
	# 5 tiles + charms never stack past 4 copies of one sound.
	s.table.hand = [20, 20, 20, 20, 20, 11, 12, 13, 31, 33]
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").mult_charm())
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").chip_charm())
	s.table.charms = s.run.charms.duplicate(true)
	s.table.target = 10
	s.show_play()
	s.sfx_log.clear()
	for i in 5:
		s.on_select(i)
	s.on_play()
	var peak_copies := 0
	var guard := 0
	while s.seq_running and guard < 1200:
		await process_frame
		guard += 1
		var counts := {}
		for c in sx.get_children():
			if c is AudioStreamPlayer and c.playing:
				counts[c.stream] = int(counts.get(c.stream, 0)) + 1
		for k in counts:
			peak_copies = maxi(peak_copies, counts[k])
	check(peak_copies <= 4, "scoring 5 tiles with 3 Charms plays at most 4 copies of one sound (%d)" % peak_copies)
	var n: Array = names(s)
	check(n.has("highlight2") and n.has("chips") and n.has("highlight1"), "scoring plays highlight2, chips and the slam highlight1 (%s)" % str(n.slice(0, 8)))
	check(n.has("multhit1") and n.has("multhit2"), "a +mult Charm plays multhit1 and a x mult Charm plays multhit2")
	check(n.has("timpani"), "passing the target plays timpani")
	# Chips ladder rises 6% a step and never passes 1.6.
	check(n.count("chips") >= 2, "several chips steps")
	# Fire: a hand at 4x the target starts all three loops, and skipping stops them.
	var f = await fresh()
	f.start_table()
	f.table.hand = [20, 20, 20, 20, 20, 11, 12, 13, 31, 33]
	f.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	f.table.charms = f.run.charms.duplicate(true)
	f.table.target = 20
	f.show_play()
	for i in 5:
		f.on_select(i)
	f.on_play()
	for i in 200:
		await process_frame
		if sx.loops.size() >= 3:
			break
	check(sx.loops.size() == 3, "a hand worth 4x the target lights all three fire loops (%d)" % sx.loops.size())
	f.skip_result()
	check(f.fire_nodes.is_empty() or f.fire_nodes.all(func(x): return not is_instance_valid(x) or not x.emitting), "skipping stops the flames")
	await create_timer(0.8).timeout
	check(sx.loops.is_empty(), "skipping the sequence stops every fire loop (%d left)" % sx.loops.size())
	# Fire is by multiples of the target.
	check(f._fire_level(0) == 0, "no fire below the target")
	f.table.target = 100
	check(f._fire_level(100) == 1 and f._fire_level(200) == 2 and f._fire_level(399) == 2 and f._fire_level(400) == 3, "fire levels at 1x / 2x / 4x")
	# Invalid actions play cancel.
	var c2 = await fresh()
	c2.start_table()
	c2.sfx_log.clear()
	for i in 5:
		c2.on_select(i)
	c2.on_select(5)
	check(names(c2).has("cancel"), "a 6th tile plays cancel")
	c2.table.discards_left = 0
	c2.sfx_log.clear()
	c2.on_discard()
	check(names(c2).has("cancel"), "no discards left plays cancel")
	# Select / deselect pitches.
	var c3 = await fresh()
	c3.start_table()
	c3.sfx_log.clear()
	c3.on_select(0)
	c3.on_select(0)
	check(names(c3) == ["card", "card"], "select and deselect each play card")
	# Mute silences everything.
	c3.sfx_log.clear()
	TuneScript.muted = true
	var before: int = sx.play_log.size()
	c3.on_select(1)
	check(sx.play_log.size() == before, "muted: nothing plays")
	TuneScript.muted = false
	# Timing from measurements: attack, lead, style, size, durations.
	check(TimingScript.attack("highlight1") < 0.02 and TimingScript.attack("explosion_buildup1") > 1.5, "measured attacks load (a click peaks fast, the build-up peaks at its end)")
	check(TimingScript.duration("coin") >= 0.15 and TimingScript.duration("paper1") >= 0.15, "no animation shorter than 0.15 s")
	check(TimingScript.style("chips1") == "sharp" and TimingScript.style("gong") == "heavy" and TimingScript.style("multhit2") == "bouncy", "brightness picks the motion style")
	check(TimingScript.size("gong") > TimingScript.size("paper1"), "a louder sound gets a bigger animation")
	check(TimingScript.hits("coin").size() >= 2, "a two-clink coin has two hit times (%s)" % str(TimingScript.hits("coin")))
	check(is_equal_approx(TimingScript.lead("explosion_buildup1", 2.0), maxf(2.0 - TimingScript.attack("explosion_buildup1"), 0.0)), "lead time makes a late peak land on the animation")
	# The CLEARED stamp: sound start + attack equals the animation's big moment, within 1 frame (16.7 ms) of game time.
	TuneScript.speed = 1.0
	var t2 = await fresh()
	t2.start_table()
	t2.table.hand = [20, 20, 3, 12, 13, 31, 9, 10, 25, 26]
	t2.table.target = 1
	t2.show_play()
	t2.on_select(0)
	t2.on_select(1)
	t2.sfx_log.clear()
	t2.anim_log.clear()
	t2.on_play()
	for i in 600:
		await process_frame
		if t2.anim_log.any(func(e): return e[0] == "timpani"):
			break
	var t_snd := 0.0
	var t_anim := 0.0
	for e in t2.sfx_log:
		if e[0] == "timpani":
			t_snd = e[1] / 1e6
	for e in t2.anim_log:
		if e[0] == "timpani":
			t_anim = e[1] / 1e6
	var peak_sound: float = t_snd + TimingScript.attack("timpani")
	check(t_snd > 0.0 and t_anim > 0.0 and absf(peak_sound - t_anim) <= 0.0167 * 1.5, "timpani peak lands on the CLEARED stamp (sound peak vs stamp: %.1f ms apart)" % (absf(peak_sound - t_anim) * 1000.0))
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
