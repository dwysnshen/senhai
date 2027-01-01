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
	if mode in ["loadout", "wand", "bow"]:
		var state = get_node("/root/SaveState")
		state.runs_played = 2
		state.seen_comics.assign(["act1_prologue"])
		state.pending_comic_act = ""
		state.write_save()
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
	if mode in ["wand", "bow"]:
		if mode == "bow":
			await test_bow(tree, save, get_node("/root/RunState"))
		else:
			await test_wand(tree, save, get_node("/root/RunState"))
		tree.paused = true
		get_node("/root/PauseMenu")._on_quit()
		return
	if mode == "loadout":
		await test_merchant(tree.current_scene._merchant_mod, save)
		tree.change_scene_to_file("res://scenes/stage_c.tscn")
		await tree.scene_changed
		await tree.create_timer(0.25).timeout
		var state = get_node("/root/RunState")
		test_forge(tree.current_scene, state)
		test_weapons(tree.current_scene, state)
		print("LOADOUT_OK")
		tree.paused = true
		get_node("/root/PauseMenu")._on_quit()
		return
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


func test_merchant(shop, save):
	var db = load("res://scripts/relic_db.gd")
	save.light_lv = 4
	save.spores_bank = 500
	for start in range(0, save.MERCHANT_BASE_RELICS.size(), 3):
		save.merchant_stock.assign(save.MERCHANT_BASE_RELICS.slice(start, start + 3))
		shop.open()
		await get_tree().process_frame
		await get_tree().process_frame
		for b in shop._relic_box.get_children():
			assert(b.size.x <= 244 and b.size.y <= 102)
			assert(b.text.contains(db.get_item(save.merchant_stock[b.get_index()]).desc))
	var rid = save.merchant_stock[0]
	shop._relic_box.get_child(0).pressed.emit()
	assert(save.merchant_relic == rid and save.spores_bank == 381)
	# 让本次刷新必定不含已购商品，模拟之后折扣变化及重新读档。
	save.unlocked_relics.assign(save.MERCHANT_BASE_RELICS.slice(0, 3))
	shop._reroll_btn.pressed.emit()
	assert(not save.merchant_stock.has(rid))
	save.load_save()
	save.light_lv = 0
	shop.open()
	assert(shop._refund_relic_btn.visible and shop._refund_relic_btn.text.contains("119"))
	shop._refund_relic_btn.pressed.emit()
	assert(save.spores_bank == 487 and save.merchant_relic.is_empty())
	assert(not shop._refund_relic_btn.visible)
	shop.close()
	print("MERCHANT_OK")


func test_forge(stage, run):
	run.rerolls_left = 1
	for wid in ["forest_bow", "dew_wand"]:
		run.set_weapon(wid)
		run.weapon_aspects.clear()
		if run.RelicDB.available_weapon_aspects(wid, run.weapon_aspects).size() > 3:
			stage._open_forge_picker()
			var first = stage._pending_choices.duplicate()
			assert(stage._reroll_btn.visible)
			stage._on_reroll_pressed()
			assert(run.rerolls_left == 0 and stage._pending_choices.any(func(id): return not first.has(id)))
			for id in first:
				run.add_aspect(id)
			run.rerolls_left = 1
		for count in [3, 2, 1]:
			stage._open_forge_picker()
			assert(stage._pending_choices.size() == count)
			assert(stage._modal_title.text.contains(["", "最后一项", "二选一", "三选一"][count]))
			assert(not stage._reroll_btn.visible)
			stage._on_reroll_pressed()
			assert(run.rerolls_left == 1)
			for i in 3:
				assert(stage._relic_cards[i].visible == (i < count))
			stage._pick_relic(0)
	run.weapon_aspects.clear()
	run.set_weapon("forest_blade")
	run.rerolls_left = 32
	stage._open_forge_picker()
	for i in 32:
		var before = stage._pending_choices.duplicate()
		assert(stage._reroll_btn.visible)
		stage._on_reroll_pressed()
		assert(stage._pending_choices.any(func(id): return not before.has(id)))
	assert(run.rerolls_left == 0 and not stage._reroll_btn.visible)
	print("FORGE_OK")


