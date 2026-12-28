class_name Gimmick
extends RefCounted
## 武器・鉄球・カメラで解く仕掛け（docs/superpowers/specs/2026-12-29-new-gimmicks.md）。
## 一度開けた仕掛けは RunState が覚えていて、死んでも開いたまま。
## 同じ効果の仕掛けは置かない（2026-12-29、ユーザーの決定。茨・つた・もろい壁・レバー・天秤・水門をやめて、下の6つに入れかえた）。
## - CRACK（ひびの入った岩）：上から鉄球を落とすと砕ける（1段以上の高さから）。
## - TARGET（的と上がった橋）：弓で的（trigger）を撃つと、橋（cells の水のマス）が下りる。
## - PLATE（押し板と鉄格子）：鉄球を板（trigger）の上に置く（落とす高さは問わない）と、鉄格子（cells）が上がる。
## - CRYSTAL（魔法の水晶とせり上がる足場）：水晶（trigger）に魔法を当てると、足場（cells）が heights の高さまでせり上がる。
##   閉じている間は地図のままの低さ（高い所へ登れない）。
## - PILLAR（もろい支柱）：支柱（trigger）を爆弾・鉄球・転がる岩で砕くと、高台（cells）が崩れて低い高さへ落ち、上の敵が気絶する。
## - GAZE（視線の石像）：正面から見ている間は赤い視線で阻まれ壊せない。カメラを横へ回して壊すと先へ進める。
## - GUARD（見張りの格子、2026-12-24）：エリアの敵をすべて倒すと、鉄格子（cells）が上がる。祠だけにある。
## - TWIN（ふたりの板、2026-12-24）：主人公と写し身（ShrineTwin）が、trigger の [主人公の板, 写し身の板] に同時に乗ると、鉄格子が上がる。写し身の社だけにある。
## 2026-12-29 に入れかえた6つ（遊ぶときの動きは scripts/game/field_gimmicks.gd。どれも、敵にも効く）：
## - TREE（倒れる大木）：剣で切った向きへ倒れる（TreeFall）。dir へ倒すと、谷か川（cells）にかかって heights の高さの橋になる。
## - LAUNCH（跳ね台）：cells は [手前の板, 支点, 向こうの板]。手前（trigger）へ高い所から鉄球を落とすと、向こうのおりが dir へ飛ぶ（LaunchBoard）。
## - ARCH（重なる門）：cells の2つの門が画面で上下に重なる向きから見ると、つながって通りぬけられる（TwinArch）。一度通れば、いつでも通れる。
## - GRASS（枯れ草の原）：炎が dir（風下）へ燃え広がる（GrassFire）。宝（prize）のマスが燃えると開く。
## - DAM（高い池の堤）：爆弾でこわすと、水が dir へ流れて敵を押し流す（Flood）。池の底に宝。
## - THIEF（宝をかついで逃げる小鬼）：つかまえると、その場に宝を落とす（Thief）。cells は、はじめにいるマス。

enum Kind { CRACK, TARGET, PLATE, CRYSTAL, PILLAR, GAZE, GUARD, TWIN, TREE, LAUNCH, ARCH, GRASS, DAM, THIEF }

const NONE := Vector2i(-1, -1)
const FIRE_REACH := 8.0  ## 炎の当たる所から、マスのふちまでこの距離なら燃える（炎の広さに足す）
const PLATE_REACH := 3.0  ## 鉄球の中心が、押し板のマスのふちからこの距離までなら沈む

var id := ""
var kind: Kind = Kind.CRACK
## ふさぐマス（TARGET では橋になる水のマス）
var cells: Array[Vector2i] = []
## 武器を当てるマス（TARGET では的、PLATE は板、CRYSTAL は水晶、TREE は木、LAUNCH は手前の板。ほかは cells と同じ）
var trigger: Array[Vector2i] = []
## CRYSTAL・PILLAR・TREE：開けたときの cells の高さ（cells と同じ順）
var heights: Array[int] = []
## 閉じている間、鉤縄でかかれないマス（宝ののった高台。2026-12-29）
var guard: Array[Vector2i] = []
## 向き（TREE 橋になる倒れ方・LAUNCH 飛ぶ方・GRASS 風下・DAM 流れる方）
var dir := Vector2i.ZERO
## 閉じている間は取れない宝のマス（なければ NONE）
var prize := NONE
## TREE：橋がかかる前の谷の高さと、水だったか（cells と同じ順。open が覚える）
var _base: Array[int] = []
var _wet: Array[bool] = []

