extends SceneTree
## イベントシーンの、話していない人の点検（2026-12-26）。全部の場面を最後まで流し、だれかが話すとき・大きなことが起きたときに、
## 画面の中で そっちを向いていない人を出す。わざと そむけている人もいるので、出たものを見て、場面を直すか決める。
## --turned を付けると、聞く決まり（SceneListen）で向きを変えた人も出す。
##   godot --headless --fixed-fps 20 -s tools/scene_audit.gd [-- --only=prologue,mt_after] [--part=1/4]
## --hidden を付けると、手前の高い地面に足もとがかくれている人・物も出す（「かくれた: id(px)」。舞台の立つ所か、カメラの向きを直す）。
## --cut を付けると、話している人・感情の印が 画面から見切れている所だけを出す（「見切れ: id(px)」。2026-12-27）。
##   --over=0.1 で、短い見切れも出す（ふつうは0.35秒より長いもの）。
## --buried を付けると、体が高い地面・壁・家にめりこんでいる所だけを出す（「めりこみ: id(px)」。2026-12-27）。
## 出る行：「場面 手の番号 できごと → 向いていない人」。

## 場面 → 流すエリア（書いていない場面は町）
const AREAS := {"lord_shard": "gr_5", 
	"sena_tower": "tw_3", "king_intro": "tw_3", "king_reveal": "tw_3", "king_alone": "tw_3",
	"valley_truth": "mv_5", "bright_intro": "tw_4",
	"bad_end": "tw_4", "true_end": "tw_4", "cs_truth": "gr_t", "boss_beat": "mv_5",
}
const REGION := {"tale": "2", "truth": "2", "show": "2", "hide": "2", "memory": "4", "after": "5"}
## 見るべき できごと（音）
const LOUD := ["roar", "howl", "boss_die"]

var f
var scene := ""
var last := []
var n := 0
var show_turned := "--turned" in OS.get_cmdline_user_args()
var show_hidden := "--hidden" in OS.get_cmdline_user_args()
var show_cut := "--cut" in OS.get_cmdline_user_args()
var show_buried := "--buried" in OS.get_cmdline_user_args()
var _cut := {}  # 手の番号と人 → [秒, 見切れた px, 言葉]
var _seen_buried := {}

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
	_cut = {}
	_seen_buried = {}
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
		if show_cut:
			_look_cut()
			_look_headless()
		if show_buried and i % 4 == 0:
			_look_buried()
	for k in _cut:
		if _cut[k][0] > (1.0 if "足だけ" in k else float(_arg("over", "0.35"))):
			print("%s\t%s\t見切れ: %s(%.0f) %.1f秒 %s" % [scene, k.get_slice("|", 0), k.get_slice("|", 1), _cut[k][1], _cut[k][0], _cut[k][2]])
	f.queue_free()
	await process_frame

func _on_step(step: Array) -> void:
	n += 1
	if not (show_cut or show_buried):
		_look_back()
	elif show_hidden and not last.is_empty() and last[0] == "say":
		_check_hidden("%s「%s」" % [last[1], String(last[2]).replace("\n", "")])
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
			if SceneListen.is_person(last[2]) or last[2] in ["king", "king_torn", "wolf", "knight", "snake", "giant"]:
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
	for a: SceneActor in c.everyone():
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

## 話している人・印の出ている人が、画面の中に入っているか（ずれは足して数える。0.35秒より長いものを、場面の終わりに出す）。
## 聞いている人は、頭が帯や画面の上に切れているときだけ。
func _look_cut() -> void:
	var c: Cutscene = f.cutscene
	if c._fade_rect.color.a > 0.5 or c.free_camera:
		return
	var safe := c.safe_rect()
	for p in c.framed():
		var top: float = p["head"] if c._actors.has(p["id"]) and c.overlay.emote_held(c._actors[p["id"]]) else p["top"]  # まだ出ていない印は数えない
		var out := maxf(maxf(safe.position.y - top, safe.position.x - p["x0"]), p["x1"] - safe.end.x)
		if p["must"]:
			out = maxf(out, p["chest"] - safe.end.y)
		elif p["head"] >= safe.position.y - 2.0:
			continue
		if out < 1.5:
			continue
		var k := "%d|%s%s" % [n, p["id"], "" if p["must"] else "（聞く人）"]
		if not _cut.has(k):
			_cut[k] = [0.0, 0.0, " ".join(last.map(func(v): return str(v).replace("\n", ""))).left(60) if not last.is_empty() else ""]
		_cut[k][0] += 0.05
		_cut[k][1] = maxf(_cut[k][1], out)

