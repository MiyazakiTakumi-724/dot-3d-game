extends GutTest
## 闇の騎士（tw_3 塔の最上階前）の場面：導入のカメラ回転（hold 姿）と、撃破時の真相発覚（魂入れ替え・魂吸収）。

const FORBIDDEN := ["灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り", "こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ"]

func _ops(id: String, op: String, ctx := {}) -> Array:
	return StoryScenes.build(id, ctx)["steps"].filter(func(s): return String(s[0]).trim_suffix("&") == op)

func _check_boxes_and_lore(id: String, ctx := {}) -> void:
	var scene := StoryScenes.build(id, ctx)
	for s in scene["steps"]:
		if String(s[0]).trim_suffix("&") != "say":
			continue
		var txt := String(s[2])
		var lines := txt.split("\n")
		assert_lte(lines.size(), 3, "%s: 3行以内 (%s)" % [id, txt])
		for line in lines:
			assert_lte(line.length(), 28, "%s: 1行28文字以内 (%s)" % [id, line])
		for ng in FORBIDDEN:
			assert_false(txt.contains(ng), "%s: 禁止語 %s が含まれている (%s)" % [id, ng, txt])

func test_viewer_angle_looks_from_that_side():
	assert_almost_eq(StoryKing.angle_from(Vector2(0, 1)), 0.0, 0.001)
	assert_almost_eq(absf(StoryKing.angle_from(Vector2(0, -1))), PI, 0.001)
	for v in [Vector2(1, 0), Vector2(-1, 0)]:
		assert_almost_eq(v.rotated(-StoryKing.angle_from(v)).y, 1.0, 0.001)

func test_tw3_arrival_triggers_king_intro():
	assert_eq(StoryScenes.on_arrive("tw_3", {}, true), "king_intro")
	assert_eq(StoryScenes.on_arrive("tw_3", {StoryScenes.seen_flag("king_intro"): true}, true), "")
	assert_eq(StoryScenes.on_arrive("tw_3", {}, false), "")

func test_king_intro_rotates_behind_to_show_hold_pose():
	var pts := {"boss": Vector2i(19, 23), "before": Vector2i(19, 21), "behind": Vector2i(19, 25), "step_in": Vector2i(19, 20), "level": 8, "angle": 0.0}
	var ctx := {"points": pts}
	assert_eq(_ops("king_intro", "look", ctx).size(), 1, "戦う前に、自分で裏から見る")
	var poses := _ops("king_intro", "pose", ctx).map(func(s): return s[2])
	assert_true("cover" in poses)
	assert_true("hold" in poses)
	assert_false(BossModels.model("闇の王", "", "hold").shape_hash() == BossModels.model("闇の王", "", "wind").shape_hash())
	assert_string_contains(StoryKing.LEFT_HAND, "右腕")
	_check_boxes_and_lore("king_intro", ctx)

func test_king_reveal_beats_and_soul_absorption():
	var ids := StoryScenes.all_ids()
	assert_has(ids, "king_intro")
	assert_has(ids, "king_reveal")
	for old_id in ["charm", "king_fall", "garde", "garde_late"]:
		assert_false(old_id in ids, "旧場面 %s は残さない" % old_id)

	var pts := {"boss": Vector2i(19, 23), "before": Vector2i(19, 21), "behind": Vector2i(19, 25), "level": 8, "angle": 0.0}
	var ctx := {"points": pts}
	var steps: Array = StoryScenes.build("king_reveal", ctx)["steps"]
	var i_blow := steps.find_custom(func(s): return s[0] == "pose" and s[1] == "hero" and s[2] == "sword")
	var i_kimi := steps.find_custom(func(s): return s[0] == "say" and String(s[2]).contains("キミ"))
	var i_swap := steps.find_custom(func(s): return s[0] == "stage" and s[1]["set"] == "tower_top" and s[1]["actors"].has("real_hero"))
	var i_absorb := steps.find_custom(func(s): return s[0] == "stage" and s[1]["set"] == "tower_top" and s[1]["actors"].has("soul"))
	var i_flow_eye := steps.find_custom(func(s): return s[0] == "flow" and s[1] == "soul" and s[2] == "eye")
	assert_gt(i_blow, -1, "トドメの一撃がある")
	assert_gt(i_kimi, i_blow, "斬った後に『キミ』と呟く")
	assert_gt(i_swap, i_kimi, "崩れた後に目の魂入れ替え回想がある")
	assert_gt(i_absorb, i_swap, "回想の後に魂吸収ステージがある")
	assert_gt(i_flow_eye, i_absorb, "魂が目へ吸い上げられる")
	assert_true(steps.any(func(s): return s[0] == "say" and String(s[2]).contains("入れ替えた")), "魂の入れ替えを語る")
	assert_true(steps.any(func(s): return s[0] == "say" and String(s[2]).contains("本物の勇者")), "本物の勇者だったと明かす")
	assert_true(steps.any(func(s): return s[0] == "say" and String(s[2]).contains("封印")), "tower_top の封印が下りることを示す")
	assert_false(steps.any(func(s): return s[0] == "call"), "宝箱やフラグはカットシーン内で触らない")
	_check_boxes_and_lore("king_reveal", ctx)

