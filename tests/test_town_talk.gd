extends GutTest
## 町の人は、話をするだけ（2027-01-03 頼みごとをなくした）。

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	return f

func _stand_by(f, p: Dictionary) -> bool:
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var c: Vector2i = p["cell"] + d
		if not f.map.is_wall(c) and not f.map.is_water(c):
			f.player.mover.place(c)
			return f.person_here() == p
	return false

## どの人に何度話しても、引き受けるかを聞かれない。
func test_nobody_asks_for_a_favor() -> void:
	var f = _field()
	for b in RunState.REGION_BOSSES:
		f.run.on_boss_killed(b, 0)
	f.run.flags[TownRaid.DONE] = true
	var talked := 0
	for area_id in Story.PEOPLE:
		if f.world.area(area_id) == null:
			continue
		f.enter_area(area_id, f.world.area(area_id).size() / 2)
		for p in f._people:
			if Story.is_object(p["person"]["look"]) or not _stand_by(f, p):
				continue
			for n in 4:
				if not f.try_talk() or FieldScenes.playing(f):
					break
				for i in 40:
					if not f.dialogue.is_open():
						break
					assert_true(f.dialogue.options.is_empty(), "%s の %s" % [area_id, p["person"]["id"]])
					f.dialogue.advance()
				talked += 1
			if FieldScenes.playing(f):
				f.cutscene.skip_all()
	assert_gt(talked, 20)

## 前の版で引き受けていた頼みごとの印がセーブに残っていても、ふつうに遊べる。
func test_old_saves_with_favors_still_work() -> void:
	var f = _field()
	f.run.flags.merge({"req:hana_yarn": "on", "req_base:hana_yarn": 0, "req:granny_herb": "done", "req_wait:granny": true})
	f.run.add_feat("request", 3)
	f.enter_area("town", f.area.size() / 2)
	var hana: Array = f._people.filter(func(p): return p["person"]["id"] == "hana")
	assert_true(_stand_by(f, hana[0]))
	var heard := []
	for i in 3:
		assert_true(f.try_talk())
		heard.append(f.dialogue.pages.duplicate())
		for j in 10:
			f.dialogue.advance()
	assert_eq(heard[0], Story.lines(hana[0]["person"], {}))
	assert_eq(heard[1], hana[0]["person"]["chat"][0])
	assert_eq(heard[2], hana[0]["person"]["chat"][1])

func test_the_record_has_no_favors() -> void:
	for t in JournalPanel.TAB_NAMES.values():
		assert_ne(t, "頼みごと")
	for a in Achievements.LIST:
		assert_false(String(a[2]).contains("頼みごと"), a[0])
