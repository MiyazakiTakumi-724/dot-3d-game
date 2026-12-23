class_name Shrine
extends RefCounted
## 祠（2026-12-24 ボリュームを増やす）【提案】。docs/superpowers/specs/2026-12-24-volume-push.md 2章。
## 高低差とカメラの回転だけで解く、短い迷宮。はじめの1つは山岳の「山の祠」（5部屋）。山小屋（mt_2）の祠の門から入り、
## 最後の部屋の光から山小屋へ戻る。部屋は北へ1つずつ続く。どの部屋でも、落ちたら階段で登り直せる（行きづまらない）。
## 部屋は大陸の地図に出さない（WorldMap.add_hidden）。行ったエリアにも数えない。
##
## 部屋のデータ：heights・objects（Terrain.parse_layers と同じ文字）、bridges [はじまり, 向き, すきまのマス数]（幻の橋。
## いくつあってもよい）、sign [マス, 言葉]、lamps（明かりの台のマス）、gimmicks・enemies・pickups（AreaDef と同じ）。

const PREFIX := "shrine_mt_"
const FEAT := "shrine_mt"
const THEME := "shrine"
## 祠の門があるエリアと、門のマス・その前のマス
const GATE_AREA := "mt_2"
const GATE_CELL := Vector2i(18, 13)
const STEP_CELL := Vector2i(18, 14)
## 大陸のほかのエリアと重ならない、遠い所に置く
const ORIGIN := Vector2i(1000, 0)
## はじめの部屋の、外へ戻る出口（南の辺）と、入ったときに立つマス
const START_DOOR := [2, 4]
const START_CELL := Vector2i(3, 9)

const ROOMS := [
	{"title": "山の祠　一の間", "heights": [
		".........44444.",
		".........44444.",
		".........44444.",
		".444440004444..",
		".444440004444..",
		".444440004444..",
		".444440004444..",
		".444443004444..",
		".444442004444..",
		".444441004444..",
		".444440004444..",
		"..444..........",
	], "bridges": [[Vector2i(5, 5), Vector2i.RIGHT, 3]],
		"sign": [Vector2i(2, 4), ["灯りの子よ。\n目は ひとつ。向きは いくつも。", "床の 目が 向く方を、\n画面の 上にして 見よ。", "落ちても 階段が ある。\nあわてずに 登りなおせ。"]],
		"lamps": [Vector2i(1, 3), Vector2i(12, 3), Vector2i(12, 10)],
		"out": [10, 12]},
	{"title": "山の祠　二の間", "heights": [
		"......777......",
		"......777......",
		"......777......",
		"......777......",
		".7777777777777.",
		".7077777777777.",
		".7077777777777.",
		".7077770000007.",
		".7077777777777.",
		".7077777777777.",
		".7077777777777.",
		".7777777777777.",
		"..........777..",
	], "objects": [
		"...............",
		"......EEE......",
		"...............",
		"......EEE......",
		"...............",
		"...............",
		"..~............",
		"..~....~~~~~...",
		"..~............",
		"..~............",
		"..~............",
		"...............",
		"...............",
	], "bridges": [],
		"sign": [Vector2i(9, 9), ["深い みぞは、横から のぞくと\nふちしか 見えぬ。", "みぞに そって 見れば、\n底の 板が 見える。", "重い 玉を、ふたつの 底へ。"]],
		"lamps": [Vector2i(1, 4), Vector2i(13, 4), Vector2i(1, 11)],
		"gimmicks": [["shrine_mt_2:a", "PLATE", [Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3)], [Vector2i(2, 5)]],
			["shrine_mt_2:b", "PLATE", [Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1)], [Vector2i(12, 7)]]],
		"in": [10, 12], "out": [6, 8]},
	{"title": "山の祠　三の間", "heights": [
		"......444......",
		"..44..444......",
		"..44..444......",
		".0000000000000.",
		".0000000000000.",
		".0440000000000.",
		".0440044000000.",
		".0000044000440.",
		".1000000000440.",
		".2000000000000.",
		".3000000000000.",
		".4444444444444.",
		".4444444444444.",
		".4444444444444.",
		"......444......",
	], "bridges": [[Vector2i(12, 11), Vector2i.UP, 2], [Vector2i(11, 7), Vector2i.LEFT, 3], [Vector2i(6, 6), Vector2i.LEFT, 2],
			[Vector2i(3, 5), Vector2i.UP, 2], [Vector2i(3, 2), Vector2i.RIGHT, 2]],
		"sign": [Vector2i(9, 12), ["柱から 柱へ。\nひと足ごとに、見る 向きを 変えよ。", "下には 石まなこが いる。\n目が 見える 間は、ただの 石だ。"]],
		"lamps": [Vector2i(1, 12), Vector2i(13, 13), Vector2i(13, 3), Vector2i(1, 3)],
		"enemies": [[Vector2i(9, 4), Vector2.DOWN, EnemyKind.Kind.GAZER, 2], [Vector2i(5, 9), Vector2.DOWN, EnemyKind.Kind.GAZER, 2]],
		"pickups": [[Vector2i(7, 5), "elixir", 1]],
		"in": [6, 8], "out": [6, 8]},
	{"title": "山の祠　四の間", "heights": [
		"......222......",
		"......222......",
		"......222......",
		".2222222222222.",
		".2222222222222.",
		".2233222223322.",
		".2244222224422.",
		".2244222224422.",
		".2222222222222.",
		".2222233322222.",
		".2222222222222.",
		".2222222222222.",
		"......222......",
	], "objects": [
		"...............",
		"......EEE......",
	], "bridges": [],
		"sign": [Vector2i(4, 11), ["石まなこは、うしろから 見よ。\n背中の ひびが 光る ときだけ、\n刃も 玉も とおる。", "すべて しずめれば、\n格子は 上がる。"]],
		"lamps": [Vector2i(1, 3), Vector2i(13, 3), Vector2i(1, 11), Vector2i(13, 11)],
		"gimmicks": [["shrine_mt_4:guard", "GUARD", [Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1)], []]],
		"enemies": [[Vector2i(3, 4), Vector2.DOWN, EnemyKind.Kind.GAZER, 2], [Vector2i(11, 4), Vector2.DOWN, EnemyKind.Kind.GAZER, 2],
			[Vector2i(7, 4), Vector2.DOWN, EnemyKind.Kind.GAZER, 3], [Vector2i(11, 7), Vector2.DOWN, EnemyKind.Kind.GOAT, 2]],
		"in": [6, 8], "out": [6, 8]},
	{"title": "山の祠　五の間", "heights": [
		"...............",
		".6666666666666.",
		".6666666666666.",
		".6666666666666.",
		".6666000000000.",
		".6666000000001.",
		".6666003006602.",
		".6666000006603.",
		".6666000000004.",
		".6666000000005.",
		".6666666666666.",
		".6666666666666.",
		".6666666666666.",
		"......666......",
	], "objects": [
		"...............",
		"...............",
		"...............",
		"...............",
		".EEEE..........",
	], "bridges": [[Vector2i(4, 7), Vector2i.RIGHT, 5]],
		"sign": [Vector2i(9, 11), ["さいごの 板は、低い 柱の 上。", "どこに 立てば 玉が 届く？\n……道が なければ、向きを 変えよ。"]],
		"lamps": [Vector2i(1, 12), Vector2i(13, 12), Vector2i(1, 1), Vector2i(13, 1)],
		"gimmicks": [["shrine_mt_5:plate", "PLATE", [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)], [Vector2i(7, 6)]]],
		"pickups": [[Vector2i(7, 2), "charm_stone", 1], [Vector2i(11, 6), "power_crystal", 2]],
		"in": [6, 8], "goal": Vector2i(11, 2)},
]

