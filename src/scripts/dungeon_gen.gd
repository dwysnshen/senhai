extends RefCounted
class_name DungeonGen
## 第 1 层 8 房间随机地牢生成器（遵守 ADR-008：全部使用 RunRNG）。
## 布局：起点(1) + 战斗(5) + 宝箱(1) + 守卫(1)，线性带少量分叉，起点与守卫不相邻。

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func generate(rng: RandomNumberGenerator) -> Dictionary:
	var coords: Array[Vector2i] = [Vector2i.ZERO]
	var cur := Vector2i.ZERO
	# 先生成一条至少 5 格的主干，保证起点与终点不相邻
	while coords.size() < 6:
		var candidates: Array[Vector2i] = []
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if not coords.has(nxt):
				candidates.append(nxt)
		if candidates.is_empty():
			cur = coords[rng.randi_range(0, coords.size() - 1)]
			continue
		cur = candidates[rng.randi_range(0, candidates.size() - 1)]
		coords.append(cur)

	# 再从已有房间长出 2 个分支房间凑满 8 间
	while coords.size() < 8:
		var base := coords[rng.randi_range(1, coords.size() - 2)]
		var candidates: Array[Vector2i] = []
		for d in DIRS:
			var nxt: Vector2i = base + d
			if not coords.has(nxt):
				candidates.append(nxt)
		if not candidates.is_empty():
			coords.append(candidates[rng.randi_range(0, candidates.size() - 1)])

	# 计算到起点的 BFS 步数
	var dist := {Vector2i.ZERO: 0}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var node: Vector2i = queue.pop_front()
		for d in DIRS:
			var nb: Vector2i = node + d
			if coords.has(nb) and not dist.has(nb):
				dist[nb] = dist[node] + 1
				queue.append(nb)

	# 选最远的房间作为守卫房（与起点距离 >= 2，保证不相邻）
	var boss_coord := coords[coords.size() - 1]
	var max_d := -1
	for c in coords:
		if c != Vector2i.ZERO and dist.get(c, 0) > max_d:
			max_d = dist[c]
			boss_coord = c

	# 选一个叶子或中间分支房作为宝箱房（既不是起点也不是守卫房）
	var treasure_coord := coords[1]
	for c in coords:
		if c == Vector2i.ZERO or c == boss_coord:
			continue
		var nb_count := 0
		for d in DIRS:
			if coords.has(c + d):
				nb_count += 1
		if nb_count == 1:
			treasure_coord = c
			break

	var rooms := {}
	var combat_idx := 0
	# 按距离排序分配战斗房序号，确保前两个战斗房只刷小怪
	var sorted := coords.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return dist.get(a, 0) < dist.get(b, 0)
	)
	for c in sorted:
		var rtype := "combat"
		var c_order := 0
		if c == Vector2i.ZERO:
			rtype = "start"
		elif c == boss_coord:
			rtype = "boss"
		elif c == treasure_coord:
			rtype = "treasure"
		else:
			combat_idx += 1
			c_order = combat_idx

		var nbs: Array[Vector2i] = []
		for d in DIRS:
			if coords.has(c + d):
				nbs.append(c + d)

		rooms[c] = {
			"coord": c,
			"type": rtype,
			"cleared": (rtype == "start" or rtype == "treasure"),
			"visited": (c == Vector2i.ZERO),
			"opened": false,
			"combat_order": c_order,
			"neighbors": nbs,
		}
	return rooms
