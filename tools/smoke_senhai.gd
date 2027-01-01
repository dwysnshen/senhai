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
	if mode in ["loadout", "wand", "bow", "report", "blade", "guide", "debug", "relics"]:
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
	if mode in ["wand", "bow", "report", "blade", "guide", "debug", "relics"]:
		if mode == "debug":
			await test_debug(tree, get_node("/root/RunState"), save)
		elif mode == "guide":
			await test_guide(tree, get_node("/root/RunState"))
		elif mode == "blade":
			await test_blade(tree, get_node("/root/RunState"))
		elif mode == "relics":
			await test_relics(tree, get_node("/root/RunState"))
		elif mode == "report":
			await test_report(tree, get_node("/root/RunState"))
		elif mode == "bow":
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
	if stage._choosing_relic:
		stage._pick_relic(0)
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
		target._spawn_left = 0.5
		assert(hero._perform_melee_slash(Vector2.RIGHT,150,1.4,1,0,Color.WHITE,true) == 0)
		target._spawn_left = 0
		var hp_before = target.hp
		run.crit_chance = 1.0 if layer == 2 else 0.0
		hero._slash_dir = -1 if layer == 2 else 1
		var hits = hero._perform_melee_slash(Vector2.RIGHT,150,1.4,1,0,Color.WHITE,true)
		hero._iai_seal.set_state(true,false,layer==2,0.3)
		hero._iai_seal._process(0.1)
		assert(hits > 0 and target.hp < hp_before and hero._iai_seal.visible)
		if layer == 1:
			target.take_damage_ex(999999)
			assert(run.boss_times.size() == 1 and run.boss_combat.seconds > 0)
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


func test_report(tree, run):
	run.set_weapon("forest_bow")
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	var stage = tree.current_scene
	var bow = stage._hero._bow
	var enemy = load("res://scripts/enemy.gd").new()
	enemy.setup("sprout")
	stage._world.add_child(enemy)
	enemy._spawn_left = 1
	assert(not enemy.take_damage_ex(99))
	assert(run.damage_by_source == [0, 0, 0, 0])
	enemy._spawn_left = 0
	enemy.hp = 7
	enemy._vuln_left = 1
	enemy.take_damage_ex(4)
	assert(run.damage_by_source[0] == 5)
	bow._damage(enemy, 3.0, false, run.Source.EAGLE)
	assert(not enemy.take_damage_ex(99))
	assert(run.damage_by_source == [5, 2, 0, 0] and run.enemies_killed == 1)
	var boss = load("res://scripts/enemy.gd").new()
	boss.setup("guard")
	stage._world.add_child(boss)
	boss._spawn_left = 0
	assert(boss.is_boss)
	bow._feather(Vector2.ZERO, boss, 1.0, bow.MOON, true)
	var shot = tree.get_nodes_in_group("player_bullet").back()
	var dealt = shot.damage
	shot._on_hit(boss)
	assert(run.boss_by_source[2] == dealt)
	boss.take_damage_ex(99999, 1.0, run.Source.EFFECT)
	assert(run.boss_kills_by_source == [0, 0, 0, 1])
	assert(run.combat.basic == 7 + dealt and run.boss_combat.basic == dealt)
	assert(run.combat.rolls == 2 and run.boss_combat.rolls == 1)
	run.shield = 1
	run.iframe_left = 0
	assert(run.take_damage(3) and not run.take_damage(3))
	run.iframe_left = 0
	assert(run.take_damage(2))
	run.heal(10)
	assert(run.blocked == 1 and run.hp_lost == 2 and run.restored == 2)
	run.combat.seconds = 5.0
	run.boss_combat.seconds = 2.0
	run.add_aspect("bow_twin")
	stage._floor_num = 3
	stage._finish_run(true)
	var report = stage._report
	assert(report._build.text.contains(run.RelicDB.get_item("bow_twin").name))
	assert(report._rows[1].kills.text == "1")
	report._scope.button_pressed = true
	assert(report._rows[1].kills.text == "0" and report._rows[2].amount.text == str(dealt))
	assert(report._compare.text.ends_with("0.0% / 100.0%"))
	report._details.button_pressed = true
	assert(report._build.text.contains("首领战 2.00 秒") and report._build.text.contains("地图种子"))
	assert(report._build.text.contains("DPS  %.1f" % ((dealt + run.boss_combat.effects) / 2.0)))
	report._scope.button_pressed = false
	assert(report._rows[1].kills.text == "1")
	assert(report._build.text.contains("有效战斗 5.00 秒"))
	report._details.button_pressed = false
	assert(report._build.text.contains(run.RelicDB.get_item("bow_twin").name))
	assert(stage._end_comic_act == "act4")
	run.record_damage(0, 99, true, true)
	assert(run.enemies_killed == 2 and run.damage_by_source[0] == 5)
	run.set_weapon("dew_wand")
	tree.reload_current_scene()
	await tree.scene_changed
	stage = tree.current_scene
	assert(run.enemies_killed == 0 and run.damage_by_source == [0, 0, 0, 0])
	assert(run.combat.seconds == 0 and run.combat.rolls == 0 and run.restored == 0 and run.blocked == 0)
	stage._finish_run(false)
	assert(stage._report._rows.size() == 2 and stage._report._rows[0].share.text == "—")
	assert(not stage._end_comic_btn.visible)
	run.set_weapon("forest_blade")
	tree.reload_current_scene()
	await tree.scene_changed
	stage = tree.current_scene
	run.relics.assign(run.RelicDB.RELICS.keys() + run.RelicDB.DUOS.keys())
	run.weapon_aspects.assign(run.RelicDB.available_weapon_aspects("forest_blade", run.weapon_aspects))
	stage._true_end_cleared = true
	stage._finish_run(true)
	await tree.process_frame
	await tree.process_frame
	var scroll = stage._report._build.get_parent()
	assert(scroll.get_v_scroll_bar().visible and not scroll.get_h_scroll_bar().visible)
	assert(stage._end_comic_act == "act5" and stage._end_comic_btn.visible)
	print("REPORT_OK")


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
		assert(feather.applies_void and feather.can_split)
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

