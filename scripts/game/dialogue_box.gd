class_name DialogueBox
extends CanvasLayer
## 話す・読む画面（2026-11-26 の4回目の直し、ストーリー）。画面の下に名前と言葉の枠を出す。
## F・Space・Enter・左クリックで次のページ、Esc で閉じる（はじまりと終わりは全部とばす）。
## full（はじまり・終わり）は、黒い画面の真ん中に言葉を出す。開いている間は field.gd が世界を止める。

signal finished
## 選ぶ画面（open_choice）で選んだ（i は 0 から）。選んだときは finished は出さない（2026-11-27 最後の選択）
signal chose(i: int)
## 新しいページを出した（話している人が軽くはねる。2026-12-22）
signal page_shown

const PANEL_POS := Vector2(8, 116)
const PANEL_SIZE := Vector2(304, 58)
const FACE_POS := Vector2(12, 116 - Portrait.SIZE - 1)

var pages: Array = []
var index := 0
var full := false
var speaker := ""
var _bg: ColorRect
var _frame: ColorRect
var _panel: ColorRect
var _name: Label
var _text: Label
var _hint: Label
## 話す人の顔（Portrait。2026-12-26）
var _face: TextureRect
var _face_frame: ColorRect
var _look := ""
var _expr := ""
var _face_t := 0.0
var _center: Label
var _open := false
## 開いた直後の同じ押下で、すぐ次へ進まないように
var _guard := 0.0
## 選ぶ画面の選びもの（空なら選ぶ画面でない）と、今の選び
var options: Array = []
var selected := 0
var _option_labels: Array = []
var _esc_armed := false
var _shown := 0.0
const REVEAL_SPEED := 40.0  ## 1秒に出す文字の数

