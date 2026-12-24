class_name Shrine
extends RefCounted
## 祠（2026-12-24 ボリュームを増やす。山の祠をユーザーが気に入り、ほかの地方にも足した）。
## docs/superpowers/specs/2026-12-24-dungeons.md。高低差とカメラの回転で解く、短い迷宮。地方ごとに仕掛けが違う。
## 地方の休憩所の祠の門から入り、部屋は北へ1つずつ続く。最後の部屋の光から外へ戻る。どの部屋でも行きづまらない（test_shrine.gd が確かめる）。
## 部屋は大陸の地図に出さない（WorldMap.add_hidden）。行ったエリアにも数えない。
##
## 部屋のデータ（scripts/rules/shrines/）：heights・objects（Terrain.parse_layers と同じ文字）、sign [マス, 言葉]、lamps（明かりの台のマス）、
## gimmicks・enemies・pickups（AreaDef と同じ）、in・out（南と北の出口の範囲）、goal（外へ戻る光）。仕掛けは
## bridges [はじまり, 向き, すきまのマス数]（幻の橋）・winds（風の輪のマス）・lifts（向きで上がる石）・tide（溶岩の満ち引き）・twin（写し身のマス）。

const THEME := "shrine"
## 祠のデータ。key は部屋の id（shrine_<key>_<番号>）と抜けた印（shrine_<key>）に使う。
## area・gate・step：門のあるエリアと、門のマス・その前のマス。theme は床の見た目、air は空気（Atmosphere）。
const DUNGEONS := [
	{"key": "mt", "name": "山の祠", "region": "山岳", "theme": "shrine", "air": "shrine", "area": "mt_2", "gate": Vector2i(18, 13), "door": [2, 4], "charm": Charms.STONE,
		"rooms": preload("res://scripts/rules/shrines/shrine_mt.gd").ROOMS},
	{"key": "gr", "name": "風の祠", "region": "草原", "theme": "shrine", "air": "shrine_gr", "area": "gr_2", "gate": Vector2i(6, 10), "door": [6, 8], "charm": Charms.ANKLET,
		"rooms": preload("res://scripts/rules/shrines/shrine_gr.gd").ROOMS},
	{"key": "cs", "name": "古城の からくり蔵", "region": "廃城", "theme": "tower", "air": "shrine_cs", "area": "cs_2", "gate": Vector2i(10, 10), "door": [6, 8], "charm": Charms.CREST,
		"rooms": preload("res://scripts/rules/shrines/shrine_cs.gd").ROOMS},
	{"key": "lv", "name": "火口の炉", "region": "溶岩", "theme": "lava", "air": "shrine_lv", "area": "lv_2", "gate": Vector2i(10, 11), "door": [6, 8], "charm": Charms.EMBER,
		"rooms": preload("res://scripts/rules/shrines/shrine_lv.gd").ROOMS},
	{"key": "mv", "name": "写し身の社", "region": "霧の谷", "theme": "mist", "air": "shrine_mv", "area": "mv_2", "gate": Vector2i(9, 8), "door": [6, 8], "charm": Charms.MIRROR,
		"rooms": preload("res://scripts/rules/shrines/shrine_mv.gd").ROOMS},
]
const PREFIX := "shrine_"
## 大陸のほかのエリアと重ならない、遠い所に置く（祠ごとに横へずらす）
const ORIGIN := Vector2i(1000, 0)
const SPACING := 40

static func is_shrine(area_id: String) -> bool:
	return area_id.begins_with(PREFIX)

## 画面の空気（Atmosphere の名前）。決まっていなければ、エリアの地方のまま。
static func air(a: AreaDef) -> String:
	return a.air if a.air != "" else a.theme

static func by_key(key: String) -> Dictionary:
	for d in DUNGEONS:
		if d["key"] == key:
			return d
	return {}

## 大陸の地図に出ない部屋か（祠と、試練の階段の階）。
static func is_room(area_id: String) -> bool:
	return is_shrine(area_id) or Trial.is_trial(area_id)

## 部屋（shrine_mt_1）の祠。祠でなければ空。
static func dungeon(area_id: String) -> Dictionary:
	return by_key(area_id.get_slice("_", 1)) if is_shrine(area_id) else {}

