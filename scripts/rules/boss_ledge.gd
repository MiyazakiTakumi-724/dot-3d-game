class_name BossLedge
extends RefCounted
## 巨人の岩棚の「もろい足場」（2026-12-22 の見直し）。ひびの入った3×3マスに鉄球か爆弾を落とすと、足場ごと下の地面まで崩れる。
## 乗っていた巨人は一緒に落ちて体勢を崩し、しばらくの間、岩棚に残った主人公が上から攻められる（高さが入れかわる）。
## design.md の「巨人の足場を鉄球で割って下へ落とす」（ユーザーが採用した案）。場所は地図から決める。数は【提案】。

const COUNT := 3  ## もろい足場の数
const MIN_DROP := 2  ## 下の地面がこれより低い（段）崖のふちにだけ置く
const SPACING := 4  ## 真ん中どうしを、これだけ離す（マス）
const HOME_CLEAR := 1  ## ボスの居場所（戻ってくる所）のまわりは崩れない（マス）
const RING := 1

## 岩棚の上の、もろい足場の場所（それぞれ3×3の9マス。[0] が真ん中）。home はボスの居場所。
static func spots(map: HeightMap, home: Vector2i) -> Array:
	var h := map.get_height(home)
	var found: Array[Vector2i] = []
	for y in range(1, map.size.y - 1):
		for x in range(1, map.size.x - 1):
			var c := Vector2i(x, y)
			if _fits(map, c, home, h):
				found.append(c)
	# ボスの居場所に近い所から、間をあけて選ぶ（近いほど、寄ってきた巨人を誘いこみやすい）
	found.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - home).length_squared()
		var db := (b - home).length_squared()
		return da < db if da != db else (a.x < b.x if a.x != b.x else a.y < b.y))
	var out: Array = []
	for c in found:
		if out.size() >= COUNT:
			break
		if out.all(func(s: Array) -> bool: return maxi(absi(s[0].x - c.x), absi(s[0].y - c.y)) >= SPACING):
			out.append(cells(c))
	return out

static func cells(center: Vector2i) -> Array:
	var out: Array = [center]
	for dy in range(-RING, RING + 1):
		for dx in range(-RING, RING + 1):
			if dx != 0 or dy != 0:
				out.append(center + Vector2i(dx, dy))
	return out

static func _fits(map: HeightMap, c: Vector2i, home: Vector2i, h: int) -> bool:
	for n: Vector2i in cells(c):
		if not HeightPath.open(map, n, {}) or map.get_height(n) != h:
			return false
		if maxi(absi(n.x - home.x), absi(n.y - home.y)) <= HOME_CLEAR:
			return false
	return floor_height(map, cells(c)) <= h - MIN_DROP and not _by_steps(map, c, h)

## 登り口（1〜MIN_DROP-1段低い、歩いて登れるマス）のそばか。登り口をふさがないように、そこは崩れない。
static func _by_steps(map: HeightMap, c: Vector2i, h: int) -> bool:
	for dy in range(-RING - 2, RING + 3):
		for dx in range(-RING - 2, RING + 3):
			var n := c + Vector2i(dx, dy)
			if HeightPath.open(map, n, {}) and map.get_height(n) == h - 1:
				return true
	return false

## 崩れたあとの高さ：足場のとなりの、歩ける地面のうち一番低い所。
static func floor_height(map: HeightMap, spot: Array) -> int:
	var low := map.get_height(spot[0])
	for c: Vector2i in spot:
		for d in HeightPath.DIRS:
			var n: Vector2i = c + d
			if not spot.has(n) and HeightPath.open(map, n, {}):
				low = mini(low, map.get_height(n))
	return low