static func make(gid: String, k: Kind, c: Array, t: Array, h: Array = []) -> Gimmick:
	var g := Gimmick.new()
	g.id = gid
	g.kind = k
	g.cells.assign(c)
	g.trigger.assign(t)
	g.heights.assign(h)
	return g

## エリアのデータ [id, 種類の名前, ふさぐマス, 当てるマス, (開けたときの高さ), (鉤縄がかからないマス), (向き), (宝のマス)] から作る。
static func from_data(d: Array) -> Gimmick:
	var g := make(d[0], Kind[d[1]], d[2], d[3], d[4] if d.size() > 4 else [])
	if d.size() > 5:
		g.guard.assign(d[5])
	if d.size() > 6:
		g.dir = d[6]
	if d.size() > 7:
		g.prize = d[7]
	return g

## ARCH：もう片方の門（門のマスでなければ NONE）。
func other(c: Vector2i) -> Vector2i:
	if kind != Kind.ARCH or cells.size() < 2 or not cells.has(c):
		return NONE
	return cells[1] if c == cells[0] else cells[0]

static func blocker(k: Kind) -> HeightMap.Blocker:
	match k:
		Kind.CRACK:
			return HeightMap.Blocker.CRACK
		Kind.PLATE, Kind.GUARD, Kind.TWIN:
			return HeightMap.Blocker.BARS
		Kind.DAM:
			return HeightMap.Blocker.DAM
	return HeightMap.Blocker.NONE

## まだ開いていない形にする（CRYSTAL・TREE の橋・ARCH・GRASS・THIEF は地図のまま。PILLAR・GAZE・TREE は支え・像・木を置く）。
func close(map: HeightMap) -> void:
	match kind:
		Kind.TARGET:
			for c in cells:
				map.set_water(c, true)
		Kind.CRYSTAL, Kind.ARCH, Kind.GRASS, Kind.THIEF:
			pass
		Kind.PILLAR:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.PILLAR)
		Kind.TREE:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.TREE)
		Kind.LAUNCH:
			map.set_blocker(cells[1], HeightMap.Blocker.BOARD)
			map.set_blocker(cells[2], HeightMap.Blocker.BARS)
		Kind.GAZE:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.GAZE)
			for c in cells:
				if not trigger.has(c):
					map.set_blocker(c, HeightMap.Blocker.BARS)
		_:
			for c in cells:
				map.set_blocker(c, blocker(kind))

## 開いた形にする（岩・堤・鉄格子・石像はなくなり、橋は渡れ、水晶・支柱・大木は高さが変わる）。
func open(map: HeightMap) -> void:
	match kind:
		Kind.TARGET:
			for c in cells:
				map.set_water(c, false)
		Kind.CRYSTAL:
			_set_heights(map)
		Kind.TREE:
			if _base.is_empty():
				for c in cells:
					_base.append(map.get_height(c))
					_wet.append(map.is_water(c))
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NONE)
			for c in cells:
				map.set_water(c, false)
			_set_heights(map)
		Kind.PILLAR:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NONE)
			for i in cells.size():
				var c := cells[i]
				var target_h := heights[i] if i < heights.size() else maxi(0, map.get_height(c) - 2)
				map.set_height(c, target_h)
		Kind.LAUNCH:
			map.set_blocker(cells[1], HeightMap.Blocker.BOARD)  # 支点は残る
			map.set_blocker(cells[2], HeightMap.Blocker.NONE)
		Kind.GAZE:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NONE)
			for c in cells:
				map.set_blocker(c, HeightMap.Blocker.NONE)
		Kind.ARCH, Kind.GRASS, Kind.THIEF:
			pass
		_:
			for c in cells:
				map.set_blocker(c, HeightMap.Blocker.NONE)

## TREE：かかった橋を外して、谷の形に戻す（地形の絵を作るときだけ。FieldGimmicks.before_terrain）。
func lower(map: HeightMap) -> void:
	for i in _base.size():
		map.set_height(cells[i], _base[i])
		map.set_water(cells[i], _wet[i])

