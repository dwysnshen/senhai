extends Node3D
## 3D 可行性最小实机验证场景：
## 斜俯视 Camera3D + 卡通材质/描边 Shader + 骨骼动画 .glb + 移动/朝向/打光/粒子。

const MOVE_SPEED := 5.2
const DASH_SPEED := 14.0
const DASH_DURATION := 0.16
const DASH_COOLDOWN := 0.75

@onready var hero_body: CharacterBody3D = $Hero3D
@onready var hero_visual: Node3D = $Hero3D/Visual
@onready var camera: Camera3D = $Camera3D
@onready var hud_label: Label = $HUD/InfoLabel

var _dash_timer := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector3.ZERO
var _cel_enabled := true
var _hero_meshes: Array[MeshInstance3D] = []
var _cel_mat: ShaderMaterial
var _std_mat: StandardMaterial3D
var _autotest := false
var _auto_frames := 0


func _ready() -> void:
	_setup_materials()
	_apply_material_to_hero()
	_start_hero_animation()

	var args := OS.get_cmdline_user_args()
	if "--autotest" in args:
		_autotest = true
		print("[TEST_3D] Autotest mode enabled.")
	print("[TEST_3D] Renderer: ", RenderingServer.get_current_rendering_method())


func _setup_materials() -> void:
	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = load("res://shaders/outline_3d.gdshader")

	_cel_mat = ShaderMaterial.new()
	_cel_mat.shader = load("res://shaders/cel_toon_3d.gdshader")
	_cel_mat.next_pass = outline_mat

	_std_mat = StandardMaterial3D.new()
	_std_mat.albedo_color = Color(0.918, 0.949, 0.969, 1.0)
	_std_mat.roughness = 0.85


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_hero_meshes.append(node)
	for child in node.get_children():
		_collect_meshes(child)


func _apply_material_to_hero() -> void:
	_hero_meshes.clear()
	_collect_meshes(hero_visual)
	var mat: Material = _cel_mat if _cel_enabled else _std_mat
	for mi in _hero_meshes:
		mi.material_override = mat


func _start_hero_animation() -> void:
	var anim_player := _find_anim_player(hero_visual)
	if anim_player:
		var anims := anim_player.get_animation_list()
		print("[TEST_3D] Found AnimationPlayer with animations: ", anims)
		if anims.size() > 0:
			var anim := anim_player.get_animation(anims[0])
			anim.loop_mode = Animation.LOOP_LINEAR
			anim_player.play(anims[0])
	else:
		print("[TEST_3D] Warning: No AnimationPlayer found in glb.")


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var res := _find_anim_player(child)
		if res:
			return res
	return null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_cel_enabled = true
			_apply_material_to_hero()
		elif event.keycode == KEY_2:
			_cel_enabled = false
			_apply_material_to_hero()


func _physics_process(delta: float) -> void:
	if _dash_cd > 0.0:
		_dash_cd -= delta

	var input_dir := Vector2.ZERO
	if _autotest:
		# Simulate diagonal run + turn during autotest
		input_dir = Vector2(0.8, 0.5).normalized()
		if _auto_frames == 25:
			_dash_timer = DASH_DURATION
			_dash_dir = Vector3(input_dir.x, 0.0, input_dir.y)
	else:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			input_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			input_dir.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			input_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			input_dir.x += 1.0
		input_dir = input_dir.normalized()

		if Input.is_key_pressed(KEY_SPACE) and _dash_timer <= 0.0 and _dash_cd <= 0.0:
			_dash_timer = DASH_DURATION
			_dash_cd = DASH_COOLDOWN
			_dash_dir = Vector3(input_dir.x, 0.0, input_dir.y) if input_dir.length() > 0.01 else Vector3(sin(hero_visual.rotation.y), 0.0, cos(hero_visual.rotation.y))

	if _dash_timer > 0.0:
		_dash_timer -= delta
		hero_body.velocity = _dash_dir * DASH_SPEED
	else:
		hero_body.velocity = Vector3(input_dir.x, 0.0, input_dir.y) * MOVE_SPEED

	hero_body.move_and_slide()

	if hero_body.velocity.length() > 0.1:
		var target_yaw := atan2(hero_body.velocity.x, hero_body.velocity.z)
		hero_visual.rotation.y = lerp_angle(hero_visual.rotation.y, target_yaw, min(1.0, delta * 14.0))

	# Smooth camera follow (oblique top-down)
	var target_cam := hero_body.global_position + Vector3(0.0, 9.2, 8.8)
	camera.global_position = camera.global_position.lerp(target_cam, min(1.0, delta * 8.0))


func _process(_delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var mode_str := "Cel + Outline" if _cel_enabled else "Standard3D"
	hud_label.text = "3D 可行性验证 | 渲染器: %s | 材质: %s (1/2切换)\nFPS: %d | DrawCalls: %d | Primitives: %d\n操作: WASD 移动 | Space 冲刺 | 视角: 斜俯视 46°" % [
		RenderingServer.get_current_rendering_method(), mode_str, fps, dc, prims
	]

	if _autotest:
		_auto_frames += 1
		if _auto_frames == 120:
			var img := get_viewport().get_texture().get_image()
			var out_path := "res://../reports/test_3d_preview.png"
			img.save_png(out_path)
			print("[TEST_3D] Saved screenshot: ", out_path)
			print("[TEST_3D] Metrics -> FPS: %d, DrawCalls: %d, Primitives: %d, Meshes: %d" % [
				fps, dc, prims, _hero_meshes.size()
			])
			get_tree().quit()
