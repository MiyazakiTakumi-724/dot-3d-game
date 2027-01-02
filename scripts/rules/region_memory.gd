class_name RegionMemory
extends RefCounted
## 2部の四つの地方（2027-01-02。前の「記憶の残り火」LightMemory から、進み具合だけを残した）。
## 記憶が戻った主人公が、ぬしの間の手前に来ると、自分がそこで何をしたかをひとりでに思い出す（StoryRegions の mt_memory など）。
## 物にふれて記憶を見ることはない。

## 塔の最上階に挑むと決めたことを覚える run.flags のキー
const RESOLVE := "tower_resolve"
## 地方 → [思い出すエリア, そこに残っている物（Story.PEOPLE の id）]
const PLACES := {"mt": ["mt_4", "clue_mt"], "gr": ["gr_4", "clue_gr"], "lv": ["lv_4", "clue_lv"], "cs": ["cs_4", "clue_cs"]}
const RANGE := 6.0  ## その物からこのマスの中に入ると、思い出す

static func memory_flag(region: String) -> String:
	return "memory_" + region

## その地方でしたことを、もう思い出したか。
static func seen(flags: Dictionary, region: String) -> bool:
	return flags.get(memory_flag(region), false)

static func seen_count(flags: Dictionary) -> int:
	return PLACES.keys().filter(func(r): return seen(flags, r)).size()

static func all_seen(flags: Dictionary) -> bool:
	return seen_count(flags) == PLACES.size()

## まだ思い出していないエリア。
static func unseen_areas(flags: Dictionary) -> Array:
	return PLACES.keys().filter(func(r): return not seen(flags, r)).map(func(r): return PLACES[r][0])

## そのエリアに着いたら思い出す地方（記憶が戻っていて、ぬしを倒してあり、まだなら。なければ ""）。
static func due(run: RunState, area_id: String) -> String:
	if not Story.midpoint(run):
		return ""
	for r in PLACES:
		if PLACES[r][0] == area_id and not seen(run.flags, r) and run.is_boss_defeated(StoryRegions.BOSS[r]):
			return r
	return ""