func setup() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = ColorRect.new()
	_bg.color = Color(0.0, 0.0, 0.0, 1.0)
	_bg.size = Vector2(320, 180)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_center = UiText.label(true)
	_center.position = Vector2(10, 60)
	_center.size = Vector2(300, 60)
	_center.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_center)
	_frame = ColorRect.new()
	_frame.color = Color("8a7650")
	_frame.position = PANEL_POS - Vector2.ONE
	_frame.size = PANEL_SIZE + Vector2(2, 2)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_panel = ColorRect.new()
	_panel.color = Color(0.07, 0.06, 0.05, 0.95)
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_face_frame = ColorRect.new()
	_face_frame.color = Color("8a7650")
	_face_frame.position = FACE_POS - Vector2.ONE
	_face_frame.size = Vector2.ONE * (Portrait.SIZE + 2)
	_face_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face_frame)
	_face = TextureRect.new()
	_face.position = FACE_POS
	_face.size = Vector2.ONE * Portrait.SIZE
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_name = UiText.label()
	_name.position = PANEL_POS + Vector2(6, 2)
	_name.add_theme_color_override("font_color", Color("f0d080"))
	add_child(_name)
	_text = UiText.label()
	_text.position = PANEL_POS + Vector2(6, 15)
	_text.size = Vector2(PANEL_SIZE.x - 12, 40)
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	add_child(_text)
	_hint = UiText.label()
	_hint.size = Vector2(220, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	add_child(_hint)
	_set_visible(false)

func is_open() -> bool:
	return _open

func is_choosing() -> bool:
	return _open and not options.is_empty()

## 黒い画面の真ん中に問いと選びものを出す（W/S・上下で選び、F・Enter・クリックで決める。Esc では閉じない）。
func open_choice(prompt: String, opts: Array, over := false, dim := 0.45) -> void:
	options = opts.duplicate()
	selected = 0
	pages = [prompt]
	index = 0
	full = true
	_open = true
	_guard = 0.3
	_bg.color.a = dim if over else 1.0  # over：イベントシーンの絵の上に出す
	_set_visible(true)
	_center.text = prompt
	_center.position = Vector2(10, 40)
	_center.size = Vector2(300, 52)
	_hint.position = Vector2(94, 166)
	_hint.text = "%s/%s：選ぶ　%s／クリック：決める" % [KeyBinds.label("move_up"), KeyBinds.label("move_down"), KeyBinds.label("interact")]
	for l in _option_labels:
		l.queue_free()
	_option_labels.clear()
	for k in options.size():
		var l := UiText.label(true)
		l.position = Vector2(10, 96 + k * 18)
		l.size = Vector2(300, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		_option_labels.append(l)
	_show_options()
	Sfx.play("ui_open", null, -6.0)

func _show_options() -> void:
	for k in _option_labels.size():
		var l: Label = _option_labels[k]
		var on := k == selected
		l.text = ("→ %s ←" if on else "%s") % options[k]
		l.add_theme_color_override("font_color", Color("f0d080") if on else Color(0.7, 0.7, 0.75))

## 選ぶ（テストと決めるときに使う）。
func choose(i: int) -> void:
	if not is_choosing():
		return
	var pick := clampi(i, 0, options.size() - 1)
	options = []
	for l in _option_labels:
		l.queue_free()
	_option_labels.clear()
	_center.position = Vector2(10, 60)
	_open = false
	_set_visible(false)
	Sfx.play("ui_close", null, -6.0)
	chose.emit(pick)

## 言葉を出す。full なら黒い画面の真ん中に。
func open(name_: String, pages_: Array, full_screen := false, look := "", expr := "") -> void:
	if pages_.is_empty():
		return
	speaker = name_
	_look = look
	_expr = expr
	pages = pages_.duplicate()
	index = 0
	full = full_screen
	_bg.color.a = 1.0
	_open = true
	_guard = 0.15
	_esc_armed = false
	_set_visible(true)
	_show_page()
	Sfx.play("ui_open", null, -6.0)

func advance() -> void:
	if not _open or is_choosing():
		return
	_esc_armed = false
	index += 1
	if index >= pages.size():
		close()
	else:
		Sfx.play("ui_close", null, -12.0)
		_show_page()

func close() -> void:
	if not _open or is_choosing():
		return
	_open = false
	_set_visible(false)
	finished.emit()

## イベントシーン（Cutscene）の言葉を1つ出す。閉じるまで finished は出さず、キーも Cutscene が受ける（2026-12-22）。
func show_line(name_: String, text: String, look := "", expr := "") -> void:
	speaker = name_
	_look = look
	_expr = expr
	pages = [text]
	index = 0
	full = false
	_open = true
	_set_visible(true)
	_show_page()

func hide_line() -> void:
	_open = false
	_set_visible(false)

func set_hint(text: String) -> void:
	_hint.text = text

## 文字を少しずつ出す（2026-12-22）。n 文字ぶん進める。まだ途中なら true。
func reveal(n: float) -> bool:
	if not is_revealing():
		return false
	_shown += n
	_text.visible_characters = mini(int(_shown), _text.text.length())
	if _shown >= _text.text.length():
		reveal_all()
	return is_revealing()

func is_revealing() -> bool:
	return _open and not full and _text.visible_characters >= 0

func reveal_all() -> void:
	_text.visible_characters = -1

func page_text() -> String:
	return pages[index] if _open and index < pages.size() else ""

func _show_page() -> void:
	var t: String = pages[index]
	var last := index == pages.size() - 1
	if full:
		_center.text = t
		_hint.position = Vector2(94, 166)
		_hint.text = KeyBinds.label("interact") + ("：次へ" if not last else "：閉じる") + "　Esc：とばす"
	else:
		_name.text = speaker
		_text.text = t
		_shown = 0.0
		_text.visible_characters = 0
		page_shown.emit()
		_hint.position = PANEL_POS + Vector2(PANEL_SIZE.x - 226, PANEL_SIZE.y - 13)
		_hint.text = KeyBinds.label("interact") + ("：次へ" if not last else "：閉じる")

func _set_visible(v: bool) -> void:
	_bg.visible = v and full
	_center.visible = v and full
	for c in [_frame, _panel, _name, _text]:
		c.visible = v and not full
	_hint.visible = v
	var face := v and not full and _look != "" and Portrait.has(_look)
	_face.visible = face
	_face_frame.visible = face
	if face:
		_step_face(0.0)

## 顔を動かす：文字が出ている間は口を ぱくぱくさせ、ときどき まばたきする。
func _step_face(delta: float) -> void:
	if not _face.visible:
		return
	_face_t += delta
	var talk := is_revealing() and int(_face_t / 0.11) % 2 == 0
	var blink := fmod(_face_t, 3.1) > 2.98
	_face.texture = Portrait.texture(_look, _expr, talk, blink)

func _process(delta: float) -> void:
	_guard = maxf(0.0, _guard - delta)
	_step_face(delta)
	if is_processing_input():  # Cutscene の箱は、Cutscene が進める
		reveal(delta * REVEAL_SPEED)

func _input(event: InputEvent) -> void:
	if not _open or get_tree().paused:
		return
	if is_choosing():
		_choice_input(event)
		return
	var next := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if full and not _esc_armed:
				_esc_armed = true
				_hint.text = "もう一度 Esc：とばす"
			else:
				close()
			return
		next = event.physical_keycode in [KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E] or KeyBinds.event_is(event, "interact")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		next = true
	elif KeyBinds.event_is(event, "interact"):
		next = true  # ゲームパッドの A
	if next:
		get_viewport().set_input_as_handled()
		if _guard <= 0.0:
			if is_revealing():
				reveal_all()  # 途中なら、まず全部出す
			else:
				advance()

func _choice_at(screen_pos: Vector2) -> int:
	var sx := maxf(scale.x, 0.01)
	var sy := maxf(scale.y, 0.01)
	var p := Vector2(screen_pos.x / sx, screen_pos.y / sy)
	for k in _option_labels.size():
		var l: Label = _option_labels[k]
		if Rect2(l.position, l.size).has_point(p):
			return k
	return -1

func _choice_input(event: InputEvent) -> void:
	var move := 0
	var pick := false
	if event is InputEventMouseMotion:
		var idx := _choice_at(event.position)
		if idx >= 0 and idx != selected:
			selected = idx
			_show_options()
			Sfx.play("ui_close", null, -12.0)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_W, KEY_UP:
				move = -1
			KEY_S, KEY_DOWN:
				move = 1
			KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E:
				pick = true
		if KeyBinds.event_is(event, "move_up"):
			move = -1
		elif KeyBinds.event_is(event, "move_down"):
			move = 1
		elif KeyBinds.event_is(event, "interact"):
			pick = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var idx := _choice_at(event.position)
		if idx >= 0:
			selected = idx
			_show_options()
			pick = true
	elif KeyBinds.event_is(event, "interact"):
		pick = true  # ゲームパッドの A
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_DPAD_UP:
			move = -1
		elif event.button_index == JOY_BUTTON_DPAD_DOWN:
			move = 1
	if move != 0:
		get_viewport().set_input_as_handled()
		selected = posmod(selected + move, options.size())
		_show_options()
		Sfx.play("ui_close", null, -12.0)
	elif pick:
		get_viewport().set_input_as_handled()
		if _guard <= 0.0:
			choose(selected)
