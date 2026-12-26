class_name FieldLight
extends RefCounted
## 胸の灯りの力（LightMemory）を、遊んでいる流れに入れる（2026-12-26 夜。20:28 のユーザーの決定で作り直した）。Field から状態 f を渡して動かす。
## ・おもかげ灯し（はじめから）：たき火のそばで使うと、自分の昔の日を見る（StoryRecall）。
## ・こころ灯り（目覚めたあと）：四つの地方の、ぬしの間の手前にのこる大切なもの（Story.PEOPLE の clue_*）に、小さな灯りが見える。
##   そばで使うと、大切にした人の記憶（場面 mt_memory など）。離れて使うと、光の粒が行き先のほうへ飛び、まわりの人の胸の灯りも見える。

const GOLD := Color(1.0, 0.86, 0.45)
const MOTES := 12
const FLY := 1.5  ## 粒が飛ぶ秒
const REACH := 92.0  ## 粒が飛んでいく遠さ（px）
const THING := "ちいさな 灯り"
const THING_H := 13.0  ## 大切なものの上の、小さな灯りの高さ（px）
const HEART_RANGE := 96.0  ## 胸の灯りが見える人までの遠さ（px）
const HEART_SEC := 5.0  ## 胸の灯りが見えている秒

static func awake(f) -> bool:
	return LightMemory.awake(f.run.flags)

# ---------------------------------------------------------------- 大切なものの、小さな灯り

## 大切なものの上に、小さな灯りをともす（目覚めるまでは見えない。記憶を見たあとは、明るい）。
static func place_things(f) -> void:
	for p in f._people:
		var r := LightMemory.region_of(p["person"]["id"])
		if r != "" and _shows(f, r):
			f.heart_lights.light(p["node"], THING_H, 1.0 if LightMemory.seen(f.run.flags, r) else 0.7)

static func _shows(f, region: String) -> bool:
	return awake(f) and f.run.is_boss_defeated(StoryRegions.BOSS[region])

## そばにある、まだ記憶を見ていない大切なもの（目覚めていて、その地方のぬしが いなければ見られる）。なければ空。
static func thing_here(f) -> Dictionary:
	var p := FieldStory.person_here(f)
	return p if not p.is_empty() and can_read(f, p["person"]["id"]) else {}

static func can_read(f, person_id: String) -> bool:
	var r := LightMemory.region_of(person_id)
	return r != "" and _shows(f, r) and not LightMemory.seen(f.run.flags, r)

## まわりの人の胸に、しばらく小さな灯りが見える。
static func show_hearts(f) -> int:
	var n := 0
	for p in f._people:
		var s: StackSprite = p["node"]
		if Story.is_object(p["person"]["look"]) or s.world_pos.distance_to(f.player.mover.pos) > HEART_RANGE:
			continue
		f.heart_lights.light(s, HeartLights.chest_of(s), 1.0, HEART_SEC)
		n += 1
	return n

# ---------------------------------------------------------------- 使う（G）

static func use(f) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching() or not f.player.controllable or f.in_title or f.modal_open():
		return false
	if not f.light.ready():
		return false
	f.light.spend()
	var mv: PlayerMover = f.player.mover
	f.shockwave(mv.pos, mv.height, 26.0, GOLD)
	Sfx.play("seal", mv.pos)
	if not awake(f):
		if f.near_campfire():
			FieldScenes.play_recall(f)
		else:
			f.notice("胸の 灯りが、かすかに ゆれた\n（たき火の そばで、昔の 日が 見える）", 2.4)
		return true
	var thing := thing_here(f)
	if not thing.is_empty():
		return FieldScenes.meet(f, thing)
	# うらを ぜんぶ見たあとは、たき火のそばなら 昔の日を見る（行き先は、離れて使えば教える）
	if f.near_campfire() and LightMemory.all_seen(f.run.flags):
		FieldScenes.play_recall(f)
		return true
	show_hearts(f)
	var t := target(f)
	if t.is_empty():
		f.notice("胸の 灯りは、しずかに 燃えている", 1.6)
		return true
	f.notice(t["text"], 2.4)
	_send(f, t["pos"])
	return true

## たき火のそばで、まだ見ていない昔の日を見られるか（画面に出す）。
static func recall_here(f) -> bool:
	return f.near_campfire() and (not awake(f) or LightMemory.all_seen(f.run.flags)) and StoryRecall.fresh(f.run.flags, Story.region_count(f.run))

