extends RefCounted
## 塔の外周 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "tw_3"
const TITLE := "塔の外周"
const REGION := "神秘の塔"
const THEME := "tower"
const ORIGIN := Vector2i(1, 140)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := true
const HEIGHTS := [
	"...............11111..................",
	"...............111110.................",
	"...............111110....000011.......",
	".....7665......111110.00000001111.....",
	".....7665......1111100000000011111....",
	".....7665......1111100000000011111....",
	".....766544....1111100000001111111....",
	".....766544....1111100000001111111....",
	".....78854433......000000111111111....",
	".....76654433......000000111111111....",
	".....76654433......000000111111111....",
	".....76654444000000000000111111111....",
	".....76654444000000000000111111111....",
	".....76655555111111111111111122222....",
	".....76666666222222222222222222222....",
	".....76666666222222222222222222222....",
	".....77777777333333333333333333222....",
	".....77776666444444444444444433222....",
	".....77776666444444444444444433222....",
	".....77776666444444444444444433222....",
	".....77776666444444444444444433222....",
	".....66666666555555555555554433333....",
	".....66666666666666666666554433333....",
	".....66666666666666666666554433333....",
	".....66666666666666666666554433333....",
	".....66666666777777777776554433333....",
	".....66666666778888877776554433333....",
	".....66666666778888877776554433333....",
	".....66665566778888877776554433333....",
	".....66665566778888877776554433333....",
	".....66665566778888877776..443333.....",
	"...............88888..................",
	"...............88888..................",
	"...............88888..................",
]
const OBJECTS := [
	"...............sssss..................",
	"...............ssssss.................",
	"...............ssssss....ssssss.......",
	".....ssss......ssssss.sssssssssss.....",
	".....ssss..........sssssssssssssss....",
	".....ssss..........sssssssssssssss....",
	".....s..sss........sssssssssssssss....",
	".....s..sss........sssssssssssssss....",
	".....s..sssss......sssssssssssssss....",
	".....ssssssss......sssssssssssssss....",
	".....ssssssss......sssssssssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....ssssssssWWWWWWWWWWWWsssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....sssssssssssssssssssssssssssss....",
	".....ssssssssssssssssssss..ssssss.....",
	"...............sssss..................",
	"...............sssss..................",
	"...............sssss..................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.NORTH, 15, 19, "tw_2", "", false],
	[ExitDef.Edge.SOUTH, 15, 19, "tw_4", "", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(6, 6), "star_shard", 1],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス, (開けたときの高さ), (閉じている間は鉤縄がかからないマス), (向き), (開けるまで取れない宝のマス)]
const GIMMICKS := [
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
	[Vector2i(6, 8), "らせん塔の番人", Color("b8b2a4")],
]
