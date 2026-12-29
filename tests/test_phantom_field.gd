extends GutTest
## 幻の橋・記憶のかけら・装飾品（2026-11-26 独自の開発1）を、画面の中で確かめる。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func _enter(id: String) -> void:
	f.enter_area(id, Vector2i(1, 1))

func test_every_reward_area_has_a_phantom_bridge():
	for id in Story.PHANTOM_REWARDS:
		_enter(id)
		assert_not_null(f.phantom, "%s に幻の橋がある" % id)
		if f.phantom != null:
			assert_eq(f.map.get_height(f.phantom.goal), f.phantom.height, "%s：向こうは同じ高さ" % id)

func test_no_bridge_in_town():
	assert_null(f.phantom)

func test_bridge_appears_only_from_its_angle():
	_enter("hills")
	var b: PhantomBridge = f.phantom
	f.player.mover.place(b.start)
	f.camera.angle = b.view_angle() + PI
	f._step_phantom(0.1)
	assert_false(b.solid)
	for c in b.cells:
		assert_lt(f.map.get_height(c), b.height)
	f.camera.angle = b.view_angle()
	f._step_phantom(0.1)
	assert_true(b.solid, "印の目の向きから見ると、橋がある")
	for c in b.cells:
		assert_eq(f.map.get_height(c), b.height)

func test_turning_away_on_the_bridge_drops_the_hero():
	_enter("hills")
	var b: PhantomBridge = f.phantom
	f.player.mover.place(b.start)
	f.camera.angle = b.view_angle()
	f._step_phantom(0.1)
	f.player.mover.place(b.cells[0])
	assert_eq(f.player.mover.height, b.height)
	f.camera.angle = b.view_angle() + PI
	for i in 10:
		f._step_phantom(0.1)
	assert_false(b.solid)
	assert_lt(f.player.mover.height, b.height, "足場が消えて、下へ落ちた")

func test_chest_beyond_gives_a_memory_fragment():
	_enter("hills")
	assert_eq(Story.phantom_reward("hills"), "frag:1")
	f.player.mover.place(f._phantom_chest_cell)
	assert_true(f.phantom_chest_here())
	assert_true(f.try_open_chest())
	assert_true(f.run.flags.get(Story.fragment_flag(1), false))
	assert_eq(f.cutscene.scene_id, "frag:1", "かけらの記憶を見せる")
	assert_true(f.cutscene.is_playing())
	assert_false(f.phantom_chest_here(), "1回だけ")
	f.cutscene.skip_all()
	assert_true(f.player.controllable)

func test_chest_beyond_gives_a_charm_that_works():
	_enter("lv_7")
	assert_eq(Story.phantom_reward("lv_7"), Charms.CAPE)
	var drop0: int = f.rules.max_drop
	f.player.mover.place(f._phantom_chest_cell)
	assert_true(f.open_phantom_chest())
	assert_true(Charms.has(f.run.inventory, Charms.CAPE))
	assert_eq(f.rules.max_drop, drop0 + Charms.CAPE_DROP, "羽根のマントで、飛び降りられる段数が増える")

func test_charms_are_kept_on_death_and_saved():
	f.run.inventory.add(Charms.HAWK, 1)
	var r0: float = f._bow_range()
	f.run.inventory.add(Charms.EYE, 1)
	assert_almost_eq(f._bow_range(), r0, 0.001)
	var d: Dictionary = f.run.to_dict()
	var other := RunState.new("town", Vector2i(5, 6))
	other.load_dict(d)
	assert_true(Charms.has(other.inventory, Charms.HAWK), "セーブに残る")
	assert_true(ItemCatalog.is_key(Charms.HAWK), "大事な物なので、売れない")

func test_fragments_change_the_dark_king_scene_and_the_ending():
	for i in Story.FRAGMENTS.size():
		f.run.flags[Story.fragment_flag(i + 1)] = true
	var fl := Story.flags(f.run)
	assert_true(fl["all_frags"])
	assert_eq(Story.boss_beat_for(Story.DARK_KING, fl), Story.GARDE_BEAT)
	assert_eq(Story.ending(fl), Story.TRUE_PRELUDE, "このあと最後の選択（2026-11-27）")
	fl["all_frags"] = false
	assert_eq(Story.ending(fl), Story.BAD_ENDING)

func test_journal_lists_kills_fragments_and_charms():
	var rows := JournalPanel.bestiary_rows(f.run)
	assert_eq(rows.size(), EnemyKind.DATA.size() + 1)
	assert_eq(rows[1][0], "？？？", "倒していない魔物は伏せる")
	f.run.on_enemy_killed(EnemyKind.Kind.WEAK, 1)
	f.run.kills[EnemyKind.Kind.SHIELD] = 2
	rows = JournalPanel.bestiary_rows(f.run)
	var shield_row := ""
	for r in rows:
		if r[0].begins_with("盾持ち"):
			shield_row = r[0]
	assert_string_contains(shield_row, "×2")
	assert_string_contains(shield_row, "弱点：鉄球")
	var charms := JournalPanel.charm_rows(f.run)
	assert_eq(charms.size(), Charms.ALL.size() + 1)
	assert_false(ItemCatalog.KEYS.has("charm_boots"))
	assert_eq(Story.phantom_reward("mt_6"), "skill_book")
	f.run.inventory.add(Charms.RING, 1)
	assert_string_contains(JournalPanel.charm_rows(f.run)[0][0], "1 / %d" % Charms.ALL.size())
	f.menu.open()
	f.menu.show_page(InventoryMenu.Page.JOURNAL)
	f.run.flags[Story.fragment_flag(3)] = true
	f.menu.journal.select_fragment(3)
	assert_eq(f.menu.journal.selected_fragment, 3)
	f.menu.journal.select_fragment(5)
	assert_eq(f.menu.journal.selected_fragment, 3, "持っていないかけらは読めない")
	f.menu.close()

