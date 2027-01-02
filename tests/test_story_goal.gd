extends GutTest
## 左上の目標（2027-01-02）：1部。2部は test_second_half_route.gd。

var run: RunState

func before_each() -> void:
	run = RunState.new("town", Vector2i(3, 3))

func test_first_half() -> void:
	assert_eq(StoryGoal.lines(run, "town"), ["四つの地方のぬしを倒す 0/4"])
	assert_eq(StoryGoal.areas(run), [], "ぬしのいる所は、自分で見つける")
	run.on_boss_killed(Story.GIANT, 0)
	assert_eq(StoryGoal.lines(run, "gr_1"), ["四つの地方のぬしを倒す 1/4"])
	run.on_boss_killed(Story.SNAKE, 0)
	assert_eq(StoryGoal.lines(run, "gr_1"), ["町へ戻る"], "2体目のあとは、町へ戻る（襲撃）")
	assert_eq(StoryGoal.areas(run), ["town"])
	assert_eq(StoryGoal.lines(run, "town", true), ["ハナとおばあさんを守る"])
	run.flags[TownRaid.DONE] = true
	assert_eq(StoryGoal.lines(run, "town"), ["四つの地方のぬしを倒す 2/4"])
	run.on_boss_killed(Story.LAVA, 0)
	run.on_boss_killed(Story.LORD, 0)
	assert_eq(StoryGoal.lines(run, "town"), ["塔へ向かう（町の南西の門）"])
	assert_eq(StoryGoal.lines(run, "tw_2"), ["塔の最上階を目指す"])
	assert_eq(StoryGoal.areas(run), ["tw_3"])

func test_raid_waits_even_if_all_four_lords_fall_first() -> void:
	for b in RunState.REGION_BOSSES:
		run.on_boss_killed(b, 0)
	assert_eq(StoryGoal.lines(run, "town"), ["町へ戻る"])

func test_no_raid_for_old_saves_past_the_dark_knight() -> void:
	for b in RunState.REGION_BOSSES + [Story.DARK_KING]:
		run.on_boss_killed(b, 0)
	assert_false(TownRaid.due(run))

func test_lines_fit_the_box() -> void:
	for area in ["town", "tw_1", "mt_4", "mv_2"]:
		for l in StoryGoal.lines(run, area):
			assert_lte(l.length(), 18, l)

func test_the_hud_shows_the_goal_and_the_thing_to_make_separately() -> void:
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	assert_eq(f.hud.story_goal(), ["四つの地方のぬしを倒す 0/4"])
	f.run.set_goal("armor_leather")
	assert_eq(f.hud.goal_lines()[0], ["作る物：革の服★2", false])
