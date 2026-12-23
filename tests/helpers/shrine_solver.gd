extends RefCounted
## 祠の部屋を総当たりで解く（2026-12-24）。歩き・飛び降り・幻の橋・風の輪・向きで上がる石・写し身・溶岩の満ち引きを、マス単位でまねる。
## 状態は [マス, 橋の番号（なければ -1）, 見ている向き（石があるときだけ）, 写し身のマス（いるときだけ）]。

const DIRS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var id := ""
var area: AreaDef
var room: Dictionary
var map: HeightMap
var bridges: Array[PhantomBridge] = []
var lifts := {}
var drop := 3
## 仕掛け（橋・風・石・写し身・鉄球）を使わないで解いてみる
var plain := false
var opened := {}

static func make(area_id: String, max_drop := 3, no_tricks := false):
	var s = load("res://tests/helpers/shrine_solver.gd").new()
	s.id = area_id
	s.area = Continent.build().area(area_id)
	s.room = Shrine.room(area_id)
	s.map = Continent.load_map(s.area)[0]
	s.drop = max_drop
	s.plain = no_tricks
	for c in s.room["lamps"] + [s.room["sign"][0]]:
		s.map.set_blocker(c, HeightMap.Blocker.NPC)
	if not no_tricks:
		s.bridges = Shrine.bridges(area_id, s.map)
	for l in Shrine.lifts(area_id):
		s.lifts[l.cell] = l
	return s

func _open(c: Vector2i) -> bool:
	return map.in_bounds(c) and not map.is_wall(c) and not map.is_water(c) and not map.is_pit(c)

func height(c: Vector2i, view: int) -> int:
	return lifts[c].height_for(view) if lifts.has(c) else map.get_height(c)

func start() -> Array:
	return [Shrine.entry_cell(id), -1, 0, room.get("twin", Vector2i(-1, -1))]

func is_goal(s: Array) -> bool:
	if s[1] >= 0:
		return false
	if room.has("goal"):
		return Shrine.near_goal(id, s[0])
	return s[0].y == 0 and s[0].x >= room["out"][0] and s[0].x <= room["out"][1]

func _walk(c: Vector2i, h: int, d: Vector2i, view: int, max_drop: int) -> Vector2i:
	var n := c + d
	if not _open(n):
		return c
	var dh := height(n, view) - h
	return n if dh <= 1 and dh >= -max_drop else c

func next(s: Array) -> Array:
	var out := []
	var c: Vector2i = s[0]
	var h: int = bridges[s[1]].height if s[1] >= 0 else height(c, s[2])
	if s[1] >= 0:
		out.append([c, -1, s[2], s[3]])
	for d in DIRS:
		var tos := [[_walk(c, h, d, s[2], drop), -1]]
		if tos[0][0] == c:
			tos[0][1] = s[1]
		for i in bridges.size():
			if bridges[i].cells.has(c + d) and bridges[i].height == h and _open(c + d):
				tos.append([c + d, i])
		for t in tos:
			if room.has("twin") and not plain:
				for e in DIRS:
					var tw: Vector2i = _walk(s[3], map.get_height(s[3]), e, 0, 3)
					out.append([t[0], t[1], s[2], tw])
			else:
				out.append([t[0], t[1], s[2], s[3]])
	if plain:
		return out
	if s[1] < 0 and c in room.get("winds", []):
		for d in DIRS:
			var to := ShrineWind.landing(map, c, d)
			if to != ShrineWind.NONE:
				out.append([to, -1, s[2], s[3]])
	if not lifts.is_empty():
		out.append([c, -1, 1 - int(s[2]), s[3]])
	return out

func triggers(g: Gimmick, s: Array) -> bool:
	match g.kind:
		Gimmick.Kind.PLATE:
			var h: int = bridges[s[1]].height if s[1] >= 0 else height(s[0], s[2])
			return h >= map.get_height(g.trigger[0]) and Vector2(s[0] - g.trigger[0]).length() <= 1.5
		Gimmick.Kind.TWIN:
			return s[0] == g.trigger[0] and s[3] == g.trigger[1]
	return g.kind == Gimmick.Kind.GUARD

## 解いて {"goal": 抜けられたか, "stuck": 行きづまる状態, "seen": 行けた状態, "opened": 開いた仕掛け}
func solve() -> Dictionary:
	var seen := {start(): true}
	var stuck := []
	while true:
		var back := {}
		var todo := seen.keys()
		while not todo.is_empty():
			var s: Array = todo.pop_back()
			for n in next(s):
				if not back.has(n):
					back[n] = []
				back[n].append(s)
				if not seen.has(n):
					seen[n] = true
					todo.append(n)
		# 進む状態（出口か、まだ開いていない仕掛けを動かせる所）へ、どこからでも行けるか
		var good := {}
		var line := []
		var opens := {}
		for s in seen:
			var hit := is_goal(s)
			if not plain:
				for g in area.gimmicks:
					if not opened.has(g.id) and triggers(g, s):
						opens[g] = true
						hit = true
			if hit:
				good[s] = true
				line.append(s)
		while not line.is_empty():
			for p in back.get(line.pop_back(), []):
				if not good.has(p):
					good[p] = true
					line.append(p)
		for s in seen:
			if not good.has(s):
				stuck.append(s)
		if opens.is_empty():
			break
		for g in opens:
			opened[g.id] = true
			g.open(map)
	return {"goal": seen.keys().any(is_goal), "stuck": stuck, "seen": seen, "opened": opened}

## 溶岩の部屋：沈まずに、開いた仕掛けの下で from から to_ok(状態) まで行けるか。1マス STEP 秒（ゆとりを持たせた速さ）。
const STEP := 0.32
func crosses(to_ok: Callable, from: Array = start()) -> bool:
	var tide := ShrineTide.from_data(room["tide"])
	var n := int(floor(tide.period() / STEP))
	var dry := func(s: Array, k: int) -> bool:
		var h: int = bridges[s[1]].height if s[1] >= 0 else map.get_height(s[0])
		for t in [k * STEP, (k + 1) * STEP]:
			if h < tide.level_at(t):
				return false
		return true
	var seen := {}
	var todo := []
	for k in n:
		if dry.call(from, k):
			seen[[from, k]] = true
			todo.append([from, k])
	while not todo.is_empty():
		var at: Array = todo.pop_back()
		if to_ok.call(at[0]):
			return true
		for s in next(at[0]) + [at[0]]:
			var k: int = (at[1] + 1) % n
			if not seen.has([s, k]) and dry.call(s, k):
				seen[[s, k]] = true
				todo.append([s, k])
	return false
