extends GutTest
## 灯りの村の跡でガルドと戦う（2026-12-27、ユーザーの決定）。場面で見せる村と、歩いて戦う村が、同じ形であること。

const Continent := preload("res://scripts/areas/continent.gd")
const Reach := preload("res://tests/helpers/reach.gd")

var area: AreaDef
var map: HeightMap

func before_all():
	area = Continent.build().area(VillagePlaces.AREA)
	map = Continent.load_map(area)[0]

func _shut(m: HeightMap, c: Vector2i) -> bool:
	return m.is_wall(c) or m.get_blocker(c) != HeightMap.Blocker.NONE

## 場面の舞台（SceneSets の ruin）と、歩ける地図は、1マスずつ同じ
func test_field_is_the_same_village_as_the_scenes():
	var set_map := HeightMap.new(Vector2i(SceneSets.VILLAGE[0].length(), SceneSets.VILLAGE.size()))
	Terrain.parse_layers(SceneSets.RUIN_H, SceneSets.RUIN, set_map)
	var bad := []
	for y in set_map.size.y:
		for x in set_map.size.x:
			var c := Vector2i(x, y)
			var f := VillagePlaces.field_cell(c)
			if set_map.is_void(c):
				if not map.is_void(f) and y > 0:
					bad.append([c, "島の外"])
				continue
			if map.is_void(f) or map.get_height(f) != set_map.get_height(c) + VillagePlaces.LIFT or _shut(map, f) != _shut(set_map, c):
				bad.append([c, map.get_height(f), set_map.get_height(c)])
	assert_eq(bad, [], "場面と戦う所の、形がちがうマス")

## 裏口から入り、広場まで歩いて行ける。王は、広場のもえつきた火のそばで待つ
func test_king_waits_at_the_dead_fire():
	assert_eq(area.bosses[0][0], VillagePlaces.field_cell(VillagePlaces.KING))
	var from := VillagePlaces.field_cell(VillagePlaces.GATE)
	assert_false(_shut(map, from), "裏口は通れる")
	var reach := Reach.reachable(map, MovementRules.new(), from)
	assert_true(reach.has(area.bosses[0][0]), "裏口から広場へ")
	for ex in area.exits:
		for c in ex.cells(area.size()):
			assert_true(reach.has(c), "出口から裏口へ %s" % c)
	assert_lt(Vector2(VillagePlaces.KING).distance_to(VillagePlaces.FIRE), 4.0)

## くずれた家のがれきは、鉄球を落とせる高い足場。どれも登れて、下りられる
func test_burnt_houses_are_footholds():
	var reach := Reach.reachable(map, MovementRules.new(), area.bosses[0][0])
	var floor_h := map.get_height(area.bosses[0][0])
	var high := {}
	for r in VillagePlaces.HOUSES:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := VillagePlaces.field_cell(Vector2i(x, y))
				if reach.has(c) and map.get_height(c) >= floor_h + 2:
					high[r] = high.get(r, 0) + 1
	assert_gte(high.size(), 4, "登れるがれきが4つ以上 %s" % high)
	for r in high:
		assert_gte(high[r], 3, "立てるマス %s" % r)

## お守りは、にげた道の、裏口のすぐ外（mv_4 の南の出口のそば）で拾う
func test_charm_lies_outside_the_back_gate():
	var road := Continent.build().area("mv_4")
	var found := []
	for p in road.pickups:
		if p[1] == Story.KEEPSAKE:
			found.append(p[0])
	assert_eq(found.size(), 1, "お守りは1つ")
	if found.is_empty():
		return
	var exit: ExitDef = road.exits.filter(func(e): return e.target == VillagePlaces.AREA)[0]
	var d := INF
	for c in exit.cells(road.size()):
		d = minf(d, Vector2(c).distance_to(Vector2(found[0])))
	assert_between(d, 3.0, 8.0, "出口のそば（出口の上ではない）")
	for p in Continent.build().area("mv_2").pickups:
		assert_ne(p[1], Story.KEEPSAKE, "谷のたき火には もうない")

