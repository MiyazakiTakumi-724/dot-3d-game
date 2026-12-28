extends RefCounted
## 宝物庫 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "cs_x"
const TITLE := "宝物庫"
const REGION := "廃城"
const THEME := "castle"
const ORIGIN := Vector2i(-26, -47)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := true
const HEIGHTS := [
	".........................111.......",
	".........................111.......",
	"...111111111111............1.......",
	"..1111111111111111...111111111111..",
	"..1111111111111111111111111111111..",
	"...11111111111111111111111111111...",
	"....1111111111111111111111111111...",
	"...11111111111111111111111111111...",
	"...11111111111111111111111111111111",
	"..111111111111111111111111222222222",
	"..111111111111111111111111233333333",
	"..111111111111111111111111233333333",
	"..111111111111111111111111233333333",
	"..111111111111111111111111233333333",
	"..111111111111111111111111233333333",
	"..111111111111111111111111222222222",
	"...11111111111111111111111222222...",
	"...11111111111111111111111222222...",
	"...11111111111111111111111222222...",
	"....111111111111111111111111111....",
	"...1111111111111111111111111111....",
	"...1111111111111111111111111111....",
	"...1111111111111111111.............",
	"......11.......11111...............",
	"...................................",
	"...................................",
]
const OBJECTS := [
	"...................................",
	"...................................",
	"...ssssssssssss............s.......",
	"..ssssssssssssssss...ssssssssssss..",
	"..sssssssssssssssssssssssssssssss..",
	"...sssssssssssssssssssssssssssss...",
	"....ssssIIssssssssssssssssIsssss...",
	"...sssssssssssssssssssssssssssss...",
	"...ssssssssssssssssssssssssssssss..",
	"..sssssssssssssssssssssssssssssssII",
	"..ssssssssssssss..sssssssss........",
	"..ssssssssssssss..sssssssss........",
	"..ssssssssssssssss..sssssss........",
	"..ssssssssssssssss..sssssss........",
	"..sssssssssssssssssssssssss........",
	"..sssssssssssssssssssssssssssssssII",
	"...sssssssssssssssssssssssssssss...",
	"...sssssssssssssssssssssssssssss...",
	"...sssssssssssssssssssssssssssss...",
	"....ssssIIssssssssssssssssIssss....",
	"...ssssssssssssssssssssssssssss....",
	"...ssssssssssssssssssssssssssss....",
	"...sssssssssssssssssss.............",
	"......ss.......sssss...............",
	"...................................",
	"...................................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.EAST, 10, 14, "cs_8", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(18, 12), "money", 35],
	[Vector2i(26, 0), "silver", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス, (開けたときの高さ), (閉じている間は鉤縄がかからないマス), (向き), (開けるまで取れない宝のマス)]
const GIMMICKS := [
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
	[Vector2i(16, 10), "宝箱の王", Color("e8b83a")],
]