## 頭だけが画面の外に出て、足もとだけが見えている人（画面のはしに立っている聞く人）。1秒より長いものを出す。
func _look_headless() -> void:
	var c: Cutscene = f.cutscene
	if c._fade_rect.color.a > 0.5 or c.free_camera:
		return
	var safe := c.safe_rect()
	for p in c.framed(true):
		var up: float = safe.position.y - p["head"]
		if up < 4.0 or p["feet"] < safe.position.y + 4.0 or p["feet"] - up > safe.end.y or p["x1"] < 6.0 or p["x0"] > 314.0:
			continue
		var k := "%d|%s（足だけ）" % [n, p["id"]]
		if not _cut.has(k):
			_cut[k] = [0.0, 0.0, " ".join(last.map(func(v): return str(v).replace("\n", ""))).left(60) if not last.is_empty() else ""]
		_cut[k][0] += 0.05
		_cut[k][1] = maxf(_cut[k][1], up)

## 立体の世界で、体（輪切り）が、自分より高い地面・壁・木・家のマスの中に入っている深さ（px）。
func _look_buried() -> void:
	var c: Cutscene = f.cutscene
	if c._map == null or c._fade_rect.color.a > 0.5 or c.flat != null and c.flat.is_on():
		return
	for id: String in c._actors:
		var s: ActorSprite = c._actors[id]
		var a := s.actor
		if a.hidden or a.alpha < 0.5 or a.is_walking():
			continue
		var px := buried_px(s, c._map)
		var k := "%s/%s/%s" % [id, a.pose, (a.pos / 16.0).snapped(Vector2.ONE * 0.1)]
		if px > 3.0 and not _seen_buried.has(k):
			_seen_buried[k] = true
			print("%s\t%d\tめりこみ: %s(%.0f) %s %s@%s" % [scene, n, id, px, a.look, a.pose, (a.pos / 16.0 - Vector2.ONE * 0.5).snapped(Vector2.ONE * 0.1)])

static func buried_px(s: ActorSprite, map: HeightMap) -> float:
	var a := s.actor
	var m := s.model()
	if m == null:
		return 0.0
	var most := 0.0
	var turn := a.facing.angle() - PI / 2
	var slices := m.slices()
	var own := HeightMap.world_to_cell(a.pos)
	for z in range(0, slices.size(), 6):
		var img: Image = slices[z]
		var up := z * s.voxel_scale + a.float_px
		for y in range(1, img.get_height(), 3):
			for x in range(1, img.get_width(), 3):
				if img.get_pixel(x, y).a < 0.5:
					continue
				var w := a.pos + ((Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(img.get_size()) * 0.5) * s.voxel_scale).rotated(turn)
				var c := HeightMap.world_to_cell(w)
				if c == own or not map.in_bounds(c) or map.is_void(c):
					continue
				var top := (map.get_height(c) - a.height) * StackSprite.LEVEL_PX + (20.0 if map.is_wall(c) else 0.0)
				if top <= up + 1.0:
					continue
				var box := Rect2(Vector2(c) * 16.0, Vector2(16, 16))
				var deep := minf(minf(w.x - box.position.x, box.end.x - w.x), minf(w.y - box.position.y, box.end.y - w.y))
				most = maxf(most, maxf(deep, (w - a.pos).length() - (w - a.pos).normalized().dot((box.get_center() - a.pos)) + 8.0 if deep > 6.0 else deep))
	return most
