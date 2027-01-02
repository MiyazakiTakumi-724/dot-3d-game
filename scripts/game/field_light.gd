class_name FieldLight
extends RefCounted
## 記憶の残り火（LightMemory）を、遊んでいる流れに入れる。Field から状態 f を渡して動かす。
## ・たき火のそばで使うと、記憶の断片を見る（StoryRecall）。
## ・目覚めたあと：四つの地方の、ぬしの間の手前に残る記憶の断片（Story.PEOPLE の clue_*）に光が見える。
##   そばで使うと、その場所の記憶（場面 mt_memory など）。離れて使うと、光の粒が行き先へ飛び、まわりの人の記憶の残り火も見える。

const GOLD := Color(1.0, 0.86, 0.45)
const MOTES := 12
const FLY := 1.5  ## 粒が飛ぶ秒
const REACH := 92.0  ## 粒が飛んでいく遠さ（px）
const THING := "記憶の断片"
const THING_H := 13.0  ## 記憶の断片の上の、光の高さ（px）
const HEART_RANGE := 96.0  ## 記憶の残り火が見える人までの遠さ（px）
const HEART_SEC := 5.0  ## 記憶の残り火が見えている秒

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
			f.notice("記憶の残り火が、かすかに揺れた\n（たき火のそばで、記憶の断片が見える）", 2.4)
		return true
	var thing := thing_here(f)
	if not thing.is_empty():
		return FieldScenes.meet(f, thing)
	if recall_here(f):  # たき火のそばなら、まだ見ていない昔の日を先に見る。ぜんぶ見ていれば、次の行き先を教える
		FieldScenes.play_recall(f)
		return true
	show_hearts(f)
	var t := target(f)
	if t.is_empty():
		f.notice("記憶の残り火は、静かに鎮まっている", 1.6)
		return true
	f.notice(t["text"], 2.4)
	_send(f, t["pos"])
	return true

## たき火のそばで、まだ見ていない昔の日を見られるか（画面に出す）。
static func recall_here(f) -> bool:
	return f.near_campfire() and StoryRecall.fresh(f.run.flags, Story.region_count(f.run))

## 灯りが教える先（2027-01-02 物語の順に並べた）：まだ見ていない記憶の断片 → 忘却の番人 → 塔の門の前のミナ → 記憶のかけら → 塔の最上階。
## {"goal": エリアの id, "pos": このエリアの中で向かう点, "text": 言葉}。なければ空。
static func target(f) -> Dictionary:
	for step_ in _steps(f):
		var t := _way_to(f, step_[0], step_[1], step_[2])
		if not t.is_empty():
			return t
	return {}

## これから行く所を、先に行く順に [エリアの一覧, 呼び名, そのエリアの中で向かう点（なければ Vector2.INF）を返す Callable] で返す。
static func _steps(f) -> Array:
	var run: RunState = f.run
	var out := []
	if not LightMemory.all_seen(run.flags):
		out.append([LightMemory.unseen_areas(run.flags), THING, func() -> Vector2: return _person_pos(f, func(id): return LightMemory.region_of(id) != "")])
	if not run.is_boss_defeated(Story.GUARDIAN):
		if run.inventory.count(Story.KEEPSAKE) == 0:
			out.append([[Story.KEEPSAKE_AREA], "古砦の霧を払う紋章", func() -> Vector2: return _pickup_pos(f, Story.KEEPSAKE)])
		else:
			out.append([[FieldAfter.boss_areas(f.world)[Story.GUARDIAN]], "忘却の番人", func() -> Vector2: return _boss_pos(f)])
	elif not run.tower_resolved():
		out.append([["town"], "塔の門の前のミナ", func() -> Vector2: return _person_pos(f, func(id): return id == "mina_gate")])
	var frags := Story.PHANTOM_REWARDS.keys().filter(func(id): return Story.PHANTOM_REWARDS[id].begins_with("frag") and not run.flags.get("phantom:" + id, false))
	out.append([frags, "記憶のかけら", func() -> Vector2: return HeightMap.cell_center(f.phantom.start) if f.phantom != null else Vector2.INF])
	if not run.cleared:
		out.append([[FieldAfter.boss_areas(f.world)[Story.BRIGHT]], "塔の最上階の目", func() -> Vector2: return _boss_pos(f)])
	return out

static func _way_to(f, goals: Array, what: String, here: Callable) -> Dictionary:
	var way := LightMemory.route(f.world, f.area.id, goals, func(e: ExitDef): return e.door_id == "" or f.run.is_door_open(e.door_id) or f.run.can_open_door(e.door_id))
	if way.is_empty():
		return {}
	var goal: String = way["goal"]
	var ex: ExitDef = way["exit"]
	if ex != null:
		var cells: Array = ex.cells(f.map.size)
		return {"goal": goal, "pos": HeightMap.cell_center(cells[cells.size() / 2]), "text": "記憶の残り火が『%s』のほうへ流れた\n（%s）" % [f.world.area(goal).title, what]}
	var pos: Vector2 = here.call()
	if pos == Vector2.INF:
		return {}
	return {"goal": goal, "pos": pos, "text": "記憶の残り火が強く揺れた\n（この近くだ：%s）" % what}

static func _person_pos(f, is_it: Callable) -> Vector2:
	for p in f._people:
		if is_it.call(p["person"]["id"]):
			return HeightMap.cell_center(p["cell"])
	return Vector2.INF

static func _boss_pos(f) -> Vector2:
	for b in f.bosses:
		if is_instance_valid(b) and b.walker.alive:
			return b.walker.pos
	return Vector2.INF

static func _pickup_pos(f, item: String) -> Vector2:
	for p in f.area.pickups:
		if p[1] == item:
			return HeightMap.cell_center(p[0])
	return Vector2.INF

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