## 橋の板は床なので、上に立つもの（主人公・鉄球）より後に描かない（2026-12-29：主人公が自分の足元の板に隠れていた）。
func _sorter() -> OverlapSorter:
	for n in f.get_children():
		if n is OverlapSorter:
			return n
	return null

func _covered_by_slabs(b: PhantomBridge, slabs: Array) -> Array:
	var out := []
	f.set_process(false)
	f.camera.angle = b.view_angle()
	f.player.mover.height = b.height
	b.update(f.map, f.camera.angle, b.start, 0.1, b.height)
	assert_true(b.solid)
	for turned in [-0.4, 0.0, 0.4]:
		f.camera.angle = b.view_angle() + turned
		FieldStory.show_slabs(slabs, b, f.camera.angle)
		for c in b.cells:
			for off in [Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -6), Vector2(0, 6)]:
				var at: Vector2 = HeightMap.cell_center(c) + off
				f.camera.focus = at
				f.camera.focus_height = b.height * StackSprite.LEVEL_PX
				for body: StackSprite in [f.player, f.ball]:
					if body == f.player:
						f.player.mover.pos = at
						f.player.world_pos = at
						f.player.base_height = b.height
					else:
						f.ball.rules_ball.pos = at
						f.ball.rules_ball.height = b.height
						f.ball.rules_ball.state = IronBall.State.ON_GROUND
						f.ball.world_pos = at
						f.ball.base_height = b.height
						f.ball.lift_px = 0.0
						f.ball.force_hidden = false
					body.refresh()
				for s: StackSprite in slabs:
					s.refresh()
				_sorter()._process(0.0)
				for s: StackSprite in slabs:
					var gap: Vector2 = (at - s.world_pos).abs() - Vector2(8, 8)
					if maxf(gap.x, gap.y) > 2.0:
						continue  # 足がかかっていない板
					for body: StackSprite in [f.player, f.ball]:
						if s.z_index >= body.z_index:
							out.append([c, off, turned, "主人公" if body == f.player else "鉄球"])
	return out

func test_slabs_are_drawn_under_whoever_stands_on_them():
	for id in ["cs_4", "gr_6", "mt_4", "mv_1"]:
		_enter(id)
		assert_eq(_covered_by_slabs(f.phantom, f._phantom_slabs), [], "%s：足元の板は体の下" % id)

func test_shrine_slabs_are_drawn_under_whoever_stands_on_them():
	for id in ["shrine_mt_1", "shrine_mt_3", "shrine_lv_2"]:
		_enter(id)
		for e in f._shrine_bridges:
			assert_eq(_covered_by_slabs(e["bridge"], e["slabs"]), [], "%s：足元の板は体の下" % id)

## 橋より低い地面にいるときは、頭の上の板なので、体より後に描く。
func test_slab_overhead_is_drawn_over_the_hero_below():
	_enter("cs_4")
	var b: PhantomBridge = f.phantom
	f.set_process(false)
	f.camera.angle = b.view_angle()
	var c := b.cells[0]
	f.player.mover.place(c)
	assert_lt(f.player.mover.height, b.height)
	f._step_phantom(0.1)
	assert_false(b.solid)
	f.camera.focus = f.player.mover.pos
	f.player.world_pos = f.player.mover.pos
	f.player.base_height = f.player.mover.height
	f.player.refresh()
	f._phantom_slabs[0].refresh()
	_sorter()._process(0.0)
	assert_gt(f._phantom_slabs[0].z_index, f.player.z_index)

## 足元の影：板の上では体の絵が板に描く。地面にまかせると、影がずっと下の地面に落ちて、体が浮いて見える（2026-12-29）。
func _own_shadow_at(c: Vector2i) -> bool:
	f.player.mover.place(c)
	f.player.world_pos = f.player.mover.pos
	f.player.base_height = f.player.mover.height
	f.camera.focus = f.player.mover.pos
	f.camera.focus_height = f.player.mover.height * StackSprite.LEVEL_PX
	f.player.refresh()
	return not f.player.ground_shadow

func test_shadow_falls_on_the_slab_not_on_the_ground_below():
	_enter("cs_4")
	f.set_process(false)
	var b: PhantomBridge = f.phantom
	assert_false(_own_shadow_at(b.start), "地面の上では、地面が影を描く")
	f.camera.angle = b.view_angle()
	f._step_phantom(0.1)
	assert_true(b.solid)
	for c in b.cells:
		assert_true(_own_shadow_at(c), "板の上では、体の絵が影を描く")
	assert_false(_own_shadow_at(b.start), "地面に戻ると、地面が影を描く")

func test_shadow_falls_on_the_raised_stone():
	_enter("shrine_cs_1")
	f.set_process(false)
	for e in f._shrine["lifts"]:
		var l: ShrineLift = e["lift"]
		l.apply(f.map, l.axis)
		assert_true(_own_shadow_at(l.cell), "上がった石の上")
		l.apply(f.map, -1)
		assert_false(_own_shadow_at(l.cell), "下がった石の上")
