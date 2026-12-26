class_name KeyBinds
extends RefCounted
## キーの割り当て（2026-11-29、桜井さんの原則 #195 キーコンフィグは用意する）。
## 動作ごとにキーを2つまで持つ（物理キー：キーボードの並びが違っても、同じ場所のキー）。
## 設定の「操作とキー」のページで変え、GameSettings と一緒に settings.json に保存する。
## Esc（止める画面）・F11（全画面）・1〜5（持ちかえ）とマウスは変えない（FIXED）。
## 使うときは Godot の InputMap に入れる（apply）。ゲームパッドのボタンも同じ動作に入れる（PAD）。

## 1つの動作に付けられるキーの数
const SLOTS := 2

## [動作の id, 画面に出す名前, はじめのキー]
const ACTIONS := [
	["move_up", "上へ歩く", [KEY_W, KEY_UP]],
	["move_down", "下へ歩く", [KEY_S, KEY_DOWN]],
	["move_left", "左へ歩く", [KEY_A, KEY_LEFT]],
	["move_right", "右へ歩く", [KEY_D, KEY_RIGHT]],
	["interact", "調べる・話す", [KEY_F]],
	["inventory", "持ち物", [KEY_TAB]],
	["map", "全体マップ", [KEY_M]],
	["spin", "回転斬り", [KEY_SPACE]],
	["crouch", "しゃがみ・回避", [KEY_C, KEY_CTRL]],
	["hook", "鉤縄", [KEY_R]],
	["light", "おもかげ灯し", [KEY_G]],
	["cam_left", "カメラを左へ", [KEY_Q]],
	["cam_right", "カメラを右へ", [KEY_E]],
]

## 前の版で保存したキーが、あとから足した動作のはじめのキーと重なったときに使う、空いていそうなキー
const SPARE := [KEY_V, KEY_B, KEY_H, KEY_T, KEY_Z, KEY_X, KEY_N]

## 割り当てられないキー（ほかの決まった働きがある）
const FIXED := [KEY_ESCAPE, KEY_F11, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]

## ゲームパッドのボタン（変えない）。動作 → [ボタン, ...]。軸は [軸, 向き(+1/-1)]。
## 狙い（右スティックでカーソル）と使う（RT）は PadCursor が受け持つ。
const PAD_BUTTONS := {
	"interact": [JOY_BUTTON_A],
	"spin": [JOY_BUTTON_X],
	"hook": [JOY_BUTTON_Y],
	"light": [JOY_BUTTON_LEFT_STICK],
	"crouch": [JOY_BUTTON_B],
	"inventory": [JOY_BUTTON_BACK],
	"map": [JOY_BUTTON_DPAD_UP],
	"cam_left": [JOY_BUTTON_LEFT_SHOULDER],
	"cam_right": [JOY_BUTTON_RIGHT_SHOULDER],
}
const PAD_AXES := {
	"move_up": [JOY_AXIS_LEFT_Y, -1],
	"move_down": [JOY_AXIS_LEFT_Y, 1],
	"move_left": [JOY_AXIS_LEFT_X, -1],
	"move_right": [JOY_AXIS_LEFT_X, 1],
}
## スティックの遊び（これより小さい傾きは0）
const DEADZONE := 0.25

## 動作 → [キー, キー]（0 は空き）
var keys := {}
## 最後に InputMap に入れた割り当て（画面の「F：開ける」などの文字に使う。label）
static var current: KeyBinds = null

func _init() -> void:
	reset()

## はじめの割り当てに戻す。
func reset() -> void:
	keys.clear()
	for a in ACTIONS:
		keys[a[0]] = _slots(a[2])

static func _slots(list: Array) -> Array:
	var out: Array = []
	for i in SLOTS:
		out.append(int(list[i]) if i < list.size() else 0)
	return out

static func ids() -> Array:
	return ACTIONS.map(func(a): return a[0])

static func title(action: String) -> String:
	for a in ACTIONS:
		if a[0] == action:
			return a[1]
	return action

func key_at(action: String, slot: int) -> int:
	return int(keys[action][slot]) if keys.has(action) and slot >= 0 and slot < SLOTS else 0

## key を使っている動作（なければ ""）。
func action_of(key: int) -> String:
	for a in keys:
		if key != 0 and key in keys[a]:
			return a
	return ""

