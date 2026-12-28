class_name TreeFall
extends RefCounted
## 倒れる大木（Gimmick.Kind.TREE、2026-12-29）【提案】。剣で切ると、切った人から離れる向きへ倒れる。
## 倒れた先の、木より高くない所にいる敵を押しつぶす。橋になる向き（Gimmick.dir）でなければ、少しすると また育つ。

const LENGTH := 3      ## 倒れてとどくマス数
const FALL_TIME := 0.5  ## 切ってから地面に着くまで
const LIE_TIME := 1.8   ## 橋にならなかった木が、横たわっている秒
const REGROW := 6.0     ## 切りかぶから、また育つまで
const RATE := 0.6       ## 敵の最大いのちに対するダメージの割合
const BOSS_RATE := 0.08

## from にいる人が tree の木を切ったときに倒れる向き（縦横のどれか）。
static func dir_from(from: Vector2, tree: Vector2) -> Vector2i:
	var d := tree - from
	if d.length() < 0.5:
		return Vector2i.DOWN
	if absf(d.x) > absf(d.y):
		return Vector2i(int(signf(d.x)), 0)
	return Vector2i(0, int(signf(d.y)))

## tree から dir へ倒れて届くマス。壁と、木の根もとより高い所の手前で止まる。
static func lane(map: HeightMap, tree: Vector2i, dir: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(1, LENGTH + 1):
		var c := tree + dir * i
		if map.is_wall(c) or map.get_height(c) > map.get_height(tree):
			break
		out.append(c)
	return out

static func damage(max_hp: int, boss := false) -> int:
	return maxi(1, ceili(max_hp * (BOSS_RATE if boss else RATE)))
