extends RefCounted
## Saving. Web: localStorage under three fixed keys, read with getItem only (never enumerated, because GamePix's sync
## only covers known keys). Desktop: the same three keys as files in user://. Never uses user:// on web.

const KEYS := ["mahjong_settings", "mahjong_progress", "mahjong_run"]


static func _ls() -> JavaScriptObject:
	if not OS.has_feature("web"):
		return null
	var w := JavaScriptBridge.get_interface("window")
	return w.localStorage if w != null else null


static func read(key: String) -> Dictionary:
	assert(KEYS.has(key))
	var text := ""
	var ls := _ls()
	if ls != null:
		var v = ls.getItem(key)
		text = str(v) if v != null else ""
	else:
		var path := "user://%s.json" % key
		if FileAccess.file_exists(path):
			text = FileAccess.get_file_as_string(path)
	if text == "":
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


static func write(key: String, data: Dictionary) -> void:
	assert(KEYS.has(key))
	var text := JSON.stringify(data)
	var ls := _ls()
	if ls != null:
		ls.setItem(key, text)
	else:
		var f := FileAccess.open("user://%s.json" % key, FileAccess.WRITE)
		if f != null:
			f.store_string(text)


static func clear(key: String) -> void:
	assert(KEYS.has(key))
	var ls := _ls()
	if ls != null:
		ls.removeItem(key)
	else:
		var path := "user://%s.json" % key
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## ConfigFile-shaped settings stored in the "mahjong_settings" key (text form), so existing code keeps its API.
static func has_cfg() -> bool:
	return not read("mahjong_settings").is_empty()


static func load_cfg(cf: ConfigFile) -> int:
	var d := read("mahjong_settings")
	if d.is_empty() or not d.has("cfg"):
		return ERR_FILE_NOT_FOUND
	return cf.parse(str(d["cfg"]))


static func save_cfg(cf: ConfigFile) -> int:
	write("mahjong_settings", {"cfg": cf.encode_to_text()})
	return OK
