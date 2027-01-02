extends GutTest
## 2部の四つの地方：ぬしの間の手前に来ると、主人公が自分で思い出す（2027-01-02。物にふれて記憶を見ることは なくした）。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.flags[Story.LORD_FRAGMENT] = true  # ぬしのかけらの場面は、ほかのテストで見る

func after_each():
	Engine.time_scale = 1.0

## その地方の、思い出すエリアに入り、残っている物から d マス離れて立つ。
func _go(region: String, near: bool) -> Dictionary:
	f.enter_area(RegionMemory.PLACES[region][0], Vector2i(6, 6))
	var p := FieldScenes.person(f, RegionMemory.PLACES[region][1])
	if near:
		f.player.mover.place(FieldScenes.beside(f, p["cell"]))
	f._title_time = 0.0
	f._notice_time = 0.0
	f._start_hint_time = 0.0
	return p

func test_counts_the_places():
	var fl := {}
	assert_eq(RegionMemory.unseen_areas(fl), ["mt_4", "gr_4", "lv_4", "cs_4"])
	fl[RegionMemory.memory_flag("gr")] = true
	assert_eq(RegionMemory.seen_count(fl), 1)
	assert_eq(RegionMemory.unseen_areas(fl), ["mt_4", "lv_4", "cs_4"])
	for r in RegionMemory.PLACES:
		fl[RegionMemory.memory_flag(r)] = true
	assert_true(RegionMemory.all_seen(fl))

func test_due_only_after_he_knows_who_he_is_and_the_lord_is_gone():
	assert_eq(RegionMemory.due(f.run, "mt_4"), "")
	f.run.on_boss_killed(Story.GIANT, 0)
	assert_eq(RegionMemory.due(f.run, "mt_4"), "", "闇の騎士を倒す前は、何も思い出さない")
	f.run.flags[Story.REVEAL_FLAG] = true
	assert_eq(RegionMemory.due(f.run, "mt_4"), "mt")
	assert_eq(RegionMemory.due(f.run, "gr_4"), "", "ぬしが まだいる地方では、思い出さない")
	assert_eq(RegionMemory.due(f.run, "town"), "")
	f.run.flags[RegionMemory.memory_flag("mt")] = true
	assert_eq(RegionMemory.due(f.run, "mt_4"), "", "1回だけ")

func test_he_remembers_by_himself_when_he_comes_near():
	f.scenes_on = true
	for r in RegionMemory.PLACES:
		f.run.on_boss_killed(StoryRegions.BOSS[r], 0)
	for r in RegionMemory.PLACES:
		_go(r, true)
		FieldScenes.step(f)
		assert_false(f.cutscene.is_playing(), r + "：知る前は、何も始まらない")
	f.run.flags[Story.REVEAL_FLAG] = true
	for r in RegionMemory.PLACES:
		var p := _go(r, false)
		assert_false(p.is_empty(), r + "：まだ物が残っている")
		FieldScenes.step(f)
		assert_false(f.cutscene.is_playing(), r + "：遠くでは、始まらない")
		p = _go(r, true)
		FieldScenes.step(f)
		assert_eq(f.cutscene.scene_id, r + "_memory", r + "：キーを押さなくても、近づくと始まる")
		f.cutscene.skip_all()
		assert_true(RegionMemory.seen(f.run.flags, r))
		assert_true(FieldScenes.person(f, p["person"]["id"]).is_empty(), r + "：物は、主人公が持っていく")
		assert_eq(f.map.get_blocker(p["cell"]), HeightMap.Blocker.NONE, r + "：見えない壁が残らない")
		FieldScenes.step(f)
		assert_false(f.cutscene.is_playing(), r + "：くり返さない")
	f.scenes_on = false

func test_looking_at_the_things_shows_no_memory():
	f.run.on_boss_killed(Story.GIANT, 0)
	f.run.flags[Story.REVEAL_FLAG] = true
	var p := _go("mt", true)
	f.player.mover.place(FieldScenes.next_to(f, p["cell"], f.player.mover.cell()))
	assert_false(FieldScenes.meet(f, p), "物をしらべても、記憶は見えない")
	assert_string_contains(f.ui_message(), "しらべる")

## G の「記憶の残り火」は、なくした
func test_the_ember_key_is_gone():
	assert_false(KeyBinds.ACTIONS.any(func(a): return a[0] == "light"))
	assert_false(SettingsPanel.PAD_LINES.any(func(l): return l.contains("残り火")))
	var k := KeyBinds.new()
	var old := k.to_dict()
	old["light"] = [KEY_G]
	old["hook"] = [KEY_G]
	var n := KeyBinds.new()
	n.load_dict(old)
	assert_eq(n.key_at("hook", 0), KEY_G, "前のセーブで残り火に使っていたキーも、ほかの動作に使える")
	assert_false(n.to_dict().has("light"))
