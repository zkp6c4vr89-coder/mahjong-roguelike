extends SceneTree
## Renders screenshots of the real scene to /tmp/gamejam_shots (needs a window, not --headless):
##   godot --path . -s tests/shots.gd

const OUT := "/tmp/gamejam_shots"


func _init() -> void:
	run.call_deferred()


func snap(name: String) -> void:
	await process_frame
	await process_frame
	await create_timer(1.2).timeout
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [OUT, name])


func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280, 720)
	var scene = load("res://scenes/v1_main.tscn").instantiate()
	scene.run_seed = 7
	scene.skip_tutorial = true
	root.add_child(scene)
	await process_frame

	await snap("1_karma")

	scene.pick_karma(scene.karma_choices[0])
	await snap("2_play_start")

	scene.on_draw()
	await snap("3_play_drawn")

	scene.lvl.hand = [0,1,2, 9,9,9, 11,12,13, 27,27,27, 22, 32, 5, 19]
	scene.refresh()
	scene.on_select(13)
	scene.on_select(14)
	scene.on_select(15)
	await snap("4_play_selected")

	scene.lvl.hand = [0,1,2, 0,1,2, 3,4,5, 3,4,5, 8, 8]
	scene.on_score()
	await snap("5_result")
	scene.on_result_continue()
	scene.run.coins = 14
	scene.lvl.phase = 1
	scene.state = "end"
	scene.on_end_continue()
	await snap("8_shop")
	scene.open_guide()
	await snap("11_guide")
	scene.get_child(scene.get_child_count() - 1).close()
	scene.level_num = 4
	scene.show_karma()
	await snap("9_boss")
	scene.level_num = 12
	scene.lvl.phase = 1
	scene.state = "end"
	scene.show_end()
	await snap("10_victory")

	scene.open_tutorial()
	await snap("6_tutorial_1")
	var tut = scene.get_child(scene.get_child_count() - 1)
	tut.show_page(1)
	await snap("7_tutorial_2")

	quit(0)
