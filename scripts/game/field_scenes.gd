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

## 新しく始めたとき：村が焼かれた夜 → はじまりの町で目がさめる（セナが鉤縄をくれる）。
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
		f.notice("たき火の そばで %s：おもかげ灯し\n胸の 灯りの中に、昔の 日が 見える" % KeyBinds.label("light"), 6.0)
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
		var waits := id == "mina" and StoryMina.ask_due(id, f.run.flags, Story.region_count(f.run)) != ""  # ミナは、相談に来たのが分かる
		if not waits and StoryScenes.meet_scene(id, Story.talk_key(p["person"], fl)) == "":
			continue
		if f.player.mover.pos.distance_to(HeightMap.cell_center(p["cell"])) <= StoryScenes.MEET_RANGE and meet(f, p):
			return
	# 灯りをもらう前の日も まざっていると気づく思い出は、だれもが見るように、たき火に着いたら ひとりでに始まる（2026-12-26 夜）
	if f.near_campfire() and StoryRecall.notice_due(f.run.flags, Story.region_count(f.run)):
		play_recall(f, StoryRecall.NOTICE)

## 村の跡で、その場所まで歩いたら始まる場面（2026-12-27）。始めたら true。
const KING_NEAR := Boss.WAKE_RANGE + 12.0  ## 王が動き出す少し前（px）

static func _spot(f) -> bool:
	if f.area.id != VillagePlaces.AREA:
		return false
	var king = null
	for b in f.bosses:
		if is_instance_valid(b) and b.walker.alive:
			king = b
	var near: bool = king != null and (king.active or king.walker.pos.distance_to(f.player.mover.pos) < KING_NEAR)
	var id := StoryScenes.on_spot(f.area.id, f.player.mover.cell() - VillagePlaces.OFFSET, f.run.flags, king != null, near)
	if id == "":
		return false
	f.run.flags[StoryScenes.seen_flag(id)] = true
	play(f, id)
	return true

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
	var heard = f.run.flags.get(Story.heard_flag(id))
	if StoryScenes.meet_scene(id, key) == "" or (heard != null and String(heard) == key):
		return false
	f.run.flags[Story.heard_flag(id)] = key
	var pages := Story.lines(who, fl)
	var scene := StoryScenes.meet_scene(id, key)
	f.run.flags[StoryScenes.seen_flag(scene)] = true
	play(f, scene, {"pages": pages}, func():
		if scene == "garde_late":  # かぶとは セナが持って帰った
			remove_person(f, id)
		if StoryMina.has(scene):
			after_mina(f, scene)
			return
		if scene == "lv_truth":  # 見たことを話すか、首をふるか
			f._lava_ask = true
			f.dialogue.open_choice(StoryRegions.LV_CHOICE, StoryRegions.LV_CHOICES, true)
		else:
			f.autosave())
	return true

## たき火のそばで、灯りの中の昔の日を1つ見る（StoryRecall。ぬしを倒すと増える）。
static func play_recall(f, which := 0) -> void:
	var n := which if which > 0 else StoryRecall.next(f.run.flags, Story.region_count(f.run))
	var id := "recall:%d" % n
	f.run.flags[StoryRecall.LAST] = n
	f.run.flags[StoryScenes.seen_flag(id)] = true
	play(f, id, {}, func(): f.autosave())

## ミナの場面は、続けて流す（StoryMina.NEXT）。たき火のそばで目覚め、塔の門の前で決める（2026-12-26 夜）。
static func after_mina(f, scene: String) -> void:
	match scene:
		"mina_song": f.run.flags[LightMemory.FLAG] = true
		"mina_gate": f.run.flags[LightMemory.RESOLVE] = true
	if not StoryMina.NEXT.has(scene):
		if scene == "mina_seek":
			f.run.flags[Story.heard_flag("mina")] = Story.talk_key(person(f, "mina").get("person", {"talk": []}), Story.flags(f.run))
			FieldLight.place_things(f)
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
		var text := "うらを 見た（%d／%d）\nこの ことを、%sに つたえよう" % [n, LightMemory.CLUES.size(), StoryRegions.TELL[region]]
		if LightMemory.all_seen(f.run.flags):
			text += "\n" + ("塔の 門の 前で、ミナが 待っている" if f.run.seal_broken() else "のこるは、霧の谷の 黒い王")
		f.notice(text, 6.0)
		f.autosave())