func test_weapons(stage, run):
	var hero = stage._hero
	run.set_weapon("forest_bow")
	run.add_aspect("bow_rapid_volley")
	hero._fire_bow_rapid(Vector2.RIGHT)
	var arrows = get_tree().get_nodes_in_group("player_bullet")
	assert(arrows.size() == 3 and not arrows.any(func(a): return a.is_star_arrow))
	run.add_aspect("bow_star_pierce")
	for extra in [0, 1]:
		run.extra_projectiles = extra
		hero._fire_bow_rapid(Vector2.RIGHT)
		var volley = get_tree().get_nodes_in_group("player_bullet").slice(-3 - extra)
		var stars = volley.filter(func(a): return a.is_star_arrow)
		assert(stars.size() == 1 and stars[0].pierce_left == 99)
		assert(stars[0].direction == Vector2.RIGHT)
		assert(stars[0].damage == roundi(hero._bow.attack_damage() * 1.25 * 1.45))
	run.extra_projectiles = 0
	run.weapon_aspects.erase("bow_rapid_volley")
	hero._bow_charge = 0.38
	hero._release_bow_shot(Vector2.RIGHT)
	assert(get_tree().get_nodes_in_group("player_bullet").back().is_star_arrow)

	run.set_weapon("dew_wand")
	run.weapon_aspects.clear()
	run.add_aspect("wand_overdrive")
	var enemy = load("res://scripts/enemy.gd").new()
	enemy.setup("guard")
	stage.add_child(enemy)
	enemy._spawn_left = 0.5
	for i in 12:
		hero._shoot_cd = 0
		hero._try_shoot(Vector2.RIGHT)
		var shot = get_tree().get_nodes_in_group("player_bullet").back()
		assert(hero._wand_stacks == clampi(i - 1, 0, 10))
		shot._on_hit(enemy)
		shot._on_hit(enemy)
		assert(hero._wand_stacks == mini(i, 10))
		enemy._spawn_left = 0
	hero._process(1.21)
	assert(hero._wand_stacks == 0)
	print("WEAPONS_OK")


