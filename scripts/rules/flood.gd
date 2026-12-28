class_name Flood
extends RefCounted
## 高い池の堤（Gimmick.Kind.DAM、2026-12-29）【提案】。こわすと、水が dir へどっと流れる。
## 同じ高さか低い所へだけ流れ、進むほど横へ広がる。流れの中の敵は押し流され、崖の先なら落ちる。

const LENGTH := 7        ## 堤から、このマス数まで届く（1段落ちるごとに1マスのびる）
const STEP_TIME := 0.07  ## 1マス進む秒
const STAY := 0.9        ## 1マスに水が残っている秒
const PUSH := 46.0       ## 敵を押し流す距離（px）
const HERO_PUSH := 22.0
const RATE := 0.25       ## 敵の最大いのちに対するダメージの割合
const BOSS_RATE := 0.03

## tank（池のマス）から dir へ流れる水が届くマス → 届くまでの秒。
static func path(map: HeightMap, tank: Array[Vector2i], dir: Vector2i) -> Dictionary:
	var out := {}
	var side := Vector2i(dir.y, dir.x)
	var front := {}  # マス → [残りのマス数, 前のマスの高さ]
	for c in tank:
		if not tank.has(c + dir):
			front[c + dir] = [LENGTH, map.get_height(c)]
	var step := 1
	while not front.is_empty():
		var next := {}
		var now := front.keys()
		for c: Vector2i in now:
			var left: int = front[c][0]
			var h: int = front[c][1]
			if left <= 0 or out.has(c) or tank.has(c) or not map.in_bounds(c) or map.is_wall(c) or map.get_height(c) > h:
				continue
			out[c] = step * STEP_TIME
			if map.is_pit(c) or map.is_water(c):
				continue  # 奈落と水へ流れこんで、そこで終わる
			var nh := map.get_height(c)
			_put(next, c + dir, left - 1 + (h - nh), nh)
			if step % 3 == 2:  # 進むほど横へ広がる
				_put(next, c + dir + side, left - 1, nh)
				_put(next, c + dir - side, left - 1, nh)
		front = next
		step += 1
	return out

static func _put(d: Dictionary, c: Vector2i, left: int, h: int) -> void:
	if not d.has(c) or d[c][0] < left:
		d[c] = [left, h]

static func damage(max_hp: int, boss := false) -> int:
	return maxi(1, ceili(max_hp * (BOSS_RATE if boss else RATE)))
