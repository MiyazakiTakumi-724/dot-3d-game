class_name FieldScenes
extends RefCounted
## イベントシーン（Cutscene）を、遊んでいる流れに入れる（2026-12-22）。Field から状態 f を渡して動かす。

const NEAR := 1

static func playing(f) -> bool:
	return f.cutscene != null and f.cutscene.is_playing()

## 場面を始める。終わったら（とばしても）done を呼び、操作を戻す。
static func play(f, id: String, ctx := {}, done := Callable()) -> void:
	for m in [f.menu, f.shop_menu, f.travel_menu]:
		if m != null and m.is_open():
			m.close()
	if f.map_view != null and f.map_view.visible:
		f.toggle_map()
	f.bow.cancel()
	f._cancel_hook()
	f.player.controllable = false
	f.camera.locked = true
	f._title_time = 0.0
	FieldStory.freeze_actors(f, true)
	if not ctx.has("points"):
		ctx["points"] = points(f)
	f.cutscene.play(id, StoryScenes.build(id, ctx), func():
		if done.is_valid():
			done.call()
		if not f.cutscene.is_playing() and not f.dialogue.is_open():  # 選ぶ画面を出したら、選ぶまで止めておく
			resume(f))

static func resume(f) -> void:
	FieldStory.freeze_actors(f, false)
	f.camera.locked = false
	if not f.is_switching() and not f.in_title and f.area_state.result == AreaState.Result.PLAYING:
		f.player.controllable = true

## その場の場面で使う場所の名前 → マス。
static func points(f) -> Dictionary:
	var out := {}
	var here: Vector2i = f.player.mover.cell()
	for b in f.bosses:
		if is_instance_valid(b):
			out["boss"] = b.walker.cell()
	if not out.has("boss") and f._last_boss_cell.x >= 0:
		out["boss"] = f._last_boss_cell
	var helmet := person(f, "helmet")
	if not out.has("boss") and not helmet.is_empty():
		out["boss"] = helmet["cell"]
	if out.has("boss"):
		out["step_in"] = ahead(f, here, out["boss"], 3)
		out.merge(around(f, out["boss"]))
		out["level"] = f.map.get_height(out["boss"])
	out["angle"] = f.camera.angle
	out["beside"] = beside(f, here)
	for ex in f.area.exits:
		var cells: Array = ex.cells(f.map.size)
		if cells.is_empty():
			continue
		var mid: Vector2i = cells[cells.size() / 2]  # 見る向きに使うだけなので、門で閉じていてもよい
		if ex.target == "mv_5" or (ex.target == "town" and f.area.id == "tw_1"):
			out["exit"] = mid
		if ex.target == "tw_2":
			out["tower"] = mid
		if ex.target == "tw_1":
			out["gate"] = mid
	out.merge(fire_side(f))
	return out

## from から to へ向かって n マス進んだ、歩いて行けるマス。
static func ahead(f, from: Vector2i, to: Vector2i, n: int) -> Vector2i:
	var path := HeightPath.find(f.map, from, to, 1, 3)
	return path[mini(n, path.size()) - 1] if not path.is_empty() else from

## 向かいあう所：before 前・behind うら（どちらも2マス先）・side となり。平らにならぶ向きを、主人公に近い側からさがす（向きなおらなくてよいように。2026-12-27）。
static func around(f, c: Vector2i) -> Dictionary:
	var hero := Vector2(f.player.mover.cell() - c)
	var dirs := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]
	dirs.sort_custom(func(a, b): return Vector2(a).dot(hero) > Vector2(b).dot(hero))
	var flat := func(p: Vector2i) -> bool: return f._walkable(p) and f.map.get_height(p) == f.map.get_height(c)
	for d: Vector2i in dirs:
		if [d, d * 2, -d, -d * 2].all(func(q): return flat.call(c + q)):
			var out := {"before": c + d * 2, "behind": c - d * 2, "side": c}
			for s in [Vector2i(-d.y, d.x), Vector2i(d.y, -d.x)]:
				if flat.call(c + s):
					out["side"] = c + s
			return out
	return {"before": beside(f, c), "behind": beside(f, c), "side": c}

