extends SceneTree
## でたらめに操作して、壊れる所を探す（2026-12-24）。テスト（GUT）は決まった動きだけを確かめるので、その外を見る。
##   godot --headless --fixed-fps 60 -s tools/soak.gd -- --seed=1 --frames=20000 [--area=mt_3] [--trial] [--bosses] [--gimmicks] [--every=900]
## every フレームごとに別のエリアへ移り、進み具合（ボス・レベル・装備・難易度）も変える。歩く・攻撃・道具・メニュー・店・会話・
## 場面・死ぬ・セーブと読み込みを混ぜる。おかしな状態は「NG 種類 エリア 中身」と出す（同じ種類は10回まで）。
## スクリプトのエラーはふつうに出力されるので、いっしょに grep する：grep -E "SCRIPT ERROR|NG "

const SAVE_DIR := "user://soak/"
const MOVES := ["move_up", "move_down", "move_left", "move_right", "cam_left", "cam_right", "crouch"]
const KEYS := ["interact", "inventory", "map", "spin", "hook", "light"]

var f
var rng := RandomNumberGenerator.new()
var ng := {}
var frame := 0
var where: Array = []
var held := {}
var mouse := Vector2(320, 180)
var slow := []
var seen_nodes := 0
var counts := {}
var only_trial := false  ## --trial：試練の階段だけを続ける
var immortal := false  ## このエリアの間は、いのちを減らしきらない（長く戦わせる）
var history := []  ## 直前にした大きなこと（おかしくなったときの手がかり）

func _init() -> void:
	_run()

func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return default

