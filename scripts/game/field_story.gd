class_name FieldStory
extends RefCounted
## フィールド上の会話・村人・看板配置・幻の橋（Field から状態 f を渡して動かす）。

const WANDER_RADIUS := 4
const CHEST_REACH := 20.0
const FOG_FADE := 1.6  ## 霧が晴れる秒

## 門の霧を、ゆっくり うずまかせる（_close_gate から。i は何番目か）。
static func drift_fog(s: StackSprite, i: int) -> void:
	s.modulate.a = 0.8
	s.always_redraw = true
	s.shadow_radius = 0.0
	var from := i * 1.7
	s.turn = from
	s.create_tween().set_loops().tween_property(s, "turn", from + (TAU if i % 2 == 0 else -TAU), 16.0).from(from)

## 門の霧（_close_gate の絵）を、うすくして消す。
static func clear_fog(nodes: Array) -> void:
	for s in nodes:
		if is_instance_valid(s):
			var t: Tween = s.create_tween()
			t.tween_property(s, "modulate:a", 0.0, FOG_FADE)
			t.tween_callback(s.queue_free)

static func open_dialogue(f, name_: String, pages: Array, full := false) -> void:
	if pages.is_empty() or f.dialogue == null:
		return
	if f.menu != null and f.menu.is_open():
		f.close_inventory()
	if f.shop_menu != null:
		f.shop_menu.close()
	if f.travel_menu != null:
		f.travel_menu.close()
	f.bow.cancel()
	f.dialogue.open(name_, pages, full)
	f.camera.locked = true
	f.player.controllable = false
	freeze_actors(f, true)

static func on_dialogue_done(f) -> void:
	f._talker = null
	var then: String = f._after_dialogue
	f._after_dialogue = ""
	match then:
		"bad_end":
			after_bad_end(f)
		"give_hook":
			give_hook(f)
	if FieldRequests.after(f, then):
		return
	release(f)

## 話し終わって、世界とプレイヤーを動かす。
static func release(f) -> void:
	freeze_actors(f, false)
	if not f.is_switching() and not f.in_title and f._hook_pull.is_empty() and f.area_state.result == AreaState.Result.PLAYING:
		f.player.controllable = true

static func give_hook(f) -> void:
	if f.run.inventory.count(Hook.ID) == 0:
		f.run.inventory.add(Hook.ID, 1)
		Sfx.play("chest")
		f.notice("鉤縄を手に入れた！（%s で投げる）" % f._k("hook"), 2.5, Notices.Kind.BAND)
		f.autosave()

## 選択肢の結果を振り分ける（旧・最終選択肢は撤廃済み）。
static func on_dialogue_chose(f, i: int) -> void:
	if f._cycle_asked:
		FieldAfter.cycle_chosen(f, i)
		release(f)
		return
	if f._trial_ask != "":
		FieldTrial.chosen(f, i)
		release(f)
		return
	if f._offered != "":
		FieldRequests.chose(f, i)
		release(f)
		return
	release(f)

## 悪い終わりのあと：ブライトは倒れていないことにして、最後に休んだたき火から やり直す。
static func after_bad_end(f) -> void:
	f.run.flags[Story.BAD_END_FLAG] = true
	f.run.undo_boss(Story.BRIGHT)
	StoryPending.clear(f.run.flags)
	f._bad_end_notice = true
	f.autosave()
	f._start_switch({"area": f.run.checkpoint_area, "cell": f.run.respawn_cell()})

## 話している間は、敵とボスを止める（地形はカメラに合わせて描きつづける）。
static func freeze_actors(f, on: bool) -> void:
	for e in f.enemies + f.bosses:
		if is_instance_valid(e):
			e.set_process(not on)
	for b in f.bosses:
		if is_instance_valid(b):
			for d in b.decoys:
				if is_instance_valid(d):
					d.set_process(not on)

