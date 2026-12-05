class_name Sword
extends RefCounted
## 剣（design.md 7章、17.3）。向いている方の前、扇の形（左右60°、22pxまで）に当たる。
## 当たるのは同じ高さと1段下。下から上へは、1段でも届かない（2026-11-24 決定）。
## 技能「突き」を覚えると、正面の細い範囲（左右20°）に THRUST_REACH まで届く。
## 段差を飛び降りてすぐ（0.35秒以内）に振ると「落下斬り」になり、落ちた段数の分だけ強くなる。

const INTERVAL := 0.4  ## 振る間隔（秒）
const REACH := 22.0  ## 体の中心から届く距離（px）
const HALF_ARC := PI / 3.0  ## 正面から左右にこの角度まで
const CLOSE := 6.0  ## これより近いものは、向きに関係なく当たる
const FALL_WINDOW := 0.35  ## 飛び降りてからこの秒数のうちに振ると落下斬り
const FALL_WINDOW_STRONG := 0.6  ## 技能「落下斬り強化」で落下斬りの受付時間を延長
const SPIN_INTERVAL := 0.8  ## 回転斬り（技能）の後、次に振れるまで【提案】
const THRUST_REACH := 36.0  ## 技能「突き」で正面に届く距離【提案】
const THRUST_HALF_ARC := PI / 9.0

var cooldown := 0.0

func update(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)

## 振れれば振って true。振った後 INTERVAL の間は振れない。
func try_swing() -> bool:
	if cooldown > 0.0:
		return false
	cooldown = INTERVAL
	return true

## 回転斬り（技能）。振れれば true。
func try_spin() -> bool:
	if cooldown > 0.0:
		return false
	cooldown = SPIN_INTERVAL
	return true

## 回転斬り：向きに関係なく、周りの REACH の中に当たる（高さの決まりは普通の一振りと同じ）。
static func hits_around(origin: Vector2, h: int, target: Vector2, target_h: int, reach_mult := 1.0) -> bool:
	var dh := target_h - h
	if dh < -1 or not Damage.can_hit(h, target_h):
		return false
	return origin.distance_to(target) <= REACH * reach_mult

## origin（高さ h）から facing の向きに振って、target（高さ target_h）に当たるか。
## 下から上へは届かない（Damage.can_hit）。
## thrust は技能「突き」を覚えているか。reach_mult は剣の特色 reach（届く長さの倍率）。
static func hits(origin: Vector2, h: int, facing: Vector2, target: Vector2, target_h: int, thrust := false, reach_mult := 1.0) -> bool:
	var dh := target_h - h
	if dh < -1 or not Damage.can_hit(h, target_h):
		return false
	var d := target - origin
	var dist := d.length()
	if dist < CLOSE:
		return true
	var angle := absf(facing.angle_to(d))
	if thrust and dist <= THRUST_REACH * reach_mult and angle <= THRUST_HALF_ARC:
		return true
	if dist > REACH * reach_mult:
		return false
	return angle <= HALF_ARC