static func remove_person(f, id: String) -> void:
	var p := person(f, id)
	if p.is_empty():
		return
	f._people.erase(p)
	f.map.set_blocker(p["cell"], HeightMap.Blocker.NONE)
	p["node"].queue_free()

## 溶岩の旅人への答え（2026-12-26）。塔の上で、ブライトがこのことを言う。
static func lava_chosen(f, i: int) -> void:
	var id: String = StoryRegions.LV_CHOICE_IDS[clampi(i, 0, 1)]
	f._lava_ask = false
	f.run.flags[StoryRegions.LV_FLAG] = id
	play(f, "lv_" + id, {}, func(): f.autosave())

# ---------------------------------------------------------------- 順番待ち（_story_queue）から

## _story_queue の1つ（[残り秒, "@場面", ctx, full, after]）を始める。
static func start_queued(f, id: String, ctx: Dictionary) -> void:
	match id:
		"true_prelude":
			play(f, id, ctx, func(): f.dialogue.open_choice(Story.CHOICE_PROMPT, Story.CHOICES, true))
		"charm":
			f.run.flags[Story.GARDE_FLAG] = true
			play(f, id, ctx)
		"bad_end":
			play(f, id, ctx, func():
				FieldStory.after_bad_end(f)
				f._switch_time = f.FADE_SECONDS)  # もう黒いので、すぐ移る
		_:
			play(f, id, ctx)

## 塔の上のさいごの場面に わたすこと（StoryEnding の頭）。
static func ending_ctx(f) -> Dictionary:
	return {"lava": String(f.run.flags.get(StoryRegions.LV_FLAG, "")), "again": bool(f.run.flags.get(Story.BAD_END_FLAG, false)),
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
	if group == Story.BRIGHT:
		f._story_queue.append([3.0, "@" + ("true_prelude" if Story.true_route(fl) else "bad_end"), ending_ctx(f)])
		return
	if group == Story.DARK_KING:
		var scene := "garde" if fl.get("all_frags", false) else "king_fall"
		if not f.run.flags.get(Story.GARDE_FLAG, false):  # 一撃で倒して、札の落ちる所を まだ見ていない
			f._story_queue.append([1.6, "@charm", {}])
		f.run.flags[StoryScenes.seen_flag(scene)] = true
		f._story_queue.append([2.0, "@" + scene, {}])
	elif StoryRegions.after_id(group) != "":  # 塔の目の見た絵のあと、ブライトの声まで続けて流す（2026-12-26 夜）
		f._story_queue.append([2.0, "@" + StoryRegions.after_id(group), {"pages": Story.boss_beat(group), "voice": Story.voice_number(group, f.run)}])
		return
	elif not Story.boss_beat(group).is_empty():
		f._story_queue.append([2.0, "@boss_beat", {"pages": Story.boss_beat(group), "dark": group in Story.STORY_BOSSES}])
	var voice := Story.voice_number(group, f.run)
	if voice > 0:
		f._story_queue.append([0.6, "@voice:%d" % voice, {}])
	if group == Story.DARK_KING and not fl.get("all_frags", false) and Story.next_fragment(f.run.flags) > Story.DARK_FRAGS.keys().min():
		f._story_queue.append([0.4, "", Story.DARK_OPENS, false])

## 戦いの途中で、闇の王の首もとから 対のお守りの もう片方が落ちる（体力が半分。Boss._check_phase から）。場面のあとで then を呼ぶ。
## はじめてのときだけ場面になる。やられて挑みなおしたときは、ひとことだけ。
static func charm(f, then: Callable) -> void:
	if f.run.flags.get(Story.GARDE_FLAG, false) or f.run.is_boss_defeated(Story.DARK_KING):
		f.notice(Story.CHARM_AGAIN, 2.0)
		then.call()
		return
	f.run.flags[Story.GARDE_FLAG] = true
	if not f.scenes_on or playing(f):
		then.call()
		return
	play(f, "charm", {}, then)

## 記憶のかけらを拾った。
static func fragment(f, n: int, got: int) -> void:
	play(f, "frag:%d" % n, {"got": got, "known": Story.flags(f.run)["garde_known"]})

## 最後の選択のあと。
static func ending(f, choice: String) -> void:
	play(f, "end_" + choice)
