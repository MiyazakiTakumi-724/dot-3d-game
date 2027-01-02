class_name LightMemory
extends RefCounted
## 記憶の残り火。元・闇の騎士の知覚として、目が奪った記憶の痕跡を辿る力。
## ・たき火のそばで使うと、記憶の断片（過去のフラッシュバック）が見える（StoryRecall）。
## ・中盤の反転後（FLAG）：四つの地方のぬしの間の手前に残る記憶の断片（CLUES）が見える。
##   そばで使う（G か F）と、その場所の記憶が見える（StoryRegions の mt_memory など）。
##   離れて使うと、光の粒が次に行く所（断片 → 忘却の番人 → ミナ → 記憶のかけら → 塔の最上階）へ導く（FieldLight.target）。

## 記憶の残り火が完全に目覚めたことを覚える run.flags のキー
const FLAG := "light_memory"
## 塔の最上階に挑むと決めたことを覚える run.flags のキー
const RESOLVE := "tower_resolve"
const NAME := "記憶の残り火"
const CLUE_NAME := "記憶の断片"
const WAIT := 1.8  ## 使ってから、次に使えるまでの秒
## 地方 → [記憶の断片のあるエリア, その物（Story.PEOPLE の id）]
const CLUES := {"mt": ["mt_4", "clue_mt"], "gr": ["gr_4", "clue_gr"], "lv": ["lv_4", "clue_lv"], "cs": ["cs_4", "clue_cs"]}

var wait := 0.0

static func awake(flags: Dictionary) -> bool:
	return flags.get(FLAG, false)

static func memory_flag(region: String) -> String:
	return "memory_" + region

## その地方の、大切にした人の記憶を見たか。
static func seen(flags: Dictionary, region: String) -> bool:
	return flags.get(memory_flag(region), false)

static func seen_count(flags: Dictionary) -> int:
	return CLUES.keys().filter(func(r): return seen(flags, r)).size()

static func all_seen(flags: Dictionary) -> bool:
	return seen_count(flags) == CLUES.size()

## その物の地方（大切なものでなければ ""）。
static func region_of(person_id: String) -> String:
	for r in CLUES:
		if CLUES[r][1] == person_id:
			return r
	return ""

## まだ見ていない、大切なもののあるエリア。
static func unseen_areas(flags: Dictionary) -> Array:
	return CLUES.keys().filter(func(r): return not seen(flags, r)).map(func(r): return CLUES[r][0])

func ready() -> bool:
	return wait <= 0.0

func spend() -> void:
	wait = WAIT

func update(delta: float) -> void:
	wait = maxf(0.0, wait - delta)

## from から、goals のうち いちばん近い（通るエリアの少ない）所への道。{"goal": エリア, "exit": はじめに通る出口}。
## もう着いていれば exit は null。行けなければ空。can_pass は、その出口（ExitDef）を通れるか。
static func route(world: WorldMap, from: String, goals: Array, can_pass: Callable) -> Dictionary:
	if from in goals:
		return {"goal": from, "exit": null}
	var first := {from: null}  # エリア → はじめに通る出口
	var queue := [from]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var a := world.area(id)
		if a == null:
			continue
		for ex: ExitDef in a.exits:
			if first.has(ex.target) or not can_pass.call(ex):
				continue
			first[ex.target] = ex if id == from else first[id]
			if ex.target in goals:
				return {"goal": ex.target, "exit": first[ex.target]}
			queue.append(ex.target)
	return {}