## たき火と、その両どなりの 立てるマス（向きあって座る所。2026-12-26 夜）。たき火がなければ空。
static func fire_side(f) -> Dictionary:
	var c: Vector2i = f._campfire_cell
	if c.x < 0:
		return {}
	for side in [[Vector2i(-1, 1), Vector2i(1, 1)], [Vector2i.LEFT, Vector2i.RIGHT], [Vector2i.UP, Vector2i.DOWN], [Vector2i(-1, -1), Vector2i(1, -1)]]:
		if side.all(func(d): return f._walkable(c + d) and f.map.get_height(c + d) == f.map.get_height(c)):
			return {"fire": c, "fire_a": c + side[0], "fire_b": c + side[1]}
	return {"fire": c, "fire_a": beside(f, c), "fire_b": beside(f, beside(f, c))}

## 主人公のとなりの、2マス離れた立てるマス（なければ1マス）。
static func beside(f, c: Vector2i) -> Vector2i:
	for r in [2, 1]:
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]:
			var n: Vector2i = c + d * r
			if f._walkable(n) and absi(f.map.get_height(n) - f.map.get_height(c)) <= 1:
				return n
	return c

# ---------------------------------------------------------------- はじまり

## 新しく始めたとき：ベッドの目覚めと旅立ち → はじまりの町でセナから鉤縄を受け取る。
static func start_prologue(f) -> void:
	play(f, "prologue", {}, func(): play_wake(f))

static func play_wake(f) -> void:
	var sena := person(f, "sena")
	if sena.is_empty():
		return
	var pages := Story.lines(sena["person"], Story.flags(f.run)).duplicate()
	var gift: bool = f.run.inventory.count(Hook.ID) == 0
	if not gift and pages.back() == Story.HOOK_GIFT_PAGES[0]:
		pages.pop_back()
	play(f, "wake", {"pages": pages, "gift": gift}, func():
		f.run.flags[Story.heard_flag("sena")] = Story.talk_key(sena["person"], Story.flags(f.run))
		f.notice("たき火のそばで %s：記憶の残り火\n記憶の断片が見える" % KeyBinds.label("light"), 6.0)
		if gift:
			FieldStory.give_hook(f)
		f.autosave())

static func person(f, id: String) -> Dictionary:
	for p in f._people:
		if p["person"]["id"] == id:
			return p
	return {}

# ---------------------------------------------------------------- 着いたとき・近づいたとき

static func _can_start(f) -> bool:
	return f.scenes_on and not playing(f) and not f.in_title and not f.is_switching() and not f.modal_open() \
		and (f.dialogue == null or not f.dialogue.is_open()) and f.area_state.result == AreaState.Result.PLAYING and f._story_queue.is_empty()

## エリアに着いた（画面が明るくなった）とき。
static func on_arrive(f) -> void:
	if not _can_start(f):
		return
	var alive: bool = f.bosses.any(func(b): return is_instance_valid(b) and b.walker.alive)
	var id := StoryScenes.on_arrive(f.area.id, f.run.flags, alive)
	if id == "":
		return
	f.run.flags[StoryScenes.seen_flag(id)] = true
	play(f, id)

