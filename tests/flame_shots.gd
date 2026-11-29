extends SceneTree
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func snap(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, n])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280, 720)
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	await process_frame

	s.start_table()
	s.table.target = 200
	var CC = load("res://scripts/core/hand_eval_charms.gd")
	s.run.add_charm(CC.mult_charm())
	s.run.add_charm(CC.x_charm())
	s.table.charms = s.run.charms.duplicate(true)
	s.show_play()

	# Select 5 tiles
	for i in 5:
		s.on_select(i)
	await create_timer(0.4).timeout

	s.on_play()

	# 1. Capture during gold plate formation and trail
	await create_timer(1.2).timeout
	await snap("fire_1_plate_trail")

	# 2. Capture mid-flight / fire ignition
	await create_timer(0.4).timeout
	await snap("fire_2_flames_blazing")

	# 3. Capture CLEARED shockwave and fireworks burst
	await create_timer(0.8).timeout
	await snap("fire_3_cleared_shockwave")

	quit(0)
