class_name Cutscene
extends Node
## イベントシーン（2026-12-22）。ストーリーを、文字だけでなく、人が歩く・向く・感情を見せる・カメラが動く場面で見せる。
## 進み方は SceneTimeline、人の動きは SceneActor、中身は StoryScenes。ここは絵と音とカメラを動かす。
##
## 場面には2種類ある。
## ・その場（set なし）：今いるエリアで演じる。主人公や町の人の代わりに ActorSprite を立て、終わったらその場所に戻す。
## ・舞台（stage 命令）：SceneSets の小さな箱庭へ切りかえる（昔の灯りの村、塔の上など）。終わると元のエリアに戻る。
##
## F・Space・Enter・クリックで次の言葉、Esc を2回で場面をとばす。とばしても、最後の形と done の中身は同じになる。
##
## 命令（steps。名前の終わりに & で待たない）：
## stage {set, air, actors, cam, angle, tone, bgm, dark（黒いまま始める）}／walk 人 先 [速さ]／face 人 先／say 人 言葉／emote 人 印 [秒]／hop 人 [回]／
## pose 人 姿／spawn 人 見た目 場所 [向き]／hide 人／show 人／vanish 人 秒／appear 人 秒／morph 人 見た目／float 人 px／shiver 人 秒／mount 人 乗る相手／place 人 先／
## ember 人 強さ [すぐか]（胸の小さな灯り。0 で消える。2026-12-26）／
## throw 元 先 [boulder か pebble] [秒]（物を投げる）／
## zoom 倍率 [秒]（寄り。止めるのは 1 か 2 にすると、ドットがそろう。2026-12-26）／
## look 角度 案内 [{tol, sec, light}]（遊ぶ人が自分でカメラを回して、その向きから見る。sec 秒迷ったら、ひとりでに回る）／
## go 先 案内 [{range, sec}]（遊ぶ人が主人公を歩かせて、そこまで行く。sec 秒たったら、ひとりでに歩く）／
## cam 先 [秒] [高さの段]／follow 人／turn 角度 [秒]／turn_to 向き [秒]／shake 強さ／flash 秒／fade 明るさ(0〜1) 秒／tone 濃さ 秒／title 言葉 秒／
## alone（その場の場面で、場面に出ていない町の人をかくす。夜のたき火のそばなど。終わると戻る。2026-12-26）／
## fx 種類 先（beam 光の柱・dark 闇の柱・ring 輪）／grains 先 色 [数] [広がり] [上がり] [秒]／flow 元 人 色 [数]／light 先 半径（0 で消す）／
## sfx 名前／bgm 名前／air 名前／call Callable
## 先・場所：Vector2（マス）・人の id・points の名前

signal ended

enum Mode { NONE, OPENING, PLAYING, HOLDING, CLOSING }

const FADE := 0.35
const TEXT_SPEED := 34.0  ## 1秒に出す文字の数
const TEXT_LIFT := 24.0  ## 下の言葉の箱に隠れないように、場面の間は絵を少し上へずらす（ゲームの px）
const AUTO_HOLD := 1.5  ## 自動で進めるとき（映像の確認）、言葉を出しきってから待つ秒

signal began(step: Array)  ## 1つの手が始まった（点検の道具 tools/scene_audit.gd が聞く）

var turned: Array = []  ## さいごの言葉で、話している人のほうへ向きを変えた人（点検の道具が使う）

var field: Node
var camera: StackCamera
var mode := Mode.NONE
var scene_id := ""
var box: DialogueBox
var overlay: SceneOverlay
## 場面の曲（"" なら変えない）
var music := ""
## 言葉を自動で進める（--movie）
var auto := false

var _world: Node2D  ## 人と舞台を置く所
var _set_root: Node2D
var _tone_rect: ColorRect
var _tone_mat: ShaderMaterial
var _fade_rect: ColorRect
var _title: Label
var _layers: Array[CanvasLayer] = []
var _timeline: SceneTimeline
var _actors := {}  # id → ActorSprite
var _people := {}  # id → field._people の1つ
var _points := {}
var _names := {}
var _map: HeightMap
var _on_set := false
var _away: Array = []  ## alone でかくした町の人の絵
var _staged := false  ## 舞台から始まる場面か（舞台の場面は stage から始める。その場の場面とは混ぜない）
var _skipping := false
var _hold := false
var _done := Callable()
var _t := 0.0
var _cam := Vector2.ZERO
var _cam_h := 0.0
var _cam_actor := ""
var _lift := 0.0
var _speaker := ""  ## いま話している人（言葉の箱が出ている間）
var _frame := Vector2.ZERO  ## 人と感情の印が見切れないように、絵をずらしている量（画面の px。SceneFrame）
var _frame_want := Vector2.ZERO
var _home_angle := 0.0
var _lights := {}
var _fx: Array = []  # [StackSprite, 残り秒, 全体の秒]
var _say_ready := false
## 遊ぶ人にカメラを回させている（field.gd がカメラの鍵を外す。2026-12-26）
var free_camera := false
var _zoom := 1.0
var _hint: Label
var _esc_armed := false
var _guard := 0.0
## 平らな絵の場面（2026-12-26 の見本。f_ で始まる命令）
var flat: FlatPlay

func setup(f: Node) -> void:
	field = f
	camera = f.camera
	process_priority = -10  # カメラを動かしてから、地面や人の絵が並ぶ（後だと1フレームずれて、地面が割れたり人が沈んだりする）
	_world = Node2D.new()
	_world.scale = Vector2.ONE * StackCamera.PIXEL_SCALE  # 親が Node なので、field の2倍を受けつがない
	add_child(_world)
	var low := _layer(10)
	flat = FlatPlay.new()
	flat.setup(self, low)
	_tone_rect = ColorRect.new()
	_tone_rect.size = Vector2(320, 180)
	_tone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tone_mat = ShaderMaterial.new()
	_tone_mat.shader = preload("res://scripts/render/scene_tone.gdshader")
	_tone_rect.material = _tone_mat
	_tone_rect.visible = false
	low.add_child(_tone_rect)
	overlay = SceneOverlay.new()
	overlay.camera = camera
	overlay.embers_at = _chest
	overlay.emote_cut = _emote_cut
	low.add_child(overlay)
	_fade_rect = ColorRect.new()
	_fade_rect.size = Vector2(320, 180)
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(_fade_rect)
	_title = UiText.label(true)
	_title.position = Vector2(10, 74)
	_title.size = Vector2(300, 32)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	low.add_child(_title)
	_hint = UiText.label()
	_hint.position = Vector2(10, 150)
	_hint.size = Vector2(300, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color("ffe9a8"))
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0, 0, 0, 0.82)
	plate.set_corner_radius_all(2)
	_hint.add_theme_stylebox_override("normal", plate)
	_hint.visible = false
	low.add_child(_hint)
	box = DialogueBox.new()
	box.setup()
	box.process_mode = Node.PROCESS_MODE_INHERIT
	box.scale = Vector2.ONE * StackCamera.PIXEL_SCALE
	add_child(box)
	box.set_process_input(false)  # 押したキーは、ここの _input が受ける