## action の slot 番目に key を入れる。ほかの動作（または同じ動作のもう1つ）が使っていれば入れかえる
## （そちらには、こちらの前のキーが入る）。入れかえでその動作のキーがなくなるとき・割り当てられないキーは false。
func assign(action: String, slot: int, key: int) -> bool:
	if not keys.has(action) or slot < 0 or slot >= SLOTS or key == 0 or key in FIXED:
		return false
	var old: int = keys[action][slot]
	if old == key:
		return true
	var other := action_of(key)
	if other != "":
		var i: int = keys[other].find(key)
		if other != action and old == 0 and _count(other) <= 1:
			return false
		keys[other][i] = old
		_compact(other)
	keys[action][slot] = key
	_compact(action)
	return true

## action の slot 番目のキーを外す。最後の1つは外せない。
func clear(action: String, slot: int) -> bool:
	if key_at(action, slot) == 0 or _count(action) <= 1:
		return false
	keys[action][slot] = 0
	_compact(action)
	return true

func _count(action: String) -> int:
	return keys[action].filter(func(k): return k != 0).size()

## 空きを後ろへ（1つめがいつも埋まっている）。
func _compact(action: String) -> void:
	var list: Array = keys[action].filter(func(k): return k != 0)
	keys[action] = _slots(list)

func to_dict() -> Dictionary:
	var d := {}
	for a in keys:
		d[a] = (keys[a] as Array).duplicate()
	return d

## 保存したものを読む。壊れた値・割り当てられないキーは前のまま。同じキーが2つの動作にあれば、はじめに戻す。
func load_dict(d: Dictionary) -> void:
	for a in keys:
		var v = d.get(a)
		if not v is Array or (v as Array).is_empty():
			continue
		var list: Array = []
		var ok := true
		for k in v:
			if not (k is int or k is float) or int(k) in FIXED or int(k) < 0:
				ok = false
				break
			if int(k) != 0:
				list.append(int(k))
		if ok and not list.is_empty():
			keys[a] = _slots(list)
	for a in keys:
		if not d.has(a):
			_make_room(a)
	var seen := {}
	for a in keys:
		for k in keys[a]:
			if k == 0:
				continue
			if seen.has(k):
				reset()
				return
			seen[k] = true

## 保存したときにはなかった動作 a のキーが、ほかの動作に使われていたら、空いているキーに替える。
func _make_room(a: String) -> void:
	var used := {}
	for o in keys:
		if o != a:
			for k in keys[o]:
				used[k] = true
	var list: Array = keys[a].filter(func(k): return k != 0 and not used.has(k))
	if list.is_empty():
		list = SPARE.filter(func(k): return not used.has(k)).slice(0, 1)
	if not list.is_empty():
		keys[a] = _slots(list)

## InputMap に入れる（キーと、ゲームパッドのボタン・スティック）。
func apply() -> void:
	current = self
	for a in keys:
		if InputMap.has_action(a):
			InputMap.action_erase_events(a)
		else:
			InputMap.add_action(a, DEADZONE)
		for k in keys[a]:
			if k != 0:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(a, ev)
		for b in PAD_BUTTONS.get(a, []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			InputMap.action_add_event(a, jb)
		if PAD_AXES.has(a):
			var jm := InputEventJoypadMotion.new()
			jm.axis = PAD_AXES[a][0]
			jm.axis_value = float(PAD_AXES[a][1])
			InputMap.action_add_event(a, jm)

## 動作のキーが押されているか。InputMap にまだなければ、はじめのキーで調べる（試作1など）。
static func pressed(action: String) -> bool:
	if InputMap.has_action(action):
		return Input.is_action_pressed(action)
	for a in ACTIONS:
		if a[0] == action:
			for k in a[2]:
				if Input.is_physical_key_pressed(k):
					return true
	return false

## event がその動作を押したところか（くり返しは数えない）。スティックの傾きは歩くためだけに使い、ここでは数えない
## （傾けている間ずっと届くので、メニューが流れてしまう）。
static func event_is(event: InputEvent, action: String) -> bool:
	if event is InputEventJoypadMotion:
		return false
	return InputMap.has_action(action) and event.is_action_pressed(action, false)

## 画面に出す、その動作の1つめのキーの名前（例「F」）。
static func label(action: String) -> String:
	if current != null:
		return key_name(current.key_at(action, 0))
	for a in ACTIONS:
		if a[0] == action:
			return key_name(a[2][0])
	return "?"

## キーの短い名前（画面に出す）。矢印は記号。
static func key_name(key: int) -> String:
	match key:
		0:
			return "－"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_SPACE:
			return "Space"
		KEY_ESCAPE:
			return "Esc"
		KEY_CTRL:
			return "Ctrl"
		KEY_SHIFT:
			return "Shift"
		KEY_ALT:
			return "Alt"
		KEY_ENTER:
			return "Enter"
		KEY_BACKSPACE:
			return "BS"
	var s := OS.get_keycode_string(key)
	return s.substr(0, 6) if s != "" else "?"