## お墓は、場面と同じ所にある（父と母は となりどうし）
func test_graves_stand_where_the_scenes_show_them():
	var at := {}
	for p in Story.PEOPLE[VillagePlaces.AREA]:
		if p.has("cell"):
			at[p["id"]] = p["cell"]
	assert_eq(at.get("grave_dan"), VillagePlaces.field_cell(VillagePlaces.GRAVE_DAN))
	assert_eq(at.get("grave_lina"), VillagePlaces.field_cell(VillagePlaces.GRAVE_LINA))
	assert_eq(at.get("grave_all"), VillagePlaces.field_cell(VillagePlaces.GRAVE_ALL))
	assert_eq(VillagePlaces.GRAVE_LINA - VillagePlaces.GRAVE_DAN, Vector2i(1, 0))

## 「砦」はもうない。言葉にも残さない
func test_no_keep_in_the_words():
	var hits := []
	for path in ["scripts/rules", "scripts/game", "scripts/areas"]:
		for f in DirAccess.get_files_at("res://" + path):
			if not f.ends_with(".gd"):
				continue
			for line in FileAccess.get_file_as_string("res://%s/%s" % [path, f]).split("\n"):
				if "砦" in line:
					hits.append("%s: %s" % [f, line.strip_edges().left(60)])
	assert_eq(hits, [])

## 裏口をくぐると、あの日の村。広場の王に近づくまで、王は動かない
func test_king_waits_until_the_hero_reaches_the_square():
	assert_eq(StoryScenes.on_spot(VillagePlaces.AREA, Vector2i(11, -2), {}, true, false), "", "裏口の外")
	assert_eq(StoryScenes.on_spot(VillagePlaces.AREA, VillagePlaces.GATE, {}, true, false), "home")
	var seen := {StoryScenes.seen_flag("home"): true}
	assert_eq(StoryScenes.on_spot(VillagePlaces.AREA, Vector2i(12, 3), seen, true, false), "")
	assert_eq(StoryScenes.on_spot(VillagePlaces.AREA, Vector2i(14, 5), seen, true, true), "king_intro")
	assert_eq(StoryScenes.on_spot(VillagePlaces.AREA, Vector2i(14, 5), seen, false, false), "", "もう倒した")
	assert_eq(StoryScenes.on_spot("mv_4", Vector2i(12, 3), {}, false, false), "")
	var gate := HeightMap.cell_center(VillagePlaces.field_cell(VillagePlaces.GATE))
	assert_gt(gate.distance_to(HeightMap.cell_center(area.bosses[0][0])), FieldScenes.KING_NEAR, "裏口では、まだ気づかれない")

func test_walking_in_plays_both_scenes():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area(VillagePlaces.AREA, Vector2i(18, 1))
	f.scenes_on = true
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing())
	f.player.mover.place(VillagePlaces.field_cell(VillagePlaces.GATE))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "home")
	f.cutscene.skip_all()
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing())
	assert_false(f.bosses[0].active, "王は、まだ気づいていない")
	f.player.mover.place(VillagePlaces.field_cell(Vector2i(14, 3)))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "king_intro")
	f.cutscene.skip_all()
	for id in ["grave_dan", "grave_lina", "grave_all"]:
		assert_false(FieldScenes.person(f, id).is_empty(), id)

## 闇の王を倒すと、広場の火が ともる
func test_fire_is_lit_after_the_king_falls():
	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area(VillagePlaces.AREA, Vector2i(18, 1))
	var before: int = f._home_lights.size()
	f.bosses[0].walker.take_damage(99999)
	for i in 10:
		f._process(0.1)
	assert_eq(f._home_lights.size(), before + 1)
	f.enter_area(VillagePlaces.AREA, Vector2i(18, 1))
	assert_eq(f._home_lights.size(), 1, "もどって来ても、ともっている")
