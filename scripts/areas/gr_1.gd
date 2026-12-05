extends RefCounted
## 草原の入口 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "gr_1"
const TITLE := "草原の入口"
const REGION := "草原"
const THEME := "grass"
const ORIGIN := Vector2i(82, 18)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"4444444.........534.......",
	"44444444544444..434.......",
	"344444433344444443444.....",
	"34444433333344444344434...",
	"33333333334444433333333...",
	"33333334444444333333333333",
	"33333334444433333333322222",
	"33333334444333333333322222",
	"33333334444333333333322222",
	"33333334443333333332222222",
	"44333233333333333332222233",
	"..442223333333444333333333",
	"..442223333333444333333333",
	"..442223..3333444333333333",
	"..443333..3333444333333333",
	"..........3333333323333333",
	"..........3333333322......",
]
const OBJECTS := [
	".................~........",
	"......TTTTT......~........",
	"......T...T.F....~........",
	"......T...~~.....~....g...",
	".....gT...TgJgg~~~........",
	"P....gTTTTTggg.~~g.BB....P",
	".....gggggggggg~~g........",
	".........gggggg~~g........",
	".........gggggg~~g........",
	".........gggggg~~B........",
	"PgTTTXTT..ggg.g==..BB...gP",
	"..TT...T..g.gggTTU.TTTTTTT",
	"..TT...T..ggggggg..TT....T",
	"..TT...T..g........EE....T",
	"..TTTTTT..g.....F=TTT....T",
	"..........g.......~TTTTTTT",
	"..........P...P...~T......",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 6, 9, "hills", "", false],
	[ExitDef.Edge.EAST, 6, 9, "gr_2", "", false],
	[ExitDef.Edge.SOUTH, 11, 13, "gr_6", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(11, 11), Vector2.RIGHT, EnemyKind.Kind.BEETLE, 2],
	[Vector2i(18, 10), Vector2.DOWN, EnemyKind.Kind.WASP, 2],
	[Vector2i(14, 5), Vector2.LEFT, EnemyKind.Kind.WEAK, 2],
	[Vector2i(4, 2), Vector2.DOWN, EnemyKind.Kind.CHARGER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(4, 13), "money", 20],
	[Vector2i(24, 12), "herb", 4],
	[Vector2i(7, 2), "scale", 3],
	[Vector2i(19, 3), "potion", 1],
	[Vector2i(13, 10), "wood", 2],
	[Vector2i(15, 16), "arrow", 10],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["gr_1:0", "CRACK", [Vector2i(5, 10)], [Vector2i(5, 10)]],
	["gr_1:1", "PLATE", [Vector2i(19, 13), Vector2i(20, 13)], [Vector2i(17, 11)]],
	["gr_1:2", "DRAIN", [Vector2i(11, 3), Vector2i(10, 3)], [Vector2i(12, 4)], [3, 3]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
