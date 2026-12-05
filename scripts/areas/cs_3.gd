extends RefCounted
## 城壁の道 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "cs_3"
const TITLE := "城壁の道"
const REGION := "廃城"
const THEME := "castle"
const ORIGIN := Vector2i(-1, -41)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"..233..344443.......",
	"..233..34444322233..",
	"..233..34444666663..",
	"..233..34444666663..",
	"..2333334444666663..",
	"....23334444666663..",
	"....23335544666663..",
	"....3333333366666334",
	"...33333333366666334",
	"...33333333333333333",
	"..333333333333333333",
	"..333333333333333333",
	"..333333333332223333",
	"..3332223333222222..",
	"...332222333222223..",
	"...33222333322223333",
	"...33333332....23333",
	"..................33",
	"....................",
	"....................",
]
const OBJECTS := [
	"..B....I....I.......",
	"..B....I....II......",
	"............WWWWW...",
	"............W...W...",
	"............W...W...",
	"............W...W...",
	"............W...W...",
	"............W...W...",
	"...BB.....BBWW.WW..I",
	"....................",
	"............N.......",
	"....................",
	"..BWWWWWW.FF.I.....I",
	"..WWW...W...........",
	"...WW...X...T.......",
	"...WW...WB....B....B",
	"...WWWWWW...........",
	"....................",
	"....................",
	"....................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.EAST, 9, 11, "cs_2", "", false],
	[ExitDef.Edge.NORTH, 8, 11, "cs_4", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(7, 9), Vector2.UP, EnemyKind.Kind.MIMIC, 2],
	[Vector2i(9, 13), Vector2.DOWN, EnemyKind.Kind.SHOOTER, 2],
	[Vector2i(13, 9), Vector2.RIGHT, EnemyKind.Kind.SHIELD, 2],
	[Vector2i(3, 3), Vector2.RIGHT, EnemyKind.Kind.GHOST, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(5, 13), "silver", 4],
	[Vector2i(13, 3), "old_steel", 3],
	[Vector2i(6, 8), "potion_m", 1],
	[Vector2i(3, 0), "scrap", 3],
	[Vector2i(19, 16), "ether", 1],
	[Vector2i(3, 11), "money", 20],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["cs_3:0", "CRACK", [Vector2i(8, 14)], [Vector2i(8, 14)]],
	["cs_3:1", "PILLAR", [Vector2i(14, 8), Vector2i(13, 3), Vector2i(13, 4), Vector2i(13, 5), Vector2i(13, 6), Vector2i(13, 7), Vector2i(14, 3), Vector2i(14, 4), Vector2i(14, 5), Vector2i(14, 6), Vector2i(14, 7), Vector2i(15, 3), Vector2i(15, 4), Vector2i(15, 5), Vector2i(15, 6), Vector2i(15, 7)], [Vector2i(12, 10)], [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