static func step_story_queue(f, delta: float) -> void:
	if FieldScenes.playing(f) or (f.dialogue != null and f.dialogue.is_open()) or f.is_switching():
		return
	if f._story_queue.is_empty():
		FieldScenes.settle_pending(f)
		return
	f._story_queue[0][0] -= delta
	if f._story_queue[0][0] > 0.0 or f.area_state.result != AreaState.Result.PLAYING:
		return
	var q = f._story_queue.pop_front()
	if String(q[1]).begins_with("@"):  # イベントシーン（2026-12-22）
		FieldScenes.start_queued(f, String(q[1]).trim_prefix("@"), q[2])
		return
	open_dialogue(f, q[1], q[2], q[3])
	f._after_dialogue = q[4] if q.size() > 4 else ""

## そばにいる人・看板・墓（となり8マス）。なければ空。
static func person_here(f) -> Dictionary:
	if f.area_state.result != AreaState.Result.PLAYING:
		return {}
	var c: Vector2i = f.player.mover.cell()
	for p in f._people:
		var pc: Vector2i = p["cell"]
		if absi(c.x - pc.x) <= 1 and absi(c.y - pc.y) <= 1:
			return p
	return {}

## そばの人と話す・看板を読む（F）。いなければ false。
static func try_talk(f) -> bool:
	if f.is_switching() or (f.dialogue != null and f.dialogue.is_open()):
		return false
	var p := person_here(f)
	if p.is_empty():
		return false
	if FieldScenes.meet(f, p):
		return true
	var who: Dictionary = p["person"]
	var fl := Story.flags(f.run)
	var id: String = who["id"]
	var heard = f.run.flags.get(Story.heard_flag(id))
	var n := int(f.run.flags.get(Story.chat_flag(id), 0))
	var pages := Story.next_words(who, fl, heard, n)
	if pages.is_empty():
		return false
	var need_hook: bool = id.begins_with("sena") and f.run.inventory.count(Hook.ID) == 0
	var key := Story.talk_key(who, fl)
	# 新しいストーリーの話が先。聞いたあとなら、頼みごと（2026-12-24）
	if not need_hook and (heard != null and String(heard) == key or not Requests.errand_to(f.run, id).is_empty()) and FieldRequests.talk(f, p):
		return true
	if need_hook:
		if heard != null and String(heard) == key:
			pages = Story.HOOK_GIFT_PAGES.duplicate()
		else:
			pages = pages.duplicate()
			if pages.back() != Story.HOOK_GIFT_PAGES[0]:
				pages.append(Story.HOOK_GIFT_PAGES[0])
	if who.has("chat") and not (need_hook and heard != null and String(heard) == key):  # 話した中身を覚える（次に話しかけると、世間話の続き）
		if heard == null or String(heard) != key:
			f.run.flags[Story.heard_flag(id)] = key
		else:
			f.run.flags[Story.chat_flag(id)] = n + 1
	face_hero(f, p)
	open_dialogue(f, who["name"], pages)
	if need_hook:
		f._after_dialogue = "give_hook"
	return true

## 話しかけた人が立ち止まって、こちらを向く。
static func face_hero(f, p: Dictionary) -> void:
	var who: Dictionary = p["person"]
	if p.has("walker"):
		(p["walker"] as Wanderer).hold(Wanderer.TALK_PAUSE)  # 話したあとは少し立ち止まる
	if p["node"] != null and is_instance_valid(p["node"]) and not Story.is_object(who["look"]):
		var d: Vector2 = f.player.mover.pos - p["node"].world_pos
		p["node"].turn = d.angle() - PI / 2
		p["node"].queue_redraw()
	f._talker = p["node"] if not Story.is_object(who["look"]) else null

## 人・看板・墓の模型。
static func person_model(look: String) -> VoxelModel:
	match look:
		"sign":
			return Props.signboard()
		"grave":
			return Props.grave()
	return StoryProps.model(look) if StoryProps.has(look) else Props.villager(look)

