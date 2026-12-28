class_name LaunchBoard
extends RefCounted
## 跳ね台（Gimmick.Kind.LAUNCH、2026-12-29）【提案】。鉄球を片側に落とすと、反対側にのっている物が飛ぶ。
## 落とした段数が大きいほど、高く遠くまで飛ぶ。おりは OPEN_LEVELS 段より上から落とさないと、飛んでも壊れない。

const OPEN_LEVELS := 2
const FLY_TIME := 0.7
const MAX_CELLS := 5
const RATE := 0.2        ## 飛ばされた敵のダメージ：最大いのちに対する割合（落とした1段ごと）
const BOSS_RATE := 0.03

## 手前の板（鉄球を落とす側）に当たったか。
static func on_board(g: Gimmick, land_pos: Vector2) -> bool:
	return g.kind == Gimmick.Kind.LAUNCH and g._touches(land_pos, Gimmick.PLATE_REACH)

## 飛ぶマス数と、いちばん高い所の高さ（px）。
static func cells_for(levels: int) -> int:
	return clampi(levels + 1, 1, MAX_CELLS)

static func hop_px(levels: int) -> float:
	return 5.0 + 14.0 * maxi(0, levels)

## from から dir へ n マス飛んで下りるマス。間の壁は飛びこえ、下りられない所（壁・水・高すぎる所）なら、その手前に下りる。
static func landing(map: HeightMap, from: Vector2i, dir: Vector2i, n: int, h: int) -> Vector2i:
	var best := from
	for i in range(1, n + 1):
		var c := from + dir * i
		if map.is_void(c):
			break
		if map.is_wall(c) or map.is_water(c) or map.get_height(c) > h + n - 1:
			continue
		best = c
	return best

static func damage(max_hp: int, levels: int, boss := false) -> int:
	return clampi(ceili(max_hp * (BOSS_RATE if boss else RATE) * maxi(1, levels)), 1, max_hp)
