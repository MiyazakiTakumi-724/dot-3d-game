class_name ShrineWind
extends RefCounted
## 風の輪（風の祠、2026-12-24）【提案】。輪に立って F で、画面の上の方（東西南北の近い方）へ飛ぶ。
## 飛ぶ長さは輪の高さ＋BASE マス。高い所ほど遠くへ飛ぶ。着く所は、今より UP 段まで高い所か、低い所。

const BASE := 2
const UP := 1
const NONE := Vector2i(-1, -1)

## カメラの角度で、画面の上がどの向きか（東西南北に丸める）。
static func up_dir(angle: float) -> Vector2i:
	var v := Vector2.UP.rotated(angle)
	if absf(v.x) > absf(v.y):
		return Vector2i(signi(roundi(v.x * 10.0)), 0)
	return Vector2i(0, signi(roundi(v.y * 10.0)))

static func reach(h: int) -> int:
	return h + BASE

## cell の輪から dir へ飛んだとき着くマス。着けなければ NONE。
static func landing(m: HeightMap, cell: Vector2i, dir: Vector2i) -> Vector2i:
	var h := m.get_height(cell)
	var c := cell + dir * reach(h)
	if not m.in_bounds(c) or m.is_wall(c) or m.is_water(c) or m.is_pit(c) or m.get_height(c) > h + UP:
		return NONE
	return c