func _layer(n: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = n
	l.scale = Vector2.ONE * StackCamera.PIXEL_SCALE
	add_child(l)
	_layers.append(l)
	return l

func is_playing() -> bool:
	return mode != Mode.NONE

## 舞台（SceneSets）の上にいるか。
func on_set() -> bool:
	return _on_set

func stage_map() -> HeightMap:
	return _map

func actor(id: String) -> SceneActor:
	return _actors[id].actor if _actors.has(id) else null

func sprites() -> Array:
	return _actors.values()

## 場面を始める。scene：{steps, points {名前: マス}, people [id], names {id: 名前}, hold（終わっても最後の絵を残す）, black（黒い画面から始める）}
## done は、終わったとき（とばしたときも）に1回だけ呼ぶ。
func play(id: String, scene: Dictionary, done := Callable()) -> void:
	var chained := mode == Mode.HOLDING or _fade_rect.color.a >= 0.99
	if mode == Mode.HOLDING:
		_teardown()
	scene_id = id
	_done = done
	_hold = scene.get("hold", false)
	_points = scene.get("points", {})
	_names = scene.get("names", {})
	_skipping = false
	_esc_armed = false
	_cam_actor = ""
	_lift = 0.0
	_speaker = ""
	_frame = Vector2.ZERO
	_frame_want = Vector2.ZERO
	_home_angle = camera.angle
	_timeline = SceneTimeline.new(scene["steps"], self)
	mode = Mode.OPENING
	_t = 0.0
	_guard = 0.2
	overlay.clear()
	overlay.bars_want = 1.0
	_hide_ui(true)
	var first: Array = scene["steps"][0]
	_staged = first[0] == "stage"
	if _staged:
		_t = FADE if chained else 0.0  # 黒くしてから舞台へ
	else:
		_enter_place(scene.get("people", []))
		if scene.get("hide_bosses", false):  # 本物のボスの代わりに、場面の役者を立てる
			_show_bosses(false)
		if scene.get("black", false) or chained:
			_fade_rect.color.a = 1.0
		_t = FADE
	if _t >= FADE:
		mode = Mode.PLAYING
		_timeline.update(0.0)

## その場で演じる：主人公（hero）と people の人の代わりを立てる。
func _enter_place(people: Array) -> void:
	_map = field.map
	_on_set = false
	_cam = camera.focus
	_cam_h = camera.focus_height
	var p: Player = field.player
	_spawn("hero", "hero", p.mover.pos, p.mover.facing)
	p.force_hidden = true
	if field.ball.rules_ball.state == IronBall.State.HELD:
		field.ball.force_hidden = true
	for e in field._people:
		var id: String = e["person"]["id"]
		if not id in people:
			continue
		var n: StackSprite = e["node"]
		_people[id] = e
		_names[id] = e["person"]["name"]
		for c in ([e["cell"]] if not e.has("walker") else e["walker"].occupied()):
			field.map.set_blocker(c, HeightMap.Blocker.NONE)
		n.force_hidden = true
		_spawn(id, e["person"]["look"], n.world_pos, Vector2.from_angle(n.turn + PI / 2))

func _hide_ui(on: bool) -> void:
	if field.hud != null:
		field.hud.visible = not on
	if field._message != null:
		field._message.visible = not on
	if field._boss_bar != null and on:
		field._boss_bar.visible = false
	if field._popups != null:
		field._popups.visible = not on
	field.aim_marker.force_hidden = true
	field.aim_reticle.force_hidden = true

# ---------------------------------------------------------------- 毎フレーム

func _process(delta: float) -> void:
	if mode == Mode.NONE:
		return
	step(delta)

## 1フレーム進める（テストからも呼ぶ）。
func step(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_guard = maxf(0.0, _guard - real)
	match mode:
		Mode.OPENING:
			_t += real
			_fade_rect.color.a = clampf(_t / FADE, 0.0, 1.0)
			if _t >= FADE:
				mode = Mode.PLAYING
				_timeline.update(0.0)
		Mode.PLAYING:
			_timeline.update(real)
			if mode == Mode.PLAYING and _timeline.is_done():
				_end()
		Mode.CLOSING:
			_t += real
			_timeline.update(real)  # 歩き去る・消えるなど、待たない動きの続き
			_step_closing(real)
	if mode == Mode.NONE:
		return
	_step_world(real)

var _wind := 0.0

func _step_world(real: float) -> void:
	if _on_set:
		_wind += real
		Terrain.sway(_map, _wind)
	SceneListen.watch(_actors.values().map(func(s): return s.actor))
	for id in _actors:
		var s: ActorSprite = _actors[id]
		s.actor.update(real, _map)
		if s.actor.stepped and id == "hero":
			Sfx.play(field.player.step_sound, null, -8.0, 0.12)
		s.sync(real)
	if not _on_set and _actors.has("hero"):  # 主人公のまわりの明かりが付いてくるように
		field.player.mover.pos = actor("hero").pos
	for f in _fx.duplicate():
		f[1] -= real
		if f[1] <= 0.0 or not is_instance_valid(f[0]):
			if is_instance_valid(f[0]):
				f[0].queue_free()
			_fx.erase(f)
		elif f.size() > 3:
			_step_thrown(f)
		else:
			f[0].modulate.a = clampf(f[1] / 0.3, 0.0, 1.0)
	if _cam_actor != "" and _actors.has(_cam_actor):
		var a := actor(_cam_actor)
		var k := minf(1.0, real * 5.0)
		_cam = _cam.lerp(a.pos, k)
		_cam_h = lerpf(_cam_h, a.height * StackSprite.LEVEL_PX, k)
	camera.focus = _cam
	_lift = lerpf(_lift, 0.0 if mode == Mode.CLOSING and not _on_set else _text_lift(), minf(1.0, real * 6.0))
	_apply_zoom()
	camera.focus_height = _cam_h - _lift
	_keep_in_frame(real)
	if not _on_set:  # 止めている敵とボスも、カメラに合わせて描き直す
		for n in field.overlap_sprites():
			if is_instance_valid(n) and not n.is_processing():
				n.refresh()
				n.queue_redraw()
	flat.update(real)
	overlay.step(real)

## 場面の明かり（field._update_lights が使う）。
func lights() -> Array:
	var out := []
	for k in _lights:
		var l: Array = _lights[k]
		var p := l[0] as Vector2
		var h: float = l[1]
		if _actors.has(k):
			p = actor(k).pos
			h = actor(k).height * StackSprite.LEVEL_PX + 9.0 + actor(k).float_px
		out.append([p, h, l[2] * (0.94 + 0.06 * sin(Time.get_ticks_msec() * 0.011 + h)), 1.0, 0.8])
	for id in _actors:
		var a := actor(id)
		if a.look in ["fire", "lantern"] and not a.hidden:
			out.append([a.pos, a.height * StackSprite.LEVEL_PX + 8.0, 62.0 if a.look == "lantern" else 44.0, 1.0, 0.9])
	return out

# ---------------------------------------------------------------- 終わり

func _end() -> void:
	box.hide_line()
	if _hold:
		mode = Mode.HOLDING
		_call_done()
		return
	mode = Mode.CLOSING
	_t = 0.0
	if not _on_set:
		_cam_actor = ""

func _step_closing(_real: float) -> void:
	overlay.bars_want = 0.0
	if _on_set:
		_fade_rect.color.a = maxf(_fade_rect.color.a, clampf(_t / FADE, 0.0, 1.0))
		if _t < FADE:
			return
		_fade_rect.color.a = 1.0
		_teardown()
		_finish()
		return
	# その場：カメラを主人公と元の向きへ戻す
	var hero := actor("hero")
	var k := smoothstep(0.0, 1.0, clampf(_t / FADE, 0.0, 1.0))
	_cam = _cam.lerp(hero.pos, k)
	_cam_h = lerpf(_cam_h, hero.height * StackSprite.LEVEL_PX, k)
	camera.angle = lerp_angle(camera.angle, _home_angle, k)
	_zoom = lerpf(_zoom, 1.0, k)
	_fade_rect.color.a = minf(_fade_rect.color.a, 1.0 - k)
	if _t >= FADE:
		_timeline.skip()
		_teardown()
		_finish()

func _finish() -> void:
	mode = Mode.NONE
	_call_done()
	if mode != Mode.NONE:
		return  # 次の場面が始まった
	_hide_ui(false)
	overlay.bars_want = 0.0
	overlay.bars = 0.0
	overlay.clear()
	overlay.queue_redraw()
	if _fade_rect.color.a > 0.0:
		var tw := create_tween()
		tw.tween_property(_fade_rect, "color:a", 0.0, FADE)
	music = ""
	ended.emit()

func _call_done() -> void:
	var d := _done
	_done = Callable()
	if d.is_valid():
		d.call()

## 立てた人と舞台を片付け、主人公・町の人・エリアの見た目を元に戻す。
func _teardown() -> void:
	_zoom = 1.0
	_apply_zoom()
	_stop_play()
	flat.close()
	if not _on_set and _actors.has("hero"):
		var p: Player = field.player
		var h := actor("hero")
		p.mover.place(HeightMap.world_to_cell(h.pos))
		p.mover.pos = h.pos
		p.mover.facing = h.facing
		p.mover.edge_push = Vector2i.ZERO
		_return_people()
	_show_bosses(true)
	_show_bystanders(true)
	field.player.force_hidden = false
	field.ball.force_hidden = false
	camera.angle = _home_angle
	camera.focus = field.player.mover.pos
	camera.focus_height = field.player.mover.height * StackSprite.LEVEL_PX
	field.player.world_pos = field.player.mover.pos
	field.player.base_height = field.player.mover.height
	field.player.refresh()  # 片付けたその1フレームに、主人公が地面に隠れて見えないように
	field.player.queue_redraw()
	_clear_world()
	_lights.clear()
	_tone(0.0)
	_title.modulate.a = 0.0
	if _on_set:
		_on_set = false
		field._area_root.visible = true
		field.atmosphere.set_theme(Shrine.air(field.area))
		field._sync_occluder_map()
	elif field.atmosphere.theme != Shrine.air(field.area):
		field.atmosphere.set_theme(Shrine.air(field.area))

func _clear_world() -> void:
	for id in _actors:
		_actors[id].queue_free()
	_actors.clear()
	for f in _fx:
		if is_instance_valid(f[0]):
			f[0].queue_free()
	_fx.clear()
	if _set_root != null:
		_set_root.queue_free()
		_set_root = null

## 場面に出ていない町の人をかくす・戻す。
func _show_bystanders(on: bool) -> void:
	if not on:
		for e in field._people:
			if not _people.has(e["person"]["id"]) and not Story.is_object(e["person"]["look"]) and not e["node"].force_hidden:
				_away.append(e["node"])
	for n in _away:
		if is_instance_valid(n):
			n.force_hidden = not on
			n.queue_redraw()
	if on:
		_away.clear()

func _show_bosses(on: bool) -> void:
	for b in field.bosses:
		if is_instance_valid(b):
			b.force_hidden = not on
			b.queue_redraw()

func _return_people() -> void:
	for id in _people:
		_return_person(id)
	_people.clear()

## 町の人を、場面で歩いた先に立たせる（そこを新しい家にして、また歩きまわる）。
func _return_person(id: String) -> void:
	var e: Dictionary = _people[id]
	var n: StackSprite = e["node"]
	var a := actor(id)
	var c := HeightMap.world_to_cell(a.pos)
	var hero_cell := HeightMap.world_to_cell(actor("hero").pos)
	if a.hidden or a.alpha <= 0.01 or c == hero_cell:
		c = e["cell"]  # 歩き去った人は、元の所に戻す（いなくなるかどうかは Story.present が決める）
	if c == hero_cell:
		c = FieldScenes.beside(field, hero_cell)  # 元の所には主人公が立っている：となりへ
	e["cell"] = c
	n.world_pos = HeightMap.cell_center(c)
	n.base_height = field.map.get_height(c)
	n.turn = a.facing.angle() - PI / 2
	n.force_hidden = false
	n.queue_redraw()
	field.map.set_blocker(c, HeightMap.Blocker.NPC)
	if e.has("walker"):
		var w: Wanderer = e["walker"]
		w.cell = c
		w.from_cell = c
		w.pos = n.world_pos
		w.moving = false
		w.hold(Wanderer.TALK_PAUSE)

## 場面をとばす。
func skip() -> void:
	if mode not in [Mode.OPENING, Mode.PLAYING]:
		return
	_skipping = true
	mode = Mode.PLAYING
	if _staged and not _hold:
		_on_set = true  # 舞台の場面は、残りを演じても元のエリアには何も残らない
	else:
		_timeline.skip()
	box.hide_line()
	_end()

## 続く場面も全部とばして、その場で元の画面に戻す（テストと --noscenes）。選ぶ画面が出たら止まる。
func skip_all() -> void:
	for i in 12:
		if mode in [Mode.NONE, Mode.HOLDING]:
			return
		skip()
		if mode == Mode.CLOSING:
			_t = FADE
			_step_closing(0.0)

# ---------------------------------------------------------------- キー

func _input(event: InputEvent) -> void:
	if mode in [Mode.NONE, Mode.HOLDING] or get_tree().paused:
		return
	var next := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F11:
			return
		if event.physical_keycode == KEY_ESCAPE:
			if _esc_armed:
				skip()
			else:
				_esc_armed = true
				box.set_hint("もう一度 Esc：場面をとばす")
				overlay_hint("もう一度 Esc：場面をとばす")
		else:
			next = event.physical_keycode in [KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E] or KeyBinds.event_is(event, "interact")
	elif event is InputEventMouseButton:
		next = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventJoypadButton:
		next = KeyBinds.event_is(event, "interact")
	else:
		return
	get_viewport().set_input_as_handled()
	if next and _guard <= 0.0:
		press()

## 次へ（言葉を出している途中なら、まず全部出す）。
func press() -> void:
	_esc_armed = false
	if not box.is_open():
		return
	if box.is_revealing():
		box.reveal_all()
	else:
		_say_ready = true

func overlay_hint(text: String) -> void:
	if box.is_open():
		return
	_title.text = text
	_title.position.y = 8.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.6).set_delay(1.0)

# ---------------------------------------------------------------- 命令

static func _task(tick: Callable, finish := Callable()) -> Dictionary:
	return {"tick": tick, "finish": finish if finish.is_valid() else func(): pass}

## seconds の間 f(0〜1) を呼ぶ。
static func _tween(seconds: float, f: Callable) -> Dictionary:
	var t := [0.0]
	return _task(func(d: float) -> bool:
		t[0] += d
		var k := clampf(t[0] / maxf(seconds, 0.001), 0.0, 1.0)
		f.call(k)
		return k >= 1.0, func(): f.call(1.0))

## 先（マス・人の id・points の名前）のワールドの位置。
## [a, b, k] と書くと、二つの場所の間（k は 0〜1。手わたす物など。2026-12-27）。
func _spot(target) -> Vector2:
	if target is Array:
		return _spot(target[0]).lerp(_spot(target[1]), float(target[2]))
	if target is Vector2 or target is Vector2i:
		return SceneActor.center(Vector2(target))
	if _actors.has(target):
		return actor(target).pos
	if _points.has(target):
		return SceneActor.center(Vector2(_points[target]))
	push_error("場面 %s に知らない場所 %s がある" % [scene_id, target])
	return _cam

func _level_at(p: Vector2) -> int:
	return _map.get_height(HeightMap.world_to_cell(p)) if _map != null else 0

func _spawn(id: String, look: String, pos: Vector2, facing: Vector2) -> ActorSprite:
	if _actors.has(id):
		_actors[id].queue_free()
	var a := SceneActor.new()
	a.id = id
	a.look = look
	a.place(pos, _map)
	a.face(facing)
	var s := ActorSprite.new()
	s.setup(a, camera, _map, field.run.inventory.equipment.current(Equipment.Slot.ARMOR) if id == "hero" and look == "hero" else "")  # 本物の勇者や昔の勇者は、いつもの姿
	_world.add_child(s)
	_actors[id] = s
	s.refresh()
	return s

## SceneTimeline から呼ばれる。
func begin(step: Array) -> Dictionary:
	began.emit(step)
	var op: String = step[0]
	if op == "stage":
		return _op_stage(step[1])
	if op.begins_with("f_"):
		return flat.begin(step)
	if op == "say":
		return _op_say(step[1], step[2])
	if op == "call":
		step[1].call()
		return {}
	if step.size() > 1 and step[1] is String and op in ["walk", "face", "emote", "hop", "pose", "hide", "show", "vanish", "appear", "morph", "float", "shiver", "mount", "place", "ember"]:
		if not _actors.has(step[1]):
			push_error("場面 %s に知らない人 %s がいる" % [scene_id, step[1]])
			return {}
		return _actor_op(op, _actors[step[1]], step)
	match op:
		"watch":  # 立っている人が みんな、その相手を目で追う（3つめに id の並びがあれば、その人だけ。相手が "" なら やめる）
			var to: SceneActor = actor(step[1]) if step[1] != "" else null
			for id in _arg(step, 2, _actors.keys()):
				if _actors.has(id) and id != step[1]:
					actor(id).watching = to
					actor(id).held = false
		"still":
			for id in step[1]:
				actor(id).still = _arg(step, 2, true)
		"alone":
			_show_bystanders(false)
		"spawn":
			_spawn(step[1], step[2], _spot(step[3]), step[4] if step.size() > 4 else Vector2.DOWN)
		"cam":
			_cam_actor = ""
			var from := _cam
			var h0 := _cam_h
			var to := _spot(step[1])
			var h1 := float(_arg(step, 3, _level_at(to)) * StackSprite.LEVEL_PX)
			return _tween(step[2] if step.size() > 2 else 0.7, func(k: float):
				if mode == Mode.CLOSING:
					return  # もう元の所へ戻している
				var e := smoothstep(0.0, 1.0, k)
				_frame_want = Vector2.ZERO  # 見る所を変えたら、ずらした量も決め直す
				_cam = from.lerp(to, e)
				_cam_h = lerpf(h0, h1, e))
		"zoom":
			var z0 := _zoom
			return _tween(_arg(step, 2, 0.8), func(k: float):
				if mode != Mode.CLOSING or _on_set:
					_frame_want = Vector2.ZERO
					_zoom = lerpf(z0, step[1], smoothstep(0.0, 1.0, k)))
		"look":
			return _op_look(step[1], _arg(step, 2, ""), _arg(step, 3, {}))
		"go":
			return _op_go(step[1], _arg(step, 2, ""), _arg(step, 3, {}))
		"throw":
			_op_throw(step[1], step[2], _arg(step, 3, "pebble"), _arg(step, 4, 0.55))
		"roll":  # 地面をころがす（2026-12-26 の見本）
			_op_throw(step[1], step[2], _arg(step, 3, "pebble"), _arg(step, 4, 0.8), true)
		"follow":
			_cam_actor = step[1]
		"turn":
			var a0 := camera.angle
			var by: float = step[1]
			return _tween(step[2] if step.size() > 2 else 1.0, func(k: float):
				if mode != Mode.CLOSING or _on_set:
					camera.angle = wrapf(a0 + by * smoothstep(0.0, 1.0, k), -PI, PI))
		"turn_to":
			var b0 := camera.angle
			var diff := angle_difference(b0, step[1])
			return _tween(_arg(step, 2, 1.0), func(k: float):
				if mode != Mode.CLOSING or _on_set:
					camera.angle = wrapf(b0 + diff * smoothstep(0.0, 1.0, k), -PI, PI))
		"shake":
			if not _skipping:
				camera.shake(step[1])
		"flash":
			if not _skipping:
				field.flash_screen(step[1])
		"fade":
			var f0 := _fade_rect.color.a
			var f1 := 1.0 - float(step[1])
			return _tween(step[2] if step.size() > 2 else FADE, func(k: float): _fade_rect.color.a = lerpf(f0, f1, k))
		"tone":
			var t0: float = _tone_mat.get_shader_parameter("amount") if _tone_rect.visible else 0.0
			return _tween(step[2] if step.size() > 2 else 0.5, func(k: float): _tone(lerpf(t0, step[1], k)))
		"title":
			_title.text = step[1]
			var dark := _fade_rect.color.a > 0.9
			_title.position.y = 74.0 if dark else 8.0  # 絵があるときは左上に出して、人や目を隠さない
			_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if dark else HORIZONTAL_ALIGNMENT_LEFT
			var sec: float = step[2] if step.size() > 2 else 2.0
			return _tween(sec, func(k: float): _title.modulate.a = clampf(minf(k, 1.0 - k) * sec / 0.4, 0.0, 1.0))
		"fx":
			_op_fx(step[1], _spot(step[2]))
		"grains":
			var p := _spot(step[1])
			if not _skipping:
				var h := _level_at(p) * StackSprite.LEVEL_PX + (actor(step[1]).float_px if step[1] is String and _actors.has(step[1]) else 0.0)
				overlay.grains(p, h, _arg(step, 3, 24), step[2], _arg(step, 4, 26.0), _arg(step, 5, 22.0), _arg(step, 6, 1.3))
		"flow":
			var p := _spot(step[1])
			if not _skipping and _actors.has(step[2]):
				var h := _level_at(p) * StackSprite.LEVEL_PX + (actor(step[1]).float_px if step[1] is String and _actors.has(step[1]) else 0.0)
				overlay.grains(p, h, _arg(step, 4, 30), step[3], 30.0, 16.0, 1.4, _actors[step[2]])
		"light":
			if float(step[2]) <= 0.0:
				_lights.erase(step[1])
			else:
				var p := _spot(step[1])
				_lights[step[1]] = [p, _level_at(p) * StackSprite.LEVEL_PX + 8.0, float(step[2])]
		"sfx":
			if not _skipping:
				Sfx.play(step[1], null, _arg(step, 2, -3.0))
		"bgm":
			music = step[1]
		"air":
			field.atmosphere.set_theme(step[1])
		_:
			push_error("場面 %s に知らない命令 %s がある" % [scene_id, op])
	return {}

static func _arg(step: Array, i: int, default):
	return step[i] if step.size() > i else default

func _actor_op(op: String, s: ActorSprite, step: Array) -> Dictionary:
	var a := s.actor
	match op:
		"walk":
			var to := _spot(step[2])
			if step[2] is String and _actors.has(step[2]):  # 人のそばまで（1マス手前で止まる）
				to = _beside(a.pos, to)
			var path := SceneActor.plan(_map, a.pos, to)
			a.go(FlatPlay.square(a.pos, path, _map) if flat.is_on() else path, _arg(step, 3, SceneActor.WALK))
			return _task(func(_d: float) -> bool: return not a.is_walking(), func():
				a.arrive(_map)
				if step[2] is String and _actors.has(step[2]):
					a.face(actor(step[2]).pos - a.pos))
		"face":
			a.face(step[2] if step[2] is Vector2 else _spot(step[2]) - a.pos)
			a.held = true
			a.watching = null
		"emote":
			var sec: float = _arg(step, 3, 1.1)
			if _skipping:
				return {}
			overlay.emote(s, step[2], sec)
			return _tween(minf(sec, 0.75), func(_k: float): pass)
		"hop":
			a.hop(_arg(step, 2, 1))
			return _task(func(_d: float) -> bool: return not a.is_hopping())
		"pose":
			a.pose = step[2]
		"hide":
			a.hidden = true
		"show":
			a.hidden = false
			a.alpha = 1.0
		"vanish", "appear":
			var from := 0.0 if op == "appear" else a.alpha
			var to := 1.0 if op == "appear" else 0.0
			a.hidden = false
			a.alpha = from
			return _tween(_arg(step, 2, 0.8), func(k: float): a.alpha = lerpf(from, to, k))
		"morph":
			a.look = step[2]
			a.pose = ""
		"float":
			var f0 := a.float_px
			return _tween(_arg(step, 3, 0.8), func(k: float): a.float_px = lerpf(f0, step[2], smoothstep(0.0, 1.0, k)))
		"shiver":
			a.shiver(step[2])
		"mount":  # 肩に乗る（その人と同じ所へ移る。高さは float で）
			a.place(actor(step[2]).pos, _map)
		"place":
			a.place(_spot(step[2]), _map)
		"ember":  # 胸の小さな灯り（強さ 0〜1。4つめを true にすると、ゆっくりではなく すぐ）
			if not _skipping:
				overlay.ember(step[1], s, float(step[2]), _arg(step, 3, false))
	return {}

## その人の胸が、画面のどこに写るか（いまは写っていなければ null）。
func _chest(id: String, s: ActorSprite) -> Variant:
	if s.actor.hidden:
		return null
	if flat.is_on():
		if flat.card.angle == 0.0 and (s.paint_only or id not in flat.card.stage.solid_only):
			return flat.card.stage.chest(s.actor)
		return null
	if s.paint_only:
		return null
	return camera.to_view(s.position - Vector2(0, s.chest_px()))

## to の人の1マスとなりで、from から一番近い、歩ける所。
func _beside(from: Vector2, to: Vector2) -> Vector2:
	var best := to + (from - to).normalized() * 18.0
	var best_d := INF
	var h := _level_at(to)
	for i in 8:
		var p := to + Vector2.from_angle(i * TAU / 8.0) * 18.0
		var c := HeightMap.world_to_cell(p)
		if not _map.in_bounds(c) or _map.is_wall(c) or _map.is_water(c) or _map.is_pit(c) or absi(_map.get_height(c) - h) > 1:
			continue
		# 画面で前後に重なると顔が見えないので、横に並ぶ所を選びやすくする
		var side := absf(Vector2.from_angle(i * TAU / 8.0 - camera.angle).x)
		var d := p.distance_to(from) + (1.0 - side) * 34.0
		if d < best_d:
			best_d = d
			best = p
	return best

## 舞台を替える。黒くして、作り、明るくする。
func _op_stage(o: Dictionary) -> Dictionary:
	if _skipping:  # 最後の絵を残す場面だけ、ここへ来る（skip を見る）
		_build_stage(o)
		_fade_rect.color.a = 0.0
		return {}
	var phase := [0, 0.0]
	var dark: bool = o.get("dark", false)  # 黒いまま始める（fade で明るくする）
	return _task(func(d: float) -> bool:
		phase[1] += minf(d, 0.05)
		if phase[0] == 0:
			_fade_rect.color.a = maxf(_fade_rect.color.a, clampf(phase[1] / FADE, 0.0, 1.0))
			if _fade_rect.color.a >= 0.99:
				_build_stage(o)
				phase[0] = 1
				phase[1] = 0.0
			return false
		if dark:
			return true
		_fade_rect.color.a = 1.0 - clampf(phase[1] / FADE, 0.0, 1.0)
		return phase[1] >= FADE, func():
			if phase[0] == 0:
				_build_stage(o)
			_fade_rect.color.a = 1.0 if dark else 0.0)

func _build_stage(o: Dictionary) -> void:
	if not _on_set and _actors.has("hero"):  # その場の場面から舞台へ移る（2026-12-26）：立てた町の人は、先に元へ戻す
		_return_people()
	_stop_play()
	_zoom = o.get("zoom", 1.0)
	_clear_world()
	_lights.clear()
	overlay.clear()
	flat.close()
	_title.modulate.a = 0.0
	field._area_root.visible = false
	field.player.force_hidden = true
	field.ball.force_hidden = true
	_on_set = true
	var loaded := SceneSets.load_set(o["set"])
	_map = loaded[0]
	var deco: Dictionary = loaded[1]["deco"]
	_set_root = Node2D.new()
	_world.add_child(_set_root)
	Terrain.build(_map, camera, _set_root, deco)
	field.atmosphere.set_theme(o.get("air", deco["theme"]))
	field.atmosphere.set_occluder_map(ShadowMap.height_image(_map, deco), Vector2(_map.size), ShadowMap.HEIGHT_RANGE)
	camera.angle = o.get("angle", 0.0)
	_cam_actor = ""
	_cam = SceneActor.center(o.get("cam", Vector2(_map.size) * 0.5))
	_cam_h = float(o.get("cam_h", _level_at(_cam)) * StackSprite.LEVEL_PX)
	_lift = _text_lift()
	_apply_zoom()
	camera.focus = _cam
	camera.focus_height = _cam_h - _lift
	_speaker = ""
	_frame = Vector2.ZERO
	_frame_want = Vector2.ZERO
	_tone(o.get("tone", 0.0))
	if o.has("bgm"):
		music = o["bgm"]
	for id in o.get("actors", {}):
		var a: Array = o["actors"][id]
		var s := _spawn(id, a[0], SceneActor.center(a[1]), a[2] if a.size() > 2 else Vector2.DOWN)
		if a.size() > 3:
			s.actor.pose = a[3]
		if a.size() > 4:
			s.actor.float_px = a[4]
		s.sync(0.0)
	if o.has("flat"):
		flat.open(o["flat"], _map, deco)

func _tone(k: float) -> void:
	_tone_mat.set_shader_parameter("amount", k * 0.8)
	_tone_mat.set_shader_parameter("vignette", k)
	_tone_rect.visible = k > 0.01

## その人と同じ世界にいる人たち（平らな絵の場面には、絵だけに出る人と、立体だけに出る人がいる）。
func _same_world(id: String) -> Array:
	var side := _world_side(id)
	return _actors.keys().filter(func(k): return (side == 0 or _world_side(k) in [0, side]) and (flat.is_on() or not _actors[k].paint_only)).map(func(k): return actor(k))

func _world_side(id: String) -> int:
	if _actors[id].paint_only:
		return 1
	return 2 if flat.card != null and flat.card.stage != null and id in flat.card.stage.solid_only else 0

func _op_say(who: String, text: String) -> Dictionary:
	if _skipping:
		return {}
	var name_: String = _names.get(who, StoryScenes.NAMES.get(who, who))
	box.show_line(name_, text)
	box.set_hint(KeyBinds.label("interact") + "：次へ　Esc：とばす")
	_say_ready = false
	_speaker = who if _actors.has(who) else "-"
	if _actors.has(who):
		var a := actor(who)
		turned = SceneListen.listen(_same_world(who), a)
		if not a.is_walking() and a.pose in ["", "raise", "reach"]:
			a.hop()  # 話しはじめに軽くはねて、だれが話しているか分かるように
	var held := [0.0, 0.0]
	return _task(func(d: float) -> bool:
		if box.reveal(d * TEXT_SPEED) and int(held[1] / 0.07) != int((held[1] + d) / 0.07):
			Sfx.play("talk", null, -14.0, 0.15)
		held[1] += d
		if auto and not box.is_revealing():
			held[0] += d
			if held[0] >= AUTO_HOLD + text.length() * 0.012:
				_say_ready = true
		if _say_ready:
			box.hide_line()
			_speaker = ""
		return _say_ready, func():
			box.hide_line()
			_speaker = "")

# ---------------------------------------------------------------- 寄り・自分で回す・自分で歩く・投げる（2026-12-26）

## 言葉の箱をよけて絵を上げる量。寄っているときは人が大きく写るので、頭が切れないように少なめに上げる。
func _text_lift() -> float:
	return (TEXT_LIFT - 15.0 * clampf(_zoom - 1.0, 0.0, 1.0)) / _zoom

## 話している人・印の出ている人が見切れないように、カメラを少しだけずらす（2026-12-27。決めるのは SceneFrame）。
func _keep_in_frame(real: float) -> void:
	if free_camera or mode == Mode.CLOSING and not _on_set:  # 遊ぶ人が回している・元の所へ戻っている
		_frame_want = Vector2.ZERO
	else:
		_frame_want = SceneFrame.settle(framed(), safe_rect(), _frame_want)
	_frame = _frame.lerp(_frame_want, minf(1.0, real * 7.0))
	camera.focus -= camera.screen_dir_to_world(Vector2(_frame.x / _zoom, 0.0))
	camera.focus_height += _frame.y / _zoom

## その人の感情の印が、いまは画面の上に切れるが、カメラが少しよければ入るか。
func _emote_cut(who: ActorSprite) -> bool:
	for p in framed():
		if _actors.get(p["id"]) == who:
			var short: float = safe_rect().position.y - p["top"]
			return short > 2.5 and short <= SceneFrame.FAR.y
	return false

## 人を見せてよい所（ゲームの画面の点）：上の黒い帯と、下の言葉の箱をよける。
func safe_rect() -> Rect2:
	var top := 2.0 if flat.is_on() else SceneOverlay.BAR + 1.0
	var bottom := 113.0 if _speaker != "" else (178.0 if flat.is_on() else 179.0 - SceneOverlay.BAR)
	return Rect2(3, top, 314, bottom - top)

## 画面に写っている人の、頭（感情の印があれば、その上）から足もとまで（SceneFrame.settle に渡す形）。
## half：頭が外に出て、足もとだけ見えている人も入れる（点検用）。
func framed(half := false) -> Array:
	var out := []
	var paint := flat.is_on()
	if paint and (flat.card.angle != 0.0 or flat.card.stage.sky["on"]):
		return out
	var safe := safe_rect()
	for id in _actors:
		var s: ActorSprite = _actors[id]
		var a := s.actor
		var emote := overlay.has_emote(s)
		var must: bool = id == _speaker or emote
		if a.hidden or a.alpha < 0.5 or (s.paint_only and not paint) or (paint and (id in flat.card.stage.solid_only or flat.card.stage.is_unseen(Vector2i((a.pos / 16.0).floor())))):
			continue
		if not must and (a.is_walking() or not (SceneListen.is_person(a.look) or a.look in SceneListen.NOT_PEOPLE)):
			continue
		var at := StackCamera.SCREEN_CENTER + (a.pos - camera.focus).rotated(-camera.angle) - Vector2(0, a.height * StackSprite.LEVEL_PX + a.float_px - camera.focus_height)
		var feet := camera.to_view(at)
		var tall := (6.0 if a.pose == "down" else s.top_px) * camera.zoom
		var mark := tall + (overlay.head_up + 18.0 if emote else 1.0)
		if paint:
			tall = flat.card.stage.tall(a)
			feet.y += 6.0
			mark = maxf(tall, mark + 6.0 if emote else 0.0)
		if not must and not half and not safe.has_point(feet - Vector2(0, tall * 0.4)):
			continue
		out.append({"id": id, "x0": feet.x - 7.0 * camera.zoom, "x1": feet.x + 7.0 * camera.zoom, "top": feet.y - mark, "head": feet.y - tall, "chest": feet.y - tall * 0.4, "feet": feet.y, "must": must})
	return out

func _apply_zoom() -> void:
	if is_equal_approx(camera.zoom, _zoom) and _zoom != 1.0:
		return
	camera.zoom = _zoom
	var c := StackCamera.SCREEN_CENTER * StackCamera.PIXEL_SCALE
	get_viewport().canvas_transform = Transform2D(Vector2(_zoom, 0), Vector2(0, _zoom), c * (1.0 - _zoom))

## 遊ぶ人に渡していた操作を取り上げる。
func _stop_play() -> void:
	free_camera = false
	_hint.visible = false
	overlay.goal = null
	if _actors.has("hero"):
		actor("hero").driven = false

func _show_hint(text: String) -> void:
	_hint.text = text
	_hint.visible = text != ""
	var size_ := UiText.SMALL_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10) + Vector2(14, 6) if text != "" else Vector2.ZERO  # 絵の上でも読めるように、黒い札に書く
	_hint.size = size_
	_hint.position = Vector2(roundf(160.0 - size_.x * 0.5), 164.0 - size_.y)