## エリアの人・看板・墓を置く（Story.PEOPLE と、仕掛けのヒントの看板）。
static func place_story(f, info: Dictionary) -> void:
	if Shrine.is_shrine(f.area.id):
		FieldShrine.place(f)
		return
	if Trial.is_trial(f.area.id):
		FieldTrial.place(f)
		return
	var fl := Story.flags(f.run)
	var people: Array = Story.people(f.area.id).filter(func(p): return Story.present(p, fl))
	var kinds := {}
	for g in f.area.gimmicks:
		if f.run.is_gimmick_open(g.id) or kinds.has(g.kind) or g.cells.is_empty():
			continue
		var owner: String = f.run.flags.get(hint_flag(g.kind), "")
		if owner != "" and owner != f.area.id:
			continue
		kinds[g.kind] = true
		people.append({"id": "hint_%d" % g.kind, "name": "看板", "look": "sign", "anchor": "gimmick", "at": g.cells[0],
			"hint_kind": g.kind, "talk": [["", [Story.gimmick_hint(g.kind)]]]})
	if people.is_empty():
		return
	var reach := reachable_cells(f, info)
	var used := {}
	var avoid := story_avoid(f, info)
	for p in people:
		var anchor := story_anchor(f, p, info)
		var c: Vector2i = anchor if p.has("cell") or p.get("anchor", "") == "boss" else story_cell(f, anchor, reach, used, avoid)
		if c.x < 0:
			continue
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				used[c + Vector2i(dx, dy)] = true
		f.map.set_blocker(c, HeightMap.Blocker.NPC)
		if p.has("hint_kind"):
			f.run.flags[hint_flag(p["hint_kind"])] = f.area.id
		var node: StackSprite = f._marker(c, person_model(p["look"]), 1)
		if p["look"] == "spirit":
			node.modulate.a = 0.7
		var to_anchor := HeightMap.cell_center(anchor) - HeightMap.cell_center(c)
		if p["look"] != "sign" and to_anchor.length() > 1.0:
			node.turn = to_anchor.angle() - PI / 2
		var entry := {"cell": c, "person": p, "node": node}
		if ActorModels.has_person(p["look"]):
			entry["folk"] = FolkAnim.new(p["look"], hash(p["id"]))
		if walks(p["look"]) and not p.get("stay", false):
			entry["walker"] = Wanderer.make(c, wander_cells(f, c, reach, avoid), hash([f.area.id, p["id"]]))
		f._people.append(entry)

## 進み具合が変わって いなくなった物（拾って持っていった物など）を、その場で片付ける（2027-01-02）。歩く人には使わない。
static func take_away(f, id: String) -> void:
	for p in f._people:
		if p["person"]["id"] == id:
			f.map.set_blocker(p["cell"], HeightMap.Blocker.NONE)
			p["node"].queue_free()
			f._people.erase(p)
			return

static func hint_flag(kind: Gimmick.Kind) -> String:
	return "hint_sign:" + String(Gimmick.Kind.keys()[kind])  # 番号だと、種類を入れかえたときに前のセーブとずれる

static func walks(look: String) -> bool:
	return not Story.is_object(look) and look != "spirit"

static func wander_cells(f, home: Vector2i, reach: Dictionary, avoid: Dictionary) -> Dictionary:
	var out := {home: true}
	var h: int = f.map.get_height(home)
	for dy in range(-WANDER_RADIUS, WANDER_RADIUS + 1):
		for dx in range(-WANDER_RADIUS, WANDER_RADIUS + 1):
			var c := home + Vector2i(dx, dy)
			if avoid.has(c) or not reach.has(c):
				continue
			var flat := true
			for ny in range(-1, 2):
				for nx in range(-1, 2):
					var n: Vector2i = c + Vector2i(nx, ny)
					if not reach.has(n) or f.map.get_height(n) != h or f.map.is_water(n):
						flat = false
			if flat:
				out[c] = true
	return out

