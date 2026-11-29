extends SceneTree
## Sound system checks. Run: godot --headless --script tests/sfx_test.gd
var checks := 0
var failures := 0
const LevelsScript := preload("res://scripts/audio/sfx_levels.gd")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var sx = load("res://scripts/audio/sfx.gd").new()
	root.add_child(sx)
	await process_frame
	# Every file is found and grouped into the families the spec names.
	check(sx.families.has("coin") and sx.families["coin"].size() == 7, "coin = coin1..coin7 (7 variants)")
	check(sx.families["card"] == ["card1", "card3"], "card = card1 + card3 only")
	check(sx.families["glass"].size() == 6 and sx.families["voice"].size() == 11 and sx.families["crumple"].size() == 5, "glass 6, voice 11, crumple 5")
	check(sx.families["whoosh"].size() == 3, "whoosh = whoosh, whoosh1, whoosh2")
	check(sx.files.size() == 75, "75 sound files (%d)" % sx.files.size())
	# Never the same variant twice in a row.
	var same := false
	var prev := ""
	for i in 300:
		var f: String = sx.pick("coin")
		if f == prev:
			same = true
		prev = f
	check(not same, "a family never repeats its variant back to back")
	var seen := {}
	for i in 200:
		seen[sx.pick("voice")] = true
	check(seen.size() == 11, "every voice variant gets used")
	check(sx.pick("highlight2") == "highlight2" and sx.pick("chips2") == "chips2" and sx.pick("cardFan2") == "cardFan2", "exact file names play exactly that file")
	# Pitch: jitter within +-4%, exact when jitter is off.
	var lo := 9.0
	var hi := 0.0
	for i in 40:
		var p = sx.play("button", 1.0)
		lo = minf(lo, p.pitch_scale)
		hi = maxf(hi, p.pitch_scale)
		p.stop()
	check(lo >= 0.9599 and hi <= 1.0401 and hi - lo > 0.01, "jitter stays within 4%% and actually varies (%.3f..%.3f)" % [lo, hi])
	var pe = sx.play("chips", 1.18, 0.0, false)
	check(is_equal_approx(pe.pitch_scale, 1.18), "ladder pitch is exact (no jitter)")
	# Polyphony: 4 copies at most.
	for i in 10:
		sx.play("gong", 1.0, 0.0, true)
	var alive := 0
	for c in sx.get_children():
		if c is AudioStreamPlayer and c.playing and c.stream == sx._stream("gong"):
			alive += 1
	check(alive <= 4, "at most 4 copies of one sound at once (%d)" % alive)
	# Missing file: silent, warned once, no crash.
	var none = sx.play("no_such_sound")
	check(none == null and sx.warned.has("no_such_sound"), "a missing sound is silent and warned about once")
	sx.play("no_such_sound")
	# Levels table covers every family, buses exist.
	var missing: Array = []
	for fam in sx.families:
		var f0: String = sx.families[fam][0]
		if not (LevelsScript.LEVELS.has(f0) or LevelsScript.LEVELS.has(fam) or LevelsScript.LEVELS.has(sx._family_of(f0))):
			missing.append(fam)
	check(missing.is_empty(), "every sound has a level in sfx_levels.gd (missing: %s)" % str(missing))
	for b in ["Master", "Music", "SFX", "Ambience", "Voice"]:
		check(AudioServer.get_bus_index(b) >= 0, "bus %s exists" % b)
	check(sx.level_for("coin", "coin3") == -8.0 and sx.level_for("highlight1", "highlight1") == -4.0 and sx.level_for("ambientFire2", "ambientFire2") == -14.0, "levels match the spec table")
	# Loudness: every file is normalised to -1 dB peak (checked in the measurements file written offline).
	var meas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/sfx_measurements.json"))
	check(meas != null and meas.size() == 75, "measurements exist for all 75 files")
	var over := 0
	for k in sx.files:
		var f := FileAccess.open("res://assets/audio/sfx/%s.wav" % k, FileAccess.READ)
		if f == null:
			over += 1
			continue
		var bytes: PackedByteArray = f.get_buffer(f.get_length())   # the source WAV, not Godot's compressed import
		var peak := 0
		for i in range(44, bytes.size() - 1, 2):
			peak = maxi(peak, absi(bytes.decode_s16(i)))
		var db: float = 20.0 * log(maxf(float(peak), 1.0) / 32767.0) / log(10.0)
		if absf(db + 1.0) > 0.05:
			over += 1
			print("  level off: ", k, " ", db)
	check(over == 0, "every file peaks at about -1 dB")
	# Loops start together, stop cleanly.
	sx.loop_start("ambientFire1", 0.0, 0.01)
	sx.loop_start("ambientFire2", 0.0, 0.01)
	check(sx.loops.size() == 2, "two fire loops layer")
	sx.stop_all_loops(0.01)
	check(sx.loops.is_empty(), "stopping loops clears them")
	# Ducking returns to 0.
	sx.duck(-6.0, 0.05)
	check(sx.duck_db == -6.0, "duck drops 6 dB")
	await create_timer(0.2).timeout
	check(absf(sx.duck_db) < 0.01, "duck recovers")
	# Volume sliders move the bus.
	sx.set_volume("SFX", 0.5)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) + 6.02) < 0.1, "the SFX slider sets its bus")
	sx.set_volume("SFX", 1.0)

	# ---- every sound the game plays exists, every file is used (static scan of the call sites).
	var used := {}
	var rx := RegEx.new()
	rx.compile("\"([A-Za-z][A-Za-z0-9_]*)\"")
	for path in ["res://scripts/ui/ante_table.gd", "res://scripts/ui/look.gd", "res://scripts/ui/spirit.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for m in rx.search_all(src):
			var w: String = m.get_string(1)
			if sx.files.has(w) or sx.families.has(w):
				used[w] = true   # any quoted name that is a sound file or family counts as a call site
	for k in 3:
		used["ambientFire%d" % (k + 1)] = true   # started through loop_start("ambientFire%d" % ...)
	var played_here := FileAccess.get_file_as_string("res://scripts/ui/ante_table.gd")
	check(played_here.contains("_sfx(") and played_here.contains("loop_start(\"ambientFire%d\""), "the table scene plays sounds and starts the fire loops")
	var bad: Array = []
	# The reverse direction: every sound NAME passed to _sfx( / play( in the code must exist.
	var rx3 := RegEx.new()
	rx3.compile("(?:_sfx|\\.play|loop_start)\\(\"([A-Za-z][A-Za-z0-9_]*)\"")
	for path in ["res://scripts/ui/ante_table.gd", "res://scripts/ui/look.gd", "res://scripts/ui/spirit.gd"]:
		for m in rx3.search_all(FileAccess.get_file_as_string(path)):
			var nm: String = m.get_string(1)
			if not sx.has_sound(nm):
				bad.append(nm)
	check(bad.is_empty(), "every sound name used in code has a file (no file for: %s)" % str(bad))
	var unused: Array = []
	for n in sx.files:
		var fam: String = sx._family_of(n)
		if not (used.has(n) or used.has(fam)):
			unused.append(n)
	print("  files never played yet (waiting for features or music): ", unused)
	var allowed := ["ambientOrgan1", "introPad1", "splash_buildup", "whoosh_long", "magic_crumple", "voice"]   # music, boot and Ghost-pack sounds wait for their features
	var real_unused: Array = unused.filter(func(n): return not allowed.has(n) and not allowed.has(sx._family_of(n)))
	check(real_unused.is_empty(), "every file is played somewhere, or is on the 'waiting' list (%s)" % str(real_unused))
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