func test_wand(tree, save, run):
	var hub = tree.current_scene
	run.set_weapon("dew_wand")
	hub._refresh_all()
	assert(hub._stance_btn.visible and save.wand_stance == "default")
	var blade = save.blade_stance
	for key in ["rain", "orbit", "default", "rain", "orbit"]:
		hub._stance_btn.pressed.emit()
		assert(save.wand_stance == key and run.wand_stance == key)
	save.wand_stance = "default"
	save.load_save()
	assert(save.wand_stance == "orbit" and save.blade_stance == blade)
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	await tree.create_timer(0.25).timeout
	var stage = tree.current_scene
	var hero = stage._hero
	var wand = hero._wand
	assert(run.wand_stance == "orbit")
	# 保持起手弹窗输入锁，逐帧推进技能，避免真实鼠标影响结果。
	hero._try_shoot(Vector2.RIGHT)
	assert(tree.get_nodes_in_group("player_bullet").is_empty())
	# 裸装满扩时，主环能擦到内侧 40 像素的幼苗虫，继续靠近仍有盲区。
	var sprout = load("res://scripts/enemy.gd").new()
	sprout.setup("sprout")
	stage._world.add_child(sprout)
	sprout._spawn_left = 0
	wand.radius = wand.MAX_RADIUS
	for dist in [160, 190]:
		sprout.global_position = wand.global_position + Vector2(dist, 0) - sprout._col.position
		wand.advance(0.001, true, Vector2.RIGHT)
		assert(sprout.max_hp - sprout.hp == (0 if dist == 160 else 12))
	sprout.queue_free()
	await tree.process_frame
	hero.reset_wand()
	for id in run.RelicDB.available_weapon_aspects("dew_wand", run.weapon_aspects):
		run.add_aspect(id)
	assert(run.weapon_aspects.size() == 6)
	run.add_relic("twin_leaf")
	hero._try_skill(Vector2.RIGHT)
	var center = wand.field_center
	assert(wand.field_left == 3 and hero._skill_cd == 2.25)
	hero.position.x += 320
	for i in 36:
		wand.advance(1.0 / 60, true, Vector2.RIGHT)
	assert(wand.radius == 230 and wand._charged)
	assert(center == wand.field_center and wand._orbs.size() == 12)
	assert(is_equal_approx(wand._previous[20].distance_to(center), 122.0))
	var hostile = load("res://scripts/enemy_bullet.gd").new()
	stage.add_child(hostile)
	hostile.global_position = wand._previous[30]
	wand.advance(0.001, true, Vector2.RIGHT)
	assert(hostile.is_queued_for_deletion())
	var target = load("res://scripts/enemy.gd").new()
	target.setup("guard")
	stage._world.add_child(target)
	target._spawn_left = 0
	target.global_position = wand._previous[20] - target._col.position
	wand.advance(0.001, true, Vector2.RIGHT)
	assert(target.hp < target.max_hp and hero._wand_stacks == 0)
	target.global_position = wand._previous[0] - target._col.position
	wand.advance(0.001, true, Vector2.RIGHT)
	assert(hero._wand_stacks == 1 and tree.get_nodes_in_group("player_bullet").size() == 2)
	var hp = target.hp
	wand.advance(0.001, true, Vector2.RIGHT)
	assert(target.hp == hp)
	target.position.x += 1000
	for i in 15:
		wand.advance(1.0 / 60, false, Vector2.RIGHT)
	assert(wand.radius == 65 and wand._burst_left > 0)
	for i in 170:
		wand.advance(1.0 / 60, false, Vector2.RIGHT)
	assert(wand.field_left == 0 and wand.shield_left == 0)
	assert(tree.get_nodes_in_group("player_bullet").size() == 10)
	wand.cast(Vector2.RIGHT)
	hero.position.x += 120
	wand.cast(Vector2.RIGHT)
	wand.advance(0.01, false, Vector2.RIGHT)
	assert(wand.field_center == wand.global_position and wand._orbs.size() == 12)
	print("ORBIT_OK")
	for key in ["default", "rain"]:
		hero.reset_wand()
		run.wand_stance = key
		run.extra_projectiles = 0
		var n = 3 if key == "rain" else 1
		var before = tree.get_nodes_in_group("player_bullet").size()
		for i in 8:
			hero._shoot_cd = 0.0
			hero._try_shoot(Vector2.RIGHT)
		var shots = tree.get_nodes_in_group("player_bullet").slice(before)
		assert(shots.size() == n * 8 + 5)
		var bullet = shots[0]
		assert(bullet.return_owner == hero)
		var damage = bullet.damage
		bullet._on_hit(target)
		bullet._physics_process(0.13)
		assert(bullet._returning and not bullet.split_homing and bullet.damage == roundi(damage * 0.65))
		hp = target.hp
		bullet._on_hit(target)
		assert(target.hp == hp - bullet.damage)
		hero._skill_cd = 0.0
		hero._try_skill(Vector2.RIGHT)
		assert(wand.feathers_left == 1.5)
		before = tree.get_nodes_in_group("player_bullet").size()
		for i in 92:
			wand.advance(1.0 / 60, false, Vector2.RIGHT)
		assert(tree.get_nodes_in_group("player_bullet").size() == before + (7 if key == "rain" else 5))
	run.wand_stance = "orbit"
	wand.cast(Vector2.RIGHT)
	stage.debug_jump_to("forge")
	assert(wand.field_left == 0 and wand._orbs.is_empty())
	run.add_relic("dewdrop")
	run.add_relic("amber_lens")
	run.add_relic("gold_prism")
	run.add_relic("void_spores")
	run.weapon_aspects.clear()
	wand.advance(0.55, true, Vector2.RIGHT)
	assert(is_equal_approx(wand.radius, 230 * 1.12))
	assert(is_equal_approx(wand.phase, TAU * 0.55 / 1.2 * 1.16))
	var dummy = load("res://scripts/enemy.gd").new()
	dummy.setup("guard")
	stage._world.add_child(dummy)
	dummy._spawn_left = 0
	dummy.global_position = wand._previous[0] - dummy._col.position
	var initial = tree.get_nodes_in_group("player_bullet").size()
	wand.advance(0.001, true, Vector2.RIGHT)
	assert(dummy._void_stacks == 1)
	assert(tree.get_nodes_in_group("player_bullet").size() == initial + 3)
	print("ORBIT_RELICS_OK")
	print("WAND_OK")