## 門のあるエリアの祠。なければ空。
static func at_area(area_id: String) -> Dictionary:
	for d in DUNGEONS:
		if d["area"] == area_id:
			return d
	return {}

static func room_id(key: String, i: int) -> String:
	return "%s%s_%d" % [PREFIX, key, i + 1]

static func room_ids() -> Array[String]:
	var out: Array[String] = []
	for d in DUNGEONS:
		for i in (d["rooms"] as Array).size():
			out.append(room_id(d["key"], i))
	return out

## 祠を抜けた印（RunState.feats の名前）。
static func feat(d: Dictionary) -> String:
	return PREFIX + d["key"]

## 部屋の番号（0 から）。祠でなければ -1。
static func index_of(area_id: String) -> int:
	return int(area_id.get_slice("_", 2)) - 1 if is_shrine(area_id) else -1

static func room(area_id: String) -> Dictionary:
	var i := index_of(area_id)
	var rooms: Array = dungeon(area_id).get("rooms", [])
	return rooms[i] if i >= 0 and i < rooms.size() else {}

static func step_cell(d: Dictionary) -> Vector2i:
	return d["gate"] + Vector2i.DOWN

## はじめの部屋に入ったときに立つマス。
static func start_cell(d: Dictionary) -> Vector2i:
	return Vector2i(d["door"][0] + 1, (d["rooms"][0]["heights"] as Array).size() - 3)

## 部屋に南から入ったときに立つマス。
static func entry_cell(area_id: String) -> Vector2i:
	var r := room(area_id)
	if not r.has("in"):
		return start_cell(dungeon(area_id))
	return Vector2i(r["in"][0] + 1, (r["heights"] as Array).size() - 2)

static func near_gate(area_id: String, cell: Vector2i) -> bool:
	var d := at_area(area_id)
	return not d.is_empty() and absi(cell.x - step_cell(d).x) <= 1 and cell.y == step_cell(d).y

## 最後の部屋の、外へ戻る光のそばにいるか。
static func near_goal(area_id: String, cell: Vector2i) -> bool:
	var r := room(area_id)
	if not r.has("goal"):
		return false
	var d: Vector2i = (cell - r["goal"]).abs()
	return maxi(d.x, d.y) <= 1

## はじめの部屋の南の辺から外へ歩こうとしたか。
static func leaves(area_id: String, cell: Vector2i, push: Vector2i) -> bool:
	if index_of(area_id) != 0 or push != Vector2i.DOWN:
		return false
	var d := dungeon(area_id)
	return cell.x >= d["door"][0] and cell.x <= d["door"][1] and cell.y == (d["rooms"][0]["heights"] as Array).size() - 1

static func bridges(area_id: String, map: HeightMap) -> Array[PhantomBridge]:
	var out: Array[PhantomBridge] = []
	for b in room(area_id).get("bridges", []):
		out.append(PhantomBridge.make(map, b[0], b[1], b[2]))
	return out

static func lifts(area_id: String) -> Array[ShrineLift]:
	var out: Array[ShrineLift] = []
	for d in room(area_id).get("lifts", []):
		out.append(ShrineLift.from_data(d))
	return out

static func build_areas() -> Array[AreaDef]:
	var out: Array[AreaDef] = []
	for k in DUNGEONS.size():
		var d: Dictionary = DUNGEONS[k]
		var bottom := ORIGIN.y
		for i in (d["rooms"] as Array).size():
			var r: Dictionary = d["rooms"][i]
			var a := AreaDef.new()
			a.id = room_id(d["key"], i)
			a.title = "%s　%s" % [d["name"], r["title"]]
			a.region = d["region"]
			a.theme = d["theme"]
			a.air = d["air"]
			a.open_flat = true
			a.heights = r["heights"]
			a.objects = r.get("objects", [])
			bottom -= a.size().y
			a.origin = Vector2i(ORIGIN.x + SPACING * k, bottom)
			if r.has("in"):
				a.exits.append(_exit(ExitDef.Edge.SOUTH, r["in"], room_id(d["key"], i - 1)))
			if r.has("out"):
				a.exits.append(_exit(ExitDef.Edge.NORTH, r["out"], room_id(d["key"], i + 1)))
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
