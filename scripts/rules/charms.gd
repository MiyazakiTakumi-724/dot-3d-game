class_name Charms
extends RefCounted
## 装飾品（2026-11-26 独自の開発1）【提案】。テラリアやコアキーパーのように、探して見つける小さな力。
## 6つは幻の橋の向こうの宝箱にあり、狩人の矢筒は町の道具屋で買える。持っているだけで効き、死んでもなくならない（大事な物）。
## 品物は ItemCatalog.KEYS に入れる（名前と説明）。ここでは効き目の数を持つ。

const CAPE := "charm_cape"
const GLOVES := "charm_gloves"
const HAWK := "charm_hawk"
const RING := "charm_ring"
const QUIVER := "charm_quiver"
const EYE := "charm_eye"
const STONE := "charm_stone"  ## 2026-12-24。山の祠の奥の宝箱

## 2026-12-24。ほかの地方の祠の奥の宝箱
const ANKLET := "charm_anklet"
const CREST := "charm_crest"
const EMBER := "charm_ember"
const MIRROR := "charm_mirror"

## 2026-12-24。試練の階段の 20階と30階のごほうび
const CUP := "charm_cup"
const BELL := "charm_bell"

const ALL := [CAPE, GLOVES, HAWK, RING, QUIVER, EYE, STONE, ANKLET, CREST, EMBER, MIRROR, CUP, BELL]

## 羽根のマント：飛び降りられる段数に足す
const CAPE_DROP := 2
## 岩の手袋：敵を押す距離と、転がる岩のダメージの倍率
const GLOVES_MULT := 1.5
## 鷹の目：弓の届く距離の倍率
const HAWK_RANGE := 1.25
## 月の指輪：マナの戻りの倍率
const RING_REGEN := 1.5
## 狩人の矢筒：矢を使わない割合
const QUIVER_SAVE := 0.25
## 瞳の首飾り：幻の橋が見える向きのはばの倍率
const EYE_VIEW := 1.6
## 重しの石：STONE_LEVELS 段以上から落とした鉄球のダメージの倍率
const STONE_MULT := 1.25
const STONE_LEVELS := 2
## 風の足輪：歩く速さに足す割合
const ANKLET_SPEED := 0.08
## 城守の紋章：受けるダメージの倍率
const CREST_HURT := 0.9
## 熾火の心臓：いのちが EMBER_HP 以下の割合のとき、与えるダメージの倍率
const EMBER_MULT := 1.2
const EMBER_HP := 0.5
## 写し身の鏡：敵を倒すと戻るマナ
const MIRROR_MANA := 4.0
## 灯り守の杯：敵を倒すと戻る いのち
const CUP_HEAL := 1
## 階段守りの鈴：二つ名の魔物に会いやすくなる割合の倍率
const BELL_ELITE := 2.0

static func stone_mult(inv: Inventory, levels: int) -> float:
	return STONE_MULT if levels >= STONE_LEVELS and has(inv, STONE) else 1.0

static func has(inv: Inventory, id: String) -> bool:
	return inv != null and inv.count(id) > 0

## 持っている装飾品の数。
static func owned(inv: Inventory) -> int:
	var n := 0
	for id in ALL:
		if has(inv, id):
			n += 1
	return n

static func is_charm(id: String) -> bool:
	return id in ALL
