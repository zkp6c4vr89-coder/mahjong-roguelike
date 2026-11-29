extends SceneTree
func _init() -> void:
	run.call_deferred()
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag: String = args[0] if args.size() > 0 else "dev"
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	await process_frame
	s.start_table()
	await create_timer(1.2).timeout
	s.on_select(0); s.on_select(1); s.on_select(2)
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png("/tmp/gamejam_shots/%s.png" % tag)
	quit(0)
