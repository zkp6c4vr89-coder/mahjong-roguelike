extends SceneTree
## Screenshots of the Balatro-style screens (needs a window): godot --path . -s tests/ante_shots.gd
const OUT := "/tmp/gamejam_shots"

func _init() -> void:
	run.call_deferred()

func snap(name: String) -> void:
	await process_frame
	await process_frame
	await create_timer(0.9).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, name])

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280, 720)
	var s = load("res://scenes/main.tscn").instantiate()
	s.run_seed = 7
	s.skip_tutorial = true
	s.reels_enabled = false
	root.add_child(s)
	await process_frame
	await snap("a1_select")
	s.start_table()
	s.table.hand = [11, 12, 13, 15, 15, 20, 20, 20, 31, 33]
	s.on_select(0)
	s.on_select(1)
	s.on_select(2)
	s.on_select(3)
	s.on_select(4)
	await snap("a2_play")
	s.picked.clear()
	s.on_select(5)
	s.on_select(6)
	s.on_select(7)
	s.table.target = 500
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").mult_charm())
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	s.table.charms = s.run.charms.duplicate(true)
	s.show_play()
	s.picked.clear()
	s.on_select(5)
	s.on_select(6)
	s.on_select(7)
	await snap("a2b_play_selected")
	s.on_play()
	await create_timer(0.9).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3_scoring_mid.png" % OUT)
	await create_timer(0.6).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3a_plate_forms.png" % OUT)
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3b_scoring_slam.png" % OUT)
	await create_timer(0.35).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3c_plate_flying.png" % OUT)
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3d_points_landed.png" % OUT)
	await create_timer(2.5).timeout
	await snap("a4_result")
	s.table.target = 1
	s.on_select(0)
	s.on_play()
	s.skip_result()
	await create_timer(0.5).timeout
	await snap("a5_cashout")
	s.run.money = 17
	s.on_cashout_continue()
	await snap("a6_shop")
	s.open_guide()
	await snap("a7_guide")
	# batch 2 screens
	s.get_child(s.get_child_count() - 1).close()
	s.run.fortunes = ["raise"]
	s.run.money = 20
	s._render_shop()
	await snap("b1_shop_fortune")
	s.open_fortune_picker(0)
	await snap("b2_fortune_picker")
	s.close_fortune_picker()
	s.run.table_index = 2
	s.show_select()
	await snap("b3_boss_select")
	s.start_table()
	await snap("b4_boss_play")
	s.open_tutorial()
	await snap("b5_tutorial")
	s.get_child(s.get_child_count() - 1).close()
	s.run.table_index = 0
	s.run.money = 30
	s.state = "cashout"
	s.on_cashout_continue()
	s.shop.buy_pack(0)
	s.open_pack_overlay()
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/c0_pack_flying.png" % OUT)
	await create_timer(0.9).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/c1_pack_open.png" % OUT)
	await create_timer(0.9).timeout
	s._pack_select(s.pack_cards[1])
	await create_timer(0.6).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/c1b_pack_selected.png" % OUT)
	s._pack_skip()
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/c1c_pack_dissolve.png" % OUT)
	await create_timer(1.0).timeout
	await snap("c2_shop_packs")
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	s.table.charms = s.run.charms.duplicate(true)
	s.show_play()
	s.picked.clear()
	s.on_select(5)
	s.on_select(6)
	s.on_select(7)
	await snap("a2b_play_selected")
	s.on_play()
	await create_timer(0.9).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3_scoring_mid.png" % OUT)
	await create_timer(1.0).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/a3b_scoring_slam.png" % OUT)
	await create_timer(2.5).timeout
	await snap("a4_result")
	s.table.target = 1
	s.on_select(0)
	s.on_play()
	s.skip_result()
	await create_timer(0.5).timeout
	await snap("a5_cashout")
	s.run.money = 17
	s.on_cashout_continue()
	await snap("a6_shop")
	s.open_guide()
	await snap("a7_guide")
	# batch 2 screens
	s.get_child(s.get_child_count() - 1).close()
	s.run.fortunes = ["raise"]
	s.run.money = 20
	s._render_shop()
	await snap("b1_shop_fortune")
	s.open_fortune_picker(0)
	await snap("b2_fortune_picker")
	s.close_fortune_picker()
	s.run.table_index = 2
	s.show_select()
	await snap("b3_boss_select")
	s.start_table()
	await snap("b4_boss_play")
	s.open_tutorial()
	await snap("b5_tutorial")
	s.get_child(s.get_child_count() - 1).close()
	s.run.table_index = 0
	s.run.money = 30
	s.state = "cashout"
	s.on_cashout_continue()
	s.shop.buy_pack(0)
	s.open_pack_overlay()
	await snap("c1_pack_open")
	s.shop.skip_pack()
	s.close_pack_overlay()
	await snap("c2_shop_packs")
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").x_charm())
	s.run.add_charm(load("res://scripts/core/hand_eval_charms.gd").chip_charm())
	s.run.level_up("Two Pairs")
	s.run.level_up("Run")
	s.run.plays = {"Pair": 4, "Two Pairs": 6}
	s._render_shop()
	await snap("d1_shop_reorder")
	s.open_info()
	await snap("d2_run_info")
	s.get_child(s.get_child_count() - 1).close()   # close the Run Info panel left open above
	s.reels_enabled = true
	s.run.money = 25
	s.run.table_index = 0
	s.show_select()
	s.start_table()
	await snap("e1_reels_fresh")
	s.reels.symbols = [6, 7, 2]
	s.reels.spins = 1
	s._render_reels("A pair. +$2 and +1 discard next table.   (A pair)")
	await snap("e2_reels_spun")
	var last = s.get_child(s.get_child_count() - 1)
	if last.has_method("close"):
		last.close()
	s.reels_enabled = false
	s.run.table_index = 0
	s.show_select()
	s.start_table()
	s.table.hand = [11, 12, 13, 15, 15, 20, 20, 20, 31, 33]
	s.table._sort()
	s.on_select(0)
	s.on_select(1)
	s.on_select(2)
	await snap("f1_play_art_tiles")
	s.spirit.say("good_attempt", s.SpiritScript.Mood.HAPPY)
	await snap("g1_spirit_happy")
	s.spirit.say("fail", s.SpiritScript.Mood.SAD)
	await snap("g2_spirit_sad")
	var CC = load("res://scripts/core/hand_eval_charms.gd")
	s.run.charms = [CC.mult_charm(), CC.x_charm(), CC.circle_banner(), CC.pure_heart()]
	s.run.money = 30
	s.state = "cashout"
	s.on_cashout_continue()
	await snap("h1_shop_cards")
	s.run.fortunes = ["copy"]
	s._render_shop()
	await create_timer(1.2).timeout
	await snap("i0_shop_top")
	# click the first item: it lifts and a Buy button pops out
	s._shop_select(s.shop_items[0])
	await create_timer(0.6).timeout
	await snap("i1_shop_selected")
	s._shop_select(s.shop_items[2])
	await create_timer(0.6).timeout
	await snap("i2_shop_scroll_selected")
	s._owned_menu(0, s.charm_slot_list[0])
	await create_timer(0.5).timeout
	await snap("i3_shop_owned_menu")
	# boss select screen, for two different bosses
	s.reels_enabled = false
	s.run.ante = 1
	s.run.table_index = 2
	s.run.seed_value = 0
	s.show_select()
	await snap("j1_boss_select_ante1")
	s.run.ante = 3
	s.show_select()
	await snap("j2_boss_select_ante3")
	quit(0)