## いまの向きが to にどれだけ近いか（0〜1）。
static func nearness(angle: float, to: float) -> float:
	return 1.0 - absf(angle_difference(angle, to)) / PI

func _op_look(to: float, hint: String, o: Dictionary) -> Dictionary:
	var finish := func():
		camera.angle = to
		if o.has("light") and _lights.has(o["light"]):
			_lights[o["light"]][2] = LOOK_LIGHT.y
		_stop_play()
	if _skipping:
		return _task(func(_d: float) -> bool: return true, finish)
	var tol: float = o.get("tol", 0.45)
	var limit: float = 1.4 if auto else o.get("sec", LOOK_SEC.x if hint != "" else LOOK_SEC.y)
	var st := {"t": 0.0, "in": 0.0, "settle": false, "chime": 0}
	if o.has("light"):
		var p := _spot(o["light"])
		_lights[o["light"]] = [p, _level_at(p) * StackSprite.LEVEL_PX + 8.0, LOOK_LIGHT.x]
	free_camera = true
	_show_hint(hint)
	return _task(func(d: float) -> bool:
		var off := absf(angle_difference(camera.angle, to))
		var near := nearness(camera.angle, to)
		if o.has("light"):  # 正しい向きに近いほど、胸の灯りが強くなる
			_lights[o["light"]][2] = lerpf(LOOK_LIGHT.x, LOOK_LIGHT.y, near * near)
		var step_ := int(near * 5.0)
		if step_ > int(st["chime"]) and float(st["t"]) > 0.1:
			Sfx.play("emote_up", null, -16.0 + step_ * 1.5)
		st["chime"] = step_
		if not camera.turning:
			st["t"] += d
		if not st["settle"]:
			st["in"] = float(st["in"]) + d if off <= tol else 0.0
			if float(st["in"]) >= 0.2 or float(st["t"]) >= limit:
				st["settle"] = true
				free_camera = false
				_show_hint("")
			return false
		var step_a := maxf(0.5, minf(1.6, off * 2.6)) * d
		camera.angle = rotate_toward(camera.angle, to, step_a)
		if off <= step_a:
			finish.call()
		return off <= step_a, finish)

