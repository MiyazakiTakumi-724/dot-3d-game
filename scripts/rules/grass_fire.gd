class_name GrassFire
extends RefCounted
## 枯れ草の原の火（Gimmick.Kind.GRASS、2026-12-29）【提案】。火は風下（wind）へ速く、横へはゆっくり広がり、風上へは広がらない。
## 風上に立って火を付ければ安全で、風下にいると自分も燃える。燃えつきた草は、しばらくすると また生える。

const DOWNWIND := 0.2   ## となりの風下のマスに火がうつるまでの秒
const SIDE := 0.5       ## 横のマスに火がうつるまでの秒
const BURN := 1.4       ## 1マスが燃えている秒
const REGROW := 16.0    ## 燃えつきてから、また生えるまでの秒
const RATE := 0.12      ## 敵の最大いのちに対するダメージの割合（火のついたマスに入ったとき。そのあとは やけど）
const BOSS_RATE := 0.02
const HERO_ATTACK := 5  ## 主人公が燃えたときの攻撃力

var cells: Array[Vector2i] = []
var wind := Vector2i.RIGHT
var _t := {}  # 火がついてからの秒（草のままなら、ない）

func _init(c: Array[Vector2i], w: Vector2i) -> void:
	cells = c
	wind = w

func burning(c: Vector2i) -> bool:
	return _t.has(c) and _t[c] < BURN

func burnt(c: Vector2i) -> bool:
	return _t.has(c) and _t[c] >= BURN

func any_burning() -> bool:
	return cells.any(burning)

## 火を付ける。草がないか、もう燃えていたら false。
func ignite(c: Vector2i) -> bool:
	if not cells.has(c) or _t.has(c):
		return false
	_t[c] = 0.0
	return true

## point のまわり radius の炎が届くマス。
func touching(point: Vector2, radius: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in cells:
		var lo := Vector2(c) * HeightMap.CELL_PX
		if point.distance_to(point.clamp(lo, lo + Vector2.ONE * HeightMap.CELL_PX)) <= radius:
			out.append(c)
	return out

static func damage(max_hp: int, boss := false) -> int:
	return maxi(1, ceili(max_hp * (BOSS_RATE if boss else RATE)))

## 進める。新しく火がついたマスを返す。
func update(delta: float) -> Array[Vector2i]:
	var lit: Array[Vector2i] = []
	for c in _t.keys():
		_t[c] += delta
	var side := Vector2i(wind.y, wind.x)
	for c: Vector2i in _t.keys():
		if _t[c] >= BURN + REGROW:
			_t.erase(c)
			continue
		if _t[c] >= BURN + 0.5:
			continue
		if _t[c] >= DOWNWIND:
			lit.append(c + wind)
		if _t[c] >= SIDE:
			lit.append_array([c + side, c - side])
	return lit.filter(ignite)
