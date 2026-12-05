extends RefCounted
## 果ての草原 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "gr_8"
const TITLE := "果ての草原"
const REGION := "草原"
const THEME := "grass"
const ORIGIN := Vector2i(108, -19)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"22232233335.........................",
	"22232233335...................555...",
	"22232233335.............555...5554..",
	"222322333347455......5555555555444..",
	"2223223333777444455555588888555444..",
	"223322334777777444455588888884444333",
	"223322333477744344444488888884433333",
	"333322333447333333344488888883333322",
	"3333223333463333333333777777733222..",
	"333322333346333333333377777773322...",
	"333322333336333333333366666662222...",
	"333322333336333333333366666662222...",
	"222222222335333333333345585522222...",
	"222222222335333333333345585522222...",
	"222222222234333333333333372222222...",
	"222222222234333333333333362222222...",
	"3333222233333333333.3333322222222...",
	"333322333332...222......322222......",
	"33332233333322..........322222......",
	"33332233333332..........322223......",
]
const OBJECTS := [
	"FFFF~~....g.........................",
	"FFFF~~....g...................ggg...",
	"FFFF~~....g.............ggg...g.....",
	"FFFF~~....B..gg......gggg.gggggggg..",
	"FFFg~~.....B.gg.....B....Tgggggggg..",
	"FFgg~~..B.......FBB.F.....FFgggggggF",
	"PFgg~~...B..B.............FFggggg.g.",
	"....~~...............g.......ggggggF",
	"....~~g..FF..TT..........F..........",
	"....~~g..FF..TT..........F..........",
	"....~~ggFFF.FFFFBFFFFFFFFF..T.......",
	"....~~ggFFF.FFFFBFFFFFFFFF..T.......",
	"P....Y..FFF.FFFFFFFFFFFFF.FF.FFFF...",
	"P....Y..FFF.FFFFFFFFFFFFF.FF.FFFF...",
	"...g~~ggFFF.FFF.FFFFFFFFF.FFFFFFF...",
	"...g~~ggFFF..FFFFFFFFFFFF.FFFFFFF...",
	"....~~g.....FFFFFFF.FFFFF....FFFF...",
	"FFF.~~.....F...F........F...........",
	"FFFF~~FF...Fgg..........F...........",
	"FFFF~~FP...P............P....P......",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.SOUTH, 8, 10, "gr_3", "", false],
	[ExitDef.Edge.SOUTH, 25, 28, "gr_4", "", false],
	[ExitDef.Edge.WEST, 7, 11, "gr_x", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(28, 12), Vector2.DOWN, EnemyKind.Kind.WEAK, 2],
	[Vector2i(8, 3), Vector2.LEFT, EnemyKind.Kind.CHARGER, 2],
	[Vector2i(33, 6), Vector2.RIGHT, EnemyKind.Kind.SHADOW, 2],
	[Vector2i(15, 7), Vector2.RIGHT, EnemyKind.Kind.LOBBER, 2],
	[Vector2i(12, 15), Vector2.UP, EnemyKind.Kind.BEETLE, 2],
	[Vector2i(25, 3), Vector2.RIGHT, EnemyKind.Kind.WASP, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(22, 5), "seal_gr", 1],
	[Vector2i(31, 2), "arrow", 10],
	[Vector2i(35, 6), "herb", 3],
	[Vector2i(15, 14), "scale", 2],
	[Vector2i(12, 19), "money", 15],
	[Vector2i(22, 4), "potion", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["gr_8:0", "THORNS", [Vector2i(5, 12), Vector2i(5, 13)], [Vector2i(5, 12)]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
