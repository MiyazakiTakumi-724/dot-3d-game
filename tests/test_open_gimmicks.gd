extends GutTest
## 仕掛けの囲いをなくす（2026-12-29、ユーザーの「仕掛けの囲いが戦いにくくしている」）。
## 宝は壁の部屋の中でなく、仕掛けそのもの（岩の中・かご・高台・池）にあり、まわりは回りこめる平らな地面。

const FieldScene := preload("res://scenes/field.tscn")

var world: WorldMap

func before_all():
	world = Continent.build()

func _closed(a: AreaDef) -> HeightMap:
	var m: HeightMap = Continent.load_map(a)[0]
	for g in a.gimmicks:
		g.close(m)
	return m

## 仕掛けが守っている宝の番号（なければ -1）。新しい仕掛けはデータに宝のマスがある（2026-12-29）。
func _prize(a: AreaDef, g: Gimmick) -> int:
	if g.prize != Gimmick.NONE:
		for i in a.pickups.size():
			if a.pickups[i][0] == g.prize:
				return i
	var best := -1
	var near := 1.5
	for i in a.pickups.size():
		for c in g.cells + g.guard:
			var d := Vector2(a.pickups[i][0] - c).length()
			if d < near and (g.cells + g.guard).any(func(o): return Vector2(a.pickups[i][0] - o).length() < 1.1):
				near = d
				best = i
	return best

func _each(f: Callable) -> int:
	var n := 0
	for id in world.ids():
		var a := world.area(id)
		var m := _closed(a)
		for g in a.gimmicks:
			var i := _prize(a, g)
			if i >= 0:
				n += 1
				f.call(a, m, g, i)
	return n

func _solid(a: AreaDef, m: HeightMap, g: Gimmick, i: int) -> Dictionary:
	var body := {a.pickups[i][0]: true}
	for c in g.cells + g.guard + g.trigger:
		body[c] = true
	if m.is_water(a.pickups[i][0] + Vector2i(1, 1)):  # 池は 3×3
		for y in range(-1, 2):
			for x in range(-1, 2):
				body[a.pickups[i][0] + Vector2i(x, y)] = true
	return body

func test_every_kind_still_has_its_gimmicks():
	assert_eq(_each(func(_a, _m, _g, _i): pass), 40, "宝を守る仕掛けの数は、囲いがあったときと同じ")

func test_no_walls_around_a_gimmick():
	_each(func(a: AreaDef, m: HeightMap, g: Gimmick, i: int):
		var body := _solid(a, m, g, i)
		var hs := {}
		for c: Vector2i in body:
			for y in range(-1, 2):
				for x in range(-1, 2):
					var n := c + Vector2i(x, y)
					if body.has(n):
						continue
					assert_true(m.in_bounds(n) and not m.is_wall(n) and not m.is_water(n) and not m.is_void(n), "%s %s のまわりは歩ける" % [g.id, n])
					hs[m.get_height(n)] = true
		# 高さのちがいで解く仕掛け（段の上から落とす・足場を登る・谷にかける・遠くへ飛ばす・離れた2つの門）は、段のそばにある
		if g.kind not in [Gimmick.Kind.PLATE, Gimmick.Kind.CRYSTAL, Gimmick.Kind.TREE, Gimmick.Kind.LAUNCH, Gimmick.Kind.ARCH]:
			assert_eq(hs.size(), 1, "%s のまわりは同じ高さ" % g.id))

## 仕掛けの近くには敵がいない（敵のまわりは広く空ける）
func test_gimmicks_are_away_from_enemies():
	_each(func(a: AreaDef, m: HeightMap, g: Gimmick, i: int):
		for c: Vector2i in _solid(a, m, g, i):
			for e in a.enemies:
				var d: Vector2i = (e[0] - c).abs()
				assert_gte(maxi(d.x, d.y), 4, "%s と敵 %s" % [g.id, e[0]]))

## ひびの岩は、まわりのどこに立っても上から鉄球を落とせる
func test_crack_can_be_broken_from_any_side():
	_each(func(a: AreaDef, m: HeightMap, g: Gimmick, _i: int):
		if g.kind == Gimmick.Kind.CRACK:
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				assert_eq(m.get_height(g.cells[0] + d), m.get_height(g.cells[0]) + 1, a.id))

## 閉じている間は、となりに立っても宝を取れない。鉤縄でも高台へ上がれない
func test_prize_cannot_be_taken_while_closed():
	var f = FieldScene.instantiate()
	add_child_autofree(f)
	f.run.inventory.add(Hook.ID)
	for id in world.ids():
		var a := world.area(id)
		var todo := []
		for g in a.gimmicks:
			if _prize(a, g) >= 0:
				todo.append(g)
		if todo.is_empty():
			continue
		f.enter_area(id, a.exits[0].cells(a.size())[0])
		for g: Gimmick in todo:
			if g.kind == Gimmick.Kind.THIEF:
				continue  # さわれば つかまる（test_field_gimmicks.gd）
			if g.kind == Gimmick.Kind.ARCH:  # 門が重ならない向き
				f.camera.angle = TwinArch.view_angle(HeightMap.cell_center(g.cells[0]), HeightMap.cell_center(g.cells[1])) + PI / 2
			var i := _prize(a, g)
			var at: Vector2i = a.pickups[i][0]
			var body := _solid(a, f.map, g, i)
			for c: Vector2i in body:  # まわりのどこからでも、宝へ向かって歩いてみる
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.ONE, -Vector2i.ONE]:
					if body.has(c + d):
						continue
					f.player.mover.place(c + d)
					for k in 12:
						f.player.mover.move((HeightMap.cell_center(at) - f.player.mover.pos).limit_length(2.0))
					f._play_step()
					assert_true(f._pickup_nodes.has(i), "%s 歩いて拾えない" % g.id)
					assert_ne(f.chest_here(), i, "%s F で開かない" % g.id)
			for c in g.guard:
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var n: Vector2i = c + d * 2
					if g.guard.has(n) or g.cells.has(n) or f.map.is_wall(n):
						continue
					f.player.mover.place(n)
					f.hook.cooldown = 0.0
					assert_false(f.use_hook(f.camera.world_to_screen(HeightMap.cell_center(c), f.map.get_height(c) * StackSprite.LEVEL_PX)), "%s 鉤縄" % g.id)
			f._hook_pull = {}
			f.open_gimmick(g)
			for k in 20:  # おりが飛んで着くまで
				f.gims.step(f, 0.05)
			f.player.mover.place(at)
			f._play_step()
			assert_true(not f._pickup_nodes.has(i) or f.chest_here() == i, "%s 開けたら取れる" % g.id)
