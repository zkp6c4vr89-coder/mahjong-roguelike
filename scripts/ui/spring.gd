extends Node
## Spring follower: code moves the TARGET (position, scale, rotation) and the control follows it with a spring,
## so everything overshoots a little and settles (stiffness 180, damping 14; panels use 260 / 22).
## Also: lean in the direction of travel, juice_up(), idle sway, hover lift + scale, and the fake-3D card tilt.
## Attach to a Control whose parent is NOT a container (containers overwrite position).

const TuneScript := preload("res://scripts/ui/juice_tuning.gd")
const TILT_SHADER := preload("res://assets/shaders/card_tilt.gdshader")

var c: Control
var target_pos := Vector2.ZERO
var target_scale := 1.0
var target_rot := 0.0            ## radians
var pos := Vector2.ZERO          ## the sprung state (what the control shows, plus idle sway)
var scl := 1.0
var rot := 0.0
var vel := Vector2.ZERO
var svel := 0.0
var rvel := 0.0
var k := 180.0
var d := 14.0
var lean := true
var idle := false
var idle_amp_rot := 1.5          ## degrees
var idle_amp_y := 2.0            ## pixels
var idle_period := 3.5
var idle_phase := 0.0
var hover := false               ## lift + scale while the cursor is over it
var hover_lift := 12.0
var hover_scale := 1.05
var lift := 0.0                  ## extra lift from outside (selected = 24)
var lift_scale := 1.0            ## extra scale from outside (selected = 1.08)
var tilt_on := false
var tilt := Vector2.ZERO
var hovered := false
var _mat: ShaderMaterial
var _t := 0.0
var enabled := true
var pending_pos := Vector2.ZERO
var pending_t := 0.0
var base_scale := 1.0            ## the control's own fixed scale (a Charm card shrunk to fit a slot)
static var idle_scale := 1.0     ## idle motion is halved while a hand is scoring (set by the table)


static func attach(ctrl: Control, snap := true) -> Node:
	var s: Node = load("res://scripts/ui/spring.gd").new()
	s.c = ctrl
	ctrl.add_child(s)
	s.target_pos = ctrl.position
	s.pos = ctrl.position
	ctrl.pivot_offset = ctrl.size / 2.0
	ctrl.resized.connect(func(): ctrl.pivot_offset = ctrl.size / 2.0)
	s.idle_phase = randf() * TAU
	s.idle_period = randf_range(3.0, 4.0)
	ctrl.mouse_entered.connect(func(): s.hovered = true)
	ctrl.mouse_exited.connect(func(): s.hovered = false)
	return s


func pivot_offset_fix(p: Vector2) -> void:   ## a card drawn at its own size inside a smaller slot
	c.pivot_offset = p
	c.resized.connect(func(): c.pivot_offset = p)


func stiff() -> void:       ## panels: stiffer so they do not wobble
	k = 260.0
	d = 22.0


func go(p: Vector2) -> void:
	target_pos = p
	pending_t = 0.0


## Starts moving after `delay` seconds (the sort ripple: 0.02 s between neighbours).
func go_after(p: Vector2, delay: float) -> void:
	pending_pos = p
	pending_t = maxf(delay, 0.0001)


func snap_to(p: Vector2) -> void:
	target_pos = p
	pos = p
	vel = Vector2.ZERO
	if is_instance_valid(c):
		c.position = p


## Scale jumps to 1 + s and springs back; rotation jumps to +-r degrees (random sign) and springs back.
func juice_up(s: float = 0.2, r: float = 6.0) -> void:
	scl = target_scale * (1.0 + s)
	rot = target_rot + deg_to_rad(r) * (1.0 if randf() < 0.5 else -1.0)


func enable_tilt(card_size: Vector2, sheen: float = 0.0) -> void:
	tilt_on = true
	_mat = ShaderMaterial.new()
	_mat.shader = TILT_SHADER
	_mat.set_shader_parameter("card_size", card_size)
	_mat.set_shader_parameter("sheen_amount", sheen)
	c.material = _mat


func _process(delta: float) -> void:
	if not enabled or not is_instance_valid(c):
		return
	if pending_t > 0.0:
		pending_t -= delta * maxf(TuneScript.speed, 0.1)
		if pending_t <= 0.0:
			target_pos = pending_pos
	var speed: float = maxf(TuneScript.speed, 0.1)
	var dt: float = minf(delta, 1.0 / 30.0) * speed
	_t += delta
	var tp: Vector2 = target_pos
	var ts: float = target_scale * lift_scale
	var tr: float = target_rot
	if hover and hovered:
		tp += Vector2(0, -hover_lift)
		ts *= hover_scale
	tp += Vector2(0, -lift)
	if lean:
		tr += deg_to_rad(clampf(vel.x * 0.02, -12.0, 12.0))
	for i in 2:
		var h := dt / 2.0
		vel += (k * (tp - pos) - d * vel) * h
		pos += vel * h
		svel += (k * (ts - scl) - d * svel) * h
		scl += svel * h
		rvel += (k * (tr - rot) - d * rvel) * h
		rot += rvel * h
	var sway_pos := Vector2.ZERO
	var sway_rot := 0.0
	if idle and not TuneScript.reduced_motion:
		var ph: float = _t * TAU / idle_period + idle_phase
		sway_rot = deg_to_rad(sin(ph) * idle_amp_rot * idle_scale)
		sway_pos = Vector2(0, sin(ph * 0.8 + 1.3) * idle_amp_y * idle_scale)
	c.position = pos + sway_pos
	c.rotation = rot + sway_rot
	c.scale = Vector2.ONE * scl * base_scale
	if tilt_on and _mat != null:
		var want := Vector2.ZERO
		if hovered:
			var local: Vector2 = c.get_local_mouse_position()
			var n: Vector2 = (local / maxf(c.size.x, 1.0) - Vector2(0.5, 0.5 * c.size.x / maxf(c.size.y, 1.0)))
			want = Vector2(clampf((local.y / maxf(c.size.y, 1.0) - 0.5) * 2.0, -1.0, 1.0), clampf((local.x / maxf(c.size.x, 1.0) - 0.5) * -2.0, -1.0, 1.0)) * 0.9
		tilt = tilt.lerp(want, clampf(dt * 12.0, 0.0, 1.0))
		_mat.set_shader_parameter("tilt", tilt)
