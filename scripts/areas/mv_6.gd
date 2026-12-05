extends RefCounted
## 霧の湖 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "mv_6"
const TITLE := "霧の湖"
const REGION := "霧の谷"
const THEME := "mist"
const ORIGIN := Vector2i(114, 51)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	".55444555..........",
	".544445555.777777..",
	".444444555.777777..",
	".4444445555777777..",
	".4444445555777777..",
	".4444444455777777..",
	"33444444445777477..",
	"3344444444577747744",
	"4444444444444444444",
	"4444444444444444433",
	"4444444444444444433",
	"4444444444444444444",
	"4444444444444444...",
	"3334444444444454...",
	"...3444444444445...",
	"...3444444444455...",
	"...3444444444555...",
	"..33.44444444455...",
	"333..444444..445...",
	"333..444444........",
]
const OBJECTS := [
	".kkkkk.............",
	".k...k.....kkkkkk..",
	".k...~~..R.kk...k..",
	".k...k.J...kk...k..",
	".k...k.....kk...k..",
	".kkkkkg...kkk...k..",
	"k..kggg....kkk.kk..",
	"k..kggg....kkk.kkgg",
	"....ggg...R........",
	"....gg.....PP...ZBB",
	"....gg.....PP....BB",
	"....ggg..~~~~k.B...",
	"....ggg..~~~~k.B...",
	"kgggggg~~~~~~~.....",
	"...gg.~~~~~~~~~....",
	"...g...~~~~~~~.....",
	"....P.....~~~......",
	"..g..R.............",
	"ggg................",
	"g.g..k....k........",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 8, 12, "mv_1", "", false],
	[ExitDef.Edge.SOUTH, 6, 9, "mv_3", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(6, 9), Vector2.DOWN, EnemyKind.Kind.WOLF, 2],
	[Vector2i(6, 15), Vector2.DOWN, EnemyKind.Kind.DARK_KNIGHT, 2],
	[Vector2i(15, 8), Vector2.UP, EnemyKind.Kind.GHOST, 2],
	[Vector2i(14, 17), Vector2.DOWN, EnemyKind.Kind.WOLF, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(13, 2), "mist_moss", 4],
	[Vector2i(2, 1), "ether", 1],
	[Vector2i(1, 19), "arrow", 10],
	[Vector2i(13, 16), "mist_moss", 2],
	[Vector2i(5, 14), "dark_shard", 1],
	[Vector2i(13, 9), "dark_shard", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["mv_6:0", "CRYSTAL", [Vector2i(14, 8), Vector2i(14, 6), Vector2i(14, 7)], [Vector2i(16, 9)], [5, 6, 6]],
	["mv_6:1", "DRAIN", [Vector2i(6, 2), Vector2i(5, 2)], [Vector2i(7, 3)], [4, 4]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
