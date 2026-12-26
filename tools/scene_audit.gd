extends SceneTree
## イベントシーンの、話していない人の点検（2026-12-26）。全部の場面を最後まで流し、だれかが話すとき・大きなことが起きたときに、
## 画面の中で そっちを向いていない人を出す。わざと そむけている人もいるので、出たものを見て、場面を直すか決める。
## --turned を付けると、聞く決まり（SceneListen）で向きを変えた人も出す。
##   godot --headless --fixed-fps 20 -s tools/scene_audit.gd [-- --only=prologue,mt_after] [--part=1/4]
## --hidden を付けると、手前の高い地面に足もとがかくれている人・物も出す（「かくれた: id(px)」。舞台の立つ所か、カメラの向きを直す）。
## 出る行：「場面 手の番号 できごと → 向いていない人」。

## 場面 → 流すエリア（書いていない場面は町）
const AREAS := {"home": "mv_2", "sena_fort": "mv_4", "sena_tower": "tw_1", "king_intro": "mv_5", "bright_intro": "tw_4", "king_fall": "mv_5", "garde": "mv_5", "garde_late": "mv_5",
	"bad_end": "tw_4", "true_prelude": "tw_4", "cs_truth": "gr_t", "boss_beat": "mv_5"}
const REGION := {"tale": "2", "truth": "2", "show": "2", "hide": "2", "memory": "4", "after": "5"}
## 見るべき できごと（音）
const LOUD := ["roar", "howl", "boss_die"]

var f
var scene := ""
var last := []
var n := 0
var show_turned := "--turned" in OS.get_cmdline_user_args()
var show_hidden := "--hidden" in OS.get_cmdline_user_args()

func _init() -> void:
	_run()

func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return default

static func area_of(id: String) -> String:
	if AREAS.has(id):
		return AREAS[id]
	if StoryRegions.has(id):
		return "%s_%s" % [id.get_slice("_", 0), REGION[id.get_slice("_", 1)]]
	return "town"

func _run() -> void:
	await process_frame
	var ids: Array = StoryScenes.all_ids()
	if _arg("only", "") != "":
		ids = Array(_arg("only", "").split(","))
	var part := _arg("part", "1/1").split("/")
	for i in ids.size():
		if i % int(part[1]) == int(part[0]) - 1:
			await _one(ids[i])
	print("点検おわり")
	quit()

func _one(id: String) -> void:
	scene = id
	last = []
	n = 0
	f = load("res://scenes/field.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.enter_area(area_of(id), Continent.START_CELL)
	f.cutscene.auto = true
	f.cutscene.began.connect(_on_step)
	f._debug_scene(id)
	for i in 6000:
		if f.cutscene.mode in [Cutscene.Mode.NONE, Cutscene.Mode.HOLDING]:
			break
		f.cutscene.step(0.05)
	f.queue_free()
	await process_frame

func _on_step(step: Array) -> void:
	n += 1
	_look_back()
	last = step

## 大きなことが起きて、0.6秒ぐらいたっても向いていない人を見る（次の手が始まる時に、前の手を調べる）
func _look_back() -> void:
	if last.is_empty():
		return
	match last[0]:
		"say":
			_check(last)
			if show_hidden:
				_check_hidden("%s「%s」" % [last[1], String(last[2]).replace("\n", "")])
		"spawn":
			if SceneListen.is_person(last[2]) or last[2] in ["king", "wolf", "knight", "snake", "giant"]:
				_report("%s が あらわれた" % last[1], last[1])
		"pose":
			if last[2] in ["down", "sword"]:
				_report("%s が %s" % [last[1], "たおれた" if last[2] == "down" else "ふりかぶった"], last[1])

func _check(step: Array) -> void:
	if f != null and is_instance_valid(f) and f.cutscene._actors.has(step[1]):
		if show_turned and not f.cutscene.turned.is_empty():
			print("%s\t%d\t%s「%s」\t向いた: %s" % [scene, n, step[1], String(step[2]).replace("\n", ""), " ".join(f.cutscene.turned)])
			f.cutscene.turned = []
		_report("%s「%s」" % [step[1], String(step[2]).replace("\n", "")], step[1])

func _report(what: String, id: String) -> void:
	var c: Cutscene = f.cutscene
	if not c._actors.has(id) or c._fade_rect.color.a > 0.6:
		return
	var at: Vector2 = c.actor(id).pos
	var away := []
	for a: SceneActor in c._same_world(id):
		if a.id != id and absf(a.pos.x - c._cam.x) < 170.0 and absf(a.pos.y - c._cam.y) < 110.0 and SceneListen.looks_away(a, at):
			away.append(a.id)
	if not away.is_empty():
		print("%s\t%d\t%s\t→ %s" % [scene, n, what, " ".join(away)])

## 画面の中で、手前の高い地面に 3px より多く かくれている人・物
func _check_hidden(what: String) -> void:
	var c: Cutscene = f.cutscene
	if c._map == null or c._fade_rect.color.a > 0.6 or c.flat != null and c.flat.is_on():
		return
	var out := []
	for id: String in c._actors:
		var a: SceneActor = c.actor(id)
		var at: Vector2 = c.camera.world_to_screen(a.pos, a.height * StackSprite.LEVEL_PX)
		if a.hidden or a.alpha < 0.5 or a.is_walking() or not Rect2(8, 14, 304, 150).has_point(at):
			continue
		var px := covered_px(a, c._map, c.camera.screen_dir_to_world(Vector2.DOWN))
		if px > 3.0:
			out.append("%s(%d)@%s" % [id, px, (a.pos / 16.0).snapped(Vector2.ONE * 0.1)])
	if not out.is_empty():
		print("%s\t%d\t%s\tかくれた: %s" % [scene, n, what, " ".join(out)])

## 足もとの上に、手前（toward の向き）の高い地面が何 px かぶさるか
static func covered_px(a: SceneActor, map: HeightMap, toward: Vector2) -> float:
	var most := 0.0
	for side in [-5.0, 0.0, 5.0]:  # 体の はばも見る
		for d in range(2, 48, 2):
			var cell := HeightMap.world_to_cell(a.pos + toward * d + toward.orthogonal() * side)
			if map.in_bounds(cell):
				most = maxf(most, (map.get_height(cell) - a.height) * StackSprite.LEVEL_PX - d)
	return most