static func step_people(f, delta: float) -> void:
	for k in f._keepers:  # 店の人 [絵, FolkAnim]
		if is_instance_valid(k[0]):
			k[0].set_model(k[1].step(delta))
	for p in f._people:
		var w: Wanderer = p.get("walker")
		if w == null:
			if p.has("folk") and is_instance_valid(p["node"]):
				p["node"].set_model(p["folk"].step(delta))
			continue
		var before := w.occupied()
		var was_moving := w.moving
		w.update(delta, func(c: Vector2i): return person_can_step(f, c, w))
		var after := w.occupied()
		for c in before:
			if not after.has(c) and f.map.get_blocker(c) == HeightMap.Blocker.NPC:
				f.map.set_blocker(c, HeightMap.Blocker.NONE)
		for c in after:
			f.map.set_blocker(c, HeightMap.Blocker.NPC)
		p["cell"] = HeightMap.world_to_cell(w.pos)
		var node: StackSprite = p["node"]
		if node == null or not is_instance_valid(node):
			continue
		node.world_pos = w.pos
		node.set_model(p["folk"].step(delta, w.moving, w._walked))
		if w.moving and (not was_moving or w.cell != w.from_cell):
			var t := w.facing.angle() - PI / 2
			if node.turn != t:
				node.turn = t
				node.queue_redraw()

## 話している人が、ページごとに軽くはねる（2026-12-22）。
static func bounce(f, node: StackSprite) -> void:
	if not is_instance_valid(node):
		return
	var tw: Tween = f.create_tween()
	tw.tween_property(node, "lift_px", 3.0, 0.08)
	tw.tween_property(node, "lift_px", 0.0, 0.1)

static func person_can_step(f, c: Vector2i, w: Wanderer) -> bool:
	if f.map.is_wall(c):
		return false
	var center := HeightMap.cell_center(c)
	if f.player.mover.cell() == c or f.player.mover.pos.distance_to(center) < 16.0:
		return false
	if f.ball.rules_ball.state != IronBall.State.HELD and f.ball.rules_ball.cell() == c:
		return false
	for e in f.enemies:
		if is_instance_valid(e) and e.walker.alive and e.walker.pos.distance_to(center) < 16.0:
			return false
	var mine := w.occupied()
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n: Vector2i = c + Vector2i(dx, dy)
			if not mine.has(n) and f.map.get_blocker(n) == HeightMap.Blocker.NPC:
				return false
	return true

static func story_anchor(f, p: Dictionary, info: Dictionary) -> Vector2i:
	if p.has("cell"):  # 決まったマス（お墓など。2026-12-27）
		return p["cell"]
	var a: String = p.get("anchor", "center")
	var center: Vector2i = f.map.size / 2
	if a == "bonfire":
		return info.get("checkpoint", center)
	if a == "home" and HomeArea.TOWNS.has(f.area.id):  # 主人公の家の前（たき火のそばは、移動の F とぶつかる）
		return HomeArea.TOWNS[f.area.id]["step"]
	if a == "boss" and not f.area.bosses.is_empty():
		return f.area.bosses[0][0]
	if a == "gimmick":
		return p.get("at", center)
	if a.begins_with("shop:"):
		for m in f.area.merchants:
			if m[1] == a.substr(5):
				return m[0]
	if a.begins_with("exit:"):
		for ex in f.area.exits:
			if ex.target == a.substr(5):
				var mid := Trails.exit_middle(f.map, ex)
				if mid.x >= 0:
					return mid
	return center

