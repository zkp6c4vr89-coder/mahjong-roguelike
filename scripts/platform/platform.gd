extends Node
## The only place that talks to the GamePix SDK (through JavaScriptBridge). On desktop every call does nothing.
## Pause/resume: the game tree stops and every audio bus is muted; resume restores audio only if the player's own
## sound setting is on. Both handlers are safe to call twice. Clicking outside the iframe (focus loss) never pauses.

signal paused
signal resumed

var on_web := false
var is_paused := false
var loaded_called := false
var game_started := false
var lang := "en"
var player_sound_on := true         ## the player's own setting; the page-level mute never overrides it
var _pause_cb: JavaScriptObject
var _resume_cb: JavaScriptObject
var _vis_cb: JavaScriptObject
var _prev_mute := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	on_web = OS.has_feature("web")
	if not on_web:
		return
	lang = _read_lang()
	_register_events()
	log_bus_states("platform_ready")


func log_bus_states(trigger: String) -> void:
	if not on_web:
		return
	var parts: Array = []
	for i in AudioServer.bus_count:
		parts.append("%s[mute=%s,db=%.1f]" % [AudioServer.get_bus_name(i), str(AudioServer.is_bus_mute(i)), AudioServer.get_bus_volume_db(i)])
	print("[AudioBus] %s: %s (player_sound_on=%s, is_paused=%s)" % [trigger, ", ".join(parts), str(player_sound_on), str(is_paused)])


func _gp() -> JavaScriptObject:
	if not on_web:
		return null
	var w := JavaScriptBridge.get_interface("window")
	return w.GamePix if w != null and w.GamePix != null else null


func _read_lang() -> String:
	var gp := _gp()
	if gp == null:
		return "en"
	var l = gp.lang()
	return "en" if l == null or str(l) != "en" else "en"   # English only for now; anything else falls back


func _register_events() -> void:
	_pause_cb = JavaScriptBridge.create_callback(func(_a): pause_game())
	_resume_cb = JavaScriptBridge.create_callback(func(_a): resume_game())
	_vis_cb = JavaScriptBridge.create_callback(func(_a):
		var doc := JavaScriptBridge.get_interface("document")
		if doc != null and doc.hidden:
			pause_game()
		else:
			resume_game())
	var gp := _gp()
	if gp != null and gp.events != null:
		gp.events.on("pause", _pause_cb)
		gp.events.on("resume", _resume_cb)
	var doc := JavaScriptBridge.get_interface("document")
	if doc != null:
		doc.addEventListener("visibilitychange", _vis_cb)


## Stops timers, tweens, springs and animation (the tree pauses) and mutes every bus.
func pause_game() -> void:
	if is_paused:
		return
	is_paused = true
	get_tree().paused = true
	_prev_mute.clear()
	for i in AudioServer.bus_count:
		_prev_mute[i] = AudioServer.is_bus_mute(i)
		AudioServer.set_bus_mute(i, true)
	log_bus_states("pause_game")
	paused.emit()


func resume_game() -> void:
	if not is_paused:
		return
	is_paused = false
	get_tree().paused = false
	# Each bus goes back to how it was before the pause. The master bus was already muted if the player's own
	# sound setting is off, so audio only returns when the player wants it.
	for i in AudioServer.bus_count:
		var m: bool = bool(_prev_mute.get(i, false))
		if i == 0:
			m = not player_sound_on
		AudioServer.set_bus_mute(i, m)
	if on_web:
		var w := JavaScriptBridge.get_interface("window")
		if w != null and w.__resumeAllAudio != null:
			w.__resumeAllAudio()
	log_bus_states("resume_game")
	resumed.emit()


## The title screen has drawn its first frame.
func loaded() -> void:
	if loaded_called:
		return
	loaded_called = true
	var gp := _gp()
	if gp != null and gp.lifecycle != null:
		gp.lifecycle.loaded()


## The player starts their first table. Once.
func game_start() -> void:
	if game_started:
		return
	game_started = true
	var gp := _gp()
	if gp != null and gp.lifecycle != null:
		gp.lifecycle.gameStart()


func happy(kind: String) -> void:
	var gp := _gp()
	if gp != null and loaded_called:
		gp.happyMoment(kind)


func sad(kind: String) -> void:
	var gp := _gp()
	if gp != null and loaded_called:
		gp.sadMoment(kind)