func test_relics(tree, run):
	var db = run.RelicDB
	var owned: Array[String] = ["sun_ember", "dewdrop", "bellflower", "dandelion", "bark", "fluorite", "void_echo", "void_siphon"]
	var counts = {"gold": 2, "aqua": 2, "thorn": 2, "void": 2}
	assert(db.eligible_duos(owned, counts).size() == 2)
	counts.aqua = 4
	assert(db.eligible_duos(owned, counts).size() == 4)
	counts.aqua = 2
	owned.append_array(["thorn_briar", "void_spores", "aqua_bubble"])
	assert(db.eligible_duos(owned, counts).size() == 6)
	run.set_weapon("forest_bow")
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	var stage = tree.current_scene
	var hero = stage._hero
	var bow = hero._bow
	run.add_relic("night_lantern")
	var start = run.spores
	for i in 100:
		run.add_spores(1)
	assert(run.spores == start + 130)
	run.add_relic("fluorite")
	run.add_spores(10, false)
	for i in 20:
		run.add_spores(1)
	assert(run.spores == start + 171)
	var enemy = load("res://scripts/enemy.gd").new()
	enemy.setup("guard")
	stage._world.add_child(enemy)
	enemy.global_position = hero.global_position + Vector2(200, 0)
	enemy.hp = 10000
	enemy.max_hp = 10000
	run.add_relic("void_siphon")
	run.shield = 0
	enemy._spawn_left = 1
	enemy.take_damage(10)
	assert(run.shield == 0)
	enemy._spawn_left = 0
	run.crit_chance = 1.25
	for stance in ["falcon", "default"]:
		bow.stance = stance
		bow._alternate(enemy, true)
		var arrow = bow.PROJECTILE.instantiate()
		stage.add_child(arrow)
		arrow.damage = 100
		arrow.hit_multiplier = bow._weakness.bind({"generation": bow._generation, "full": true})
		var hp = enemy.hp
		arrow._on_hit(enemy)
		assert(hp - enemy.hp == (210 if stance == "falcon" else 236))
		assert(run.shield == 1)
	run.on_combat_room_entered()
	bow._dive(enemy)
	assert(run.shield == 2)
	run.add_relic("thorn_briar")
	run.add_relic("duo_thorn_void")
	run.iframe_left = 0
	assert(hero.take_hit(1) and not hero.take_hit(1))
	await tree.process_frame
	var thorns = tree.get_nodes_in_group("player_bullet").filter(func(p): return p.effect_id == "thorn_briar")
	assert(thorns.size() == 8 and thorns[0].void_stacks_on_hit == 2)
	thorns[0]._on_hit(enemy)
	assert(enemy._void_stacks == 2)
	enemy.add_void_stack(1)
	assert(run.boss_effect_damage.has("void_spores") and run.effect_damage.has("thorn_briar"))
	run.crit_chance = 0
	run.add_relic("gold_prism")
	run.add_relic("dewdrop")
	run.add_relic("amber_lens")
	run.add_relic("sun_ember")
	run.add_relic("void_spores")
	bow._feather(bow.bird, enemy, 1, bow.JADE)
	var feather = tree.get_nodes_in_group("player_bullet").back()
	assert(feather.can_split and feather.applies_void and feather.bounce_left == 1)
	feather._on_hit(enemy)
	await tree.process_frame
	var splits = tree.get_nodes_in_group("player_bullet").filter(func(p): return p.effect_id == "gold_prism")
	assert(splits.size() == 2 and not splits[0].can_split and splits[0].damage_source == run.Source.EAGLE)
	hero._wand._launch(hero.global_position, Vector2.RIGHT, 10, true)
	var bolt = tree.get_nodes_in_group("player_bullet").back()
	assert(bolt.can_split and bolt.applies_void and bolt.bounce_left == 1 and bolt.speed > 560)
	stage._finish_run(false)
	assert(stage._report._build.text.contains("反击荆棘"))
	stage._report._scope.button_pressed = true
	assert(stage._report._build.text.contains("蚀影孢子"))
	run.reset_run()
	assert(run._spore_fraction == 0 and run.effect_damage.is_empty())
	var base_hp = run.max_health
	var base_damage = run.light_damage_bonus
	var base_speed = run.move_speed_mult
	for rid in db.RELICS:
		run.add_relic(rid)
		run.add_relic(rid)
	assert(run.relics.size() == 20 and run.max_health == base_hp + 5)
	assert(run.light_damage_bonus == base_damage + 7 and run.extra_projectiles == 1)
	assert(is_equal_approx(run.fire_rate_mult, 1.16 * 1.1))
	assert(is_equal_approx(run.pickup_radius_mult, 1.35))
	assert(is_equal_approx(run.crit_chance, 0.47))
	for faction in db.FACTIONS:
		assert(run.has_resonance(faction, 4))
	for duo in db.eligible_duos(run.relics, run.faction_counts):
		run.add_relic(duo)
	assert(run.relics.size() == 26 and db.eligible_duos(run.relics, run.faction_counts).is_empty())
	assert(is_equal_approx(run.crit_chance, 0.62))
	assert(is_equal_approx(run.move_speed_mult, base_speed * 1.15 * 1.12 * 1.08 * 1.12))
	assert(is_equal_approx(run.dash_cooldown_mult, 0.72 * 0.85 * 0.75))
	assert(is_equal_approx(run.skill_cooldown_mult, 0.78 * 0.78 * 0.75 * 0.82 * 0.8))
	assert(is_equal_approx(run.damage_mult, 1.18 * 0.88 * 1.10 * 1.15 * 1.22))
	run.health -= 3
	run.shield = 0
	run.on_combat_room_entered()
	assert(run.shield == 1)
	for i in 3:
		run.on_combat_room_cleared()
	assert(run.health == run.max_health - 1 and run.shield == 3)
	print("RELICS_OK")


