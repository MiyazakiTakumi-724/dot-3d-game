class_name TwinArch
extends RefCounted
## 重なる門（Gimmick.Kind.ARCH、2026-12-29）【提案】。離れた2つの門が、画面で上下にまっすぐ重なる向きから見ると、つながる。
## 「見る向きを変えると、本当の姿が見える」の仕掛け。幻の橋（PhantomBridge）は向きが印で決まっているが、こちらは門を見て自分で合わせる。

const OVERLAP := 12.0             ## 画面での横のずれがこれより小さければ重なっている（門の幅は14px）
const MIN_OFF := deg_to_rad(8.0)  ## 遠い門どうしでも、この角度のずれまでは重なっているとみなす
const HINT := deg_to_rad(50.0)    ## 光りはじめる角度のずれ

static func _off(angle: float, a: Vector2, b: Vector2) -> float:
	var d := (b - a).rotated(-angle)
	return absf(atan2(d.x, absf(d.y)))

static func linked(angle: float, a: Vector2, b: Vector2) -> bool:
	return absf((b - a).rotated(-angle).x) <= OVERLAP or _off(angle, a, b) <= MIN_OFF

## 光の強さ（0〜1）。重なりに近いほど強い。
static func glow(angle: float, a: Vector2, b: Vector2) -> float:
	if linked(angle, a, b):
		return 1.0
	return 0.7 * (1.0 - clampf((_off(angle, a, b) - MIN_OFF) / (HINT - MIN_OFF), 0.0, 1.0))

## b が a の真上に見えるカメラの角度。
static func view_angle(a: Vector2, b: Vector2) -> float:
	return wrapf((b - a).angle() + PI / 2.0, -PI, PI)
