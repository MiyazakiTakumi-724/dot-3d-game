extends GutTest
## 幼なじみのミナ（2026-12-26 夜。ユーザーの決定：町でずっと暮らし、途中までは思い出話、終盤に村の話で主人公が大事なことを思い出す）

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	Engine.time_scale = 1.0

func _mina() -> Dictionary:
	for p in Story.people("town"):
		if p["id"] == "mina":
			return p
	return {}

func _open_seal() -> void:
	for b in RunState.REGION_BOSSES + [Story.DARK_KING]:
		f.run.on_boss_killed(b, 0)

func _run_to_end() -> bool:
	for i in 6000:
		if not f.cutscene.is_playing():
			return true
		f.cutscene.step(0.1)
		if f.cutscene.box.is_open():
			f.cutscene.press()
	return false

func test_she_talks_about_memories_until_late():
	var m := _mina()
	assert_string_contains("".join(Story.lines(m, {})), "かくれんぼ")
	for key in ["", "boss1", "mist", "keepsake", "dark_king"]:
		var said := "".join(Story.lines(m, {key: true} if key != "" else {}))
		assert_false("わけても" in said, "大事な話は、終盤まで言わない（%s）" % key)
	var chat := ""
	for c in m["chat"]:
		chat += "".join(c)
	assert_string_contains(chat, "ぽかぽか", "伏線：胸があたたかい")
	assert_string_contains(chat, "はんぶんこ", "伏線：わける")

func test_grave_does_not_have_her_name():
	var said := ""
	for p in Story.people("mv_2"):
		if p["id"] == "grave_friends":
			said = "".join(Story.lines(p, {}))
	assert_string_contains(said, "ミナの 名前だけは ない")

func test_she_waits_at_the_tower_gate_and_the_light_wakes():
	assert_true(FieldScenes.person(f, "mina_gate").is_empty())
	assert_false(FieldLight.awake(f))
	_open_seal()
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.person(f, "mina").is_empty(), "たき火のそばには、いない")
	var p := FieldScenes.person(f, "mina_gate")
	assert_false(p.is_empty())
	assert_false(p.has("walker"), "待っているので、歩きまわらない")
	for ex in f.area.exits:
		if ex.target == "tw_1":
			var gate: Vector2i = ex.cells(f.map.size)[1]
			assert_lt(Vector2(p["cell"] - gate).length() * 16.0, StoryScenes.MEET_RANGE + 8.0, "門へ行けば、かならず呼びとめられる")
	f.scenes_on = true
	f.player.mover.place(FieldScenes.beside(f, p["cell"]))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "mina_memory")
	assert_true(_run_to_end())
	assert_eq(f.cutscene.scene_id, "mina_light", "続けて、目覚める場面")
	assert_true(FieldLight.awake(f))
	assert_true(f.player.controllable)
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	f.scenes_on = false
	f.enter_area("town", Vector2i(10, 10))
	assert_false(FieldScenes.person(f, "mina").is_empty(), "あとは、たき火のそばに戻る")

func test_skipping_still_gives_the_light():
	_open_seal()
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "mina_gate")))
	f.cutscene.skip_all()
	assert_true(FieldLight.awake(f))
	assert_true(f.player.controllable)

func test_light_slows_monsters_and_goes_out():
	assert_false(FieldLight.use(f), "目覚める前は使えない")
	f.run.flags[LightShare.FLAG] = true
	f.enter_area("hills", Vector2i(2, 8))
	var e: Enemy = f.enemies[0]
	f.player.mover.place(e.walker.cell())
	assert_true(FieldLight.use(f))
	assert_true(f.light.active)
	assert_gt(f._light_nodes.size(), 1)
	FieldLight.step(f, 0.1)
	assert_true(e.walker.is_slowed())
	assert_false(FieldLight.use(f), "待ち時間")
	FieldLight.step(f, LightShare.SECONDS)
	assert_false(f.light.active)
	assert_eq(f._light_nodes.size(), 0)

func test_light_holds_the_phantom_bridge():
	f.run.flags[LightShare.FLAG] = true
	f.enter_area("hills", Vector2i(2, 8))
	assert_not_null(f.phantom)
	f.player.mover.place(f.phantom.start)
	f.camera.angle = f.phantom.view_angle()
	f._step_phantom(0.1)
	assert_true(f.phantom.solid)
	assert_true(FieldLight.use(f))
	FieldLight.step(f, 0.1)
	f.camera.angle = f.phantom.view_angle() + PI
	f._step_phantom(2.0)
	assert_true(f.phantom.solid, "向きを変えても消えない")
	FieldLight.step(f, LightShare.SECONDS)
	FieldLight.step(f, 0.1)
	f._step_phantom(2.0)
	assert_false(f.phantom.solid, "灯りが消えれば、橋も消える")
