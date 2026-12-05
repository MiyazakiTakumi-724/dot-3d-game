extends RefCounted
## 霧の入口 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "mv_1"
const TITLE := "霧の入口"
const REGION := "霧の谷"
const THEME := "mist"
const ORIGIN := Vector2i(89, 51)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"....5555556............33",
	".5555555556.......5444333",
	".5444555556.666665533333.",
	".54445555566666666533333.",
	".54445555578866666533333.",
	".44445555566666665533332.",
	".44444555555556555543333.",
	".444445555555565555433333",
	".444444455555555555444444",
	".434344444555555554444444",
	"...4344444555555554444444",
	"....344444455555554444444",
	"....344444455555554444444",
	"4443344444455555554433333",
	"444333334444555555432223.",
	"3333444444445555552222233",
	"44434..444444444444322222",
	".......444444444444332222",
	".......444444.......32222",
	".......444444.........222",
]
const OBJECTS := [
	"....kk....k............g.",
	".kkkkk....g.......kkkkkgg",
	".k...k....g.gggkk.k...kg.",
	".k...k....gggg....k...k..",
	".k...k............k...k..",
	".k...kR...gggg....k...k..",
	".kkEkkk...gg......kkXkk..",
	".kkEkkk...gg......kkXkk.k",
	"..........gggg...P.......",
	"..k......................",
	".........................",
	"..........R.......gPk....",
	"..........R.......gPk....",
	"P................gggP...k",
	"...~~~==..Rk...ggggg.k...",
	"~~~~...R====...ggg~~~~~..",
	"..kP........~~~~~~gg..~~~",
	".....................P...",
	".......g....g...........k",
	".......k....k..........kP",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.NORTH, 6, 9, "gr_6", "mist_gate", false],
	[ExitDef.Edge.SOUTH, 8, 11, "mv_2", "", false],
	[ExitDef.Edge.EAST, 8, 12, "mv_6", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(11, 13), Vector2.UP, EnemyKind.Kind.WOLF, 2],
	[Vector2i(12, 6), Vector2.RIGHT, EnemyKind.Kind.DARK_KNIGHT, 2],
	[Vector2i(6, 13), Vector2.UP, EnemyKind.Kind.GHOST, 2],
	[Vector2i(21, 16), Vector2.LEFT, EnemyKind.Kind.WOLF, 2],
	[Vector2i(18, 9), Vector2.LEFT, EnemyKind.Kind.SHADOW, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(19, 2), "mist_moss", 3],
	[Vector2i(2, 2), "dark_shard", 2],
	[Vector2i(24, 0), "arrow", 10],
	[Vector2i(0, 14), "mist_moss", 2],
	[Vector2i(15, 13), "dark_shard", 1],
	[Vector2i(23, 18), "dark_shard", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["mv_1:0", "CRACK", [Vector2i(20, 6), Vector2i(20, 7)], [Vector2i(20, 6)]],
	["mv_1:1", "GAZE", [Vector2i(3, 6), Vector2i(3, 7)], [Vector2i(3, 6)], [0, 1]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
