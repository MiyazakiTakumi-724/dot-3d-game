class_name BossPosts
extends RefCounted
## らせん塔の番人の持ち場（2026-12-22 の見直し）。入口からボスの居場所（塔の上）までの道の途中に、下から順に置く。
## いのちが減るたびに番人は次の持ち場へ跳び、主人公は塔の外周を登って追う。
## design.md の「塔の外周をらせん状に登りながら戦う」（ユーザーが採用した案）。割合は【提案】。

const AT: Array[float] = [0.2, 0.6]  ## 道のりのどこに置くか（最後は、いつもボスの居場所）
const LONG_WAY := 200

## 下から順の持ち場。道がなければ、居場所だけ。
static func along(map: HeightMap, entry: Vector2i, home: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var path := HeightPath.find(map, entry, home, 1, 1, {}, LONG_WAY)
	for k in AT:
		var c := _room_near(map, path, int(path.size() * k))
		if c != home and not out.has(c) and (out.is_empty() or map.get_height(c) > map.get_height(out[-1])):
			out.append(c)
	out.append(home)
	return out

## 道の i 番目の近くで、まわり8マスも歩ける所（背中へ回りこめるように）。なければ i 番目。
static func _room_near(map: HeightMap, path: Array[Vector2i], i: int) -> Vector2i:
	if path.is_empty():
		return Vector2i(-9999, -9999)
	for off in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		var j := clampi(i + off, 0, path.size() - 1)
		for side: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c := path[j] + side
			if _roomy(map, c):
				return c
	return path[clampi(i, 0, path.size() - 1)]

static func _roomy(map: HeightMap, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if not HeightPath.open(map, n, {}) or map.is_void(n) or absi(map.get_height(n) - map.get_height(c)) > 1:
				return false
	return true

## いのちの割合 ratio のときにいるはずの持ち場の番号（n か所を、いのちを等分して受け持つ）。
static func index_for(ratio: float, n: int) -> int:
	return clampi(int(floor((1.0 - ratio) * n + 0.0001)), 0, maxi(0, n - 1))
