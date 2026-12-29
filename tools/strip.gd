extends SceneTree
## 動きを、こま送りで1枚の絵に並べる（2026-12-29）。ゲームをそのまま動かして、主人公・敵・ぬしのまわりを切り取る。
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tools/strip.gd -- --out=/tmp/a.png --who=hero --do=slash,slash,slash
## who：hero・enemy:<種類の名前>[:elite の id]・boss（--area のぬし）・person:<人の id>
## do ：（hero）slash・spin・cast・drink・shoot・release・hurt・die・walk、（boss・enemy）なにも書かなければ、主人公と戦う
## --area・--angle・--every=3（何フレームごとに写すか）・--count=30・--cols=10・--box=128（切り取る大きさ、本当の px）・--zoom=2・--hold=2・--wait=30（写しはじめるまで）
## --far=3（主人公との間のマス）・--phase=2（ぬしの2段目）・--moves（そのとき使った技も出す）

var f
var shots: Array = []

func _init() -> void:
	_run()

func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return default

func _run() -> void:
	await process_frame
	seed(int(_arg("seed", "1")))
	SaveGame.dir = "user://strip/"
	f = load("res://scenes/field.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.rng.seed = 1
	var who := _arg("who", "hero").split(":")
	f.run.stats.add_exp(300)
	for id in [_arg("sword", "sword_1"), "bow_1", _arg("staff", "staff_fire_3"), _arg("armor", "armor_1")]:
		f.run.inventory.equipment.gain(id)
		f.run.inventory.equipment.equip(id)
	f.enter_area(_arg("area", "hills"), Array(f.world.area(_arg("area", "hills")).entry_safe_cells().keys())[0])
	f.apply_stats()
	f.hotbar.select_slot(int(_arg("hold", "2")), f.run.inventory.equipment)
	f.camera.angle = float(_arg("angle", "0"))
	var target: Node2D = f.player
	var far := int(_arg("far", "3"))
	match who[0]:
		"hero":
			_place(_open_cell(3))
			for e in f.enemies:
				e.walker.hp = 0
		"enemy":
			var c := _open_cell(far + 1)
			_place(c)
			for e in f.enemies.duplicate():
				e.queue_free()
			f.enemies.clear()
			var kind: int = EnemyKind.Kind[who[1].to_upper()]
			target = f.spawn_minion(kind, f.player.mover.pos + Vector2(far * 16, 0))
			target.walker.max_hp = 9999
			target.walker.hp = 9999
			if who.size() > 2:
				FieldElite.make(f, target, who[2])
		"boss":
			target = f.bosses[int(who[1]) if who.size() > 1 else 0]
			_place(HeightMap.world_to_cell(target.walker.pos) + Vector2i(0, far))
			target.wake()
			if _arg("phase", "1") == "2":
				target.walker.hp = int(target.walker.max_hp * 0.4)
		"person":
			for p in f._people:
				if p["person"]["id"] == who[1]:
					target = p["node"]
					_place(p["cell"] + Vector2i(0, 2))
	f.mana.value = 999.0
	f._title_time = 0.0
	for c in f.get_children():  # 文字やいのちのバーは消す
		if c is CanvasLayer and c.layer >= 2:
			c.visible = false
	for i in int(_arg("wait", "20")):
		await process_frame
	var acts := Array(_arg("do", "").split(",", false))
	var every := int(_arg("every", "3"))
	var gap := int(_arg("gap", "16"))
	var count := int(_arg("count", "30"))
	for i in count * every:
		if not acts.is_empty() and i % gap == 0:
			_do(acts.pop_front())
		f.player.set_hp(maxi(f.player.hp, 5))
		await process_frame
		if i % every == 0 and is_instance_valid(target):
			_shot(target)
	if "--moves" in OS.get_cmdline_user_args() and is_instance_valid(target) and "moves_used" in target:
		print("技：", target.moves_used)
	_save()
	quit()

func _place(c: Vector2i) -> void:
	f.player.mover.place(c)

## 主人公のいる所から、平らで広いマスをさがす。
func _open_cell(r: int) -> Vector2i:
	var best: Vector2i = f.player.mover.cell()
	for y in range(2, f.map.size.y - 2):
		for x in range(2, f.map.size.x - 2):
			var ok := true
			for dy in range(-2, 3):
				for dx in range(-2, r + 1):
					var c := Vector2i(x + dx, y + dy)
					if not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.is_water(c) or f.map.get_height(c) != f.map.get_height(Vector2i(x, y)):
						ok = false
			if ok:
				return Vector2i(x, y)
	return best

func _do(a: String) -> void:
	var p = f.player
	match a:
		"slash": p.swing(false)
		"fall": p.swing(true)
		"spin": p.spin()
		"cast": p.anim.play_cast()
		"release": p.anim.play_release()
		"hurt": p.anim.play_hurt()
		"die": p.anim.play_die()
		"drink": p.anim.play_drink()
		"walk": Input.action_press("move_right")
		"walkdown": Input.action_press("move_down")
		"stop":
			for k in ["move_right", "move_down"]: Input.action_release(k)

func _shot(n: Node2D) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var b := int(_arg("box", "128"))
	var at: Vector2 = n.get_global_transform_with_canvas().origin
	var r := Rect2i(Vector2i(at) - Vector2i(b / 2, b * 3 / 4), Vector2i(b, b))
	var out := Image.create(b, b, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	out.blit_rect(img, r, Vector2i(maxi(0, -r.position.x), maxi(0, -r.position.y)))
	shots.append(out)

func _save() -> void:
	var cols := int(_arg("cols", "10"))
	var b := int(_arg("box", "128"))
	var z := int(_arg("zoom", "1"))
	var all := Image.create((b + 2) * cols, (b + 2) * ceili(shots.size() / float(cols)), false, Image.FORMAT_RGBA8)
	for i in shots.size():
		all.blit_rect(shots[i], Rect2i(0, 0, b, b), Vector2i(i % cols, i / cols) * (b + 2))
	all.resize(all.get_width() * z, all.get_height() * z, Image.INTERPOLATE_NEAREST)
	all.save_png(_arg("out", "/tmp/strip.png"))
	print(_arg("out", "/tmp/strip.png"), " ", all.get_size())