func test_the_left_hand_holds_the_right_arm():
	for pose in ["hold", "strain"]:
		var m := BossModels.model("闇の王", "", pose) as DirModel
		assert_eq(m.clip, pose)
		assert_gt(m.size.z, BossModels.model("闇の王", "", "kneel").size.z, pose + "：右腕を頭より上に振りあげている")

func test_the_king_does_not_look_like_roland():
	var king := BossModels.model("闇の王").non_empty()
	var roland := BossModels.model("廃城の主").non_empty()
	assert_gt(king[-1], roland[-1] + 16, "枝角のぶん背が高い")

func test_king_covers_his_eyes_before_he_strikes():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("tw_3", Vector2i(19, 19))
	var b: Boss = f.bosses[0]
	b._wind = 0.9
	b._ready_t = 0.0
	assert_eq(b.pose_name(), "cover")
	b._ready_t = Boss.COVER_TIME + 0.01
	assert_eq(b.pose_name(), "hold", "裏から見ると左手が右腕を掴んでいる")
	b._wind = -1.0
	assert_false(b.pose_name() in ["cover", "hold"])

func test_king_intro_and_reveal_play_on_tw3_and_fit_terrace():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("tw_3", Vector2i(19, 19))
	var pts := FieldScenes.points(f)
	assert_eq(pts["boss"], Vector2i(19, 23))
	for k in ["before", "behind", "side"]:
		var c: Vector2i = pts[k]
		assert_true(f._walkable(c), "tw_3 %s %s が歩ける" % [k, c])
		assert_eq(f.map.get_height(c), 8, "tw_3 %s が H=8 のテラス上" % k)
	for id in ["king_intro", "king_reveal"]:
		FieldScenes.play(f, id)
		assert_eq(f.cutscene.scene_id, id)
		f.cutscene.skip_all()
		assert_true(f.player.controllable, id + " 終了後に操作が戻る")

func test_king_intro_keeps_hero_on_screen_from_north_entry():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	var north_exit: ExitDef = f.world.area("tw_3").exits[0]
	var entry_cell: Vector2i = north_exit.cells(f.world.area("tw_3").size())[0]
	f.enter_area("tw_3", entry_cell)
	var alive: bool = f.bosses.any(func(b): return is_instance_valid(b) and b.walker.alive)
	assert_eq(StoryScenes.on_arrive("tw_3", f.run.flags, alive), "king_intro")
	var steps: Array = StoryScenes.build("king_intro", {"points": FieldScenes.points(f)})["steps"]
	var cam_target := "hero"
	var emote_count := 0
	var light_count := 0
	for s in steps:
		var op := String(s[0]).trim_suffix("&")
		if op == "cam":
			cam_target = String(s[1])
		elif op == "emote" and s[1] == "hero":
			emote_count += 1
			assert_eq(cam_target, "hero", "hero の emote(%s) はカメラが hero を向いているときに出す" % s[2])
		elif op == "light" and s[1] == "hero":
			light_count += 1
			assert_eq(cam_target, "hero", "hero の light はカメラが hero を向いているときに出す")
	assert_gt(emote_count, 0)
	assert_gt(light_count, 0)
	# 自然な北入口からの再生・スキップも安全に完了する
	FieldScenes.play(f, "king_intro")
	f.cutscene.skip_all()
	assert_true(f.player.controllable)