const LOOK_LIGHT := Vector2(30.0, 92.0)
const LOOK_SEC := Vector2(12.0, 4.0)  ## 回すのを待つ秒：案内があるとき・ないとき（2回目から。触らなければ、すぐ ひとりでに回る）
const GO_SPEED := 58.0
const BODY := 9.0

func _op_go(target, hint: String, o: Dictionary) -> Dictionary:
	var hero := actor("hero")
	var reach: float = o.get("range", 22.0)
	var finish := func():
		if hero.pos.distance_to(_spot(target)) > reach:
			hero.place(_beside(hero.pos, _spot(target)) if target is String and _actors.has(target) else _spot(target), _map)
		hero.place(hero.pos, _map)  # 着いた所で止まる
		_stop_play()
	if _skipping:
		return _task(func(_d: float) -> bool: return true, finish)
	var mover := PlayerMover.new(_map, MovementRules.new())
	mover.pos = hero.pos
	mover.height = hero.height
	free_camera = not flat.is_on()  # 平らな絵は回らない
	_cam_actor = "hero"
	_show_hint(hint)
	var st := {"t": 0.0, "self": auto}
	return _task(func(d: float) -> bool:
		var to := _spot(target)
		overlay.goal = [to, _level_at(to) * StackSprite.LEVEL_PX + (actor(target).float_px if target is String and _actors.has(target) else 0.0)]
		if hero.pos.distance_to(to) <= reach:
			finish.call()
			return true
		st["t"] += d
		if st["self"] or float(st["t"]) >= float(o.get("sec", 25.0)):
			st["self"] = true
			if not hero.is_walking() or hero.driven:
				hero.go(SceneActor.plan(_map, hero.pos, to), GO_SPEED)
			return false
		var dir: Vector2 = drive_input.call()
		mover.pos = hero.pos
		mover.height = hero.height
		if dir != Vector2.ZERO:
			mover.move(camera.screen_dir_to_world(dir) * GO_SPEED * d, d)
			mover.pos = _clear_of_people(mover.pos, hero)
		hero.drive(mover.pos, _map)
		return false, finish)