func latest_sweep(stage):
	for i in range(stage.get_child_count() - 1, -1, -1):
		var node = stage.get_child(i)
		if node.has_method("_check_sweep_hits"):
			node.global_position = stage._hero.hurt_center()
			return node


func test_blade(tree, run):
	run.set_weapon("forest_blade")
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	var stage = tree.current_scene
	var h = stage._hero
	run.rerolls_left = 2
	stage._open_starter_blessing()
	var first = stage._pending_choices.duplicate()
	stage._on_reroll_pressed()
	assert(run.rerolls_left == 1 and not first.all(func(id): return stage._pending_choices.has(id)))
	for core in run.RelicDB.STARTER_CORES:
		run.relics.append(core)
		stage._open_starter_blessing()
		stage._on_reroll_pressed()
		assert(stage._pending_choices.size() == 3 and not stage._pending_choices.has(core))
		assert(not stage._can_reroll() and run.rerolls_left == 1)
		run.relics.erase(core)
	h.input_locked = false
	var e = load("res://scripts/enemy.gd").new()
	e.setup("guard")
	stage._world.add_child(e)
	e._spawn_left = 0
	e.hp = 10000
	e.max_hp = 10000
	run.light_damage_bonus += 100 - run.light_damage()
	assert(run.light_damage() == 100)
	for i in 6:
		e.add_void_stack(2)
		assert(e._void_stacks == ((i + 1) * 2) % 3)
	assert(e.hp == 10000 - 74 * 4)
	for count in [2, 1, 1, 1, 1]:
		e.add_void_stack(count)
	assert(e.hp == 10000 - 74 * 6 and e._void_stacks == 0)
	assert(run.triggers.void_spores == 6 and run.combat.effects == 444 and run.combat.rolls == 0)
	run.add_aspect("blade_double_iai")
	run.add_aspect("blade_iai_mark")
	run.add_aspect("blade_parry_iai")
	run.blade_stance = "iai_sheath"
	run.crit_chance = 0.0
	h._iai_parry_crit = true
	h._skill_cd = 0
	var origin = h.position
	var cd = run.skill_cooldown() * 0.2
	for returning in [false, true]:
		var offset = Vector2(-40 if returning else 40, 0)
		e.position = h.position + offset
		var hp = e.hp
		h._try_skill(Vector2.RIGHT, returning)
		assert(hp - e.hp == (60 if returning else 140))
		assert(is_equal_approx(h._skill_cd, cd * (0.88 if returning else 1.0)))
		h.position += h._iai_dash_vel * h._iai_dash_left
		h._iai_dash_left = 0
		h._iai_slash_pending = false
		e.position = h.position + offset
		hp = e.hp
		h._trigger_iai_apex_slash(h._iai_slash_aim)
		assert(hp - e.hp == (56 if returning else 131))
		assert(is_equal_approx(h._skill_cd, cd * (0.76 if returning else 0.88)))
		hp = e.hp
		latest_sweep(stage)._check_sweep_hits(offset.angle())
		assert(hp - e.hp == (38 if returning else 88))
		hp = e.hp
		var wave = tree.get_nodes_in_group("player_bullet").back()
		assert(wave.force_crit == (not returning))
		run.crit_chance = 1.25 if not returning else 0.0
		wave._on_hit(e)
		run.crit_chance = 0.0
		assert(hp - e.hp == (83 if returning else 193))
		assert(not h._can_return_iai())
		h._iai_recovery_left = 0
		assert(h._can_return_iai() == (not returning))
	assert(h.position.is_equal_approx(origin) and h._iai_mark_left > 0)
	assert(run.combat.skill == 140 + 131 + 88 + 193 + 60 + 56 + 38 + 83)
	assert(run.combat.rolls == 8 and run.combat.crits == 4)
	h._try_skill(Vector2.RIGHT, true)
	assert(h._iai_dash_left == 0 and h._skill_cd > 0)
	for chance in [0.0, 1.0, 1.25]:
		run.crit_chance = chance
		h._combo_step = 0
		h._shoot_cd = 0
		h._iai_mark_left = 3
		h._try_shoot(Vector2.RIGHT)
		e.position = h.position + Vector2(40, 0)
		var before = e.hp
		latest_sweep(stage)._check_sweep_hits(0)
		assert(before - e.hp == 254 and h._iai_mark_left == 0)
	h._iai_parry_crit = true
	assert(run.combat.basic == 254 * 3 and run.combat.crits == 7)
	h._iai_chain_window = 1
	h.reset_iai()
	assert(not h._iai_parry_crit and not h._can_return_iai() and h._skill_cd > 0)
	print("BLADE_OK")


