extends RefCounted
## 花の丘 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "gr_3"
const TITLE := "花の丘"
const REGION := "草原"
const THEME := "grass"
const ORIGIN := Vector2i(196, 42)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	".............333333..344.....",
	"...3334443...333333..334.....",
	"...3334443..3333333....4.....",
	"...3333333333333333..33334...",
	"...43333334455333333333333...",
	"...43333334444333333333333...",
	"...43333334444433333333333...",
	"...43333334444433333333333...",
	"...43333334444433333333333...",
	"...43333334444333333333333...",
	"...43333334444333333333333333",
	"44.43333333333333333334444444",
	"44433333333333333444444444444",
	"44433333333333333444444444444",
	"44433333333333333333334444444",
	"33365563333333333333333334444",
	"33365563333333333333333334...",
	"33365563333333333333333334...",
	"66663366633333333333333334...",
	"66666666633333333333333334...",
	"66666666633333333333333333...",
	"66666666634444433333333333...",
	"66666666644444433333333333...",
	"66666666644444433333333333...",
	"6666666664444444.............",
	"6666666664444444.............",
	"........44444444.............",
]
const OBJECTS := [
	".............P....P..P.......",
	"...TTTTTTT........g..gg......",
	"...TTTTTTT........g..........",
	"...T.....T........g..g...F...",
	"...T.....TF.......FFFFFFFF...",
	"...T.....TFF......FFFFFFFF...",
	"...T.....TFF......FFFFFFFF...",
	"...T.....T....FFFF....FFFF...",
	"...TTTYTTT....FFFFFFFFFFFF...",
	"...TTTYTTT....FFFFFFFFFFFF...",
	"...TTTYTTT....FFFFFFFFFFFFFPP",
	"gg.g..........FFFFFFFF.......",
	"...g..........FFFFFFFF.......",
	"...g..........FFFFFFFF.......",
	"...J..........FFFFFFFF.......",
	"...T..T.......F..gFFFFFFFFFPP",
	"...T..T.......F..gFFFFFFFF...",
	"...T..T.......F..gFFFFFFFF...",
	"TTTT..TTTFFFFFFgggFFFFFFFF...",
	"TTT....TTFFFFFFgggggggFFFF...",
	"TTT....TTFFFFFFgggggggFFFF...",
	"TTT....TTF.....ggggggg.FFF...",
	"TTT....TTF........FFFF.......",
	"TTT....TTF........FFFF.......",
	"TTTTTTTTTF...................",
	"TTTTTTTTTF...................",
	"........TP.....P.............",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.SOUTH, 10, 14, "gr_2", "", false],
	[ExitDef.Edge.EAST, 11, 14, "gr_4", "", false],
	[ExitDef.Edge.NORTH, 14, 17, "gr_8", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(23, 22), Vector2.LEFT, EnemyKind.Kind.WEAK, 2],
	[Vector2i(10, 14), Vector2.LEFT, EnemyKind.Kind.CHARGER, 2],
	[Vector2i(18, 7), Vector2.UP, EnemyKind.Kind.SHADOW, 2],
	[Vector2i(11, 7), Vector2.RIGHT, EnemyKind.Kind.LOBBER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(4, 3), "potion_m", 2],
	[Vector2i(3, 22), "potion_m", 1],
	[Vector2i(15, 15), "arrow", 10],
	[Vector2i(22, 0), "herb", 3],
	[Vector2i(0, 12), "scale", 2],
	[Vector2i(0, 15), "potion", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["gr_3:0", "THORNS", [Vector2i(6, 8), Vector2i(6, 9), Vector2i(6, 10)], [Vector2i(6, 8)]],
	["gr_3:1", "SEESAW", [Vector2i(4, 15), Vector2i(4, 16), Vector2i(4, 17), Vector2i(5, 15), Vector2i(5, 16), Vector2i(5, 17), Vector2i(4, 18), Vector2i(5, 18)], [Vector2i(3, 14)], [4, 4, 4, 4, 4, 4, 5, 5]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
