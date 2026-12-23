class_name SettingsPanel
extends Control
## 設定の欄（2026-11-26 独自の開発1）。インベントリ画面の「設定」・止める画面・タイトル画面で同じものを使う。
## 変えるとすぐに効き、changed を出す（field.gd が settings.json に保存する）。
## 行：難易度・画面の光・画面のゆれ・カメラを回す間・効果音・曲・画面。下の行に、カーソルを合わせた行の説明を出す。

signal changed

const SIZE := Vector2(304, 168)
const ROW_Y := 18.0
const ROW_H := 15.0
const BUTTON_X := 92.0

var settings: GameSettings
var _rows := {}  # 名前 → {値 → Button}
var _main: Control
var _controls: Control
var _note: Label
## キーの割り当て（2026-11-29）
var _key_buttons := {}  # 動作 → [Button, Button]
var _key_note: Label
var _keys_root: Control
var _pad_root: Control
var _pad_button: Button
## ゲームパッドのボタン（変えない。KeyBinds.PAD_BUTTONS・PAD_AXES と PadCursor）
const PAD_LINES := [
	"左スティック：歩く　右スティック：狙う（カーソル）",
	"RT：使う（弓は引いて溜め、離して撃つ）",
	"A：調べる・話す　X：回転斬り　Y：鉤縄　B：しゃがみ・回避",
	"LB・RB：カメラを回す　十字キー上：全体マップ",
	"十字キー下：持ちかえ　十字キー左右：魔法・道具",
	"Back：持ち物　Start：ポーズ画面",
	"メニューは、カーソルを合わせて RT で押す",
]
## キーを待っている [動作, 何番目] （空なら待っていない）
var _wait: Array = []
const KEY_Y := 31.0
const KEY_ROWS := 6
const KEY_ROW_H := 14.0
const KEY_COL_W := 146.0
## 名前の幅と、キーの欄1つの幅
const KEY_NAME_W := 70.0
const KEY_SLOT_W := 37.0
## 変えない操作（マウスと、決まったキー）
const FIXED_LINES := [
	"左クリック：使う（弓は押して溜め、離して撃つ）",
	"ホイール：魔法・道具を替える　右ドラッグ：カメラ",
	"1〜5：持ちかえ　Esc：ポーズ画面　F11：全画面",
]

## 行：[名前, 画面の見出し, [[値, 文字], ...], 説明]
const ROWS := [
	["difficulty", "難易度", [[1, "簡単"], [0, "普通"], [2, "難しい"]], "簡単：受けるダメージが半分　難しい：1.5倍で、敵も丈夫"],
	["soft_flash", "画面の光", [[false, "ふつう"], [true, "弱い"]], "弱い：画面が白く光る演出を弱くする"],
	["shake", "画面のゆれ", [[true, "あり"], [false, "なし"]], "なし：鉄球や爆発で画面をゆらさない"],
	["slow_turn", "カメラを回す間", [[false, "ふつう"], [true, "ゆっくり"]], "ゆっくり：カメラを回している間だけ、時間がゆっくり進む"],
	["sfx_level", "効果音", [[0, "なし"], [1, "小"], [2, "中"], [3, "大"]], "効果音の大きさ"],
	["bgm_level", "曲", [[0, "なし"], [1, "小"], [2, "中"], [3, "大"]], "曲（BGM）の大きさ"],
	["fullscreen", "画面", [[false, "ウィンドウ"], [true, "全画面"]], "F11 でも切りかえられる"],
]

