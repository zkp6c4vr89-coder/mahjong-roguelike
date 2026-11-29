extends Control
## The Dice Spirit: Karma's die. Always on screen, reacts to events with a mood and a line.
## It is the game's voice (it teases, it sulks, it gloats) and the "boss" until real bosses exist.

const LookScript := preload("res://scripts/ui/look.gd")
const TuneSpeed := preload("res://scripts/ui/spirit_speed.gd")

enum Mood { IDLE, SMUG, HAPPY, SAD, SHOCKED }

const LINES := {
	"reels": [
		"Feeling lucky? I am. I rigged nothing.",
		"Pull the lever. Fortune loves the brave.",
		"Three reels, one dice. What could go wrong?",
	],
	"reel_good": [
		"Beginner's luck. It will not last.",
		"Ooh! I hate when that happens.",
	],
	"reel_bad": [
		"Ghosts! They follow me everywhere.",
		"Spooky. That one cost you.",
	],
	"reel_none": [
		"Nothing. Delicious.",
		"The reels shrug. So do I.",
		"Try again. Or do not. I enjoy both.",
	],
	"table": [
		"Three tables. One life. No pressure.",
		"Pick your hands carefully. I am watching.",
		"Beat the target or the run ends. Good luck.",
	],
	"shop": [
		"Spend it or hoard it. Both are mistakes.",
		"Welcome to my shop. Everything costs something.",
		"Interest rewards the patient. You are not patient.",
	],
	"buy": [
		"Good buy. Probably.",
		"Ooh. That one actually works.",
		"Sold. No returns. Well, half returns.",
	],
	"boss": [
		"No choices this time. Only rules.",
		"A boss. I made it just for you.",
	],
	"victory": [
		"You... won? I demand a rematch.",
		"Twelve levels. Fine. I am impressed. Briefly.",
	],
	"karma": [
		"Two fates on the table. Choose the one you can survive.",
		"I rolled these myself. Pick one. I dare you.",
		"Every pick has a price. I keep the receipts.",
	],
	"picked": [
		"Bold. Let's see if it pays off.",
		"Interesting. I would have picked the other one.",
		"Fate accepted. No refunds.",
	],
	"draw": [
		"Another tile. Will it help you? Doubtful.",
		"Draw, draw, draw. The wall is watching.",
		"Ooh, that one could be useful. Or not.",
	],
	"last_turn": [
		"Last draw. After this, I score you whether you like it or not.",
	],
	"discard": [
		"Throwing that away? Brave.",
		"Ouch. I liked that tile.",
		"Out it goes. The wall does not forgive.",
	],
	"complete": [
		"A COMPLETE hand?! ...Fine. Score it. Show off.",
	],
	"good_attempt": [
		"Hmm. That was actually decent.",
		"Fine, fine. Nicely built.",
		"Don't get cocky. There is more to go.",
	],
	"weak_attempt": [
		"That's all? The wall is laughing at you.",
		"A little thin. Try some actual sets.",
		"I've seen better hands on a broken table.",
	],
	"win": [
		"You cleared it. Don't let it go to your head.",
		"Level done. I'll roll something meaner next time.",
	],
	"fail": [
		"Target missed. That costs you a life.",
		"Short again. Shall I roll you something gentler?",
	],
	"over": [
		"Your run ends here. Come back when you've studied your sets.",
	],
	"help": [
		"Lost? Good. Read the guide, then try again.",
	],
}

## Generated mood images (assets/art/spirit). The body is identical in all of them; mood shows in the face and a glow.
const MOOD_FILES := {0: "idle", 1: "smug", 2: "happy", 3: "sad", 4: "shocked"}
const MOOD_GLOW := {0: Color(0, 0, 0, 0), 1: Color("e0b84a"), 2: Color("6fcf9f"), 3: Color("4f8fd6"), 4: Color("ff5a4f")}
static var _tex := {}

var mood := Mood.IDLE
var face: Control
var bubble: Label
var counter := 0


