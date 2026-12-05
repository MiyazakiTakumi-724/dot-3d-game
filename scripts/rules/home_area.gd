class_name HomeArea
extends RefCounted
## すべての町（はじまりの町・霧見の宿場）にある「主人公の家」のルールと室内の地図。
## 外の町の家の戸の前で F を押すと中へ入り、中の収納箱（Storage）に好きなだけアイテムをしまって、
## どの町の家からでもいつでも取り出せる。

const WIDTH := 7
const HEIGHT := 7

## 町ごとの主人公の家の位置：title（表示名）、door（家の南の壁のマス）、step（戸のすぐ南のマス）、sign（目印の提灯）
const TOWNS := {
	"town": {
		"title": "主人公の家（はじまりの町）",
		"door": Vector2i(6, 5),
		"step": Vector2i(6, 6),
		"lantern": Vector2i(5, 6),
	},
	"gr_t": {
		"title": "主人公の家（霧見の宿場）",
		"door": Vector2i(6, 3),
		"step": Vector2i(6, 4),
		"lantern": Vector2i(5, 4),
	},
}

const ENTRY_CELL := Vector2i(3, 5)
const EXIT_DOOR_CELL := Vector2i(3, 6)
const STORAGE_CELL := Vector2i(3, 1)
const BOOKSHELF_CELL := Vector2i(1, 1)
const DESK_CELL := Vector2i(5, 1)
const BED_CELL := Vector2i(1, 2)
const LAMP_CELL := Vector2i(5, 2)
const PLANT_CELL := Vector2i(1, 4)
const TABLE_CELL := Vector2i(5, 4)
const RUG_CELL := Vector2i(3, 3)
const SOLID_PROPS := [STORAGE_CELL, BOOKSHELF_CELL, DESK_CELL, BED_CELL, LAMP_CELL, PLANT_CELL, TABLE_CELL]

const ROOM_HEIGHTS := [
	"1111111",
	"1111111",
	"1111111",
	"1111111",
	"1111111",
	"1111111",
	"1111111",
]

const ROOM_OBJECTS := [
	"WWWWWWW",
	"W.....W",
	"W.....W",
	"W.....W",
	"W.....W",
	"W.....W",
	"WWW.WWW",
]

static func home_id(town_id: String) -> String:
	return town_id + "_home" if TOWNS.has(town_id) else ""

static func is_home(area_id: String) -> bool:
	return area_id.ends_with("_home") and TOWNS.has(town_of(area_id))

static func town_of(area_id: String) -> String:
	return area_id.trim_suffix("_home") if area_id.ends_with("_home") else ""

static func step_cell(town_id: String) -> Vector2i:
	return TOWNS[town_id]["step"] if TOWNS.has(town_id) else Vector2i(-1, -1)

static func door_cell(town_id: String) -> Vector2i:
	return TOWNS[town_id]["door"] if TOWNS.has(town_id) else Vector2i(-1, -1)

static func lantern_cell(town_id: String) -> Vector2i:
	return TOWNS[town_id]["lantern"] if TOWNS.has(town_id) else Vector2i(-1, -1)

## 町の主人公の家の入り口のそばにいるか（戸の正面3マス）。
static func near_entrance(area_id: String, cell: Vector2i) -> bool:
	if not TOWNS.has(area_id):
		return false
	var step := step_cell(area_id)
	return absi(cell.x - step.x) <= 1 and cell.y == step.y

## 家の中の収納箱のそばにいるか。
static func near_storage(area_id: String, cell: Vector2i) -> bool:
	if not is_home(area_id):
		return false
	return absi(cell.x - STORAGE_CELL.x) <= 1 and absi(cell.y - STORAGE_CELL.y) <= 1

## 家の中のベッドのそばにいるか。
static func near_bed(area_id: String, cell: Vector2i) -> bool:
	if not is_home(area_id):
		return false
	return absi(cell.x - BED_CELL.x) <= 1 and absi(cell.y - BED_CELL.y) <= 1

## 家の中の出口（南の戸口）のそばにいるか。
static func near_exit(area_id: String, cell: Vector2i) -> bool:
	if not is_home(area_id):
		return false
	return absi(cell.x - EXIT_DOOR_CELL.x) <= 1 and (cell.y == EXIT_DOOR_CELL.y or cell.y == ENTRY_CELL.y)

## 主人公の家の室内の AreaDef を作る。
static func build_area(id: String) -> AreaDef:
	var tid := town_of(id)
	var a := AreaDef.new()
	a.id = id
	a.title = TOWNS.get(tid, {}).get("title", "主人公の家")
	a.region = "はじまりの地" if tid == "town" else "草原"
	a.theme = "town"
	a.open_flat = true
	a.heights = ROOM_HEIGHTS
	a.objects = ROOM_OBJECTS
	return a
