extends SceneTree
## モックの背景を、本物のゲームから16の向きで写す（tools/dot_mock。ゲームには入れない）。
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/dot_mock/capture.gd -- --out=/tmp/mock/bg [--only=town] [--old] [--one]
## 人・敵・主人公・画面の文字を隠した絵を <場面>_<向き>.png に、--old なら今の模型を同じ場所に立たせた絵を <場面>_old_<向き>.png に書く。
## swap が true の場面は、木・茂み・岩も隠して、その場所を <場面>.json に書く（モックの絵を置くため）。

const LOOKS := {"mina": "mina", "sena": "hunter", "hana": "child", "miro": "smith", "granny": "granny", "bald": "elder", "lina": "lina", "dan": "dan"}
const FOES := {"slime": EnemyKind.Kind.WEAK, "goblin": EnemyKind.Kind.MELEE, "wolf": EnemyKind.Kind.WOLF}

var f

func _init() -> void:
	_run()

func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return default

func _run() -> void:
	await process_frame
	var out := _arg("out", "/tmp/mock/bg")
	DirAccess.make_dir_recursive_absolute(out)
	var scenes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/dot_mock/scenes.json"))
	f = load("res://scenes/field.tscn").instantiate()
	root.add_child(f)
	await process_frame
	var old := "--old" in OS.get_cmdline_user_args()
	for id in scenes:
		if _arg("only", id) != id:
			continue
		var sc: Dictionary = scenes[id]
		var hero: Array = sc["hero"]
		f.enter_area(sc["area"], Vector2i(int(hero[0]), int(hero[1])))
		for i in 30:
			await process_frame
		f.set_process(false)
		_hide_all()
		var props := _swap(sc) if sc["swap"] and not old else []
		if old and sc.has("fire"):
			f._bonfire_node.force_hidden = false
			f._bonfire_node.visible = true
			f._bonfire_node.set_process(true)
		var level: int = f.map.get_height(Vector2i(int(sc["focus"][0]), int(sc["focus"][1])))
		if old:
			_old(sc)
		f.camera.focus = Vector2(sc["focus"][0], sc["focus"][1]) * HeightMap.CELL_PX
		f.camera.focus_height = level * StackSprite.LEVEL_PX
		f.camera.locked = true
		var n := int(sc["steps"])
		for k in n:
			if "--one" in OS.get_cmdline_user_args() and k > 0:
				break
			f.camera.angle = wrapf(TAU * k / n, -PI, PI)
			for i in 4:
				await process_frame
				f.camera.angle = wrapf(TAU * k / n, -PI, PI)
				f.camera.shake_offset = Vector2.ZERO
				f._update_lights()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png("%s/%s_%s%02d.png" % [out, id, "old_" if old else "", k])
		if not old:
			var file := FileAccess.open("%s/%s.json" % [out, id], FileAccess.WRITE)
			file.store_string(JSON.stringify({"level": level, "props": props, "w": f.map.size.x, "h": f.map.size.y, "heights": _rows(false), "walk": _rows(true)}))
		f.set_process(true)
	quit()

func _hide_all() -> void:
	for c in f.get_children():
		if c is CanvasLayer and c != f.atmosphere:
			c.visible = false
	for n in [f.ball, f.player, f.heart_lights, f.aim_marker, f.aim_reticle]:
		n.set("force_hidden", true)
		n.visible = false
		n.set_process(false)
	for e in f.enemies + f.bosses:
		e.set_process(false)
		e.force_hidden = true
		e.visible = false
		GroundShadows.remove(e)
	# 地形でない物（人・宝箱・印・たき火など）は、みんな隠す
	for n in f._area_root.find_children("*", "CanvasItem", true, false):
		if n is StackSprite and not n.sort_by_cell or not n is StackSprite and n.get_child_count() > 0:
			continue
		if n is StackSprite:
			n.force_hidden = true
			GroundShadows.remove(n)
		n.visible = false
		n.set_process(false)
	for n in f.get_children():
		if n is Node2D and not n in [f.camera, f._area_root, f.atmosphere] and not n is ParallaxBackground:
			n.visible = false

## マスごとの高さ（0〜f、島の外は .）と、歩けるか（1 か 0）。
func _rows(walk: bool) -> Array:
	var rows := []
	for y in f.map.size.y:
		var r := ""
		for x in f.map.size.x:
			var c := Vector2i(x, y)
			if walk:
				r += "0" if f.map.is_void(c) or f.map.is_wall(c) or f.map.is_water(c) or f._deco.get(c, "") in ["tree", "pine", "bush", "rock", "house", "well"] else "1"
			else:
				r += "." if f.map.is_void(c) else "%x" % f.map.get_height(c)
		rows.append(r)
	return rows

## 木・茂み・岩を隠して、種類と場所を返す。
func _swap(sc: Dictionary) -> Array:
	var out := []
	for s in f._area_root.find_children("*", "", true, false):
		if not s is StackSprite or s.draw_bias != Terrain.DECO_BIAS:
			continue
		var c := HeightMap.world_to_cell(s.world_pos)
		var kind: String = f._deco.get(c, "")
		if kind in ["tree", "pine", "bush", "rock"] and Vector2(c).distance_to(Vector2(sc["focus"][0], sc["focus"][1])) < 17.0:
			s.force_hidden = true
			out.append([kind, c.x + 0.5, c.y + 0.5, s.base_height])
	return out

## 今の模型を、モックと同じ場所と向きに立たせる。
func _old(sc: Dictionary) -> void:
	for c in sc["chars"] + [["hero"] + sc["hero"]]:
		var m: VoxelModel
		var s := StackSprite.new()
		var who: String = c[0]
		s.outline_color = Player.OUTLINE_COLOR
		s.voxel_scale = Props.VOXEL_SCALE
		s.shadow_radius = 4.0
		if who == "hero":
			m = HeroModel.build("sword_1", "")
			s.voxel_scale = HeroModel.VOXEL_SCALE
		elif who in LOOKS:
			m = ActorModels.person(LOOKS[who])
		elif who in FOES:
			m = EnemyModels.model(FOES[who])
			s.voxel_scale = EnemyModels.DRAW_SCALE
			s.outline_color = Tint.ENEMY_OUTLINE
			s.shadow_radius = 7.5
		else:
			m = BossModels.model("闇の王")
			s.voxel_scale = BossModels.DRAW_SCALE
			s.outline_color = Tint.ENEMY_OUTLINE
			s.shadow_radius = 14.0
		s.camera = f.camera
		s.world_pos = Vector2(c[1], c[2]) * HeightMap.CELL_PX
		s.base_height = f.map.get_height(HeightMap.world_to_cell(s.world_pos))
		s.sort_by_cell = true
		s.sort_map = f.map
		s.draw_bias = 1
		s.always_redraw = true
		s.turn = Vector2(c[3], c[4]).angle() - PI / 2
		s.set_model(m)
		f._area_root.add_child(s)
		s.refresh()
