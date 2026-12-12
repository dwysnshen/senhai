extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var hub: Node = load("res://scenes/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var hero: Node = get_first_node_in_group("hero")
	var input_router: Node = root.get_node("InputRouter")
	assert(hero != null, "Hub scene should contain the hero")
	input_router.set("testing", true)
	input_router.set("test_move", Vector2.RIGHT)

	var aim_cases := [
		{"name": "back_walk", "aim": Vector2.UP, "back": true},
		{"name": "front_walk", "aim": Vector2.DOWN, "back": false},
		{"name": "left_walk", "aim": Vector2.LEFT, "back": false},
		{"name": "right_walk", "aim": Vector2.RIGHT, "back": false},
	]
	for test_case in aim_cases:
		input_router.set("test_aim", hero.global_position + test_case["aim"] * 200.0)
		for _frame in 12:
			await process_frame
		assert(hero.get("_facing_back") == test_case["back"])
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		var screenshot_path := ProjectSettings.globalize_path(
			"res://../reports/hero_visual/%s.png" % test_case["name"])
		assert(screenshot.save_png(screenshot_path) == OK)

	hero.call("_update_facing", Vector2.UP)
	hero.call("_update_facing", Vector2(0.0, -0.34))
	assert(hero.get("_facing_back"), "Back-facing hysteresis should retain back view")
	hero.call("_update_facing", Vector2(0.0, -0.27))
	assert(not hero.get("_facing_back"), "Back view should exit above the hysteresis band")

	hero.set("_moving", true)
	hero.call("_update_facing", Vector2.UP)
	hero.call("_animate", 0.1)
	assert(absf(hero.get("_leg_l").rotation) > 0.01)
	assert(absf(hero.get("_leg_r").rotation) > 0.01)
	print("HERO_FACING_SMOKE: four directions, hysteresis, and back-view gait passed")
	print("HERO_FACING_SCREENSHOTS: reports/hero_visual/{back,front,left,right}_walk.png")
	quit(0)
