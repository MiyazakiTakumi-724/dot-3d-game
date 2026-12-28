class_name Gimmick
extends RefCounted
## 武器で開く仕掛け（docs/superpowers/specs/2026-11-25-world-map-design.md 5章）。
## - CRACK（ひびの入った岩）：上から鉄球を落とすと砕ける（1段以上の高さから）。
## - TARGET（的と上がった橋）：弓で的（trigger）を撃つと、橋（cells の水のマス）が下りる。
## - THORNS（茨）：炎の魔法で燃える。
## - VINES（つた）：剣で斬れる。
## 一度開けた仕掛けは RunState が覚えていて、死んでも開いたまま。
## 2026-11-26（3回目の直し）に足したもの：
## - PLATE（押し板と鉄格子）：鉄球を板（trigger）の上に置く（落とす高さは問わない）と、鉄格子（cells）が上がる。
## - LEVER（レバーと鉄格子）：レバー（trigger）のとなりに立って F で引くと、鉄格子が上がる。
## - CRYSTAL（魔法の水晶とせり上がる足場）：水晶（trigger）に魔法を当てると、足場（cells）が heights の高さまでせり上がる。
##   閉じている間は地図のままの低さ（高い所へ登れない）。高低差を使う仕掛け。
## - BRITTLE（もろい壁）：爆弾でだけ崩れる。
## 高所・回転を活かす4つの仕掛け：
## - PILLAR（もろい支柱）：支柱（trigger）を爆弾・鉄球・転がる岩で砕くと、高台（cells）が崩れて低い高さへ落ち、上の敵が気絶する。
## - SEESAW（天秤の仕掛け）：F または鉄球で動かすと、cells の足場がそれぞれの目標高さへ上下に入れ替わる。
## - DRAIN（水門・溶岩栓）：そばで F を押すと、水や溶岩（cells）が引いて歩ける床になる。
## - GAZE（視線の石像）：正面から見ている間は赤い視線で阻まれ壊せない。カメラを横へ回して壊すと先へ進める。
## - GUARD（見張りの格子、2026-12-24）：エリアの敵をすべて倒すと、鉄格子（cells）が上がる。祠だけにある。
## - TWIN（ふたりの板、2026-12-24）：主人公と写し身（ShrineTwin）が、trigger の [主人公の板, 写し身の板] に同時に乗ると、鉄格子が上がる。写し身の社だけにある。

enum Kind { CRACK, TARGET, THORNS, VINES, PLATE, LEVER, CRYSTAL, BRITTLE, PILLAR, SEESAW, DRAIN, GAZE, GUARD, TWIN }

const FIRE_REACH := 8.0  ## 炎の当たる所から、マスのふちまでこの距離なら燃える（炎の広さに足す）
const PLATE_REACH := 3.0  ## 鉄球の中心が、押し板のマスのふちからこの距離までなら沈む

var id := ""
var kind: Kind = Kind.CRACK
## ふさぐマス（TARGET では橋になる水のマス）
var cells: Array[Vector2i] = []
## 武器を当てるマス（TARGET では的、PLATE は板、LEVER はレバー、CRYSTAL は水晶。ほかは cells と同じ）
var trigger: Array[Vector2i] = []
## CRYSTAL：開けたときの cells の高さ（cells と同じ順）
var heights: Array[int] = []
## 閉じている間、鉤縄でかかれないマス（宝ののった高台。2026-12-29）
var guard: Array[Vector2i] = []

static func make(gid: String, k: Kind, c: Array, t: Array, h: Array = []) -> Gimmick:
	var g := Gimmick.new()
	g.id = gid
	g.kind = k
	g.cells.assign(c)
	g.trigger.assign(t)
	g.heights.assign(h)
	return g

## エリアのデータ [id, 種類の名前, ふさぐマス, 当てるマス, (開けたときの高さ), (鉤縄がかからないマス)] から作る。
static func from_data(d: Array) -> Gimmick:
	var g := make(d[0], Kind[d[1]], d[2], d[3], d[4] if d.size() > 4 else [])
	if d.size() > 5:
		g.guard.assign(d[5])
	return g

static func blocker(k: Kind) -> HeightMap.Blocker:
	match k:
		Kind.CRACK:
			return HeightMap.Blocker.CRACK
		Kind.THORNS:
			return HeightMap.Blocker.THORNS
		Kind.VINES:
			return HeightMap.Blocker.VINES
		Kind.PLATE, Kind.LEVER, Kind.GUARD, Kind.TWIN:
			return HeightMap.Blocker.BARS
		Kind.BRITTLE:
			return HeightMap.Blocker.BRITTLE
	return HeightMap.Blocker.NONE

## まだ開いていない形にする（CRYSTAL・SEESAW は地図のままの高さ。PILLAR・GAZE・SEESAW・DRAIN は支え・像を置く）。
func close(map: HeightMap) -> void:
	match kind:
		Kind.TARGET, Kind.DRAIN:
			for c in cells:
				map.set_water(c, true)
			if kind == Kind.DRAIN:
				for t in trigger:
					map.set_blocker(t, HeightMap.Blocker.NPC)
		Kind.CRYSTAL:
			pass
		Kind.SEESAW:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NPC)
		Kind.PILLAR:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.PILLAR)
		Kind.GAZE:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.GAZE)
			for c in cells:
				if not trigger.has(c):
					map.set_blocker(c, HeightMap.Blocker.BARS)
		_:
			for c in cells:
				map.set_blocker(c, blocker(kind))

