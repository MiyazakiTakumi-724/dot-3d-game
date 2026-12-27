extends GutTest
## 闇の王（ガルド）の場面（2026-12-26 作り直し）：うらへまわると、左手が自分の剣をおさえている。

func _ops(id: String, op: String, ctx := {}) -> Array:
	return StoryScenes.build(id, ctx)["steps"].filter(func(s): return String(s[0]).trim_suffix("&") == op)

func test_viewer_angle_looks_from_that_side():
	# 南（下）から見る向きが 0、北から見ると半回転
	assert_almost_eq(StoryKing.angle_from(Vector2(0, 1)), 0.0, 0.001)
	assert_almost_eq(absf(StoryKing.angle_from(Vector2(0, -1))), PI, 0.001)
	for v in [Vector2(1, 0), Vector2(-1, 0)]:  # その側にある物が、画面の手前（下）に来る
		assert_almost_eq(v.rotated(-StoryKing.angle_from(v)).y, 1.0, 0.001)

func test_player_turns_or_walks_behind_the_king():
	assert_eq(_ops("king_intro", "look").size(), 1, "戦う前に、自分でうらから見る")
	for id in ["garde", "garde_late"]:
		var go := _ops(id, "go")
		assert_eq(go.size(), 1, id + "：自分の足で うらへまわる")
		assert_eq(go[0][1], StoryKing.BEHIND)
		assert_lt(StoryKing.BEHIND.y, StoryKing.AT.y, "王は南を向いているので、うらは北")

func test_left_hand_is_seen_only_from_behind():
	assert_gt(_ops("king_intro", "pose").filter(func(s): return s[2] == "hold").size(), 0)
	for id in ["garde", "garde_late"]:  # ひざをついて、まだ振りあげようとする右手を おさえている
		assert_true(_ops(id, "stage").any(func(s): return s[1]["actors"].get("king", []).has("strain")), id)
	assert_false(BossModels.model("闇の王", "", "hold").shape_hash() == BossModels.model("闇の王", "", "wind").shape_hash())

## 札がひとつに戻り、セナが「おかえり」と言う
func test_sena_welcomes_him_home():
	for id in ["garde", "garde_late"]:
		var last: Array = _ops(id, "say").back()
		assert_eq(last[1], "sena", id)
		assert_string_contains(last[2], "おかえり")

func test_helmet_waits_in_the_ruin_until_garde_is_met():
	var r := RunState.new("town", Vector2i(5, 6))
	var helmet: Dictionary = Story.people("mv_5").filter(func(p): return p["id"] == "helmet")[0]
	assert_false(Story.present(helmet, Story.flags(r)), "闇の王がいる間はない")
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.present(helmet, Story.flags(r)))
	assert_eq(StoryScenes.meet_scene("helmet", Story.talk_key(helmet, Story.flags(r))), "", "かけらが足りない")
	assert_false(Story.flags(r)["garde_rest"])
	for i in Story.FRAGMENTS.size():
		r.flags[Story.fragment_flag(i + 1)] = true
	assert_eq(StoryScenes.meet_scene("helmet", Story.talk_key(helmet, Story.flags(r))), "garde_late")
	r.flags[StoryScenes.seen_flag("garde_late")] = true
	assert_true(Story.flags(r)["garde_rest"])
	assert_false(Story.present(helmet, Story.flags(r)), "セナが持って帰った")

func test_king_covers_his_eyes_before_he_strikes():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("mv_5", Vector2i(18, 20))
	var b: Boss = f.bosses[0]
	b._wind = 0.9
	b._ready_t = 0.0
	assert_eq(b.pose_name(), "cover", "かくれんぼの合図")
	b._ready_t = Boss.COVER_TIME + 0.01
	assert_eq(b.pose_name(), "hold", "うらで、左手が剣をつかんでいる")
	b._wind = -1.0
	assert_false(b.pose_name() in ["cover", "hold"])

func test_late_reunion_takes_the_helmet_away():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.on_boss_killed(Story.DARK_KING, 0)
	for i in Story.FRAGMENTS.size():
		f.run.flags[Story.fragment_flag(i + 1)] = true
	f.enter_area("mv_5", Vector2i(18, 20))
	var p := FieldScenes.person(f, "helmet")
	assert_false(p.is_empty())
	assert_eq(p["cell"], f.area.bosses[0][0], "王が倒れた所")
	assert_true(FieldScenes.meet(f, p))
	assert_eq(f.cutscene.scene_id, "garde_late")
	f.cutscene.skip_all()
	assert_true(FieldScenes.person(f, "helmet").is_empty())
	assert_eq(f.map.get_blocker(p["cell"]), HeightMap.Blocker.NONE)
	assert_true(f.player.controllable)