var bubble_panel: PanelContainer
var bubble_tween: Tween
const BUBBLE_SECONDS := 3.0
const CHARS_PER_SECOND := 40.0
const VOICE_PITCH := {0: 1.0, 1: 0.95, 2: 1.10, 3: 0.90, 4: 1.15}   ## idle, smug, happy, sad, shocked
var type_token := 0
var voice_enabled := true
## The Spirit is quiet. It changes mood on every event (the face still reacts) but only SPEAKS (bubble + voice)
## for these events: when the run is lost, when it is won, and in the tutorial.
const SPEAKS := ["over", "victory", "tutorial"]
var force_speak := false
var portrait_mode := false      ## the bubble drops down-left of the small corner Spirit instead of rising to its right


func _bubble_pos() -> Vector2:
	if portrait_mode:
		return Vector2(size.x - bubble_panel.size.x, size.y + 6.0)
	return Vector2(236, -bubble_panel.size.y - 4.0)


func _ready() -> void:
	custom_minimum_size = Vector2(0, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = Control.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(_draw_face)
	add_child(face)
	bubble_panel = LookScript.panel(Color("f7f0dd"), Color("cfc4a6"), 12, 10)
	bubble_panel.custom_minimum_size = Vector2(230, 0)
	bubble_panel.size = Vector2(230, 60)
	bubble_panel.position = Vector2(120, -26)
	bubble_panel.z_index = 20
	bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_panel.modulate.a = 0.0
	add_child(bubble_panel)
	bubble = LookScript.para("", 16, LookScript.INK)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_panel.add_child(bubble)


## Picks a line for the event (cycling, so the same line does not repeat back to back).
## The bubble pops out for a few seconds, then fades.
func say(event: String, new_mood: int = Mood.IDLE) -> void:
	mood = new_mood
	var options: Array = LINES.get(event, [""])
	counter += 1
	if bubble != null and not (SPEAKS.has(event) or force_speak):
		bubble.text = ""
		bubble_panel.modulate.a = 0.0
		type_token += 1
	elif bubble != null:
		bubble.text = options[counter % options.size()]
		bubble_panel.reset_size()
		bubble_panel.position = _bubble_pos()
		if bubble_tween != null:
			bubble_tween.kill()
		bubble_panel.modulate.a = 1.0
		bubble_panel.scale = Vector2(0.85, 0.85)
		bubble_panel.pivot_offset = Vector2(0, bubble_panel.size.y)
		bubble_panel.size.x = 230.0
		bubble_tween = create_tween()
		bubble_tween.tween_property(bubble_panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if event != "over" and event != "victory":   # the end-of-run lines stay up
			bubble_tween.tween_interval(BUBBLE_SECONDS)
			bubble_tween.tween_property(bubble_panel, "modulate:a", 0.0, 0.5)
		_type_line(bubble.text)
	if face != null:
		face.queue_redraw()


## The line types in at 40 characters a second with one voice blip every 2 characters (spaces skipped).
func _type_line(text: String) -> void:
	type_token += 1
	var tok := type_token
	bubble.visible_characters = 0
	var sx = get_node_or_null("/root/Sfx")
	if sx != null and voice_enabled and is_inside_tree():
		sx.play("paper1")
	var n := text.length()
	var count := 0
	for i in n:
		if tok != type_token or not is_inside_tree():
			return
		bubble.visible_characters = i + 1
		if text[i] != " ":
			count += 1
			if count % 2 == 0 and sx != null and voice_enabled:
				sx.play("voice", float(VOICE_PITCH.get(mood, 1.0)) * randf_range(0.9, 1.1), 0.0, false)
		await get_tree().create_timer(1.0 / CHARS_PER_SECOND / maxf(TuneSpeed.speed(), 0.1)).timeout
	if tok == type_token:
		bubble.visible_characters = -1


## Speaks a given line (the tutorial). Same bubble and voice as a spoken event.
func say_line(text: String, new_mood: int = Mood.IDLE) -> void:
	mood = new_mood
	counter += 1
	if bubble != null:
		bubble.text = text
		bubble_panel.reset_size()
		bubble_panel.position = _bubble_pos()
		bubble_panel.modulate.a = 1.0
		_type_line(text)
	if face != null:
		face.queue_redraw()


func current_text() -> String:
	return bubble.text if bubble != null else ""


static func mood_texture(m: int) -> Texture2D:
	if _tex.has(m):
		return _tex[m]
	var path: String = "res://assets/art/spirit/%s.png" % MOOD_FILES.get(m, "idle")
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex[m] = t
	return t


func _draw_face() -> void:
	var tex := mood_texture(mood)
	if tex != null:
		var size0: Vector2 = face.size
		var ts: Vector2 = tex.get_size()
		var sc: float = minf(size0.x / ts.x, size0.y / ts.y)
		var dest := Vector2(ts.x * sc, ts.y * sc)
		var pos := Vector2((size0.x - dest.x) / 2.0, size0.y - dest.y)
		var glow: Color = MOOD_GLOW.get(mood, Color(0, 0, 0, 0))
		if glow.a > 0.0:
			for k in 3:
				face.draw_circle(Vector2(size0.x / 2.0, size0.y / 2.0), dest.y * (0.62 - 0.1 * k), Color(glow.r, glow.g, glow.b, 0.16))
		face.draw_texture_rect(tex, Rect2(pos, dest), false)
		return
	var size: Vector2 = face.size
	var c := size / 2.0
	var s := minf(size.x, size.y) * 0.78
	var r := Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s))
	var body := Color("8e44ad")
	if mood == Mood.HAPPY:
		body = Color("2e8b57")
	elif mood == Mood.SAD:
		body = Color("5b6b8c")
	elif mood == Mood.SHOCKED:
		body = Color("d4572e")
	face.draw_style_box(LookScript.box(Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 22, 0, 0), Rect2(r.position + Vector2(3, 6), r.size))
	face.draw_style_box(LookScript.box(body, Color.WHITE, 22, 4, 0), r)
	var eye_y := r.position.y + s * 0.36
	var ex := s * 0.2
	for sx in [-1.0, 1.0]:
		var p := Vector2(c.x + sx * ex, eye_y)
		face.draw_circle(p, s * 0.11, Color.WHITE)
		var pupil := Vector2(0, 0)
		if mood == Mood.SMUG:
			pupil = Vector2(s * 0.03, s * 0.02)
		elif mood == Mood.SAD:
			pupil = Vector2(0, s * 0.035)
		face.draw_circle(p + pupil, s * (0.045 if mood == Mood.SHOCKED else 0.06), LookScript.INK)
	var my := r.position.y + s * 0.7
	var mw := s * 0.2
	match mood:
		Mood.HAPPY:
			face.draw_arc(Vector2(c.x, my - s * 0.06), mw, 0.15, PI - 0.15, 20, Color.WHITE, 4.0)
		Mood.SAD:
			face.draw_arc(Vector2(c.x, my + s * 0.1), mw, PI + 0.3, TAU - 0.3, 20, Color.WHITE, 4.0)
		Mood.SMUG:
			face.draw_line(Vector2(c.x - mw, my), Vector2(c.x + mw * 0.6, my), Color.WHITE, 4.0)
			face.draw_line(Vector2(c.x + mw * 0.6, my), Vector2(c.x + mw, my - s * 0.05), Color.WHITE, 4.0)
		Mood.SHOCKED:
			face.draw_circle(Vector2(c.x, my), s * 0.07, Color.WHITE)
			face.draw_circle(Vector2(c.x, my), s * 0.04, LookScript.INK)
		_:
			face.draw_line(Vector2(c.x - mw * 0.7, my), Vector2(c.x + mw * 0.7, my), Color.WHITE, 4.0)
