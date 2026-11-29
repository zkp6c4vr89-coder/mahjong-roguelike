extends SceneTree
func _init() -> void:
	run.call_deferred()
func run() -> void:
	root.size = Vector2i(720, 1280)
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
	for i in 5:
		s.on_select(i)
	await create_timer(0.4).timeout
	s.on_play()
	await create_timer(2.4).timeout
	root.get_viewport().get_texture().get_image().save_png("/tmp/gamejam_shots/flame_port.png")
	quit(0)