static func story_avoid(f, info: Dictionary) -> Dictionary:
	var out: Dictionary = f.area.entry_safe_cells()
	var spots: Array = []
	for p in f.area.pickups:
		spots.append(p[0])
	for e in f.area.enemies:
		spots.append(e[0])
	for g in f.area.gimmicks:
		spots.append_array(g.cells)
		spots.append_array(g.trigger)
		spots.append_array(g.guard)
		if g.kind in [Gimmick.Kind.TREE, Gimmick.Kind.LAUNCH]:  # 倒れる所・飛ぶ所には、人も看板も立たせない
			for i in range(1, 5):
				spots.append((g.cells[2] if g.kind == Gimmick.Kind.LAUNCH else g.trigger[0]) + g.dir * i)
	if info.has("checkpoint"):
		spots.append(info["checkpoint"])
	for c in spots:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				out[c + Vector2i(dx, dy)] = true
	var dungeon := Shrine.at_area(f.area.id)
	if not dungeon.is_empty():
		for dy in range(-1, 3):
			for dx in range(-1, 2):
				out[dungeon["gate"] + Vector2i(dx, dy)] = true
	if f.area.id == Trial.GATE_AREA:
		for dy in range(-1, 3):
			for dx in range(-1, 2):
				out[Trial.GATE + Vector2i(dx, dy)] = true
	for b in f.area.bosses:
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				out[b[0] + Vector2i(dx, dy)] = true
	if f.phantom != null:
		var keep: Array[Vector2i] = [f.phantom.start, f.phantom.goal, f.phantom.start - f.phantom.dir]
		keep.append_array(f.phantom.cells)
		keep.append_array(f.phantom.pillar)
		for c in keep:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					out[c + Vector2i(dx, dy)] = true
	return out