## 歩く向き（画面の上の向き）。テストではここを差し替える。
var drive_input := func() -> Vector2: return Input.get_vector("move_left", "move_right", "move_up", "move_down") if InputMap.has_action("move_left") else Vector2.ZERO

## 立っている人に体が重ならないように、まわりへずらす。
func _clear_of_people(p: Vector2, who: SceneActor) -> Vector2:
	for id in _actors:
		var a := actor(id)
		if a == who or a.hidden or a.alpha < 0.5:
			continue
		var d := p - a.pos
		if d.length() < BODY:
			var q := a.pos + (d.normalized() if d.length() > 0.1 else Vector2.DOWN) * BODY
			var c := HeightMap.world_to_cell(q)
			p = q if _map.in_bounds(c) and not _map.is_wall(c) and not _map.is_water(c) and absi(_map.get_height(c) - who.height) <= 1 else who.pos
	return p

func _op_throw(from, to, kind: String, sec: float, rolling := false) -> void:
	if _skipping:
		return
	var s := StackSprite.new()
	s.camera = camera
	s.draw_bias = 5
	s.voxel_scale = ActorSprite.scale_of(kind)
	s.set_model(ActorSprite.model_for(kind, ""))
	s.outline_color = Player.OUTLINE_COLOR
	s.world_pos = _spot(from)
	_world.add_child(s)
	var a := _spot(from)
	var b := _spot(to)
	var up := 0.0 if rolling else (22.0 if kind == "boulder" else 8.0)
	var row := [s, sec, sec, a, b, _level_at(a) * 8.0 + up, _level_at(b) * 8.0, 0.0 if rolling else 26.0, kind]
	_fx.append(row)
	_step_thrown(row)

