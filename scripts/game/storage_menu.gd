class_name StorageMenu
extends CanvasLayer
## 主人公の家の収納画面（F・Esc・Tab で閉じる）。
## 左に手持ちの品物、右に収納の品物をアイコンで並べ、クリックで出し入れする（収納はいくつでも入る）。

signal changed

const PANEL_POS := Vector2(8, 8)
const PANEL_SIZE := Vector2(304, 164)
const COL_W := 142.0
const COLS := 7

var run: RunState
var all_mode := false
var _backdrop: Control
var _panel: ColorRect
var _mode_btn: Button
var _bag_head: Label
var _stash_head: Label
var _bag_grid: GridContainer
var _stash_grid: GridContainer
var _info: Label
var _info_time := 0.0
var tip: ItemTip

func setup(r: RunState) -> void:
	run = r
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backdrop = Control.new()
	_backdrop.size = Vector2(320, 180)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.hide()
	add_child(_backdrop)
	_panel = ColorRect.new()
	_panel.color = Color(0.06, 0.05, 0.04, 1.0)
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	add_child(_panel)
	var title := _label(_panel, "主人公の家の収納", Vector2(6, 4))
	title.modulate = Color(1.0, 0.9, 0.65)
	_mode_btn = _button(_panel, "", Vector2(PANEL_SIZE.x - 102, 2), _toggle_mode)
	_mode_btn.custom_minimum_size = Vector2(96, 14)
	_bag_head = _label(_panel, "手持ち（クリックでしまう）", Vector2(6, 18))
	_stash_head = _label(_panel, "収納（クリックで出す）", Vector2(156, 18))
	_bag_grid = _make_grid(Vector2(6, 30))
	_stash_grid = _make_grid(Vector2(156, 30))
	_info = _label(_panel, "", Vector2(6, PANEL_SIZE.y - 14))
	tip = ItemTip.new()
	tip.stats = run.stats
	add_child(tip)
	_panel.hide()

func _make_grid(pos: Vector2) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.position = pos
	scroll.size = Vector2(COL_W, PANEL_SIZE.y - 46)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().value_changed.connect(func(_v):
		if tip != null:
			tip.on_scrolled())
	_panel.add_child(scroll)
	var g := GridContainer.new()
	g.columns = COLS
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	scroll.add_child(g)
	return g

func is_open() -> bool:
	return _panel.visible

func open() -> void:
	all_mode = false
	refresh()
	_backdrop.show()
	_panel.show()
	Sfx.play("ui_open")

func close() -> void:
	if is_open():
		Sfx.play("ui_close")
	if tip != null:
		tip.hide_tip()
	_backdrop.hide()
	_panel.hide()

func _toggle_mode() -> void:
	all_mode = not all_mode
	Sfx.play("ui_click")
	refresh()

func bag_rows() -> Array:
	return Storage.bag_items(run.inventory)

func stash_rows() -> Array:
	return run.storage.items()

func store_item(id: String, all := false) -> bool:
	var n := run.inventory.count(id) if (all or all_mode or Input.is_key_pressed(KEY_SHIFT)) else 1
	if not run.storage.store(run.inventory, id, maxi(1, n)):
		return false
	_say("%sをしまった" % ItemCatalog.name_of(id))
	tip.hide_tip()
	refresh()
	changed.emit()
	return true

func withdraw_item(id: String, all := false) -> bool:
	var n := run.storage.count(id) if (all or all_mode or Input.is_key_pressed(KEY_SHIFT)) else 1
	if not run.storage.withdraw(run.inventory, id, maxi(1, n)):
		return false
	_say("%sを取り出した" % ItemCatalog.name_of(id))
	tip.hide_tip()
	refresh()
	changed.emit()
	return true

func refresh() -> void:
	if run == null:
		return
	_mode_btn.text = "数量：全部まとめて" if all_mode else "数量：1個ずつ"
	_mode_btn.modulate = Color(1.0, 0.92, 0.6) if all_mode else Color.WHITE
	_fill(_bag_grid, bag_rows(), true)
	_fill(_stash_grid, stash_rows(), false)
	var bag_n := bag_rows().size()
	var stash_n := stash_rows().size()
	_bag_head.text = "手持ち(%d)・クリックでしまう" % bag_n
	_stash_head.text = "収納(%d)・クリックで出す" % stash_n

func _fill(grid: GridContainer, rows: Array, to_stash: bool) -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	for row in rows:
		var id: String = row[0]
		var count: int = row[1]
		var b := ItemTip.make_slot(id, count, null, Callable(), false)
		b.mouse_entered.connect(func():
			tip.hover(id, count, b, func():
				return b.global_position + (Vector2(0, 0) if not to_stash else Vector2(b.size.x, 0)), not to_stash))
		b.mouse_exited.connect(func(): tip.unhover(b))
		b.pressed.connect(func():
			if to_stash:
				store_item(id)
			else:
				withdraw_item(id))
		grid.add_child(b)

func _say(text: String) -> void:
	_info.text = text
	_info_time = 2.0

func _process(delta: float) -> void:
	if not is_open():
		return
	_info_time = maxf(0.0, _info_time - delta)
	if _info_time <= 0.0 and _info != null:
		_info.text = "左：しまう　右：取り出す　Shift：全部　%s／Esc：閉じる" % KeyBinds.label("interact")

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F, KEY_ESCAPE, KEY_TAB]) \
			or KeyBinds.event_is(event, "interact") or KeyBinds.event_is(event, "inventory"):
		get_viewport().set_input_as_handled()
		close()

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
	UiText.style_button(b)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