## 毎フレーム：待っている人に近づいたら、向こうから話しかけてくる（1つの話につき1回）。
static func step(f) -> void:
	if not _can_start(f) or not f.player.controllable:
		return
	if _spot(f):
		return
	var fl := Story.flags(f.run)
	for p in f._people:
		var id: String = p["person"]["id"]
		var waits := id == "mina" and (StoryMina.ask_due(id, f.run.flags, Story.region_count(f.run)) != "" or StoryMina.guilt_due(id, f.run.flags, bool(fl.get("midpoint", false)), bool(fl.get("resolved", false)), bool(fl.get("cleared", false))))  # ミナは相談・罪悪感イベントで呼びとめる
		if not waits and StoryScenes.meet_scene(id, Story.talk_key(p["person"], fl)) == "":
			continue
		if f.player.mover.pos.distance_to(HeightMap.cell_center(p["cell"])) <= StoryScenes.MEET_RANGE and meet(f, p):
			return
	# 記憶の違和感に気づく断片（recall:2）は、地方ボスを1体倒したあと、たき火に着いたら ひとりでに始まる
	if f.near_campfire() and StoryRecall.notice_due(f.run.flags, Story.region_count(f.run)):
		play_recall(f, StoryRecall.NOTICE)

## 村の跡で、その場所まで歩いたら始まる場面（2026-12-27）。始めたら true。
const KING_NEAR := Boss.WAKE_RANGE + 12.0  ## 王が動き出す少し前（px）

static func _spot(_f) -> bool:
	# 旧 VillagePlaces 参照を一時的に無効化（Task 5 で再接続）
	return false

## 人との場面を始める。もう見た話なら false。
static func meet(f, p: Dictionary) -> bool:
	var who: Dictionary = p["person"]
	var id: String = who["id"]
	if FieldLight.can_read(f, id):
		play_memory(f, LightMemory.region_of(id))
		return true
	var ask := StoryMina.ask_due(id, f.run.flags, Story.region_count(f.run))
	if ask != "":
		f.run.flags[StoryScenes.seen_flag(ask)] = true
		play(f, ask, {}, func(): f.autosave())
		return true
	var fl := Story.flags(f.run)
	var key := Story.talk_key(who, fl)
	if StoryMina.guilt_due(id, f.run.flags, bool(fl.get("midpoint", false)), bool(fl.get("resolved", false)), bool(fl.get("cleared", false))):
		f.run.flags[StoryScenes.seen_flag("mina_guilt")] = true
		f.run.flags[Story.heard_flag(id)] = key
		play(f, "mina_guilt", {}, func(): f.autosave())
		return true
	var heard = f.run.flags.get(Story.heard_flag(id))
	var scene := StoryScenes.meet_scene(id, key)
	if scene == "" or (heard != null and String(heard) == key) or (scene == "mina_guilt" and (bool(fl.get("resolved", false)) or bool(fl.get("cleared", false)) or f.run.flags.get(StoryScenes.seen_flag(scene), false))):
		return false
	f.run.flags[Story.heard_flag(id)] = key
	var pages := Story.lines(who, fl)
	f.run.flags[StoryScenes.seen_flag(scene)] = true
	if scene == "mina_gate":
		f.run.flags[LightMemory.RESOLVE] = true
	play(f, scene, {"pages": pages}, func():
		if StoryMina.has(scene):
			after_mina(f, scene)
			return
		f.autosave())
	return true

## たき火のそばで、記憶の断片を1つ見る（StoryRecall。地方のぬしを倒すと増える）。
static func play_recall(f, which := 0) -> void:
	var n := which if which > 0 else StoryRecall.next(f.run.flags, Story.region_count(f.run))
	var id := "recall:%d" % n
	f.run.flags[StoryRecall.LAST] = n
	f.run.flags[StoryScenes.seen_flag(id)] = true
	play(f, id, {}, func(): f.autosave())

## ミナの場面は、続けて流す（StoryMina.NEXT）。塔の門の前で決意し、最上階の封印を開く。
static func after_mina(f, scene: String) -> void:
	if scene == "mina_gate":
		f.run.flags[LightMemory.RESOLVE] = true
	if not StoryMina.NEXT.has(scene):
		f.autosave()
		return
	var next: String = StoryMina.NEXT[scene]
	f.run.flags[StoryScenes.seen_flag(next)] = true
	play(f, next, {}, func(): after_mina(f, next))

