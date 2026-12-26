class_name FieldLight
extends RefCounted
## おもかげ灯し（LightMemory）を、遊んでいる流れに入れる（2026-12-26 夜）。Field から状態 f を渡して動かす。
## ・火の消えたランプ（四つの地方の、ぬしの間の手前）を、そばの物（Story.PEOPLE の clue_*）といっしょに置く。
## ・そばで使うと、ともした人の記憶（場面 mt_memory など）。離れて使うと、光の粒が 行き先のほうへ飛ぶ。

const GOLD := Color(1.0, 0.86, 0.45)
const MOTES := 12
const FLY := 1.5  ## 粒が飛ぶ秒
const REACH := 92.0  ## 粒が飛んでいく遠さ（px）
const LAMP_AT := Vector2(6, 5)  ## そばの物の真ん中から、ランプまで

static func awake(f) -> bool:
	return LightMemory.awake(f.run.flags)

# ---------------------------------------------------------------- ランプ

## そばの物の横に、ランプを置く（廃城は、そばの物がランプ）。記憶を見たあとは、火がもどっている。
static func place_lamps(f) -> void:
	for p in f._people:
		var r := LightMemory.region_of(p["person"]["id"])
		if r == "":
			continue
		var model := StoryProps.model("lamp" if LightMemory.seen(f.run.flags, r) else "lamp_off")
		if p["person"]["look"] == "lamp_off":
			p["node"].set_model(model)
			p["node"].refresh()
			p["lamp"] = p["node"]
			continue
		if not is_instance_valid(p.get("lamp")):
			p["lamp"] = f._marker(p["cell"], model, 2)
		var s: StackSprite = p["lamp"]
		s.world_pos = HeightMap.cell_center(p["cell"]) + LAMP_AT
		s.set_model(model)
		s.refresh()

## そばにある、まだ記憶を見ていないランプの物（目覚めていて、その地方のぬしが いなければ見られる）。なければ空。
static func lamp_here(f) -> Dictionary:
	var p := FieldStory.person_here(f)
	return p if not p.is_empty() and can_read(f, p["person"]["id"]) else {}

static func can_read(f, person_id: String) -> bool:
	var r := LightMemory.region_of(person_id)
	return r != "" and awake(f) and not LightMemory.seen(f.run.flags, r) and f.run.is_boss_defeated(StoryRegions.BOSS[r])

# ---------------------------------------------------------------- 使う（G）

static func use(f) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching() or not f.player.controllable or f.in_title or f.modal_open() or not awake(f):
		return false
	if not f.light.ready():
		return false
	f.light.spend()
	var mv: PlayerMover = f.player.mover
	f.shockwave(mv.pos, mv.height, 26.0, GOLD)
	Sfx.play("seal", mv.pos)
	var lamp := lamp_here(f)
	if not lamp.is_empty():
		return FieldScenes.meet(f, lamp)
	var t := target(f)
	if t.is_empty():
		f.notice("胸の 灯りは、しずかに 燃えている", 1.6)
		return true
	f.notice(t["text"], 2.4)
	_send(f, t["pos"])
	return true

## 灯りが教える先：まだ見ていないランプ、ぜんぶ見ていれば まだ拾っていない記憶のかけら。
## {"goal": エリアの id, "pos": このエリアの中で向かう点, "text": 言葉}。なければ空。
static func target(f) -> Dictionary:
	var goals := LightMemory.unseen_areas(f.run.flags)
	var what := "ランプ"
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
		if what == "ランプ" and LightMemory.region_of(p["person"]["id"]) != "":
			return {"goal": goal, "pos": HeightMap.cell_center(p["cell"]), "text": "灯りが つよく ゆれた\n（ランプは、この近くに ある）"}
	if f.phantom != null and what != "ランプ":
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
		if r == "" or not is_instance_valid(p.get("lamp")):
			continue
		var s: StackSprite = p["lamp"]
		var h: float = s.base_height * StackSprite.LEVEL_PX + 8.0
		if LightMemory.seen(f.run.flags, r):
			list.append([s.world_pos, h, 46.0 * flick, 0.9, 0.7])
		elif can_read(f, p["person"]["id"]):  # 胸の灯りに こたえて、かすかに光る
			var pulse := 0.5 + 0.5 * sin(f._arrow_blink * 2.4)
			list.append([s.world_pos, h, 20.0 + 10.0 * pulse, 0.4 + 0.3 * pulse, 0.6 + 0.6 * pulse])

## エリアを替えたとき・倒れたときに片付ける。
static func reset(f) -> void:
	_clear(f)

static func _clear(f) -> void:
	for m in f._light_nodes:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	f._light_nodes.clear()
