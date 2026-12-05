extends RefCounted
## 花の丘 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "gr_3"
const TITLE := "花の丘"
const REGION := "草原"
const THEME := "grass"
const ORIGIN := Vector2i(108, 1)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	".......3333344...",
	".33443.3333334...",
	".33333.33333.....",
	".43333333333333..",
	".43333333333333..",
	".4333333333333333",
	"44333333333344444",
	"43333333534444444",
	"43333333533344444",
	"36563333433333344",
	"6636633333333....",
	"66666333333333...",
	"66666344433333...",
	"66666444433333...",
	"66666444443333...",
	"....444444.......",
	"....444444.......",
]
const OBJECTS := [
	".......P...P.....",
	".TTTTT.....gg....",
	".T...T.....g.....",
	".T...TF....FFFF..",
	".T...T...FFFFFF..",
	".TTYTTT..FFFFFFFP",
	"ggg.g..F.F.......",
	"gg...FFF.FFF.....",
	".J..FF.F.........",
	".T.TFFFF....FFFFP",
	"TT.TTFFF....F....",
	"T...TFFF....FF...",
	"T...TF...ggg.F...",
	"T...TF.....F.F...",
	"TTTTTF...........",
	"....FP...P.......",
	"....FP...P.......",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.SOUTH, 6, 8, "gr_2", "", false],
	[ExitDef.Edge.EAST, 6, 8, "gr_4", "", false],
	[ExitDef.Edge.NORTH, 8, 10, "gr_8", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(6, 8), Vector2.LEFT, EnemyKind.Kind.WEAK, 2],
	[Vector2i(10, 10), Vector2.RIGHT, EnemyKind.Kind.CHARGER, 2],
	[Vector2i(11, 6), Vector2.DOWN, EnemyKind.Kind.SHADOW, 2],
	[Vector2i(2, 7), Vector2.DOWN, EnemyKind.Kind.LOBBER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(2, 2), "potion_m", 2],
	[Vector2i(1, 13), "potion_m", 1],
	[Vector2i(0, 8), "arrow", 10],
	[Vector2i(10, 6), "herb", 3],
	[Vector2i(12, 0), "scale", 2],
	[Vector2i(0, 9), "potion", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["gr_3:0", "THORNS", [Vector2i(3, 5)], [Vector2i(3, 5)]],
	["gr_3:1", "SEESAW", [Vector2i(2, 9), Vector2i(2, 10)], [Vector2i(1, 8)], [4, 5]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
