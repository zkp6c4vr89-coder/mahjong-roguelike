extends Node
## The one place gameplay code asks for a sound: Sfx.play("coin", pitch, volume_db).
## - A name with numbered files is a family ("coin" = coin1..coin7): a random variant, never the same twice in a row.
## - Every play gets +-4% pitch jitter unless the caller passes jitter=false (ladders decide their pitch exactly).
## - At most 4 copies of one sound at once; a fifth steals the oldest.
## - Buses: Master, Music, SFX, Ambience, Voice (each with a volume), ducking for the slam and the target cross.
## - A missing file is silent and warned about once. The game never breaks on a missing sound.

const LevelsScript := preload("res://scripts/audio/sfx_levels.gd")
const DIR := "res://assets/audio/sfx/"
const MAX_COPIES := 4
const JITTER := 0.04
const BUSES := ["Music", "SFX", "Ambience", "Voice"]

var families := {}          ## family -> Array of file names (no extension)
var files := {}             ## every file name -> true
var streams := {}           ## file name -> AudioStream
var last_variant := {}      ## family -> last file played
var active := {}            ## sound key -> Array of AudioStreamPlayer, oldest first
var loops := {}             ## loop name -> AudioStreamPlayer
var warned := {}
var user_db := {"Master": 0.0, "Music": 0.0, "SFX": 0.0, "Ambience": 0.0, "Voice": 0.0}
var duck_db := 0.0
var play_log: Array = []    ## [name, file] of recent plays (tests read this)
var rng := RandomNumberGenerator.new()
var duck_tween: Tween


func _ready() -> void:
	rng.randomize()
	_make_buses()
	_scan()
	_apply_volumes()


func _make_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")


func _scan() -> void:
	families.clear()
	files.clear()
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		var base := f
		if f.ends_with(".import"):
			base = f.trim_suffix(".import")
		if not (base.ends_with(".wav") or base.ends_with(".ogg")):
			continue
		var n := base.get_basename()
		files[n] = true
	for n in files:
		var fam := _family_of(n)
		if not families.has(fam):
			families[fam] = []
		families[fam].append(n)
	for fam in families:
		families[fam].sort()


## "coin3" -> "coin", "whoosh1" -> "whoosh", "magic_crumple3" -> "magic_crumple"; "highlight1" -> "highlight".
static func _family_of(n: String) -> String:
	var i := n.length()
	while i > 0 and n[i - 1] >= "0" and n[i - 1] <= "9":
		i -= 1
	return n.substr(0, i) if i > 0 else n


func has_sound(sound: String) -> bool:
	return files.has(sound) or (families.has(sound) and families[sound].size() > 0)


## Families with more than one file, or a spec-named family, are picked at random. Exact file names play that file.
func pick(sound: String) -> String:
	var fam: Array = families.get(sound, [])
	if files.has(sound) and (fam.size() <= 1 or not _is_family_name(sound)):
		return sound
	if fam.is_empty():
		return sound if files.has(sound) else ""
	if fam.size() == 1:
		return fam[0]
	var prev: String = last_variant.get(sound, "")
	var choices: Array = fam.filter(func(x): return x != prev)
	var f: String = choices[rng.randi() % choices.size()]
	last_variant[sound] = f
	return f


## "whoosh", "coin", "card", "glass", "voice", "crumple" are families; "highlight2", "chips2", "cardFan2" are exact files.
func _is_family_name(sound: String) -> bool:
	return families.has(sound) and not (sound.length() > 0 and sound[sound.length() - 1] >= "0" and sound[sound.length() - 1] <= "9")


func _stream(file: String) -> AudioStream:
	if streams.has(file):
		return streams[file]
	var s: AudioStream = null
	for ext in [".ogg", ".wav"]:
		var p: String = DIR + file + ext
		if ResourceLoader.exists(p):
			s = load(p)
			break
	streams[file] = s
	return s


func level_for(sound: String, file: String) -> float:
	var L: Dictionary = LevelsScript.LEVELS
	if L.has(file):
		return float(L[file])
	if L.has(sound):
		return float(L[sound])
	var fam := _family_of(file)
	return float(L.get(fam, -8.0))


