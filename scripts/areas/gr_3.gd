extends RefCounted
## 花の丘 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "gr_3"
const TITLE := "花の丘"
const REGION := "草原"
const THEME := "grass"
const ORIGIN := Vector2i(153, 22)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"............333333344....",
	"..3334443...333333334....",
	"..3334443...33333333.....",
	"..33333333333333333333...",
	"..43333334455333333333...",
	"..43333334444333333333...",
	"..43333334444333333333...",
	"..43333333344333333333...",
	"..43333333344333333333333",
	"4443333333333333333444444",
	"4433333333333333444444444",
	"4433333333333333444444444",
	"4433333333333333333444444",
	"3365563333333333333333444",
	"33655633333333333333334..",
	"6663366633333333333333...",
	"6666666633333333333333...",
	"6666666633333333333333...",
	"6666666634444433333333...",
	"6666666644444433333333...",
	"6666666644444433333333...",
	"666666664444444.33.......",
	"666666664444444..........",
	".......44444444..........",
]
const OBJECTS := [
	"............P....PP......",
	"..TTTTTTT........ggg.....",
	"..TTTTTTT........g.g.....",
	"..T.....T........gg......",
	"..T.....TF.......FFFFF...",
	"..T.....TFF......FFFFF...",
	"..T.....T....FFFF..FFF...",
	"..TTTYTTTTT..FFFFFFFFF...",
	"..TTTYTTTTT..FFFFFFFFFFFP",
	"ggg..........FFFFFF......",
	"..g..........FFFFFF......",
	"..g..........FFFFFF......",
	"..J..........FFFFFF......",
	"..T..T.......F..gFFFFFFFP",
	"..T..T.......F..gFFFFFF..",
	"TTT..TTTFFFFFFgggFFFFF...",
	"TT....TTFFFFFFgggggFFF...",
	"TT....TTFFFFFFgggggFFF...",
	"TT....TTF.....ggggg.FF...",
	"TT....TTF........FF......",
	"TT....TTF........FF......",
	"TTTTTTTTF................",
	"TTTTTTTTF................",
	".......TP.....P..........",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.SOUTH, 9, 13, "gr_2", "", false],
	[ExitDef.Edge.EAST, 9, 12, "gr_4", "", false],
	[ExitDef.Edge.NORTH, 13, 16, "gr_8", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(20, 19), Vector2.LEFT, EnemyKind.Kind.WEAK, 2],
	[Vector2i(9, 12), Vector2.LEFT, EnemyKind.Kind.CHARGER, 2],
	[Vector2i(17, 6), Vector2.UP, EnemyKind.Kind.SHADOW, 2],
	[Vector2i(10, 5), Vector2.RIGHT, EnemyKind.Kind.LOBBER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(3, 3), "potion_m", 2],
	[Vector2i(2, 19), "potion_m", 1],
	[Vector2i(14, 13), "arrow", 10],
	[Vector2i(19, 0), "herb", 3],
	[Vector2i(0, 10), "scale", 2],
	[Vector2i(0, 13), "potion", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["gr_3:0", "THORNS", [Vector2i(5, 7), Vector2i(5, 8)], [Vector2i(5, 7)]],
	["gr_3:1", "SEESAW", [Vector2i(3, 13), Vector2i(3, 14), Vector2i(4, 13), Vector2i(4, 14), Vector2i(3, 15), Vector2i(4, 15)], [Vector2i(2, 12)], [4, 4, 4, 4, 5, 5]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