## TREE：i 番目のマスの、橋がかかる前の高さ・水だったか。
func base_height(i: int) -> int:
	return _base[i] if i < _base.size() else 0

func base_water(i: int) -> bool:
	return i < _wet.size() and _wet[i]

func _set_heights(map: HeightMap) -> void:
	for i in mini(cells.size(), heights.size()):
		map.set_height(cells[i], heights[i])

func _touches(p: Vector2, extra: float) -> bool:
	for c in trigger:
		var lo := Vector2(c) * HeightMap.CELL_PX
		var nearest := p.clamp(lo, lo + Vector2.ONE * HeightMap.CELL_PX)
		if p.distance_to(nearest) <= extra:
			return true
	return false

## 鉄球が land_pos に、fall_levels 段落ちて着いた。ひびの岩と跳ね台は上から、押し板・支柱・石像も反応する。
func by_ball(land_pos: Vector2, fall_levels: int) -> bool:
	if kind == Kind.PLATE:
		return _touches(land_pos, PLATE_REACH)
	if kind == Kind.LAUNCH:
		return fall_levels >= LaunchBoard.OPEN_LEVELS and _touches(land_pos, PLATE_REACH)
	if kind in [Kind.PILLAR, Kind.GAZE]:
		return fall_levels >= 0 and _touches(land_pos, IronBall.HIT_RADIUS + 4.0)
	return kind == Kind.CRACK and fall_levels >= 1 and _touches(land_pos, IronBall.HIT_RADIUS)

## 魔法（弾・炎・雷）が point のまわり radius に当たった。
func by_magic(point: Vector2, radius: float) -> bool:
	return kind in [Kind.CRYSTAL, Kind.GAZE] and _touches(point, radius + FIRE_REACH)

## 爆弾が point のまわり radius で弾けた。
func by_bomb(point: Vector2, radius: float) -> bool:
	return kind in [Kind.DAM, Kind.PILLAR, Kind.GAZE] and _touches(point, radius)

## 矢が land_pos に落ちた。
func by_arrow(land_pos: Vector2) -> bool:
	return kind in [Kind.TARGET, Kind.GAZE] and _touches(land_pos, IronBall.HIT_RADIUS)

## pos（高さ h）から facing へ剣を振った。大木と石像に当たる。下から上へは届かない。
func by_sword(pos: Vector2, h: int, facing: Vector2, map: HeightMap, thrust := false, reach_mult := 1.0) -> bool:
	if not (kind in [Kind.TREE, Kind.GAZE]):
		return false
	for c in trigger:
		if Sword.hits(pos, h, facing, HeightMap.cell_center(c), map.get_height(c), thrust, reach_mult):
			return true
		if kind == Kind.TREE and Sword.hits(pos, h, facing, _near(c, pos), map.get_height(c), thrust, reach_mult):
			return true
	return false

## pos（高さ h）で回転斬りを振った。
func by_spin(pos: Vector2, h: int, map: HeightMap, reach_mult := 1.0) -> bool:
	if not (kind in [Kind.TREE, Kind.GAZE]):
		return false
	for c in trigger:
		if Sword.hits_around(pos, h, HeightMap.cell_center(c), map.get_height(c), reach_mult):
			return true
		if kind == Kind.TREE and Sword.hits_around(pos, h, _near(c, pos), map.get_height(c), reach_mult):
			return true
	return false

## マス c の太い幹の、pos にいちばん近い所。
static func _near(c: Vector2i, pos: Vector2) -> Vector2:
	var lo := Vector2(c) * HeightMap.CELL_PX + Vector2(2.0, 2.0)
	return pos.clamp(lo, lo + Vector2(12.0, 12.0))

## GAZE：石像の正面の向き（heights が 2つ以上あれば [dx, dy]、なければ南向き Vector2.DOWN）。
static func gaze_face(g: Gimmick) -> Vector2:
	if g.heights.size() >= 2:
		var v := Vector2(g.heights[0], g.heights[1])
		if v != Vector2.ZERO:
			return v.normalized()
	return Vector2.DOWN

## GAZE：石像を正面から見てしまうカメラ角度（この向き ±60° の間は視線が直撃する）。
static func gaze_view_angle(g: Gimmick) -> float:
	return (-gaze_face(g)).angle() + PI / 2.0