func _run() -> void:
	await process_frame
	rng.seed = int(_arg("seed", "1"))
	seed(rng.seed)
	SaveGame.dir = SAVE_DIR + "%d/" % rng.seed
	f = load("res://scenes/field.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.scenes_on = true
	f.save_slot = 1
	f.rng.seed = rng.seed
	for c in f.pause_menu.quit_game.get_connections() + f.title_menu.quit_game.get_connections():
		c["signal"].disconnect(c["callable"])
	var only := _arg("area", "")
	where = [only] if only != "" else Array(f.world.ids()) + Shrine.room_ids() + HomeArea.TOWNS.keys().map(func(t): return HomeArea.home_id(t))
	if "--bosses" in OS.get_cmdline_user_args():
		where = where.filter(func(id): return not HomeArea.is_home(id) and not f.world.area(id).bosses.is_empty())
	if "--gimmicks" in OS.get_cmdline_user_args():  # 2026-12-29 の6つの仕掛けがあるエリアだけ
		where = where.filter(func(id): return not HomeArea.is_home(id) and f.world.area(id).gimmicks.any(func(g): return FieldGimmicks.handles(g.kind)))
	only_trial = "--trial" in OS.get_cmdline_user_args()
	var every := int(_arg("every", "900"))
	var total := int(_arg("frames", "20000"))
	for i in total:
		if i % every == 0:
			_jump()
		if i % 4000 == 3999:
			print("数 f%d 節%d 迷子%d 物%d 記憶%dMB" % [i, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		_act()
		var made := _made()
		var t := Time.get_ticks_usec()
		await process_frame
		frame += 1
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > 60.0:
			var now := _made()
			slow.append([roundi(ms), f.area.id, i % every, now.keys().filter(func(k): return now[k] != made[k]).map(func(k): return "%s+%d" % [k, now[k] - made[k]]), history.slice(-2)])
		_check()
	for a in held:
		Input.action_release(a)
	print("SOAK seed=%d frames=%d NG=%s 操作=%s" % [rng.seed, frame, ng, counts])
	slow.sort_custom(func(a, b): return a[0] > b[0])
	print("SLOW %d件" % slow.size())
	for s in slow.filter(func(x): return x[2] > 5).slice(0, 14):
		print("SLOW ", s)
	quit()

## 作った模型・音の数（重かったフレームで何が増えたかを見る）。
func _made() -> Dictionary:
	return {"向きの絵": DirSheet._sheets.size(), "人の物": ActorModels._cache.size(),
		"絵": ItemIcons._cache.size(), "小物": Props._cache.size(), "地形": Terrain._models.size(), "音": Sfx._streams.size()}

func _bad(kind: String, text: String) -> void:
	ng[kind] = int(ng.get(kind, 0)) + 1
	if ng[kind] <= 10:
		print("NG %s %s f%d：%s" % [kind, f.area.id, frame, text])

func _count(k: String) -> void:
	if k != "左":
		history.append("%s@%s#%d" % [k, f.area.id, frame])
		history = history.slice(-6)
	counts[k] = int(counts.get(k, 0)) + 1

## 別のエリアへ。進み具合と持ち物もでたらめに変える。
func _jump() -> void:
	if f.cutscene.is_playing():
		f.cutscene.skip_all()
	if f.dialogue.is_open():
		return
	if f.in_title or f.is_switching() or f.area_state.result != AreaState.Result.PLAYING:
		return
	var r: RunState = f.run
	if f.trial != null:  # 試練の階段の途中：魔物をすべて倒して、次の階へ
		_count("試練の階")
		for e in f.targets():
			f.damage_target(e, 99999, f.player.mover.pos, "", Color.WHITE, "magic")
		if f.trial.cleared and f.trial.picks == 0:
			f.player.mover.place(f.trial_floor.goal)
			_key(KeyBinds.current.key_at("interact", 0))
		if rng.randf() < 0.9:
			return
	if rng.randf() < 0.5:
		r.stats.add_exp(rng.randi_range(20, 400))
	if rng.randf() < 0.3:
		r.flags[LightMemory.FLAG] = true  # おもかげ灯し（2026-12-26）
	while r.stats.points > 0 and rng.randf() < 0.9:
		f.menu.allocate(rng.randi() % PlayerStats.Stat.size())
	for k in 4:
		var ids: Array = ItemCatalog.ITEMS.keys()
		r.take_drop(ids[rng.randi() % ids.size()], 1)
	for id in ["bomb", "potion", "arrow", "poison_arrow", "ether", "hide", "bone", Hook.ID]:
		if r.inventory.count(id) < 5:
			r.inventory.add(id, 5 if id != Hook.ID else 1)
	r.take_drop(Charms.ALL[rng.randi() % Charms.ALL.size()], 1)
	r.inventory.money += rng.randi_range(0, 300)
	if rng.randf() < 0.25:
		var g: String = BossKind.DATA.keys()[rng.randi() % BossKind.DATA.size()]
		if g != Story.BRIGHT:
			r.on_boss_killed(g, 10)
			if g == Story.DARK_KING:  # 本編と同じ印も付ける（FieldScenes.queue_boss。付けないと、読み込みの直しが「変わった」と出る）
				r.flags[Story.REVEAL_FLAG] = true
				r.flags[LightMemory.FLAG] = true
	f.settings.difficulty = rng.randi() % 3
	# やりこみ要素（2026-12-24）：試練の階段・ぬしの連戦
	if rng.randf() < (0.9 if only_trial else 0.06):
		r.feats[Trial.BEST] = maxi(r.feat(Trial.BEST), rng.randi() % 60)
		FieldTrial.begin(f, 1 + rng.randi() % 55, rng.randi())
		_count("試練")
		return
	if rng.randf() < 0.03:
		for g in BossKind.DATA:  # 本編と同じ印も付ける
			r.flags[Story.REVEAL_FLAG] = true
			r.flags[LightMemory.FLAG] = true
			r.on_boss_killed(g, 0)
		if FieldAfter.start_rush(f):
			_count("連戦")
			return
	var id: String = where[rng.randi() % where.size()]
	var cells := []
	var a: AreaDef = HomeArea.build_area(id) if HomeArea.is_home(id) else f.world.area(id)
	var m: HeightMap = Continent.load_map(a)[0]
	for y in m.size.y:
		for x in m.size.x:
			var c := Vector2i(x, y)
			if not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c) and not m.is_void(c) and m.get_blocker(c) == HeightMap.Blocker.NONE:
				cells.append(c)
	if Shrine.is_shrine(id):
		cells = cells.filter(func(c): return c.y >= 3)  # 閉じた格子（北のふち）の向こうには置かない
	for back in maxi(0, Shrine.index_of(id)):  # 祠の前の部屋は、仕掛けを動かして通ってきたことにする
		for g in f.world.area(Shrine.room_id(Shrine.dungeon(id)["key"], back)).gimmicks:
			r.open_gimmick(g.id)
	f.enter_area(id, cells[rng.randi() % cells.size()])
	while f.map.is_wall(f.player.mover.cell()):  # 明かりや人が置かれた所だった
		f.player.mover.place(cells[rng.randi() % cells.size()])
	f.apply_stats()
	f.player.set_hp(f.player.max_hp)
	FieldScenes.on_arrive(f)
	immortal = rng.randf() < 0.5
	_count("エリア")

## 見つけにくい所へ：人・商人・宝箱・仕掛け・たき火・出口・ボスのそばに立つ。ときどき、敵やボスを一撃で倒す・死なない体にする。
func _visit() -> void:
	if f.modal_open() or f.dialogue.is_open() or f.is_switching() or f.area_state.result != AreaState.Result.PLAYING or not f._hook_pull.is_empty():
		return
	var spots: Array = []
	for p in f._people:
		spots.append(p["cell"])
	for t in f._talkers:
		spots.append(t[0])
	for i in f._pickup_nodes:
		spots.append(f.area.pickups[i][0])
	for g in f._closed_gimmicks():
		spots.append_array(g.cells)
	if f._campfire_cell.x >= 0:
		spots.append(f._campfire_cell)
	# 閉じた格子の向こうの出口には立たない（遊んでいて行けない所。となりへ出て戻ると、格子のマスに着いてしまう）
	var shut: bool = Shrine.is_shrine(f.area.id) and not f._closed_gimmicks().is_empty()
	var ways: Array = []
	for ex in f.area.exits:
		ways.append_array(ex.cells(f.map.size))
	if not shut:
		spots.append_array(ways)
	for b in f.bosses:
		if is_instance_valid(b) and b.walker.alive:
			spots.append(b.walker.cell())
	if spots.is_empty():
		return
	var at: Vector2i = spots[rng.randi() % spots.size()]
	var near := []
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := at + Vector2i(x, y)
			if shut and ways.has(c):
				continue
			if f.map.in_bounds(c) and not f.map.is_wall(c) and not f.map.is_water(c) and not f.map.is_pit(c):
				near.append(c)
	if near.is_empty():
		return
	f.player.mover.place(near[rng.randi() % near.size()])
	f.player.mover.facing = Vector2(at - f.player.mover.cell()).normalized() if at != f.player.mover.cell() else Vector2.DOWN
	_count("訪問")
	_key(KeyBinds.current.key_at("interact", 0))
	if rng.randf() < 0.3:
		f.player.set_hp(f.player.max_hp)
	var foes: Array = f.targets()
	if rng.randf() < 0.3 and not foes.is_empty():
		var e = foes[rng.randi() % foes.size()]
		if e.walker.alive:
			f.damage_target(e, 9999, f.player.mover.pos, "", Color.WHITE, ["sword", "ball", "bomb", "arrow", "magic"][rng.randi() % 5])
			_count("一撃")

## 大木・跳ね台・重なる門・枯れ草・池の堤・小鬼を、遊ぶときと同じ入口から動かす。向きや高さはでたらめ（2026-12-29）。
func _gimmick() -> void:
	if f.modal_open() or f.dialogue.is_open() or f.is_switching() or f.area_state.result != AreaState.Result.PLAYING or not f._hook_pull.is_empty():
		return
	var list: Array = f.area.gimmicks.filter(func(o): return FieldGimmicks.handles(o.kind))
	if list.is_empty():
		return
	var g: Gimmick = list[rng.randi() % list.size()]
	var near: Vector2i = ([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT] as Array)[rng.randi() % 4]
	var foes: Array = f.targets().filter(func(e): return e is Enemy and not e.walker.flying and not e.airborne() and e.tossed <= 0.0)
	var foe_at: Vector2i = {Gimmick.Kind.TREE: g.trigger[0] - near * 2 if not g.trigger.is_empty() else Gimmick.NONE, Gimmick.Kind.LAUNCH: g.cells[-1],
		Gimmick.Kind.GRASS: g.cells[rng.randi() % g.cells.size()], Gimmick.Kind.DAM: g.cells[0] + g.dir * 3}.get(g.kind, Gimmick.NONE)
	if not foes.is_empty() and f.map.in_bounds(foe_at) and not f.map.is_wall(foe_at) and not f.map.is_water(foe_at):
		var e: Enemy = foes[rng.randi() % foes.size()]
		e.walker.pos = HeightMap.cell_center(foe_at)
		e.walker.height = f.map.get_height(foe_at)
	match g.kind:
		Gimmick.Kind.TREE:
			f.gims.cut(f, g, HeightMap.cell_center(g.trigger[0] + near))
		Gimmick.Kind.LAUNCH:
			f.gims.on_ball(f, HeightMap.cell_center(g.cells[0]), f.map.get_height(g.cells[0]), rng.randi_range(0, 4))
		Gimmick.Kind.ARCH:
			f.camera.angle = TwinArch.view_angle(HeightMap.cell_center(g.cells[0]), HeightMap.cell_center(g.cells[1])) + rng.randf_range(-0.3, 0.3)
			f.player.mover.place(g.cells[rng.randi() % 2])
		Gimmick.Kind.GRASS:
			f._burn_gimmicks(HeightMap.cell_center(g.cells[rng.randi() % g.cells.size()]), 4.0)
		Gimmick.Kind.DAM:
			f._bombs.append([HeightMap.cell_center(g.trigger[0]) + Vector2(near) * 10.0, f.map.get_height(g.trigger[0]), 0.0, 10, f.player.mover.height])
		Gimmick.Kind.THIEF:
			if f.gims._thieves.has(g.id):
				f.gims.on_ball(f, f.gims._thieves[g.id]["thief"].pos, f.gims._thieves[g.id]["thief"].height, 0)
	_count("仕掛け" + Gimmick.Kind.keys()[g.kind])

func _mouse_event(button: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = mouse
	ev.global_position = mouse
	if pressed and button == MOUSE_BUTTON_LEFT:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)

func _key(code: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = p
		Input.parse_input_event(ev)

func _act() -> void:
	if f.cutscene.is_playing():
		_count("場面")
		if rng.randf() < 0.1:
			_mouse_event(MOUSE_BUTTON_LEFT, true)
			_mouse_event(MOUSE_BUTTON_LEFT, false)
		if rng.randf() < 0.01:
			_key(KEY_ESCAPE)
		return
	if rng.randf() < 0.01:
		_visit()
	if rng.randf() < 0.01:
		_gimmick()
	for a in MOVES:
		if rng.randf() < 0.03:
			if held.get(a, false):
				Input.action_release(a)
				held[a] = false
			elif rng.randf() < (0.7 if a.begins_with("move") else 0.25):
				Input.action_press(a)
				held[a] = true
	if rng.randf() < 0.15:
		var near: Array = f.targets()
		mouse = Vector2(rng.randf_range(0, 640), rng.randf_range(0, 360))
		if not near.is_empty() and rng.randf() < 0.7:
			var e = near[rng.randi() % near.size()]
			mouse = f.camera.world_to_screen(e.walker.pos, e.walker.height * StackSprite.LEVEL_PX) * StackCamera.PIXEL_SCALE
		var mv := InputEventMouseMotion.new()
		mv.position = mouse
		mv.global_position = mouse
		Input.parse_input_event(mv)
	if rng.randf() < 0.12:
		_mouse_event(MOUSE_BUTTON_LEFT, true)
		_count("左")
	if rng.randf() < 0.12:
		_mouse_event(MOUSE_BUTTON_LEFT, false)
	if rng.randf() < 0.01:
		_mouse_event(MOUSE_BUTTON_WHEEL_DOWN if rng.randf() < 0.5 else MOUSE_BUTTON_WHEEL_UP, true)
	if rng.randf() < 0.02:
		_key(KEY_1 + rng.randi() % 5)
	if rng.randf() < 0.04:
		var a: String = KEYS[rng.randi() % KEYS.size()]
		if a in ["inventory", "map"] and rng.randf() < 0.7:
			a = "interact"
		_key(KeyBinds.current.key_at(a, 0))
		_count(a)
	if f.modal_open() or f.dialogue.is_open() or f.pause_menu.is_open():
		if rng.randf() < 0.06 and not f.pause_menu.is_open() or rng.randf() < 0.5 and f.pause_menu.is_open():
			_key(KEY_ESCAPE)  # 止める画面は、長くいると「おわる」を押してしまう
		if f.shop_menu.is_open() and rng.randf() < 0.1:
			_count("店")
			f.run.inventory.add(Trial.STONE, 3)
			if rng.randf() < 0.3:
				f.shop_menu.show_forging()
			else:
				f.shop_menu.show_selling(rng.randf() < 0.5)
			if f.shop_menu.selling:
				f.shop_menu.choose_sell(rng.randi() % 8, rng.randf() < 0.3)
			else:
				f.shop_menu.choose(rng.randi() % maxi(1, f.shop_menu.rows().size()))
		if f.menu.is_open() and rng.randf() < 0.1:
			f.menu.show_page(rng.randi() % InventoryMenu.Page.size())
			var list: Array = f.menu.grid_items(rng.randi() % ItemCatalog.Category.size())
			if not list.is_empty():
				var it = list[rng.randi() % list.size()]
				f.menu.activate_item(it if it is String else str(it[0]))
		if f.menu.is_open() and rng.randf() < 0.05:
			f.menu.show_page(InventoryMenu.Page.JOURNAL)
			f.menu.journal.show_tab(rng.randi() % JournalPanel.Tab.size())
			f.menu.journal.change_look()
		if f.dialogue.is_choosing() and rng.randf() < 0.05:
			_count("選ぶ")
			f.dialogue.choose(rng.randi() % 3)
		if f.travel_menu.is_open() and rng.randf() < 0.05:
			_count("移動")
			f.travel_menu.choose(rng.randi() % maxi(1, f.travel_menu.rows().size()))
	elif rng.randf() < 0.001:
		_key(KEY_ESCAPE)
	if f.in_title:
		_count("題")
		if SaveGame.exists(1):
			f.load_game(1)
		else:
			f.start_new_game(1)
	elif rng.randf() < 0.0004 and not f.is_switching() and f.area_state.result == AreaState.Result.PLAYING:
		_count("読込")
		var before := JSON.stringify(f.run.to_dict())
		f.autosave()
		f.load_game(1)
		f.run.play_time = float(JSON.parse_string(before)["play_time"])
		var after = JSON.parse_string(JSON.stringify(f.run.to_dict()))
		var b: Dictionary = JSON.parse_string(before)
		for k in b:
			if k not in ["checkpoint_cell", "bonfires", "visited", "play_time"] and JSON.stringify(b[k], "", true) != JSON.stringify(after[k], "", true):
				_bad("保存", "%s が変わった：%s" % [k, _changed(b[k], after[k])])

## 変わった所だけを「前 → 後」で書く（辞書は、変わった鍵だけ）
func _changed(was, now) -> String:
	if not (was is Dictionary and now is Dictionary):
		return "%s → %s" % [str(was).left(120), str(now).left(120)]
	var out := []
	for k in was.merged(now):
		if JSON.stringify(was.get(k), "", true) != JSON.stringify(now.get(k), "", true):
			out.append("%s: %s → %s" % [k, str(was.get(k)).left(60), str(now.get(k)).left(60)])
	return ", ".join(out)

func _check() -> void:
	var p: Player = f.player
	var mv: PlayerMover = p.mover
	var c := mv.cell()
	var inv: Inventory = f.run.inventory
	if not is_finite(mv.pos.x) or not is_finite(mv.pos.y):
		_bad("NaN", "主人公")
	if f._hook_pull.is_empty() and not f.is_switching() and not mv.fell and not FieldScenes.playing(f):
		if not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.is_water(c):
			_bad("主人公が壁の中", "%s 広さ%s ふさぐ物%d 人%s 直前%s" % [c, f.map.size, f.map.get_blocker(c), f._people.map(func(q): return [q["person"]["id"], q["cell"]]), history])
		elif f.map.get_height(c) != mv.height:
			_bad("主人公の高さ", "%s 体%d 床%d" % [c, mv.height, f.map.get_height(c)])
	if p.hp < 0 or p.hp > p.max_hp:
		_bad("いのち", "%d/%d" % [p.hp, p.max_hp])
	if f.mana.value < 0.0 or f.mana.value > f.mana.max_value + 0.01:
		_bad("マナ", "%s/%s" % [f.mana.value, f.mana.max_value])
	if inv.money < 0:
		_bad("お金", str(inv.money))
	for id in inv.counts:
		if inv.counts[id] <= 0 or not ItemCatalog.known(id):
			_bad("持ち物", "%s %s" % [id, inv.counts[id]])
	for e in f.enemies:
		if not is_instance_valid(e) or not e.walker.alive:
			continue
		if e.tossed > 0.0:
			continue  # 跳ね台で飛んでいるところ
		var w: EnemyWalker = e.walker
		var ec := w.cell()
		if not is_finite(w.pos.x):
			_bad("NaN", EnemyKind.name_of(e.kind))
		elif not f.map.in_bounds(ec) or f.map.is_wall(ec) and not w.flying:
			_bad("敵が壁の中", "%s %s" % [EnemyKind.name_of(e.kind), ec])
		elif not w.flying and not e.airborne() and absi(f.map.get_height(ec) - w.height) > 0 and frame % 30 == 0:
			_bad("敵の高さ", "%s %s 体%d 床%d" % [EnemyKind.name_of(e.kind), ec, w.height, f.map.get_height(ec)])
	for b in f.bosses:
		if is_instance_valid(b) and b.walker.alive:
			var bc: Vector2i = b.walker.cell()
			if not f.map.in_bounds(bc) or f.map.is_wall(bc) and not BossKind.flies(b.group) and b._leap_time <= 0.0:  # 跳んでいる間は、柱の上を越える
				_bad("ボスが壁の中", "%s %s" % [b.group, bc])
	if immortal and p.hp > 0 and p.hp < p.max_hp / 2:
		p.set_hp(p.max_hp)
	if f._popups.get_child_count() > 200:
		_bad("文字がたまる", str(f._popups.get_child_count()))
	if f._effects.size() > 400:
		_bad("絵がたまる", str(f._effects.size()))
	if f.player.controllable == false and not f.is_switching() and f._hook_pull.is_empty() and f.area_state.result == AreaState.Result.PLAYING \
			and not f.dialogue.is_open() and not FieldScenes.playing(f) and not f.in_title:
		seen_nodes += 1
		if seen_nodes == 120:
			_bad("動けない", "操作できないまま120フレーム 1フレーム%.3f秒 残り%.2f 待ち%s 直前%s" % [root.get_process_delta_time(), f.area_state.get("time_left") if f.area_state.get("time_left") != null else -1.0, str(f._story_queue).left(200), history])
	else:
		seen_nodes = 0
	if Engine.time_scale <= 0.0:
		_bad("時間", str(Engine.time_scale))
	if frame % 60 == 0 and f.ui_message().split("\n").size() > 4:
		_bad("文字の行", f.ui_message())