func _step_thrown(f: Array) -> void:
	var s: StackSprite = f[0]
	var k := 1.0 - float(f[1]) / float(f[2])
	s.world_pos = (f[3] as Vector2).lerp(f[4], k)
	s.lift_px = lerpf(f[5], f[6], k) + float(f[7]) * 4.0 * k * (1.0 - k) + (absf(sin(k * 14.0)) * 1.5 * (1.0 - k) if f[7] == 0.0 else 0.0)
	s.refresh()

func _op_fx(kind: String, p: Vector2) -> void:
	if _skipping:
		return
	var m: VoxelModel
	var sec := 0.9
	var scale_ := 1.0
	match kind:
		"beam":
			m = Props.light_beam()
			Sfx.play("flash", null, -6.0)
		"dark":
			m = Props.dark_pillar()
			Sfx.play("strike", null, -4.0)
		_:
			m = Props.shock_ring(18.0)
			sec = 0.4
			Sfx.play("land", null, -4.0)
	var s := StackSprite.new()
	s.camera = camera
	s.world_pos = p
	s.base_height = _level_at(p)
	s.draw_bias = 4
	s.voxel_scale = Props.VOXEL_SCALE * scale_
	s.set_model(m)
	_world.add_child(s)
	s.refresh()
	_fx.append([s, sec, sec])
