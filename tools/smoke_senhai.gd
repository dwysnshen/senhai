extends Node

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	call_deferred("test")

func test():
	var tree = get_tree()
	tree.create_timer(12.0).timeout.connect(func(): tree.quit(1))
	var mode = OS.get_cmdline_user_args()[0]
	await tree.create_timer(0.35).timeout
	var title = tree.current_scene
	assert(title.size == tree.root.get_visible_rect().size)
	assert(title._prologue_layer.size == title.size)
	print("TITLE_OK")
	if mode == "title":
		title._on_quit_pressed()
		return
	tree.change_scene_to_file("res://scenes/hub.tscn")
	await tree.scene_changed
	await tree.create_timer(0.3).timeout
	assert(tree.current_scene.name == "Hub")
	print("HUB_OK")
	if mode == "close" or mode == "voice":
		if mode == "voice":
			await tree.create_timer(0.45).timeout
		tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		return
	var save = get_node("/root/SaveState")
	save.blade_stance = "iai_sheath"
	save.write_save()
	save.blade_stance = "default"
	save.load_save()
	assert(save.blade_stance == "iai_sheath")
	print("SAVE_OK")
	var run = get_node("/root/RunState")
	var db = load("res://scripts/relic_db.gd")
	print("catalog ", db.RELICS.size()," ",db.DUOS.size()," ",db.WEAPON_ASPECTS.size())
	for key in db.WEAPONS:
		run.set_weapon(key)
		var count = 0
		for aspect in db.WEAPON_ASPECTS.values():
			if aspect.weapon == key: count += 1
		print("weapon ",key, " aspects ",count)
	run.set_weapon("forest_blade")
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	await tree.create_timer(0.25).timeout
	var stage = tree.current_scene
	var hero = stage._hero
	assert(run.selected_weapon == "forest_blade")
	for asset in ["blade_arc", "blade_seal", "slash_impact"]:
		assert(load("res://assets/smoke/vfx/vfx_%s.png" % asset) is Texture2D)
	for layer in [1,2,3]:
		if layer > 1:
			stage.debug_jump_to("floor"+str(layer))
			await tree.process_frame
		stage.debug_jump_to("forge")
		await tree.process_frame
		assert(stage._floor_num == layer and stage._room_type == "forge")
		stage.debug_jump_to("boss")
		await tree.process_frame
		await tree.process_frame
		assert(stage._room_type == "boss" and stage._depth == 10 and stage._alive > 0)
		var target = tree.get_first_node_in_group("enemy")
		assert(target != null)
		target.global_position = hero.hurt_center()+Vector2(60,32)
		run.crit_chance = 1.0 if layer == 2 else 0.0
		hero._slash_dir = -1 if layer == 2 else 1
		var hits = hero._perform_melee_slash(Vector2.RIGHT,150,1.4,1,0,Color.WHITE,true)
		hero._iai_seal.set_state(true,false,layer==2,0.3)
		hero._iai_seal._process(0.1)
		assert(hits > 0 and hero._iai_seal.visible)
		print("FLOOR_OK ", layer)
		await tree.create_timer(0.32).timeout
	stage._spawn_dark_core_boss()
	await tree.create_timer(0.2).timeout
	assert(stage._dark_core_spawned)
	print("DARK_OK")
	tree.paused = true
	get_node("/root/PauseMenu")._on_quit()
