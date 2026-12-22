extends RefCounted
## 溶岩の川 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "lv_3"
const TITLE := "溶岩の川"
const REGION := "溶岩"
const THEME := "lava"
const ORIGIN := Vector2i(77, 102)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"..77777777...............",
	"..7777777754444.4444444..",
	"55777777775444444444444..",
	"66777777774444444444444..",
	"66777777774444444444444..",
	".6777777774444444444444..",
	".6777777774444444444444..",
	"66666555554444444444444..",
	"66666555554444444444444..",
	"5555555555555444444444...",
	"5555555555555544444444...",
	"5555555555555544444444...",
	"555555555555554444444....",
	"5555555555555544444444444",
	"5555555555555555444444444",
	"...5555555555555555444444",
	"...5555555555555555444444",
	"...5555555555555444444444",
	"...6555555555555444433333",
	"..66555555555555.44433333",
	"..6655..5555554...4433333",
	"...655...555554.......333",
	"...655...555554..........",
	"...655...555554..........",
]
const OBJECTS := [
	"..RRRRRRRR...............",
	"..RR....RR....R.RRRRRRR..",
	"..RR....RR....RRRRRRRRR..",
	"..RR............R.....R..",
	"..RR....RR...RRRR.....R..",
	"..RR....RR...RRRR.....R..",
	"..RRRRRRRR.N....R.....R..",
	"..RR.RR.......RRRRRYRRR..",
	"..RR.RR.......RRRRRYRRR..",
	"....................RR...",
	".......R.................",
	".......R.................",
	".................RR......",
	".................RR....RR",
	"RR...RR..................",
	"...R...LLL...............",
	"...R...LLL...............",
	"........LLL..R..LLL......",
	"....................LLLRR",
	"....................LLLRR",
	"...................R...LL",
	".........................",
	".........................",
	".........R....R..........",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 9, 13, "lv_2", "", false],
	[ExitDef.Edge.SOUTH, 10, 13, "lv_4", "", false],
	[ExitDef.Edge.EAST, 14, 17, "lv_7", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(4, 20), Vector2.UP, EnemyKind.Kind.SHIELD, 2],
	[Vector2i(14, 3), Vector2.UP, EnemyKind.Kind.BEETLE, 2],
	[Vector2i(17, 15), Vector2.DOWN, EnemyKind.Kind.MIMIC, 2],
	[Vector2i(12, 10), Vector2.RIGHT, EnemyKind.Kind.SHOOTER, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(17, 3), "skill_book", 1],
	[Vector2i(4, 1), "fire_stone", 3],
	[Vector2i(4, 23), "potion_m", 1],
	[Vector2i(0, 3), "bomb", 2],
	[Vector2i(10, 14), "obsidian", 2],
	[Vector2i(13, 3), "fire_stone", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["lv_3:0", "THORNS", [Vector2i(19, 7), Vector2i(19, 8)], [Vector2i(19, 7)]],
	["lv_3:1", "PILLAR", [Vector2i(8, 3), Vector2i(9, 3), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 1), Vector2i(5, 2), Vector2i(6, 1), Vector2i(6, 2), Vector2i(5, 3), Vector2i(6, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(6, 4), Vector2i(6, 5), Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4), Vector2i(7, 5)], [Vector2i(11, 6)], [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
