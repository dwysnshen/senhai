extends Node
## RunState：一局内的全部玩法数值（ADR-008 第 2 条）。
##
## 生命、伤害、孢子、升级加成、无敌帧都放在这里；
## 场景与 UI 只通过信号刷新表现，不直接改数值。

signal health_changed(current: int, maximum: int)
signal spores_changed(total: int)
signal shield_changed(value: int)
signal potions_changed(count: int)
signal relics_changed(list: Array)
signal player_died

const BASE_MAX_HEALTH := 6
const BASE_LIGHT_DAMAGE := 10
const BASE_FIRE_RATE := 4.0
const BASE_MOVE_SPEED := 220.0
const BASE_DASH_COOLDOWN := 0.8

var max_health := BASE_MAX_HEALTH
var health := BASE_MAX_HEALTH
var spores := 0
var shield := 0
var iframe_left := 0.0
var potions := 0
var combat_rooms_cleared := 0
var relics: Array[String] = []

# 遗物与局外升级的加成
var light_damage_bonus := 0
var extra_projectiles := 0
var fire_rate_mult := 1.0
var move_speed_mult := 1.0
var dash_cooldown_mult := 1.0
var dash_iframe_bonus := 0.0
var pickup_radius_mult := 1.0

# 测试作弊倍率（不随开局重置，需点重置还原）
var cheat_speed_mult := 1.0
var cheat_damage_mult := 1.0


func _process(delta: float) -> void:
	iframe_left = maxf(0.0, iframe_left - delta)


func reset_run() -> void:
	max_health = BASE_MAX_HEALTH
	health = max_health
	spores = 0
	shield = 0
	iframe_left = 0.0
	light_damage_bonus = 0
	extra_projectiles = 0
	fire_rate_mult = 1.0
	move_speed_mult = 1.0
	dash_cooldown_mult = 1.0
	dash_iframe_bonus = 0.0
	pickup_radius_mult = 1.0
	potions = 0
	combat_rooms_cleared = 0
	relics.clear()
	if SaveState.light_lv >= 1:
		light_damage_bonus += 2
	if SaveState.light_lv >= 2:
		fire_rate_mult *= 1.15
	if SaveState.step_lv >= 1:
		move_speed_mult *= 1.10
	if SaveState.step_lv >= 2:
		dash_cooldown_mult *= 0.85
	if SaveState.root_lv >= 1:
		max_health += 1
		health = max_health
	if SaveState.root_lv >= 2:
		shield = 1
	health_changed.emit(health, max_health)
	spores_changed.emit(spores)
	shield_changed.emit(shield)
	potions_changed.emit(potions)
	relics_changed.emit(relics)


func light_damage() -> int:
	return maxi(1, roundi(float(BASE_LIGHT_DAMAGE + light_damage_bonus) * cheat_damage_mult))


func light_interval() -> float:
	return 1.0 / (BASE_FIRE_RATE * fire_rate_mult)


func move_speed() -> float:
	return BASE_MOVE_SPEED * move_speed_mult * cheat_speed_mult


func dash_cooldown() -> float:
	return BASE_DASH_COOLDOWN * dash_cooldown_mult


func take_damage(amount: int) -> bool:
	## 返回是否真的扣血；无敌帧或护盾会挡住。
	if iframe_left > 0.0:
		return false
	if shield > 0:
		shield -= 1
		iframe_left = 1.0
		shield_changed.emit(shield)
		return true
	health = maxi(0, health - amount)
	iframe_left = 1.0
	health_changed.emit(health, max_health)
	if health == 0:
		player_died.emit()
	return true


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)


func add_spores(amount: int) -> void:
	spores += amount
	spores_changed.emit(spores)


func add_max_health(amount: int) -> void:
	max_health += amount
	health += amount
	health_changed.emit(health, max_health)


func grant_shield(amount: int) -> void:
	shield += amount
	shield_changed.emit(shield)


func add_potion(amount := 1) -> bool:
	if potions >= 1:
		return false
	potions = mini(1, potions + amount)
	potions_changed.emit(potions)
	return true


func use_potion() -> bool:
	if potions <= 0 or health <= 0 or health >= max_health:
		return false
	potions -= 1
	potions_changed.emit(potions)
	heal(2)
	return true


func add_relic(relic_id: String) -> void:
	if relics.has(relic_id):
		return
	relics.append(relic_id)
	match relic_id:
		"dewdrop":
			light_damage_bonus += 2
		"twin_leaf":
			extra_projectiles += 1
			light_damage_bonus -= 2
		"dandelion":
			dash_cooldown_mult *= 0.7
		"bellflower":
			move_speed_mult *= 1.15
			dash_iframe_bonus += 0.1
		"bark":
			add_max_health(2)
		"fluorite":
			pickup_radius_mult *= 2.0
			grant_shield(1)
	relics_changed.emit(relics)


func on_combat_room_cleared() -> void:
	combat_rooms_cleared += 1
	if relics.has("bark") and combat_rooms_cleared == 3:
		heal(1)
