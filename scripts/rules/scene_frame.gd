class_name SceneFrame
extends RefCounted
## イベントシーンの絵を、人が見切れないだけ ずらす（2026-12-27 のユーザーの指摘「リナのリアクションが上に見切れてた」）。
## 話している人と、頭の上に感情の印が出ている人（must）は、印ごと かならず見せる。聞いている人は、入るなら見せる。
## 絵に依存しないので単体テストできる。使うのは Cutscene（毎フレーム、だれが どこに写るかを渡す）。

const FAR := Vector2(44.0, 60.0)  ## これより ずらさないと入らない人は、わざと画面の外にいる（声だけ聞こえる人）
const FAR_LISTENER := 26.0  ## 聞いている人のために ずらす量は、ここまで

## people：{x0, x1, top（頭か、印の上）, chest, feet, must} の並び（画面の点。ずらす前の位置）。safe は、帯と言葉の箱をよけた所。
## now（いま ずらしている量）から一番近い、みんなが入る量を返す。
static func settle(people: Array, safe: Rect2, now: Vector2) -> Vector2:
	var must := people.filter(func(p): return p["must"] and not _outside(p, safe))
	var rest := people.filter(func(p): return not p["must"])
	var lo := -INF  # 絵を下げる量の、下の限り（頭を見せる）
	var hi := INF  # 上の限り（足もとを見せる）
	for p in must:
		lo = maxf(lo, safe.position.y - p["top"])
		hi = minf(hi, safe.end.y - p["chest"])
	hi = maxf(hi, lo)
	for p in rest:
		var need: float = safe.position.y - p["top"]
		if need <= FAR_LISTENER and need > lo and need <= hi:
			lo = need
	for p in must:
		var room: float = safe.end.y - p["feet"]
		if room < hi:
			hi = maxf(room, lo)
	var left := -INF
	var right := INF
	for p in must:
		left = maxf(left, safe.position.x - p["x0"])
		right = minf(right, safe.end.x - p["x1"])
	return Vector2(clampf(now.x, left, right) if left <= right else 0.0, clampf(now.y, lo, hi))

static func _outside(p: Dictionary, safe: Rect2) -> bool:
	return safe.position.x - p["x0"] > FAR.x or p["x1"] - safe.end.x > FAR.x or safe.position.y - p["top"] > FAR.y or p["chest"] - safe.end.y > FAR.y
