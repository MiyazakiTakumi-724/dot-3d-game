class_name StoryGoal
extends RefCounted
## いまの目標（2027-01-02）。画面の左上（Hud）と、全体マップの印（WorldMapView）に出す。

## 目標の言葉（1〜2行）。なければ空。raid は町を守って戦っている間か。
static func lines(run: RunState, area_id := "", raid := false) -> Array[String]:
	if raid:
		return ["ハナとおばあさんを守る"]
	if run.cleared:
		return []
	if not Story.midpoint(run):
		if TownRaid.due(run):
			return ["町へ戻る"]
		var left := run.seal_bosses_left()
		if left > 0:
			return ["四つの地方のぬしを倒す %d/%d" % [RunState.REGION_BOSSES.size() - left, RunState.REGION_BOSSES.size()]]
		return ["塔の最上階を目指す"] if area_id.begins_with("tw_") else ["塔へ向かう（町の南西の門）"]
	var out: Array[String] = []
	if not RegionMemory.all_seen(run.flags):
		if RegionMemory.due(run, area_id) != "":
			out.append("この近くに、見覚えがある")
		else:
			out.append("四つの地方を確かめる %d/%d" % [RegionMemory.seen_count(run.flags), RegionMemory.PLACES.size()])
	if not run.is_boss_defeated(Story.GUARDIAN):
		if area_id.begins_with("mv_") and run.inventory.count(Story.KEEPSAKE) == 0:
			out.append("古砦の霧を払う紋章を探す")
		else:
			out.append("霧の谷の古砦へ行く")
	if not out.is_empty():
		return out
	if not run.tower_resolved():
		return ["塔の門の前のミナと話す"]
	var got := Story.fragment_count(run.flags)
	if run.flags.get(Story.BAD_END_FLAG, false) and got < Story.FRAGMENTS.size():
		return ["記憶のかけらを集める %d/%d" % [got, Story.FRAGMENTS.size()]]
	return ["塔の最上階へ行く"]

## 全体マップに印を付けるエリア（行く所が1つに決まっているときだけ。ぬしのいるエリアは自分で見つける）。
static func areas(run: RunState) -> Array:
	if run.cleared:
		return []
	if not Story.midpoint(run):
		if TownRaid.due(run):
			return ["town"]
		return ["tw_3"] if run.seal_bosses_left() == 0 else []
	var out := RegionMemory.unseen_areas(run.flags)
	if not run.is_boss_defeated(Story.GUARDIAN):
		out.append(Story.KEEPSAKE_AREA if run.inventory.count(Story.KEEPSAKE) == 0 else "mv_5")
	if not out.is_empty():
		return out
	if not run.tower_resolved():
		return ["town"]
	if run.flags.get(Story.BAD_END_FLAG, false) and Story.fragment_count(run.flags) < Story.FRAGMENTS.size():
		return []  # かけらの印は WorldMapView.fragment_marks が出す
	return ["tw_4"]
