extends Node
## RunRNG：一局游戏内所有玩法随机数的唯一来源（ADR-008 第 1 条）。
##
## 房间布局、刷怪、掉落都必须从这里取随机数；纯视觉粒子不受限制。
## 开局调用 `begin_run()` 固定种子，方便复现与联机同步。

var rng := RandomNumberGenerator.new()
var current_seed: int = 0
var run_index: int = 0


func begin_run(seed_value: int = 0) -> int:
	run_index += 1
	if seed_value != 0:
		current_seed = seed_value
	else:
		current_seed = int(Time.get_unix_time_from_system() * 1000.0) ^ randi()
	rng.seed = current_seed
	return current_seed


func randf() -> float:
	return rng.randf()


func randf_range(from: float, to: float) -> float:
	return rng.randf_range(from, to)


func randi_range(from: int, to: int) -> int:
	return rng.randi_range(from, to)


func pick(items: Array):
	if items.is_empty():
		return null
	return items[rng.randi_range(0, items.size() - 1)]
