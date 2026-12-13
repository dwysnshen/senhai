extends SceneTree

const WEAPONS := ["dew_wand", "tree_cannon", "azure_bell", "forest_blade"]
const SCENES := ["hub", "stage_c"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var run_state: Node = root.get_node("RunState")
	for scene_id in SCENES:
		await _load_scene(scene_id)
		for weapon_id in WEAPONS:
			await _capture_weapon(run_state, scene_id, weapon_id)
	quit(0)


func _load_scene(scene_id: String) -> void:
	var path := "res://scenes/%s.tscn" % scene_id
	var err := change_scene_to_file(path)
	assert(err == OK, "Could not load %s: %s" % [path, error_string(err)])
	await process_frame
	await process_frame
	await process_frame
	if scene_id == "stage_c":
		current_scene.call("_pick_relic", 0)
	var input_router: Node = root.get_node("InputRouter")
	input_router.set("testing", true)
	input_router.set("test_move", Vector2.ZERO)
	input_router.set("test_fire", false)
	await process_frame


func _capture_weapon(run_state: Node, scene_id: String, weapon_id: String) -> void:
	run_state.call("set_weapon", weapon_id)
	var hero := get_first_node_in_group("hero") as Node2D
	assert(hero != null, "%s should contain hero" % scene_id)
	hero.set("_shoot_cd", 0.0)
	var input_router: Node = root.get_node("InputRouter")
	input_router.set("test_aim", hero.global_position + Vector2(220.0, -35.0))
	input_router.set("test_fire", false)
	await _frames(24)
	await _save_frame("%s_%s_facing_right" % [scene_id, weapon_id])

	var before_shots: int = hero.get("shots_fired")
	input_router.set("test_fire", true)
	await _frames(2)
	input_router.set("test_fire", false)
	assert(int(hero.get("shots_fired")) > before_shots, "%s did not attack with %s" % [scene_id, weapon_id])
	_assert_attack(hero, weapon_id)

	hero.set("_shoot_cd", 0.0)
	input_router.set("test_aim", hero.global_position + Vector2(-220.0, -35.0))
	await create_timer(0.35).timeout
	await _save_frame("%s_%s_facing_left" % [scene_id, weapon_id])
	before_shots = int(hero.get("shots_fired"))
	input_router.set("test_fire", true)
	await _frames(2)
	input_router.set("test_fire", false)
	assert(int(hero.get("shots_fired")) > before_shots, "%s did not attack facing left with %s" % [scene_id, weapon_id])
	_assert_attack(hero, weapon_id)
	await create_timer(0.35).timeout
	print("WEAPON_GRIP_OK: %s / %s" % [scene_id, weapon_id])


func _assert_attack(hero: Node2D, weapon_id: String) -> void:
	if weapon_id == "forest_blade":
		assert(float(hero.get("_atk_anim_left")) > 0.0, "Blade swing animation missing")
	else:
		assert(get_nodes_in_group("player_bullet").size() > 0, "%s projectile missing" % weapon_id)


func _frames(count: int) -> void:
	for _i in count:
		await process_frame


func _save_frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../reports/weapon_visual_facing")
	DirAccess.make_dir_recursive_absolute(dir)
	var image := root.get_texture().get_image()
	var err := image.save_png("%s/%s.png" % [dir, name])
	assert(err == OK, "Screenshot failed: %s" % name)
