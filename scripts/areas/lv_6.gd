extends RefCounted
## 黒い森 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "lv_6"
const TITLE := "黒い森"
const REGION := "溶岩"
const THEME := "lava"
const ORIGIN := Vector2i(81, 77)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"........................",
	"........................",
	"..444.............555...",
	"455555555555555444444...",
	"455555555555533333444...",
	"455555555555533333444...",
	"555444455555533333444...",
	"555444455555533333444...",
	".55444444455533333333...",
	".55444455555444333333...",
	".55444455555444333333...",
	".55555555555444333333...",
	"..55555444444333333333..",
	"..55555444444333333333..",
	"..555554444433322223333.",
	"55555554444433322223333.",
	"455555544433322222222333",
	"555555544433222222222333",
	"555555544433222222222333",
	"555555444433333222222332",
	"555555444444433333322222",
	"555555444444433333322222",
	"65554444...4444333322222",
	"...........444....3332..",
	"........................",
]
const OBJECTS := [
	"........................",
	"........................",
	"....R...................",
	"............RRRRRRR.....",
	".RRRRRRRRR..R.....R.....",
	".RRRRRRRRR..R.....R.....",
	".RR....RR...R.....R.....",
	".RR....RR...R.....R.....",
	".RR....LLL..R.....R.....",
	".RR....RR.J.RRRYRRR.....",
	".RR....RR...RRRYRRR.....",
	".RRRRRRRR...............",
	"..........RR.........R..",
	"..........RR.........R..",
	"...R..R........RRRRRRRR.",
	"...R..R........RRRRRRRR.",
	"R.....R........R.....RR.",
	".........R.....N.....RR.",
	".........R.....N.....RR.",
	"......R........R.....RR.",
	".........R...RRRRRRRRRR.",
	".........R...RRRRRRRRRR.",
	"R.......................",
	"........................",
	"........................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 17, 21, "lv_1", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(3, 3), Vector2.RIGHT, EnemyKind.Kind.BOMBER, 2],
	[Vector2i(19, 12), Vector2.DOWN, EnemyKind.Kind.FLYER, 2],
	[Vector2i(6, 20), Vector2.DOWN, EnemyKind.Kind.SHIELD, 2],
	[Vector2i(9, 11), Vector2.DOWN, EnemyKind.Kind.BEETLE, 2],
	[Vector2i(13, 19), Vector2.DOWN, EnemyKind.Kind.MIMIC, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(13, 4), "obsidian", 3],
	[Vector2i(19, 16), "potion_l", 1],
	[Vector2i(3, 6), "obsidian", 3],
	[Vector2i(19, 3), "seal_lv", 1],
	[Vector2i(9, 16), "potion_m", 1],
	[Vector2i(23, 17), "bomb", 2],
	[Vector2i(19, 4), "obsidian", 2],
	[Vector2i(0, 6), "fire_stone", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["lv_6:0", "THORNS", [Vector2i(15, 9), Vector2i(15, 10)], [Vector2i(15, 9)]],
	["lv_6:1", "BRITTLE", [Vector2i(15, 17), Vector2i(15, 18)], [Vector2i(15, 17)]],
	["lv_6:2", "DRAIN", [Vector2i(9, 8), Vector2i(7, 8), Vector2i(8, 8)], [Vector2i(10, 9)], [4, 4, 4]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
