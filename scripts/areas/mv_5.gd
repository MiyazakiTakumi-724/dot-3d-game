extends RefCounted
## 闇の砦 のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。

const ID := "mv_5"
const TITLE := "闇の砦"
const REGION := "霧の谷"
const THEME := "mist"
const ORIGIN := Vector2i(144, 164)
## 広場（たき火・町・ボスの間）。広い平地があってよい
const OPEN_FLAT := true
const HEIGHTS := [
	".............2344444443..............",
	".............2344444443..............",
	"...222......22344444443..............",
	"...5552222222234444444322222.........",
	"...555222222223444444432222222255....",
	"...555222222223444444432222222255....",
	"...5552222222233333333322222222555...",
	"...5552222222233333333322222222555...",
	"...5552222222222222222222222222555...",
	"...5552222222222222222222222222555...",
	"...5552222222222222222222222222555...",
	"...5552222222222222222222222222555...",
	"..25552222222222222222222222222555...",
	"..25552222222222222222222222222555...",
	"...5552222222222222222222222222555...",
	"....55222222222222222222222222255....",
	"....55222222222222222222222222255....",
	"....55222222222222222222222222255....",
	"...5552222222222222222222222222555...",
	"..25552222222222222222222222222555...",
	"..25552222222222222222222222222555...",
	"...5552222222222222222222222222555...",
	"....55222222222222222222222222255....",
	"....55222222222222222222222222255....",
	"...5552222222222222222222222222555...",
	"...5554432222222222222222222344555...",
	"...5554432222222222222222222344555...",
	"...5552222222222222222...222222555...",
	"...2222222222...2....................",
	"..............222....................",
	"..............222....................",
]
const OBJECTS := [
	"..............k.......k..............",
	"..............k.......k..............",
	"...WWW......WWs.......s..............",
	"...ssssssssssss.......ssssss.........",
	"...ssssssssssss.......sssssssssss....",
	"...ssssssssssss.......sssssssssss....",
	"...sssssssssssssssssssssssssssssss...",
	"...sssssssssssssssssssssssssssssss...",
	"...sssss.ssIsssssssssssssIssssssss...",
	"...sssssssssssssssssssssssssssssss...",
	"...sssssssssssssssssssssssssssssss...",
	"...sssssssssssssssssssssssssssssss...",
	"..Wsssssssssssssssssssssssssssssss...",
	"..Wsssssssssssssssssssssssssssssss...",
	"...ssssssssIsssssssssssssIssssssss...",
	"....sssssssIsssssssssssssIsssssss....",
	"....ssssssssssssss..sssssssssssss....",
	"....sssssssssssssssssssssssssssss....",
	"...sssssssssssssssssssssssssssssss...",
	"..Wsssssssssssssssssssssssssssssss...",
	"..WssssssssIsssssssssssssIssssssss...",
	"...ssssssssIsssssssssssssIssssssss...",
	"....sssssssssssssssssssssssssssss....",
	"....sssssssssssssssssssssssss..ss....",
	"...ssssssssssssssssssssssssss..sss...",
	"...s.......sssssssssssssss.......s...",
	"...s.......sssssssssssssss.......s...",
	"...sssssssssssssssssss...sssssssss...",
	"...WWWWWWWWWW........................",
	"..............W......................",
	".....................................",
]
## [辺, from, to, 相手, 門の id, この側から門を開けられるか]
const EXITS := [
	[ExitDef.Edge.NORTH, 15, 21, "mv_4", "mv_boss", false],
]
## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]
const ENEMIES := [
]
## [マス, 品物の id（ItemCatalog、お金は money）, 数]
const PICKUPS := [
	[Vector2i(15, 30), "dark_shard", 2],
	[Vector2i(8, 8), "potion_m", 2],
	[Vector2i(29, 23), "dark_shard", 2],
]
## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く
const MERCHANTS := [
]
## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス]
const GIMMICKS := [
]
## ボスの居場所 [マス, 名前, 色]
const BOSSES := [
	[Vector2i(18, 16), "闇の王", Color("3a3448")],
]