## 大切なものの小さな灯りにふれて、その人の記憶を見る（2026-12-26 夜）。見たあと、その話の人に会いに行ける。
static func play_memory(f, region: String) -> void:
	var id := region + "_memory"
	f.run.flags[StoryScenes.seen_flag(id)] = true
	f.run.flags[LightMemory.memory_flag(region)] = true
	play(f, id, {}, func():
		FieldLight.place_things(f)
		var n := LightMemory.seen_count(f.run.flags)
		var text := "記憶の断片を見た（%d／%d）\nこのことを、%sに伝えよう" % [n, LightMemory.CLUES.size(), StoryRegions.TELL[region]]
		if LightMemory.all_seen(f.run.flags):
			text += "\n" + ("塔の門の前で、ミナが待っている" if f.run.is_boss_defeated(Story.GUARDIAN) else "残るは、霧の谷の忘却の古砦だ")
		f.notice(text, 6.0)
		f.autosave())

static func remove_person(f, id: String) -> void:
	var p := person(f, id)
	if p.is_empty():
		return
	f._people.erase(p)
	f.map.set_blocker(p["cell"], HeightMap.Blocker.NONE)
	p["node"].queue_free()

# ---------------------------------------------------------------- 順番待ち（_story_queue）から

## 読み直した・倒した直後にやられた・出口を出たときは、ボスを倒した場所へ戻ってから場面を始める（StoryPending）。
## すでにそのエリアにいれば、何もしない。
static func back_to_place(f, group: String) -> void:
	var at := StoryPending.place(f.world, group)
	if at.is_empty() or f.area.id == at["area"]:
		return
	f.enter_area(at["area"], at["cell"])
	f._last_boss_cell = at["cell"]
	f.player.mover.place(beside(f, at["cell"]))
	f.camera.follow(f.player.mover.pos, f.player.mover.height * StackSprite.LEVEL_PX, 1.0)

## つづきから：ボスを倒したあとの場面を流す前にやめていたら、倒した場所から流す。
static func resume_pending(f) -> void:
	var group := StoryPending.group(f.run.flags)
	if group == "":
		return
	if not f.run.is_boss_defeated(group):
		StoryPending.clear(f.run.flags)
		return
	back_to_place(f, group)
	queue_boss(f, group, Story.flags(f.run))

## 並べた場面を全部流し終えた。くり返さないように、印を消してセーブする。
static func settle_pending(f) -> void:
	if StoryPending.group(f.run.flags) == "" or f.in_title or f.area_state.result != AreaState.Result.PLAYING:
		return
	StoryPending.clear(f.run.flags)
	f.autosave()

## _story_queue の1つ（[残り秒, "@場面", ctx, full, after]）を始める。
static func start_queued(f, id: String, ctx: Dictionary) -> void:
	back_to_place(f, StoryPending.group(f.run.flags))
	match id:
		"bad_end":
			play(f, id, ctx, func():
				FieldStory.after_bad_end(f)
				f._switch_time = f.FADE_SECONDS)  # もう黒いので、すぐ移る
		"true_end":
			play(f, id, ctx, func():
				f.run.flags[Story.TRUE_END_FLAG] = true
				f.run.cleared = true
				var home_cell: Vector2i = f.run.bonfire_cell(Continent.START_AREA)
				if home_cell.x >= 0:
					f.run.set_checkpoint(Continent.START_AREA, home_cell)
				var dest: Vector2i = home_cell + Vector2i(0, 1) if home_cell.x >= 0 else Continent.START_CELL
				f.enter_area(Continent.START_AREA, dest)
				f.notice("クリアおめでとう！\nたき火から 周回・再戦・連戦が 楽しめる", 5.0))
		_:
			play(f, id, ctx)

## 塔の上のさいごの場面に わたすこと（StoryEnding の頭）。
static func ending_ctx(f) -> Dictionary:
	return {"again": bool(f.run.flags.get(Story.BAD_END_FLAG, false)),
		"got": Story.fragment_count(f.run.flags), "near": near_fragment(f)}

