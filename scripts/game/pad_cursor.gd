class_name PadCursor
extends Node
## ゲームパッドで遊ぶ（2026-11-29）。歩く・調べる・回転斬りなどのボタンは KeyBinds が InputMap に入れる。
## ここでは、マウスでしていることをパッドで代わりにする：
##   右スティック → カーソルを動かす（PadAim）　RT → 左クリック（押して溜め、離して撃つ弓も同じ）
##   十字キー左右 → ホイール（魔法・道具を替える）　十字キー下 → 持ちかえ（slot_step）　Start → Esc（止める画面）
## メニューのボタンも、カーソルを合わせて RT で押せる。止めている間も動く（process_mode ALWAYS）。
## 本物のパッドでの確かめはまだ（クラウドにはパッドがない）。

signal slot_step(d: int)

var aim := PadAim.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return
	var dev: int = pads[0]
	var real := delta / maxf(Engine.time_scale, 0.01)
	var vp := get_viewport()
	var step := PadAim.cursor_step(Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)), real)
	if step != Vector2.ZERO:
		var rect := vp.get_visible_rect()
		vp.warp_mouse((vp.get_mouse_position() + step).clamp(rect.position, rect.end - Vector2.ONE))
	match aim.trigger(Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)):
		1:
			_mouse_button(MOUSE_BUTTON_LEFT, true)
		-1:
			_mouse_button(MOUSE_BUTTON_LEFT, false)

func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton and event.pressed):
		return
	match event.button_index:
		JOY_BUTTON_START:
			_key(KEY_ESCAPE)
		JOY_BUTTON_DPAD_LEFT:
			_wheel(MOUSE_BUTTON_WHEEL_UP)
		JOY_BUTTON_DPAD_RIGHT:
			_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		JOY_BUTTON_DPAD_DOWN:
			slot_step.emit(1)

## マウスのボタンを押した（放した）ことにする。位置は今のカーソル（ウィンドウの座標にして渡す）。
func _mouse_button(button: MouseButton, pressed: bool) -> void:
	var vp := get_viewport()
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = vp.get_screen_transform() * vp.get_mouse_position()
	ev.global_position = ev.position
	if pressed and button == MOUSE_BUTTON_LEFT:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)

func _wheel(button: MouseButton) -> void:
	_mouse_button(button, true)
	_mouse_button(button, false)

func _key(key: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