static func is_shrine(area_id: String) -> bool:
	return area_id.begins_with(PREFIX)

static func room_id(i: int) -> String:
	return PREFIX + str(i + 1)

## 部屋の番号（0 から）。祠でなければ -1。
static func index_of(area_id: String) -> int:
	return int(area_id.trim_prefix(PREFIX)) - 1 if is_shrine(area_id) else -1

static func room(area_id: String) -> Dictionary:
	var i := index_of(area_id)
	return ROOMS[i] if i >= 0 and i < ROOMS.size() else {}

## 地図に出すときのエリア（祠の中なら、門のあるエリア）。
static func map_area(area_id: String) -> String:
	return GATE_AREA if is_shrine(area_id) else area_id

static func near_gate(area_id: String, cell: Vector2i) -> bool:
	return area_id == GATE_AREA and absi(cell.x - STEP_CELL.x) <= 1 and cell.y == STEP_CELL.y

## 最後の部屋の、外へ戻る光のそばにいるか。
static func near_goal(area_id: String, cell: Vector2i) -> bool:
	var r := room(area_id)
	if not r.has("goal"):
		return false
	var d: Vector2i = (cell - r["goal"]).abs()
	return maxi(d.x, d.y) <= 1

## はじめの部屋の南の辺から外へ歩こうとしたか。
static func leaves(area_id: String, cell: Vector2i, push: Vector2i) -> bool:
	return index_of(area_id) == 0 and push == Vector2i.DOWN and cell.x >= START_DOOR[0] and cell.x <= START_DOOR[1] \
		and cell.y == (ROOMS[0]["heights"] as Array).size() - 1

static func bridges(area_id: String, map: HeightMap) -> Array[PhantomBridge]:
	var out: Array[PhantomBridge] = []
	for b in room(area_id).get("bridges", []):
		out.append(PhantomBridge.make(map, b[0], b[1], b[2]))
	return out

static func build_areas() -> Array[AreaDef]:
	var out: Array[AreaDef] = []
	var bottom := ORIGIN.y
	for i in ROOMS.size():
		var r: Dictionary = ROOMS[i]
		var a := AreaDef.new()
		a.id = room_id(i)
		a.title = r["title"]
		a.region = "山岳"
		a.theme = THEME
		a.open_flat = true
		a.heights = r["heights"]
		a.objects = r.get("objects", [])
		bottom -= a.size().y
		a.origin = Vector2i(ORIGIN.x, bottom)
		if r.has("in"):
			a.exits.append(_exit(ExitDef.Edge.SOUTH, r["in"], room_id(i - 1)))
		if r.has("out"):
			a.exits.append(_exit(ExitDef.Edge.NORTH, r["out"], room_id(i + 1)))
		a.enemies = r.get("enemies", [])
		a.pickups = r.get("pickups", [])
		for g in r.get("gimmicks", []):
			a.gimmicks.append(Gimmick.from_data(g))
		out.append(a)
	return out

static func _exit(edge: ExitDef.Edge, span: Array, target: String) -> ExitDef:
	var ex := ExitDef.new()
	ex.edge = edge
	ex.from = span[0]
	ex.to = span[1]
	ex.target = target
	return ex
