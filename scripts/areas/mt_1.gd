extends RefCounted
## 山すそ のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "mt_1"
const TITLE := "山すそ"
const REGION := "山岳"
const THEME := "mountain"
const ORIGIN := Vector2i(-40, 22)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	".....666.......566665......",
	".....666666665.566665......",
	"....6666666665.566665......",
	"...666555566555566665......",
	"...66655556655556666543....",
	"...66655556655555555543....",
	"...666555566555555555443333",
	"....66665666555555555444444",
	"777777666665555555544445555",
	"777777776655554444544445555",
	"777777776655664444554445555",
	"777777776654444444577777444",
	"7777776665544444445777773..",
	"...66666..544444444777773..",
	"...........54444444777774..",
	"...........55444444777774..",
	"...........55555555444443..",
]
const OBJECTS := [
	".....P.........R....R......",
	"...........................",
	"....RRRRRRRP...............",
	"....RR....R................",
	"....RR....R..........R.....",
	"....RR....R........R.......",
	"....RR....R......RRP.......",
	"....RRRRXRR...R...........R",
	"RR.......R......B..........",
	".............B.....N.......",
	"....................R......",
	"...................RR.RR..R",
	"RR..........R......R...R...",
	"...................R...R...",
	"...........B.......R...RR..",
	"...................RRRRR...",
	".............B.............",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.EAST, 8, 10, "rocks", "", false],
	[ExitDef.Edge.NORTH, 16, 19, "mt_2", "", false],
	[ExitDef.Edge.WEST, 9, 11, "mt_6", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(11, 12), Vector2.LEFT, EnemyKind.Kind.MELEE, 2],
	[Vector2i(15, 14), Vector2.RIGHT, EnemyKind.Kind.CHARGER, 2],
	[Vector2i(17, 5), Vector2.DOWN, EnemyKind.Kind.LOBBER, 2],
	[Vector2i(22, 7), Vector2.UP, EnemyKind.Kind.FLYER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(6, 3), "iron_ore", 4],
	[Vector2i(20, 14), "potion_m", 1],
	[Vector2i(12, 15), "arrow", 10],
	[Vector2i(12, 2), "iron_ore", 2],
	[Vector2i(21, 6), "snow", 2],
	[Vector2i(6, 1), "iron_ore", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["mt_1:0", "CRACK", [Vector2i(8, 7)], [Vector2i(8, 7)]],
	["mt_1:1", "PILLAR", [Vector2i(21, 11), Vector2i(20, 12), Vector2i(20, 13), Vector2i(20, 14), Vector2i(21, 12), Vector2i(21, 13), Vector2i(21, 14), Vector2i(22, 12), Vector2i(22, 13), Vector2i(22, 14)], [Vector2i(19, 9)], [4, 4, 4, 4, 4, 4, 4, 4, 4, 4]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
