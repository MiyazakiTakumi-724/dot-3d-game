extends RefCounted
## 塔の外周 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "tw_3"
const TITLE := "塔の外周"
const REGION := "神秘の塔"
const THEME := "tower"
const ORIGIN := Vector2i(-11, 105)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := true
const HEIGHTS := [
	".............11111..............",
	".............111110.............",
	".............111110....01111....",
	"....7665.....111110.000011111...",
	"....766544...1111100000111111...",
	"....766544...1111100000111111...",
	"....78854433.....000011111111...",
	"....76654433.....000011111111...",
	"....76654433.....000011111111...",
	"....7665444400000000011111111...",
	"....7665444400000000011111111...",
	"....7665555511111111111122222...",
	"....7666666622222222222222222...",
	"....7666666622222222222222222...",
	"....7777777733333333333333222...",
	"....7777666644444444444433222...",
	"....7777666644444444444433222...",
	"....6666666655555555555433333...",
	"....6666666666666666655433333...",
	"....6666666666666666655433333...",
	"....6666666677777777655433333...",
	"....6666666678888877655433333...",
	"....666666667888887765543333....",
	"....666655667888887765543333....",
	"....66665566788888776...3333....",
	"........55667888887.............",
	".............88888..............",
	".............88888..............",
]
const OBJECTS := [
	".............sssss..............",
	".............ssssss.............",
	".............ssssss....sssss....",
	"....ssss.........ss.sssssssss...",
	"....s..sss.......ssssssssssss...",
	"....s..sss.......ssssssssssss...",
	"....s..sssss.....ssssssssssss...",
	"....ssssssss.....ssssssssssss...",
	"....ssssssss.....ssssssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....ssssssssWWWWWWWWWssssssss...",
	"....sssssssssssssssssssssssss...",
	"....sssssssssssssssssssssssss...",
	"....sssssssssssssssssssssssss...",
	"....sssssssssssssssssssssssss...",
	"....ssssssssssssssssssssssss....",
	"....ssssssssssssssssssssssss....",
	"....sssssssssssssssss...ssss....",
	"........sssssssssss.............",
	".............sssss..............",
	".............sssss..............",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.NORTH, 13, 17, "tw_2", "", false],
	[ExitDef.Edge.SOUTH, 13, 17, "tw_4", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(5, 4), "star_shard", 1],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
	[Vector2i(5, 6), "らせん塔の番人", Color("b8b2a4")],
]