func test_guide(tree, run):
	var db = run.RelicDB
	var pause = get_node("/root/PauseMenu")
	pause.toggle()
	assert(not pause._guide.visible and pause._settings.position.x == 0)
	pause.toggle()
	tree.current_scene._open_codex("relics")
	var body = tree.current_scene._codex_mod._body.text
	assert(body.count("候选条件") == 6 and body.contains("浮光水泡 或 灵泉 4 件"))
	assert(body.contains("蚀影孢子 或 双修·穿刺毒蔓") and not body.contains(db.DUOS.duo_gold_void.desc))
	var owned: Array[String] = ["dewdrop", "twin_leaf", "dandelion", "bellflower", "bark", "thorn_briar", "void_echo", "void_siphon"]
	var counts = {"aqua": 2, "thorn": 2, "gold": 2, "void": 2}
	assert(db.duo_preview("spring_feather", owned, counts).contains("推进  折射棱镜泡、甘霖护盾"))
	assert(db.duo_preview("aqua_bubble", owned, counts).contains("进入候选池  折射棱镜泡、甘霖护盾"))
	assert(db.duo_preview("duo_thorn_void", owned, counts) == "进入候选池  星蚀射线")
	assert(owned.size() == 8 and counts.aqua == 2)
	counts.aqua = 3
	assert(db.duo_preview("tide_hourglass", owned, counts).begins_with("进入候选池"))
	counts.aqua = 4
	assert(db.duo_preview("aqua_bubble", owned, counts).is_empty())
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	await tree.process_frame
	var stage = tree.current_scene
	for rid in owned:
		run.add_relic(rid)
	var rolls = run.rerolls_left
	stage._pending_choices.assign(["aqua_bubble", "duo_thorn_void", "spring_feather"])
	stage._populate_relic_cards()
	assert(stage._relic_cards[1].get_node("DuoHint").text == "进入候选池  星蚀射线")
	pause.toggle()
	await tree.process_frame
	assert(tree.paused and pause._guide.visible and pause._progress.text.count("已入候选池") == 3)
	assert(pause._progress.text.contains("◇ 浮光水泡 或 灵泉 2/4"))
	assert(pause._build.text.contains("反击荆棘") and pause._build.text.contains(run.weapon_and_stance()))
	var sample = stage._relic_cards[0].get_node("DuoHint")
	var one_aqua = counts.duplicate()
	one_aqua.aqua = 1
	var almost = owned.duplicate()
	almost.erase("bellflower")
	sample.text = db.duo_preview("aqua_bubble", almost, one_aqua)
	assert(sample.text == "进入候选池  折射棱镜泡、甘霖护盾、幽潮幻步")
	await tree.process_frame
	assert(pause._progress.get_content_height() <= pause._progress.size.y)
	for card in stage._relic_cards:
		var hint = card.get_node("DuoHint")
		assert(hint.get_minimum_size().x <= 276 and hint.get_minimum_size().y <= 48)
	pause.toggle()
	assert(not tree.paused and run.rerolls_left == rolls and run.relics == owned)
	stage._pick_relic(1)
	pause.toggle()
	assert(pause._progress.text.count("已习得") == 1 and pause._progress.text.count("已入候选池") == 3)
	pause.toggle()
	stage._open_forge_picker()
	for card in stage._relic_cards:
		assert(card.get_node("DuoHint").text.is_empty())
	print("GUIDE_OK")


