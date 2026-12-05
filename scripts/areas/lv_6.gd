extends RefCounted
## 黒い森 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "lv_6"
const TITLE := "黒い森"
const REGION := "溶岩"
const THEME := "lava"
const ORIGIN := Vector2i(48, 39)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := false
const HEIGHTS := [
	"....................",
	"44..................",
	"44444...............",
	"444444....45555554..",
	"455555555555544444..",
	"455555555555333444..",
	"55444555555533344...",
	"554444444555333333..",
	".54445555554433333..",
	".55555555554433333..",
	"...55444444433333...",
	"555554444443322233..",
	"455554444333222223..",
	"555554444332222223..",
	"555544444333322223..",
	"555544444444333322..",
	"555544444444.33322..",
	"65544444444.........",
	"....................",
	"....................",
]
const OBJECTS := [
	"....................",
	"....................",
	"...R................",
	"...R.............R..",
	"...........RRRRR.R..",
	".RRRRRRRR..R...R....",
	".R...RR....R...R....",
	"RR...LLLL..R...R....",
	".R...RR..J.RRYRR....",
	".RRRRRR.............",
	".........RR.........",
	"..R.R........RRRRR..",
	"R...R........R...R..",
	".......RR....N...R..",
	"....R........R...R..",
	".......RR...RRRRRR..",
	".......RR....RRRRR..",
	"R...................",
	"....................",
	"....................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.WEST, 13, 16, "lv_1", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
	[Vector2i(9, 14), Vector2.UP, EnemyKind.Kind.BOMBER, 2],
	[Vector2i(7, 6), Vector2.LEFT, EnemyKind.Kind.FLYER, 2],
	[Vector2i(16, 8), Vector2.UP, EnemyKind.Kind.SHIELD, 2],
	[Vector2i(5, 10), Vector2.DOWN, EnemyKind.Kind.BEETLE, 2],
	[Vector2i(12, 10), Vector2.DOWN, EnemyKind.Kind.MIMIC, 2],
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(12, 5), "obsidian", 3],
	[Vector2i(16, 12), "potion_l", 1],
	[Vector2i(2, 6), "obsidian", 3],
	[Vector2i(16, 4), "seal_lv", 1],
	[Vector2i(9, 12), "potion_m", 1],
	[Vector2i(9, 5), "bomb", 2],
	[Vector2i(0, 2), "obsidian", 2],
	[Vector2i(0, 6), "fire_stone", 3],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
	["lv_6:0", "THORNS", [Vector2i(13, 8)], [Vector2i(13, 8)]],
	["lv_6:1", "BRITTLE", [Vector2i(13, 13)], [Vector2i(13, 13)]],
	["lv_6:2", "DRAIN", [Vector2i(7, 7), Vector2i(8, 7), Vector2i(5, 7), Vector2i(6, 7)], [Vector2i(9, 8)], [4, 4, 4, 4]],
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
]