## 開いた形にする（岩・茨・つた・鉄格子・石像はなくなり、橋や水門は渡れ、水晶・天秤・支柱は高さが変わる）。
func open(map: HeightMap) -> void:
	match kind:
		Kind.TARGET:
			for c in cells:
				map.set_water(c, false)
		Kind.DRAIN:
			for i in cells.size():
				var c := cells[i]
				map.set_water(c, false)
				if i < heights.size():
					map.set_height(c, heights[i])
		Kind.CRYSTAL, Kind.SEESAW:
			for i in cells.size():
				if i < heights.size():
					map.set_height(cells[i], heights[i])
		Kind.PILLAR:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NONE)
			for i in cells.size():
				var c := cells[i]
				var target_h := heights[i] if i < heights.size() else maxi(0, map.get_height(c) - 2)
				map.set_height(c, target_h)
		Kind.GAZE:
			for t in trigger:
				map.set_blocker(t, HeightMap.Blocker.NONE)
			for c in cells:
				map.set_blocker(c, HeightMap.Blocker.NONE)
		_:
			for c in cells:
				map.set_blocker(c, HeightMap.Blocker.NONE)

func _touches(p: Vector2, extra: float) -> bool:
	for c in trigger:
		var lo := Vector2(c) * HeightMap.CELL_PX
		var nearest := p.clamp(lo, lo + Vector2.ONE * HeightMap.CELL_PX)
		if p.distance_to(nearest) <= extra:
			return true
	return false

## 鉄球が land_pos に、fall_levels 段落ちて着いた。ひびの岩は上から、押し板・天秤・支柱・石像も反応する。
func by_ball(land_pos: Vector2, fall_levels: int) -> bool:
	if kind == Kind.PLATE:
		return _touches(land_pos, PLATE_REACH)
	if kind == Kind.SEESAW:
		return _touches(land_pos, IronBall.HIT_RADIUS + PLATE_REACH)
	if kind in [Kind.PILLAR, Kind.GAZE]:
		return fall_levels >= 0 and _touches(land_pos, IronBall.HIT_RADIUS + 4.0)
	return kind == Kind.CRACK and fall_levels >= 1 and _touches(land_pos, IronBall.HIT_RADIUS)

## レバー・天秤・水門のとなり（斜めも）の cell に立っている。高さの差は1段まで。
func by_hand(cell: Vector2i, map: HeightMap) -> bool:
	if not (kind in [Kind.LEVER, Kind.SEESAW, Kind.DRAIN]):
		return false
	for t in trigger:
		var d := (cell - t).abs()
		if maxi(d.x, d.y) == 1 and absi(map.get_height(cell) - map.get_height(t)) <= 1:
			return true
	return false

## 魔法（弾・炎・雷）が point のまわり radius に当たった。
func by_magic(point: Vector2, radius: float) -> bool:
	return kind in [Kind.CRYSTAL, Kind.GAZE] and _touches(point, radius + FIRE_REACH)

## 爆弾が point のまわり radius で弾けた。
func by_bomb(point: Vector2, radius: float) -> bool:
	if kind in [Kind.BRITTLE, Kind.PILLAR, Kind.GAZE]:
		return _touches(point, radius)
	return false

## 矢が land_pos に落ちた。
func by_arrow(land_pos: Vector2) -> bool:
	return kind in [Kind.TARGET, Kind.GAZE] and _touches(land_pos, IronBall.HIT_RADIUS)

## 炎の魔法が point のまわり radius に当たった。
func by_fire(point: Vector2, radius: float) -> bool:
	return kind == Kind.THORNS and _touches(point, radius + FIRE_REACH)

func _vine_hit(c: Vector2i, pos: Vector2, h: int, facing: Vector2, map: HeightMap, thrust: bool, reach_mult: float) -> bool:
	var th: int = map.get_height(c)
	var center := HeightMap.cell_center(c)
	if Sword.hits(pos, h, facing, center, th, thrust, reach_mult):
		return true
	var lo := Vector2(c) * HeightMap.CELL_PX + Vector2(2.0, 2.0)
	var hi := Vector2(c + Vector2i.ONE) * HeightMap.CELL_PX - Vector2(2.0, 2.0)
	return Sword.hits(pos, h, facing, pos.clamp(lo, hi), th, thrust, reach_mult)

## pos（高さ h）から facing へ剣を振った。下から上へは届かない。
func by_sword(pos: Vector2, h: int, facing: Vector2, map: HeightMap, thrust := false, reach_mult := 1.0) -> bool:
	if kind == Kind.VINES:
		for c in cells:
			if _vine_hit(c, pos, h, facing, map, thrust, reach_mult):
				return true
		for c in trigger:
			if _vine_hit(c, pos, h, facing, map, thrust, reach_mult):
				return true
		return false
	if kind == Kind.GAZE:
		for c in trigger:
			if Sword.hits(pos, h, facing, HeightMap.cell_center(c), map.get_height(c), thrust, reach_mult):
				return true
	return false

## pos（高さ h）で回転斬りを振った。つた・視線の石像を斬る。
func by_spin(pos: Vector2, h: int, map: HeightMap, reach_mult := 1.0) -> bool:
	if not (kind in [Kind.VINES, Kind.GAZE]):
		return false
	for c in (cells + trigger if kind == Kind.VINES else trigger):
		if Sword.hits_around(pos, h, HeightMap.cell_center(c), map.get_height(c), reach_mult):
			return true
		if kind == Kind.VINES:
			var lo := Vector2(c) * HeightMap.CELL_PX + Vector2(2.0, 2.0)
			var hi := Vector2(c + Vector2i.ONE) * HeightMap.CELL_PX - Vector2(2.0, 2.0)
			if Sword.hits_around(pos, h, pos.clamp(lo, hi), map.get_height(c), reach_mult):
				return true
	return false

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