## 灯りが教える先：まだ見ていない大切なもの、ぜんぶ見ていれば まだ拾っていない記憶のかけら。
## {"goal": エリアの id, "pos": このエリアの中で向かう点, "text": 言葉}。なければ空。
static func target(f) -> Dictionary:
	var goals := LightMemory.unseen_areas(f.run.flags)
	var what := THING
	if goals.is_empty():
		goals = Story.PHANTOM_REWARDS.keys().filter(func(id): return Story.PHANTOM_REWARDS[id].begins_with("frag") and not f.run.flags.get("phantom:" + id, false))
		what = "記憶のかけら"
	var way := LightMemory.route(f.world, f.area.id, goals, func(ex: ExitDef): return ex.door_id == "" or f.run.is_door_open(ex.door_id) or f.run.can_open_door(ex.door_id))
	if way.is_empty():
		return {}
	var goal: String = way["goal"]
	var ex: ExitDef = way["exit"]
	if ex != null:
		var cells: Array = ex.cells(f.map.size)
		return {"goal": goal, "pos": HeightMap.cell_center(cells[cells.size() / 2]), "text": "灯りが『%s』のほうへ なびいた\n（%s）" % [f.world.area(goal).title, what]}
	for p in f._people:
		if what == THING and LightMemory.region_of(p["person"]["id"]) != "":
			return {"goal": goal, "pos": HeightMap.cell_center(p["cell"]), "text": "灯りが つよく ゆれた\n（ちいさな 灯りは、この近くに ある）"}
	if f.phantom != null and what != THING:
		return {"goal": goal, "pos": HeightMap.cell_center(f.phantom.start), "text": "灯りが つよく ゆれた\n（記憶のかけらは、この近くに ある）"}
	return {}

## 胸から、光の粒が to のほうへ飛ぶ。
static func _send(f, to: Vector2) -> void:
	_clear(f)
	var mv: PlayerMover = f.player.mover
	var way: Vector2 = to - mv.pos
	var side := way.normalized().orthogonal()
	for i in MOTES:
		var s: StackSprite = f._marker(mv.cell(), Props.light_mote(), 4, false)
		s.world_pos = mv.pos
		s.base_height = mv.height
		s.lift_px = 11.0
		s.refresh()
		var end: Vector2 = mv.pos + way.limit_length(REACH) + side * ((i % 5) - 2) * 3.0
		f._light_nodes.append([s, mv.pos, end, -0.05 * i])

## 毎フレーム：待ち時間と、飛んでいる粒。
static func step(f, delta: float) -> void:
	f.light.update(delta)
	var alive := []
	for m in f._light_nodes:
		var s: StackSprite = m[0]
		m[3] += delta
		var k := clampf(m[3] / FLY, 0.0, 1.0)
		if k >= 1.0 or not is_instance_valid(s):
			if is_instance_valid(s):
				s.queue_free()
			continue
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		s.world_pos = (m[1] as Vector2).lerp(m[2], e)
		s.lift_px = 11.0 + 5.0 * sin(m[3] * 6.0) * k
		s.modulate.a = 0.0 if m[3] < 0.0 else minf(1.0, (1.0 - k) * 2.5)
		s.refresh()
		alive.append(m)
	f._light_nodes = alive

# ---------------------------------------------------------------- 画面の明かり（field._update_lights）

static func add_lights(f, list: Array, flick: float) -> void:
	for m in f._light_nodes.slice(0, 1):
		if is_instance_valid(m[0]) and m[3] >= 0.0:
			list.append([m[0].world_pos, m[0].base_height * StackSprite.LEVEL_PX + 10.0, 40.0, 0.7, 0.8])
	for p in f._people:
		var r := LightMemory.region_of(p["person"]["id"])
		if r == "" or not _shows(f, r):
			continue
		var s: StackSprite = p["node"]
		var h: float = s.base_height * StackSprite.LEVEL_PX + THING_H
		if LightMemory.seen(f.run.flags, r):
			list.append([s.world_pos, h, 40.0 * flick, 0.8, 0.6])
		else:  # 胸の灯りに こたえて、かすかに光る
			var pulse := 0.5 + 0.5 * sin(f._arrow_blink * 2.4)
			list.append([s.world_pos, h, 22.0 + 10.0 * pulse, 0.45 + 0.3 * pulse, 0.6 + 0.5 * pulse])

## エリアを替えたとき・倒れたときに片付ける。
static func reset(f) -> void:
	_clear(f)
	f.heart_lights.clear()

static func _clear(f) -> void:
	for m in f._light_nodes:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	f._light_nodes.clear()