static func story_cell(f, anchor: Vector2i, reach: Dictionary, used: Dictionary, avoid: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for c in reach:
		if used.has(c) or avoid.has(c):
			continue
		var d := Vector2(c - anchor).length_squared()
		if d < 4.0 or d >= best_d:
			continue
		var h: int = f.map.get_height(c)
		var flat := true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n: Vector2i = c + Vector2i(dx, dy)
				if not reach.has(n) or f.map.get_height(n) != h or f.map.is_water(n):
					flat = false
		if flat:
			best = c
			best_d = d
	return best

static func reachable_cells(f, info: Dictionary) -> Dictionary:
	var seen := {}
	var todo: Array[Vector2i] = []
	for ex in f.area.exits:
		var c := Trails.exit_middle(f.map, ex)
		if c.x >= 0 and not seen.has(c):
			seen[c] = true
			todo.append(c)
	if info.has("checkpoint"):
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c: Vector2i = info["checkpoint"] + d
			if f._walkable(c) and not seen.has(c):
				seen[c] = true
				todo.append(c)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var h: int = f.map.get_height(c)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not f._walkable(n):
				continue
			var dh: int = f.map.get_height(n) - h
			if dh <= 1 and dh >= -3:
				seen[n] = true
				todo.append(n)
	return seen

static func plan_phantom(f, info: Dictionary) -> void:
	f.phantom = null
	if f.area.open_flat or not f.area.bosses.is_empty() or f.area.theme == "town":
		return
	var reach := reachable_cells(f, info)
	var avoid := story_avoid(f, info)
	for m in f.area.merchants:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				avoid[m[0] + Vector2i(dx, dy)] = true
	var b := PhantomBridge.find(f.map, reach, avoid, hash(f.area.id))
	if b == null:
		b = PhantomBridge.plan(f.map, reach, avoid, hash(f.area.id))
		if b != null:
			b.raise(f.map)
	f.phantom = b

static func place_phantom(f) -> void:
	f._phantom_slabs.clear()
	f._phantom_rune = null
	f._rune_shimmer = null
	f._phantom_goal_rune = null
	f._goal_shimmer = null
	f._phantom_chest = null
	f._phantom_chest_cell = Vector2i(-1, -1)
	if f.phantom == null:
		return
	f.phantom.view_scale = Charms.EYE_VIEW if Charms.has(f.run.inventory, Charms.EYE) else 1.0
	f._phantom_slabs = make_slabs(f, f.phantom)
	f._phantom_rune = f._marker(f.phantom.start, Props.eye_rune(), 1, false)
	f._phantom_rune.lift_px = 0.5
	f._phantom_rune.turn = Vector2(f.phantom.dir).angle() - PI / 2
	f._rune_shimmer = RuneShimmer.new()
	f._rune_shimmer.setup(f.camera, f._phantom_rune)
	f._phantom_rune.get_parent().add_child(f._rune_shimmer)
	f._phantom_goal_rune = f._marker(f.phantom.goal, Props.eye_rune(), 1, false)
	f._phantom_goal_rune.lift_px = 0.5
	f._phantom_goal_rune.turn = Vector2(-f.phantom.dir).angle() - PI / 2
	f._goal_shimmer = RuneShimmer.new()
	f._goal_shimmer.setup(f.camera, f._phantom_goal_rune)
	f._phantom_goal_rune.get_parent().add_child(f._goal_shimmer)
	var room: Array = f.phantom.pillar if not f.phantom.pillar.is_empty() else PhantomBridge.region(f.map, f.phantom.goal, {})
	var far: Vector2i = f.phantom.goal
	for c in room:
		if f.map.get_height(c) == f.phantom.height and Vector2(c - f.phantom.start).length() > Vector2(far - f.phantom.start).length():
			far = c
	f._phantom_chest_cell = far
	f._phantom_chest = f._marker(far, Props.chest_open() if f.phantom_opened() else Props.chest(), 1)
	step_phantom(f, 0.0)

## 橋の板を並べる（祠の橋でも使う）。板は床なので、地面の柱と同じように、自分のマスの奥行きだけで並べる。
## 体と同じ決まり（StackSprite.sort_depth_of）で並べると、となりの板まで「体がのびている」ことになって
## 1マス手前へ出て、上に立つ主人公をかくす（2026-12-29 のユーザーの指摘）。sort_map を外すと、自分のマスだけになる。
static func make_slabs(f, b: PhantomBridge) -> Array:
	var out := []
	for c in b.cells:
		var s: StackSprite = f._marker(c, Props.phantom_slab(), 0, false)
		s.sort_map = null
		s.base_height = b.height
		s.lift_px = -float(Props.SLAB_Z) * StackSprite.LEVEL_PX / 8.0
		s.force_hidden = true
		out.append(s)
	return out

static func step_phantom(f, delta: float) -> void:
	if f.phantom == null:
		return
	var mv: PlayerMover = f.player.mover
	var changed: bool = f.phantom.update(f.map, f.camera.angle, mv.cell(), delta, mv.height)
	var a: float = show_slabs(f._phantom_slabs, f.phantom, f.camera.angle, mv.height)
	if is_instance_valid(f._phantom_rune):
		f._phantom_rune.modulate = Color(1, 1, 1, 0.85 + 0.15 * a)
	if is_instance_valid(f._phantom_goal_rune):
		f._phantom_goal_rune.modulate = Color(1, 1, 1, 0.75 + 0.25 * a)
	if is_instance_valid(f._rune_shimmer):
		f._rune_shimmer.visible = not f.phantom_opened()
	if is_instance_valid(f._goal_shimmer):
		f._goal_shimmer.visible = not f.phantom_opened()
	if not changed:
		return
	if f.phantom.solid:
		Sfx.play("seal", HeightMap.cell_center(f.phantom.start), -6.0)
		return
	drop_from_bridge(f, f.phantom)

## 橋の板を、カメラの向きに合わせた濃さで見せる（祠の橋でも使う）。濃さを返す。
## hero_height は主人公の高さ。橋の下の地面にいるときは、頭の上の板なので、木と同じように体より後に描く。
static func show_slabs(slabs: Array, b: PhantomBridge, angle: float, hero_height := 99) -> float:
	var a := b.alpha(angle)
	var bias := 0 if b.level_with(hero_height) else Terrain.DECO_BIAS
	for s in slabs:
		if is_instance_valid(s):
			s.draw_bias = bias
			s.force_hidden = a <= 0.01
			s.modulate = Color(1, 1, 1, a * (0.9 if b.solid else 0.6))
	return a

## 橋が消えた：上にいた主人公・鉄球・敵を、下の地面へ落とす（祠の橋でも使う）。
static func drop_from_bridge(f, b: PhantomBridge) -> void:
	var mv: PlayerMover = f.player.mover
	var c: Vector2i = mv.cell()
	if b.has(c) and mv.height > f.map.get_height(c):
		var drop_h := maxi(0, f.map.get_height(c))
		var levels := maxi(0, mv.height - drop_h)
		mv.height = drop_h
		mv.last_drop = levels
		mv.since_drop = 0.0
		f.player.anim.play_land()
		Sfx.play("fall", mv.pos, -4.0)
	if f.ball != null and f.ball.rules_ball != null and f.ball.rules_ball.state != IronBall.State.HELD:
		var bc: Vector2i = f.ball.rules_ball.cell()
		if b.has(bc):
			f.ball.rules_ball.height = f.map.get_height(bc)
			if f.ball.rules_ball.state == IronBall.State.ON_GROUND:
				Sfx.play("ball_land", f.ball.rules_ball.pos, -4.0, 0.04)
	for e in f.targets():
		if is_instance_valid(e) and b.has(e.walker.cell()) and not e.walker.flying:
			e.walker.height = f.map.get_height(e.walker.cell())

static func phantom_chest_here(f) -> bool:
	if f._phantom_chest_cell.x < 0 or f.phantom_opened():
		return false
	return f.map.get_height(f._phantom_chest_cell) == f.player.mover.height \
			and f.player.mover.pos.distance_to(HeightMap.cell_center(f._phantom_chest_cell)) <= CHEST_REACH

static func on_eye_rune(f) -> bool:
	return f.phantom != null and f.player.mover.height == f.phantom.height \
			and f.player.mover.pos.distance_to(HeightMap.cell_center(f.phantom.start)) <= 20.0

static func open_phantom_chest(f) -> bool:
	if not phantom_chest_here(f):
		return false
	f.run.flags["phantom:" + f.area.id] = true
	if is_instance_valid(f._phantom_chest):
		f._phantom_chest.set_model(Props.chest_open())
		f.effect_at(Props.rain_ring(10.0), f._phantom_chest.world_pos, f._phantom_chest.base_height, 0.3)
	Sfx.play("chest")
	f.player.anim.play_pickup()
	var reward := Story.phantom_reward(f.area.id)
	# 2周目からは、もう持っている物の代わりに、かけらはお金・装飾品は技能の書（2026-12-24）
	if reward.begins_with("frag") and Story.next_fragment(f.run.flags) == 0:
		reward = ""
	elif Charms.is_charm(reward) and Charms.has(f.run.inventory, reward):
		reward = RunState.SPARE_CHARM
	if reward.begins_with("frag"):
		var n := Story.next_fragment(f.run.flags)
		if n > 0:
			f.run.flags[Story.fragment_flag(n)] = true
			var got := Story.fragment_count(f.run.flags)
			FieldScenes.fragment(f, n, got)
	elif reward != "":
		f.run.inventory.add(reward, 1)
		f.apply_stats()
		if f.phantom != null:
			f.phantom.view_scale = Charms.EYE_VIEW if Charms.has(f.run.inventory, Charms.EYE) else 1.0
		f.notice("%sを手に入れた！\n%s" % [ItemCatalog.name_of(reward), ItemCatalog.describe(reward)], 4.0, Notices.Kind.BAND)
		Sfx.play("item")
	else:
		f.run.inventory.money += Story.PHANTOM_MONEY
		f.notice_got(ItemCatalog.MONEY, Story.PHANTOM_MONEY)
	f.autosave()
	return true
