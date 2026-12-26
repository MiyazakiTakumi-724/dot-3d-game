class_name BossHigh
extends RefCounted
## 高い所に居座るだけで勝てないように、寄ってこないボスが使う技の決まり（2026-12-26）。
## 「下からまっすぐな弾は届かないが、山なりの技は届く。長くいると足場か居場所を取られる」。数は【提案】。

## 主人公が高い所にこれだけいると、詰めてくる（秒）
const LIMIT := {"らせん塔の番人": 6.0, "満ち引きする溶岩": 5.0, "宝箱の王": 4.0}
## 高い所にいる間、山なりに投げる間（秒。1段目・2段目）。投げないボスは入れない
const LOB_EVERY := {"らせん塔の番人": [2.4, 1.7], "満ち引きする溶岩": [2.4, 1.7]}
const LOB_TIME := 1.1  ## 投げてから落ちるまで（この間、落ちる所に印が出る）
const LOB_RADIUS := 11.0
const RANGE := 220.0  ## これより離れた主人公は数えない（px）
const SINK_WARN := 1.3  ## ひびが出てから沈むまで
const SINK_FOR := 12.0  ## 沈んでいる秒
const SINK_REACH := 2  ## 足もとから、斜めを数えず何マスまで沈むか
const HOP_NEAR := 2  ## 跳んでくる所の、主人公からの道のり（マス）
const HOP_FAR := 4

## 居座った秒を進める。下りると2倍の速さで減る。
static func perch(t: float, delta: float, above: bool) -> float:
	return t + delta if above else maxf(0.0, t - delta * 2.0)

## 沈むマス：主人公のまわりの、ボスの床 floor_h より高い地面。もう沈んでいる所（sunk）と入らないマス（keep）は除く。
static func sink_cells(map: HeightMap, center: Vector2i, floor_h: int, sunk: Dictionary, keep: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in range(-SINK_REACH, SINK_REACH + 1):
		for dx in range(-SINK_REACH, SINK_REACH + 1):
			var c := center + Vector2i(dx, dy)
			if absi(dx) + absi(dy) > SINK_REACH or sunk.has(c) or not HeightPath.open(map, c, keep) or map.is_void(c):
				continue
			if map.get_blocker(c) == HeightMap.Blocker.NONE and map.get_height(c) > floor_h:
				out.append(c)
	return out

## 主人公のそばへ跳んでくるマス：主人公から near〜far 歩で行ける、同じか高い所（1段ずつ登り降りできる道だけ）。なければ (-9999, -9999)。
static func hop_cell(map: HeightMap, player: Vector2i, forbidden: Dictionary, near := HOP_NEAR, far := HOP_FAR) -> Vector2i:
	var h := map.get_height(player)
	var path := HeightPath._search(map, player, 1, 1, forbidden, far, func(c: Vector2i) -> bool:
		return map.get_height(c) >= h and absi(c.x - player.x) + absi(c.y - player.y) >= near and not map.is_void(c) \
			and map.get_blocker(c) == HeightMap.Blocker.NONE)
	return Vector2i(-9999, -9999) if path.is_empty() else path[-1]
