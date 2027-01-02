extends SceneTree
## 場面を流して、せりふごとに1枚ずつ写し、1枚の絵に並べる（2026-12-29。絵を入れかえたあとの見直し用）。
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 -s tools/scene_shots.gd -- --only=mina_gate,mt_after --out=/tmp/shots
## --from=60・--to=70（何番目のせりふから、どこまで写すか）
## --every=1（せりふ いくつごとに写すか）・--cols=4・--scale=1（1で640×360の半分、2でそのまま）

func _init() -> void:
	_run()

func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return default

var _n := 0
var _want := false

func _run() -> void:
	await process_frame
	var dir := _arg("out", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(dir)
	for id in _arg("only", "").split(","):
		var f = load("res://scenes/field.tscn").instantiate()
		root.add_child(f)
		await process_frame
		var area: String = load("res://tools/scene_audit.gd").area_of(id)
		f.enter_area(area, Continent.START_CELL)
		f.cutscene.auto = true
		_n = 0
		_want = false
		f.cutscene.began.connect(_on_step)
		f._debug_scene(id)
		var shots: Array[Image] = []
		var wait := 0
		for i in 9000:
			if f.cutscene.mode in [Cutscene.Mode.NONE, Cutscene.Mode.HOLDING] or (_n > int(_arg("to", "9999")) and not _want):
				break
			for k in 12 if _n < int(_arg("from", "1")) - 1 else 3:  # 写すとき以外は、早送り
				if not _want and f.cutscene.mode != Cutscene.Mode.NONE:
					f.cutscene.step(0.05)
			RenderingServer.render_loop_enabled = _want and wait >= 9  # 写す直前の5コマだけ描く（速くする。--fixed-fps が要る。GPUParticles を使うようになったら外す）
			await process_frame
			if _want:
				wait += 1
				if wait >= 14:  # 話し始めて0.5秒ほどたった所
					var img := root.get_viewport().get_texture().get_image()
					if _arg("scale", "1") == "1":
						img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
					img.convert(Image.FORMAT_RGBA8)
					shots.append(img)
					wait = 0
					_want = false
		_save(shots, "%s/%s.png" % [dir, id.replace(":", "_")])
		f.queue_free()
		await process_frame
	quit()

func _on_step(step: Array) -> void:
	if String(step[0]).trim_suffix("&") == "say":
		_n += 1
		if _n >= int(_arg("from", "1")) and _n <= int(_arg("to", "9999")) and (_n - 1) % int(_arg("every", "1")) == 0:
			_want = true

func _save(shots: Array[Image], path: String) -> void:
	if shots.is_empty():
		print("なし ", path)
		return
	var cols := int(_arg("cols", "5"))
	var s := shots[0].get_size()
	var all := Image.create(s.x * cols, s.y * ceili(shots.size() / float(cols)), false, Image.FORMAT_RGBA8)
	for i in shots.size():
		all.blit_rect(shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % cols, i / cols) * s)
	all.save_png(path)
	print(path, " ", shots.size(), "枚")