func bus_for(sound: String, file: String) -> String:
	var B: Dictionary = LevelsScript.BUS
	if B.has(file):
		return B[file]
	if B.has(sound):
		return B[sound]
	return B.get(_family_of(file), "SFX")


## Plays one sound. Returns the player (or null when silent). jitter=false makes the pitch exact.
func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, jitter: bool = true) -> AudioStreamPlayer:
	var file := pick(sound)
	if file == "":
		_warn(sound)
		return null
	var st := _stream(file)
	if st == null:
		_warn(file)
		return null
	play_log.append([sound, file])
	if play_log.size() > 64:
		play_log.pop_front()
	var key := file if not families.has(sound) else sound
	var list: Array = active.get(key, [])
	list = list.filter(func(p): return is_instance_valid(p) and p.playing)
	while list.size() >= MAX_COPIES:
		var old: AudioStreamPlayer = list.pop_front()
		old.stop()
		old.queue_free()
	var p := AudioStreamPlayer.new()
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	p.stream = st
	p.bus = bus_for(sound, file)
	p.volume_db = level_for(sound, file) + volume_db
	p.pitch_scale = clampf(pitch * (1.0 + (rng.randf_range(-JITTER, JITTER) if jitter else 0.0)), 0.25, 4.0)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	if OS.has_feature("web"):
		print("[Sfx.play] sound=", sound, " file=", file, " bus=", p.bus, " vol_db=", p.volume_db, " playing=", p.playing)
	list.append(p)
	active[key] = list
	return p


func _warn(name: String) -> void:
	if not warned.has(name):
		warned[name] = true
		push_warning("Sfx: no sound file for '%s'" % name)


## Longest-running ambience (the fire loops): start them at the SAME position so they layer cleanly.
func loop_start(sound: String, position: float = 0.0, fade: float = 0.3, extra_db: float = 0.0) -> void:
	if loops.has(sound) and is_instance_valid(loops[sound]):
		return
	var st := _stream(sound)
	if st == null:
		_warn(sound)
		return
	if st is AudioStreamWAV:
		st = st.duplicate()
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = int(st.get_length() * st.mix_rate)
	var p := AudioStreamPlayer.new()
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	p.stream = st
	p.bus = bus_for(sound, sound)
	var target_db: float = level_for(sound, sound) + extra_db
	p.volume_db = -60.0
	add_child(p)
	p.play(position)
	create_tween().tween_property(p, "volume_db", target_db, maxf(fade, 0.01))
	loops[sound] = p


func loop_stop(sound: String, fade: float = 0.8) -> void:
	if not loops.has(sound):
		return
	var p: AudioStreamPlayer = loops[sound]
	loops.erase(sound)
	if not is_instance_valid(p):
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, maxf(fade, 0.01))
	tw.tween_callback(p.queue_free)


func stop_all_loops(fade: float = 0.3) -> void:
	for k in loops.keys():
		loop_stop(k, fade)


## Music and Ambience drop 6 dB (or fully) and recover over `recover` seconds.
func duck(db: float = -6.0, recover: float = 0.4) -> void:
	if duck_tween != null:
		duck_tween.kill()
	duck_db = db
	_apply_volumes()
	duck_tween = create_tween()
	duck_tween.tween_method(func(v: float):
		duck_db = v
		_apply_volumes(), db, 0.0, maxf(recover, 0.01))


func set_volume(bus: String, linear: float) -> void:
	user_db[bus] = linear_to_db(clampf(linear, 0.0, 1.0)) if linear > 0.001 else -80.0
	_apply_volumes()


func get_volume(bus: String) -> float:
	return db_to_linear(user_db.get(bus, 0.0))


func _apply_volumes() -> void:
	for b in user_db:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			continue
		var extra := duck_db if (b == "Music" or b == "Ambience") else 0.0
		AudioServer.set_bus_volume_db(i, user_db[b] + extra)
