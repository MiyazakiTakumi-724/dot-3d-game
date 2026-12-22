extends RefCounted
## 宝物庫 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "cs_x"
const TITLE := "宝物庫"
const REGION := "廃城"
const THEME := "castle"
const ORIGIN := Vector2i(-33, -53)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := true
const HEIGHTS := [
	"....................111......",
	"....................111......",
	"...111111111111.......1..11..",
	"..1111111111111111....1.111..",
	"..1111111111111111111111111..",
	"..1111111111111111111111111..",
	"..1111111111111111111111111..",
	"..111111111111111111111111111",
	"..111111111111111111122222222",
	"..111111111111111111123333333",
	"..111111111111111111123333333",
	"..111111111111111111123333333",
	"...11111111111111111123333333",
	"...11111111111111111123333333",
	"...11111111111111111122222222",
	"..1111111111111111111222222..",
	"..1111111111111111111111111..",
	"...111111111111111111111111..",
	"...111111......111..111111...",
	"......................11.....",
	".............................",
	".............................",
]
const OBJECTS := [
	".............................",
	".............................",
	"...ssssssssssss.......s..ss..",
	"..ssssssssssssssss....s.sss..",
	"..sssssssssssssssssssssssss..",
	"..ssssIIsssssssssssssIsssss..",
	"..sssssssssssssssssssssssss..",
	"..sssssssssssssssssssssssss..",
	"..sssssssssssssssssssssssssII",
	"..ssssssssssss..ssssss.......",
	"..ssssssssssss..ssssss.......",
	"..ssssssssssssss.sssss.......",
	"...sssssssssssss.sssss.......",
	"...sssssssssssssssssss.......",
	"...ssssssssssssssssssssssssII",
	"..sssssssssssssssssssssssss..",
	"..ssssIIsssssssssssssIsssss..",
	"...ssssssssssssssssssssssss..",
	"...ssssss......sss..ssssss...",
	"......................ss.....",
	".............................",
	".............................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.EAST, 9, 13, "cs_8", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(16, 11), "money", 35],
	[Vector2i(21, 0), "silver", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
	[Vector2i(14, 9), "宝箱の王", Color("e8b83a")],
]