func test_bow(tree, save, run):
	var hub = tree.current_scene
	run.set_weapon("forest_bow")
	hub._refresh_all()
	var wand = save.wand_stance
	var blade = save.blade_stance
	assert(save.bow_stance == "falcon" and hub._stance_btn.visible)
	save.bow_stance = "wind"
	save.write_save()
	save.load_save()
	assert(save.bow_stance == "falcon")
	for key in ["tamer", "default", "falcon"]:
		hub._stance_btn.pressed.emit()
		assert(run.bow_stance == key and save.bow_stance == key)
	save.bow_stance = "default"
	save.load_save()
	assert(save.bow_stance == "falcon" and save.wand_stance == wand and save.blade_stance == blade)
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	await tree.create_timer(0.25).timeout
	var stage = tree.current_scene
	var h = stage._hero
	var bow = h._bow
	assert(run.bow_stance == "falcon")
	assert(run.RelicDB.available_weapon_aspects("forest_bow", run.weapon_aspects).size() == 6)
	var targets = []
	for offset in [140, 400]:
		var enemy = load("res://scripts/enemy.gd").new()
		enemy.setup("guard")
		stage._world.add_child(enemy)
		enemy._spawn_left = 0
		enemy.global_position = h.global_position + Vector2(offset, -38) - enemy._col.position
		targets.append(enemy)
	var target = targets[0]
	for e in targets:
		e.hp = 10000
		e.max_hp = 10000
	for key in ["default", "tamer", "falcon"]:
		h.reset_bow()
		run.bow_stance = key
		bow.advance(0.01, Vector2.RIGHT)
		assert(bow._prey == target)
		var hp = target.hp
		bow.advance(0.23, Vector2.RIGHT)
		assert(target.hp < hp and bow._marked(target))
		if key == "default":
			assert(bow.begin_volley(false, 0.49).perfect)
			assert(not bow.begin_volley(false, 0.72).perfect)
		run.add_relic("void_siphon")
		run.room_siphon_used = false
		run.shield = 0
		bow.command(target._col.global_position)
		for i in 135:
			bow.advance(1.0 / 60, Vector2.RIGHT)
		assert(bow._pulses == {"default":1, "tamer":3, "falcon":8}[key])
		assert(run.room_siphon_used and run.shield == 1)
	h.reset_bow()
	for id in run.RelicDB.available_weapon_aspects("forest_bow", run.weapon_aspects):
		run.add_aspect(id)
	bow.advance(0.01, Vector2.RIGHT)
	var moon = tree.get_nodes_in_group("player_bullet").back()
	assert(moon.is_feather and moon.locked_target == targets[1])
	assert(bow._prey == target)
	moon._on_hit(targets[1])
	assert(bow._marked(targets[1]) and bow.energy == 5)
	h._fire_bow_rapid(Vector2.RIGHT)
	var arrows = tree.get_nodes_in_group("player_bullet").slice(-3)
	target._spawn_left = 1
	arrows[0]._on_hit(target)
	assert(bow.energy == 5)
	target._spawn_left = 0
	for arrow in arrows.slice(1):
		arrow._on_hit(target)
	assert(bow.energy == 10 and bow._marks[target].count == 0)
	bow.advance(0.23, Vector2.RIGHT)
	assert(bow._marks[target].count == 1)
	h._fire_bow_rapid(Vector2.RIGHT)
	tree.get_nodes_in_group("player_bullet").back()._on_hit(target)
	assert(bow._marks[target].count == 2)
	bow._alternate(target, true)
	assert(bow._combo.size() == 1)
	var hp = target.hp
	bow.advance(0.19, Vector2.RIGHT)
	assert(bow._combo.is_empty() and target.hp < hp)
	for i in 95:
		bow.advance(1.0 / 60, Vector2.RIGHT)
	assert(bow._ticks == 5 and bow.rain_left == 0)
	targets[1].queue_free()
	assert(bow._pick(h.hurt_center(), target) == target)
	for id in ["dewdrop", "twin_leaf", "gold_prism", "sun_ember", "void_spores"]:
		run.add_relic(id)
	bow.gain(100)
	assert(bow.awake > 0 and bow.energy == 0)
	bow._moon_cd = 0
	bow.advance(0.01, Vector2.RIGHT)
	var feathers = tree.get_nodes_in_group("player_bullet").slice(-4)
	assert(feathers[0].locked_target == target and feathers[0].can_split and feathers[0].applies_void)
	for feather in feathers:
		assert(feather.is_feather and feather.bounce_left == 1)
	for feather in feathers.slice(1):
		assert(not feather.applies_void and not feather.can_split)
	h._fire_bow_rapid(Vector2.RIGHT)
	arrows = tree.get_nodes_in_group("player_bullet").slice(-4)
	assert(arrows.all(func(a): return a.bounce_left == 1))
	assert(arrows.filter(func(a): return a.is_star_arrow).size() == 1)
	run.add_relic("duo_prism_bubble")
	h._spawn_water_bubble(target.global_position)
	var bubble = tree.get_nodes_in_group("water_bubble").back()
	var before = tree.get_nodes_in_group("player_bullet").filter(func(p): return p.homing_strength == 9.0).size()
	bubble.trigger_detonate(true)
	await tree.process_frame
	assert(tree.get_nodes_in_group("player_bullet").filter(func(p): return p.homing_strength == 9.0).size() == before + 4)
	assert(tree.get_nodes_in_group("player_bullet").back().homing_strength > 0)
	stage.debug_jump_to("forge")
	assert(bow._marks.is_empty() and bow.rain_left == 0 and bow.flight == bow.Flight.FOLLOW)
	assert(bow.awake == 0 and bow.stance.is_empty())
	print("BOW_OK")
