extends RefCounted
## 霧の森 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "mv_3"
const TITLE := "霧の森"
const REGION := "霧の谷"
const THEME := "mist"
const ORIGIN := Vector2i(110, 71)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	".77777...544445...",
	".77777.44544445...",
	".77777744544445...",
	".77777744544445...",
	".77774644444445...",
	".777777444444455..",
	".777774444444445..",
	"4444444444444444..",
	"4444444444444444..",
	"5555444444444444..",
	"5555444444444444..",
	"5555444444444333..",
	"5555544444333333..",
	"555554444433333333",
	"555555444333333333",
	"...555444333333333",
	"....55443333333333",
	"...554444333333333",
	"...554444333333333",
	"...55444433333344.",
	".....444443334....",
	".....44444........",
	".....44444........",
]
const OBJECTS := [
	".kkkkk...k....k...",
	".kkkkk..Pk....k...",
	".k...kk.......k...",
	".k...kk.......k...",
	".k................",
	".k...kkJ.k........",
	".kkkkkg.......R...",
	"k..g.gg.......R...",
	"k..g.gg.......R...",
	"....ggg...........",
	"....ggg...........",
	"...............k..",
	"....Pk..R..PPP....",
	"....Pk..R..PPP....",
	"k..k..k...kkkkkkk.",
	".......k..k....kk.",
	".......k..V....kk.",
	"..........k....kk.",
	"..........k....kk.",
	"..........kkkkkkk.",
	".....P...k........",
	".....k...k........",
	".....k...k........",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 9, 13, "mv_2", "", false],
	[ExitDef.Edge.NORTH, 10, 13, "mv_6", "", false],
	[ExitDef.Edge.SOUTH, 6, 8, "mv_4", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(4, 7), Vector2.DOWN, EnemyKind.Kind.GHOST, 2],
	[Vector2i(14, 9), Vector2.UP, EnemyKind.Kind.WOLF, 2],
	[Vector2i(4, 14), Vector2.DOWN, EnemyKind.Kind.SHADOW, 2],
	[Vector2i(9, 14), Vector2.LEFT, EnemyKind.Kind.LOBBER, 2],
	[Vector2i(8, 7), Vector2.DOWN, EnemyKind.Kind.WOLF, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(14, 15), "dark_shard", 2],
	[Vector2i(2, 2), "mist_moss", 3],
	[Vector2i(17, 16), "dark_shard", 1],
	[Vector2i(8, 15), "money", 25],
	[Vector2i(8, 2), "potion_m", 1],
	[Vector2i(17, 17), "dark_shard", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["mv_3:0", "VINES", [Vector2i(10, 16)], [Vector2i(10, 16)]],
	["mv_3:1", "SEESAW", [Vector2i(6, 4), Vector2i(5, 4)], [Vector2i(7, 5)], [5, 6]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
