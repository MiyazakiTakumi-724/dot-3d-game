class_name LightShare
extends RefCounted
## 灯りわけ（2026-12-26 夜）：足もとに、胸の灯りを ひとつ分けて置く。終盤に、ミナの話であの夜を思い出して目覚める（StoryMina）。
## 「新たな灯の能力に目覚めたい」はユーザーの希望、中身と数は【提案】。
##
## 灯りの輪の中では、
## ・魔物の黒い光がうすれて、動きがにぶる（遅くなる）。ボスは遅くならず、構えが削れやすくなる（GUARD_MULT）。
## ・見えている幻の橋は、向きを変えても消えない（先にカメラを回して見つけるのは同じ。見つけたものを、つなぎとめる）。
## 高低差：まわりを見おろす所に置くほど、輪が広い。灯りより高い所は照らせない（下から上へは攻撃できないのと同じ）。

## 目覚めたことを覚える run.flags のキー
const FLAG := "light_share"
const COST := 15  ## マナ
const SECONDS := 9.0  ## 灯っている秒
const WAIT := 16.0  ## 置いてから、次に置けるまでの秒
const RADIUS := 34.0  ## 平らな所での輪の広さ（px）
const PER_LEVEL := 13.0  ## 見おろす段数1つで広がる分
const MAX_LEVELS := 4
const LOOK := 3  ## まわり何マスを見おろすか
const SLOW := 0.4  ## 輪の中にいる間、かけつづける遅さの秒（出ると、すぐ元に戻る）
const GUARD_MULT := 1.5

var active := false
var pos := Vector2.ZERO
var height := 0
var radius := 0.0
var left := 0.0
var wait := 0.0

static func awake(flags: Dictionary) -> bool:
	return flags.get(FLAG, false)

## c に置くと、まわりを何段見おろすか（奈落・水・壁・島の外は数えない）。
static func overlook(m: HeightMap, c: Vector2i) -> int:
	var h := m.get_height(c)
	var low := h
	for dy in range(-LOOK, LOOK + 1):
		for dx in range(-LOOK, LOOK + 1):
			var n := c + Vector2i(dx, dy)
			if Vector2(dx, dy).length() > LOOK + 0.5 or not m.in_bounds(n) or m.is_wall(n) or m.is_pit(n) or m.is_void(n) or m.is_water(n):
				continue
			low = mini(low, m.get_height(n))
	return clampi(h - low, 0, MAX_LEVELS)

static func radius_for(levels: int) -> float:
	return RADIUS + PER_LEVEL * clampi(levels, 0, MAX_LEVELS)

func ready() -> bool:
	return wait <= 0.0

## 置く。待ち時間が残っているか、マナが足りなければ false。前の灯りは消える。
func place(m: HeightMap, at: Vector2, h: int, mana: Mana) -> bool:
	if not ready() or not mana.try_spend(COST):
		return false
	active = true
	pos = at
	height = h
	radius = radius_for(overlook(m, HeightMap.world_to_cell(at)))
	left = SECONDS
	wait = WAIT
	return true

## 1フレーム進める。いま消えたら true。
func update(delta: float) -> bool:
	wait = maxf(0.0, wait - delta)
	if not active:
		return false
	left -= delta
	if left <= 0.0:
		put_out()
		return true
	return false

func put_out() -> void:
	active = false
	left = 0.0

## 明るさ（0〜1）。消える前の2秒で、だんだん弱くなる。
func strength() -> float:
	return clampf(left / 2.0, 0.0, 1.0) if active else 0.0

## 高さ h の p が、灯りの輪の中か。
func lights(p: Vector2, h: int) -> bool:
	return active and h <= height and p.distance_to(pos) <= radius

## この橋を、つなぎとめているか（いま渡れて、どこかのマスが輪の中）。
func holds(b: PhantomBridge) -> bool:
	if not active or b == null or not b.solid:
		return false
	return ([b.start, b.goal] + Array(b.cells)).any(func(c): return lights(HeightMap.cell_center(c), b.height))