## やり直すたき火から いちばん近い、まだ拾っていないかけらのあるエリアの名前（なければ ""）。
static func near_fragment(f) -> String:
	var home: AreaDef = f.world.area(f.run.checkpoint_area)
	var best := ""
	var best_d := INF
	for id in Story.PHANTOM_REWARDS:
		var a: AreaDef = f.world.area(id)
		if a == null or not Story.PHANTOM_REWARDS[id].begins_with("frag") or f.run.flags.get("phantom:" + id, false):
			continue
		var d := 0.0 if home == null else Vector2(a.origin + a.size() / 2).distance_to(Vector2(home.origin + home.size() / 2))
		if d < best_d:
			best_d = d
			best = a.title
	return best

## ボスを倒したあとの場面を順番に入れる。
static func queue_boss(f, group: String, fl: Dictionary) -> void:
	_queue_boss(f, group, fl)
	if not f._story_queue.is_empty():
		StoryPending.put(f.run.flags, group)

static func _queue_boss(f, group: String, fl: Dictionary) -> void:
	if group == Story.BRIGHT:
		f._story_queue.append([3.0, "@" + ("true_end" if Story.true_route(fl) else "bad_end"), ending_ctx(f)])
		return
	if group == Story.DARK_KING:
		# 一撃撃破やカットシーンのスキップでも第2部が進行不能にならないよう、
		# 再生前に反転フラグと記憶の残り火を確定させる（Review Focus #1）。
		f.run.flags[Story.REVEAL_FLAG] = true
		f.run.flags[LightMemory.FLAG] = true
		f.run.flags[StoryScenes.seen_flag("king_reveal")] = true
		f._story_queue.append([2.0, "@king_reveal", {}])
	elif group == Story.GUARDIAN:
		f.run.flags[StoryScenes.seen_flag("valley_truth")] = true
		f._story_queue.append([2.0, "@valley_truth", {}])
	elif StoryRegions.after_id(group) != "":  # 塔の目の見た絵のあと、ブライトの声まで続けて流す
		f._story_queue.append([2.0, "@" + StoryRegions.after_id(group), {"pages": Story.boss_beat(group), "voice": Story.voice_number(group, f.run)}])
		return
	elif not Story.boss_beat(group).is_empty():
		f._story_queue.append([2.0, "@boss_beat", {"pages": Story.boss_beat(group), "dark": group in Story.STORY_BOSSES}])
	var voice := Story.voice_number(group, f.run)
	if voice > 0:
		f._story_queue.append([0.6, "@voice:%d" % voice, {}])
	if group == Story.DARK_KING:
		f._story_queue.append([0.4, "@king_alone", {}])
	if group == Story.DARK_KING and Story.DARK_FRAGS.keys().any(func(n): return f.run.flags.get(Story.fragment_flag(n), false)):
		f._story_queue.append([0.4, "", Story.DARK_OPENS, false])

## 戦いの途中（体力が半分）：ネタバレなしの短い抵抗演出（左手が右腕を抑えて震える）。
## 正体発覚フラグ（Story.REVEAL_FLAG）は絶対に立てない（発覚は撃破時のみ。Review Focus #4）。
static func king_struggle(f, then: Callable) -> void:
	f.notice(StoryKing.STRUGGLE_NOTICE, 2.4)
	if f.scenes_on and not playing(f):
		Sfx.play("growl")
		f.camera.shake(2.5)
	for b in f.bosses:
		if is_instance_valid(b) and b.group == Story.DARK_KING:
			b._tele = maxf(b._tele, 0.7)
			b._ready_t = maxf(b._ready_t, Boss.COVER_TIME + 0.01)
			b._show_pose(0.0)
	then.call()

## 記憶のかけらを拾った。
static func fragment(f, n: int, got: int) -> void:
	play(f, "frag:%d" % n, {"got": got, "known": Story.flags(f.run)["midpoint"]})