func test_debug(tree, run, save):
	var menu = get_node("/root/CheatMenu")
	var original = run.selected_weapon
	save.merchant_relic = "aqua_bubble"
	save.spores_bank = 317
	save.write_save()
	var baseline = FileAccess.get_file_as_string(save.save_path())
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_EQUAL
	tree.root.push_input(key)
	assert(tree.paused and menu.visible and menu._god.disabled)
	key.keycode = KEY_ESCAPE
	tree.root.push_input(key)
	assert(not tree.paused and not menu.visible)
	menu._open()
	menu._seed.text = "bad"
	menu._start()
	assert(menu.visible and run.debug_setup.is_empty())
	menu._seed.text = "12345"
	for i in menu._weapon.item_count:
		menu._weapon.select(i)
		menu._stances(i)
		assert(menu._stance.item_count == 3)
	menu._preset.select(1)
	menu._launch.pressed.emit()
	await tree.scene_changed
	assert(run.weapon_aspects.size() == 6)
	menu._open()
	for i in menu.PRESETS.size():
		menu._preset.select(i + 2)
		menu._choose_preset(i + 2)
		menu._launch.pressed.emit()
		await tree.scene_changed
		var spec = menu.PRESETS[i]
		assert(not tree.paused and not menu.visible)
		assert(run.selected_weapon == spec[1] and run.relics == spec[4] and run.weapon_aspects == spec[3])
		assert(get_node("/root/RunRNG").current_seed == 12345)
		assert(tree.current_scene._room_type == "spores")
		menu._open()
		assert(menu._aspect.item_count == 6 and not menu._god.disabled)
		for node in menu._panel.get_children():
			assert(node.position.x + node.size.x <= menu._panel.size.x and node.position.y + node.size.y <= menu._panel.size.y)
	var layout = tree.current_scene._layout
	var width = tree.current_scene._room_w
	menu._close()
	tree.reload_current_scene()
	await tree.scene_changed
	var stage = tree.current_scene
	assert(stage._layout == layout and stage._room_w == width)
	menu._open()
	menu._add_aspect()
	menu._add_relic()
	assert(run.has_relic("dewdrop") and run.has_aspect("wand_split_homing"))
	menu._adjust(2, false)
	menu._adjust(1, false)
	menu._adjust(0, false)
	assert(run.spores == 100 and save.spores_bank == 317)
	menu._god.pressed.emit()
	menu._instant.pressed.emit()
	run.iframe_left = 0
	assert(not run.take_damage(1) and run.debug_invincible)
	stage._hero._skill_cd = 2
	menu._floor_pick.select(1)
	menu._room.select(2)
	menu._jump()
	await tree.process_frame
	await tree.process_frame
	assert(stage._hero._skill_cd == 0 and stage._floor_num == 2 and stage._room_type == "elite")
	menu._open()
	menu._clear_room()
	await tree.process_frame
	assert(stage._room_cleared and stage._pending_wave.is_empty() and stage._chest_visual.visible)
	menu._open()
	menu._floor_pick.select(2)
	menu._room.select(4)
	menu._jump()
	await tree.process_frame
	assert(stage._room_type == "boss" and stage._floor_num == 3)
	menu._open()
	menu._clear_room()
	assert(stage._ended and not stage._end_comic_btn.visible)
	assert(run.boss_times.is_empty() and run.combat.seconds > 0)
	assert(save.spores_bank == 317 and save.runs_played == 2 and save.clears == 0)
	assert(save.unlocked_relics.is_empty() and save.unlocked_enemies.is_empty())
	assert(save.merchant_relic == "aqua_bubble" and FileAccess.get_file_as_string(save.save_path()) == baseline)
	tree.change_scene_to_file("res://scenes/hub.tscn")
	await tree.scene_changed
	assert(run.debug_setup.is_empty() and run.selected_weapon == original)
	assert(not run.debug_invincible and not run.debug_no_cd and run.cheat_speed_mult == 1 and run.cheat_damage_mult == 1)
	tree.change_scene_to_file("res://scenes/stage_c.tscn")
	await tree.scene_changed
	menu._open()
	assert(menu._god.disabled and menu._clear.disabled)
	menu._close()
	assert(run.has_relic("aqua_bubble") and save.merchant_relic == "")
	assert(save.unlocked_relics.has("aqua_bubble"))
	print("DEBUG_OK")