func setup(s: GameSettings) -> void:
	settings = s
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main = Control.new()
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var key: String = row[0]
		var y := ROW_Y + i * ROW_H
		_label(_main, row[1], Vector2(6, y + 3))
		var buttons := {}
		var x := BUTTON_X
		for choice in row[2]:
			var v = choice[0]
			var b := _button(_main, "", Vector2(x, y), func(): set_value(key, v))
			b.mouse_entered.connect(func(): _note.text = row[3])
			buttons[v] = b
			x += 14.0 + UiText.SMALL_FONT.get_string_size("● " + choice[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_rows[key] = buttons
	_button(_main, "操作とキーの割り当て", Vector2(6, ROW_Y + ROWS.size() * ROW_H + 2), func(): show_controls(true))
	_note = _label(_main, "", Vector2(6, SIZE.y - 13))
	_note.modulate.a = 0.75
	# 操作とキーの割り当て（2026-11-29、桜井さんの原則 #195。前は操作の一覧だけ）
	_controls = Control.new()
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls.visible = false
	add_child(_controls)
	_label(_controls, "操作とキー", Vector2(6, 24))
	var hdr := HBoxContainer.new()
	hdr.position = Vector2(SIZE.x - 196, 21)
	hdr.size = Vector2(190, 14)
	hdr.alignment = BoxContainer.ALIGNMENT_END
	hdr.add_theme_constant_override("separation", 4)
	_controls.add_child(hdr)
	_pad_button = _button(hdr, "パッド", Vector2.ZERO, func(): show_pad(not _pad_root.visible))
	_button(hdr, "はじめに戻す", Vector2.ZERO, reset_keys)
	_button(hdr, "もどる", Vector2.ZERO, func(): show_controls(false))
	_keys_root = Control.new()
	_keys_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls.add_child(_keys_root)
	_pad_root = Control.new()
	_pad_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_root.visible = false
	_controls.add_child(_pad_root)
	var py := KEY_Y
	for line in PAD_LINES:
		_label(_pad_root, line, Vector2(8, py))
		py += KEY_ROW_H
	for i in KeyBinds.ACTIONS.size():
		var a: Array = KeyBinds.ACTIONS[i]
		var action: String = a[0]
		var x := 6.0 + (i / KEY_ROWS) * KEY_COL_W
		var y := KEY_Y + (i % KEY_ROWS) * KEY_ROW_H
		_label(_keys_root, a[1], Vector2(x, y + 2))
		var slots: Array[Button] = []
		for slot in KeyBinds.SLOTS:
			var b := _button(_keys_root, "", Vector2(x + KEY_NAME_W + slot * KEY_SLOT_W, y), func(): wait_key(action, slot))
			b.custom_minimum_size = Vector2(KEY_SLOT_W - 3, 0)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.mouse_entered.connect(_hover_key)
			slots.append(b)
		_key_buttons[action] = slots
	var fy := KEY_Y + KEY_ROWS * KEY_ROW_H + 1
	for line in FIXED_LINES:
		var l := _label(_keys_root, line, Vector2(8, fy))
		l.modulate = Color(1.0, 0.9, 0.55, 0.9)
		fy += 10.0
	_key_note = _label(_controls, "", Vector2(6, SIZE.y - 13))
	_key_note.modulate.a = 0.8
	refresh()

## 1つの設定を変える。
func set_value(key: String, v) -> void:
	settings.set(key, v)
	match key:
		"sfx_level":
			Sfx.level = v
			Sfx.play("ui_click")
		"bgm_level":
			Bgm.level = v
		"fullscreen":
			InventoryMenu.apply_window(v)
	refresh()
	changed.emit()

func show_controls(on: bool) -> void:
	_controls.visible = on
	_main.visible = not on
	show_pad(false)
	_wait = []
	_key_note.text = ""
	refresh()

## action の slot 番目のキーを、次に押すキーにする。
func wait_key(action: String, slot: int) -> void:
	_wait = [action, slot]
	_key_note.text = "「%s」の新しいキーを押す（Esc：やめる　BS：外す）" % KeyBinds.title(action)
	Sfx.play("ui_click")
	refresh()

## キーの割り当てとパッドのボタンの一覧を切りかえる。
func show_pad(on: bool) -> void:
	_pad_root.visible = on
	_keys_root.visible = not on
	_pad_button.text = "キー" if on else "パッド"
	_wait = []
	if _key_note != null:
		_key_note.text = ""

func _hover_key() -> void:
	if _wait.is_empty():
		_key_note.text = "クリックして、新しいキーを押す"

func waiting_key() -> bool:
	return not _wait.is_empty()

## 待っているときに押したキーを入れる。入れかえたら、そのことを下の行に出す。
func press_key(key: int) -> void:
	if _wait.is_empty():
		return
	var action: String = _wait[0]
	var slot: int = _wait[1]
	_wait = []
	if key == KEY_ESCAPE:
		_key_note.text = ""
		refresh()
		return
	elif key == KEY_BACKSPACE or key == KEY_DELETE:
		_key_note.text = "外した" if settings.keys.clear(action, slot) else "最後の1つは外せない"
	else:
		var other := settings.keys.action_of(key)
		if settings.keys.assign(action, slot, key):
			if other != "" and other != action:
				_key_note.text = "%s は「%s」から入れかえた" % [KeyBinds.key_name(key), KeyBinds.title(other)]
			else:
				_key_note.text = "%s を割り当てた" % KeyBinds.key_name(key)
		elif key in KeyBinds.FIXED:
			_key_note.text = "%s は変更できないキー" % KeyBinds.key_name(key)
		else:
			_key_note.text = "「%s」のキーがなくなるので、入れかえられない" % KeyBinds.title(other)
	_keys_changed()

func reset_keys() -> void:
	settings.keys.reset()
	_wait = []
	_key_note.text = "はじめの割り当てに戻した"
	_keys_changed()

func _keys_changed() -> void:
	settings.keys.apply()
	Sfx.play("ui_click")
	refresh()
	changed.emit()

func _input(event: InputEvent) -> void:
	if _wait.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		press_key(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	elif event is InputEventMouseButton and event.pressed:
		_wait = []  # ほかの所をクリックしたら、やめる
		_key_note.text = ""
		refresh()

func controls_shown() -> bool:
	return _controls.visible

func refresh() -> void:
	for action in _key_buttons:
		var bs: Array = _key_buttons[action]
		for slot in bs.size():
			var b: Button = bs[slot]
			var on: bool = _wait.size() == 2 and _wait[0] == action and _wait[1] == slot
			b.text = "…" if on else KeyBinds.key_name(settings.keys.key_at(action, slot))
			b.modulate = Color(1.0, 0.92, 0.6) if on else (Color.WHITE if settings.keys.key_at(action, slot) != 0 else Color(1, 1, 1, 0.45))
	for key in _rows:
		var buttons: Dictionary = _rows[key]
		var row: Array = []
		for r in ROWS:
			if r[0] == key:
				row = r
		for choice in row[2]:
			var on: bool = settings.get(key) == choice[0]
			buttons[choice[0]].text = ("● " if on else "○ ") + choice[1]
			buttons[choice[0]].modulate = Color(1.0, 0.92, 0.6) if on else Color.WHITE

func _label(parent: Node, text: String, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiText.style(l)
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, pos: Vector2, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiText.style_button(b)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
