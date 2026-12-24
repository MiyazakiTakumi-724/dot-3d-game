class_name Completion
extends RefCounted
## 地方の踏破率（2026-12-24 やりこみ要素）【提案】。地方ごとに、行ったエリア・宝箱と拾いもの・仕掛け・幻の橋の宝・ダンジョン・ぬしを数える。
## 100%になると、はじめの1度だけ ごほうび と★（RunState.feats の done_key。次の周でも残る）。

## 地方の名前 → 記録の名前
const REGIONS := {"はじまりの地": "start", "山岳": "mt", "草原": "gr", "廃城": "cs", "溶岩": "lv", "霧の谷": "mv", "神秘の塔": "tw"}
const REWARD := [["ember_stone", 6], ["money", 500]]

static func done_key(region: String) -> String:
	return "region_done:" + str(REGIONS[region])

static func is_done(run: RunState, region: String) -> bool:
	return run.feat(done_key(region)) > 0

static func done_count(run: RunState) -> int:
	return REGIONS.keys().filter(func(r): return is_done(run, r)).size()

## その地方の [[名前, できた数, すべての数], ...]（数が0のものは出さない）。
static func parts(run: RunState, world: WorldMap, region: String) -> Array:
	var n := {}
	for k in ["エリア", "宝", "仕掛け", "幻の橋", "ダンジョン", "ぬし"]:
		n[k] = [0, 0]
	var add := func(k: String, ok: bool) -> void:
		n[k][0] += 1 if ok else 0
		n[k][1] += 1
	var groups := {}
	for id in world.ids():
		var a := world.area(id)
		if a.region != region:
			continue
		add.call("エリア", run.has_visited(id))
		for i in a.pickups.size():
			add.call("宝", run.is_picked(a.pickup_id(i)))
		for g in a.gimmicks:
			add.call("仕掛け", run.is_gimmick_open(g.id))
		if Story.PHANTOM_REWARDS.has(id):
			add.call("幻の橋", bool(run.flags.get("phantom:" + id, false)))
		for b in a.bosses:
			groups[BossKind.group(b[1])] = true
	for d in Shrine.DUNGEONS:
		if d["region"] == region:
			add.call("ダンジョン", run.feat(Shrine.feat(d)) > 0)
	for g in groups:
		add.call("ぬし", run.is_boss_defeated(g))
	var out := []
	for k in n:
		if n[k][1] > 0:
			out.append([k, n[k][0], n[k][1]])
	return out

## 踏破率（0〜100。すべてそろうまで 100 にはしない）。
static func percent(run: RunState, world: WorldMap, region: String) -> int:
	var a := 0
	var b := 0
	for p in parts(run, world, region):
		a += p[1]
		b += p[2]
	return floori(a * 100.0 / b) if b > 0 else 0

## はじめて100%になった地方の ごほうび をもらう。地方の名前を返す。
static func claim(run: RunState, world: WorldMap) -> Array[String]:
	var out: Array[String] = []
	for r in REGIONS:
		if not is_done(run, r) and percent(run, world, r) >= 100:
			run.add_feat(done_key(r))
			for p in REWARD:
				run.take_drop(p[0], p[1])
			out.append(r)
	return out

## 記録のページの行 [文字, うすく出すか]。行ったことのない地方は、名前を伏せる。
static func journal_rows(run: RunState, world: WorldMap) -> Array:
	var out: Array = [["地方の踏破　%d / %d　（100%%で ごほうびと★）" % [done_count(run), REGIONS.size()], false]]
	for r in REGIONS:
		var ps := parts(run, world, r)
		if ps[0][1] == 0:
			out.append(["？？？", true])
			continue
		var line := "%s　%d%%%s" % [r, percent(run, world, r), "　★" if is_done(run, r) else ""]
		var cells := ps.map(func(p): return "%s %d/%d" % p)
		for i in range(0, cells.size(), 3):  # 3つずつで1行
			line += "\n　" + "　".join(cells.slice(i, i + 3))
		out.append([line, false])
	return out
