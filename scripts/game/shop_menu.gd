class_name ShopMenu
extends CanvasLayer
## お店と鍛冶屋の画面（2026-11-25 の設計 3章）。商人のそばで F を押すと開く。開いている間も世界は動く。
## 品物の名前・ランク・特色・値段（鍛冶屋は素材とお金）が並び、クリックで買う・作る。F・Esc・Tab で閉じる。
## 上の「売る」に切りかえると、どの店でも持ち物を売れる（2026-12-24、値段は Selling）。

signal bought(id: String)
signal sold(id: String)
signal forged(id: String)

## 2026-11-26（3回目の直し）：長い説明が見切れていたので、広くして折り返す。値段・材料は2行目。
const PANEL_POS := Vector2(14, 8)
const PANEL_SIZE := Vector2(292, 164)
const ROW_W := PANEL_SIZE.x - 20.0  ## 行の幅（右はスクロールバーの分あける）

var run: RunState
var shop_id := ""
## 売る画面か（false は買う・作る画面）
var selling := false
## 鍛冶屋の「鍛える」画面か（Forge、2026-12-24）
var forging := false
## 最後に売った物（Selling.sell の結果。店を閉じるまで、同じ値段で買い戻せる）
var last_sold := {}
var _tab_buy: Button
var _tab_sell: Button
var _tab_forge: Button
var _panel: ColorRect
var _backdrop: Control
var _title: Label
var _money: Label
var _box: VBoxContainer
var _info: Label
var _info_time := 0.0
var _scroll: ScrollContainer
## カーソルを合わせた品物の説明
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
	_panel.color = Color(0.07, 0.06, 0.05, 1.0)
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	add_child(_panel)
	_title = _label(_panel, "", Vector2(6, 4))
	_money = _label(_panel, "", Vector2(PANEL_SIZE.x - 80, 4))
	_money.size = Vector2(74, 12)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tab_buy = _tab(Vector2(124, 2), func(): show_selling(false))
	_tab_sell = _tab(Vector2(168, 2), func(): show_selling(true))
	_tab_forge = _tab(Vector2(80, 2), show_forging)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(4, 20)
	_scroll.size = Vector2(PANEL_SIZE.x - 8, PANEL_SIZE.y - 38)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 1)
	_scroll.add_child(_box)
	_info = _label(_panel, "", Vector2(6, PANEL_SIZE.y - 15))
	tip = ItemTip.new()
	tip.stats = run.stats
	tip.equipment = run.inventory.equipment
	add_child(tip)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v): tip.on_scrolled())  # スクロール中は説明を出さない
	_panel.hide()

func is_open() -> bool:
	return _panel.visible

func open(id: String) -> void:
	shop_id = id
	selling = false
	forging = false
	last_sold = {}
	_scroll.scroll_vertical = 0
	refresh()
	_backdrop.show()
	_panel.show()
	Sfx.play("ui_open")

func close() -> void:
	if is_open():
		Sfx.play("ui_close")
	tip.hide_tip()
	_backdrop.hide()
	_panel.hide()

## 並んでいる行（テスト用）：[品物の id, 説明, 買える・作れるか]
func rows() -> Array:
	var out := []
	if selling:
		return _sell_rows()
	if forging:
		return _forge_rows()
	if shop_id == "smith":
		for i in Recipes.LIST.size():
			var r: Array = Recipes.LIST[i]
			out.append([r[0], "%s\n　材料：%s" % [_item_text(r[0], r[1]), Recipes.cost_have_text(i, run.inventory)], Recipes.can_make(run.inventory, i)])
	else:
		for i in Shop.STOCK[shop_id].size():
			var row: Array = Shop.STOCK[shop_id][i]
			out.append([row[0], "%s\n　値段：%dG" % [_item_text(row[0], row[2]), row[1]], Shop.can_buy(run.inventory, shop_id, i)])
	return out

## 買う画面と売る画面を切りかえる。
func show_selling(on: bool) -> void:
	if selling == on and not forging:
		return
	_show(on, false)

## 鍛冶屋の「鍛える」画面へ（2026-12-24）。
func show_forging() -> void:
	if shop_id == "smith" and not forging:
		_show(false, true)

func _show(sell: bool, forge: bool) -> void:
	selling = sell
	forging = forge
	_scroll.scroll_vertical = 0
	_info_time = 0.0
	Sfx.play("ui_click")
	refresh()

func _forge_rows() -> Array:
	var out := []
	var inv := run.inventory
	for id in Forge.listed(inv):
		var plus := inv.equipment.plus(id)
		var text := inv.equipment.label(id) + ("（装備中）" if Selling.is_equipped(inv, id) else "")
		if plus >= Forge.MAX:
			out.append([id, "%s\n　%s　これ以上は 鍛えられない" % [text, Forge.power_text(id, plus)], false])
		else:
			out.append([id, "%s\n　%s → %s\n　材料：%s" % [text, Forge.power_text(id, plus), Forge.power_text(id, plus + 1), Forge.cost_text(inv, id)], Forge.can(inv, id)])
	return out

## 鍛える画面の i 番目の装備を鍛える。
func choose_forge(i: int) -> bool:
	var id: String = rows()[i][0]
	var ok := Forge.forge(run.inventory, id)
	if ok:
		_say("%sに 鍛えた！" % run.inventory.equipment.label(id))
		run.add_feat("forge")
		if run.inventory.equipment.plus(id) >= Forge.MAX:
			run.add_feat("forge_max")
		forged.emit(id)
	else:
		_say("これ以上は 鍛えられない" if run.inventory.equipment.plus(id) >= Forge.MAX else "灯り石か、素材か、お金が足りない")
	refresh()
	return ok

func _sell_rows() -> Array:
	var out := []
	var inv := run.inventory
	if not last_sold.is_empty():
		out.append([last_sold["id"], "買い戻す：%s\n　%dG" % [_named(last_sold["id"], last_sold["n"]), last_sold["money"]], inv.money >= last_sold["money"]])
	var needed := run.goal_rows().map(func(r): return r[0])
	for id in Selling.listed(inv):
		var text := inv.equipment.label(id)
		var unit := Selling.lot(id)
		if ItemCatalog.exists(id):
			if Selling.is_equipped(inv, id):
				text += "（装備中）"
		else:
			text += "　%d%s" % [inv.count(id), "本" if ItemCatalog.is_arrow(id) else "個"]
			if id in needed:
				text += "　★目標の材料"
		out.append([id, "%s\n　売り値：%s%dG" % [text, "%d本で " % unit if unit > 1 else "", Selling.price(id)], Selling.can_sell(inv, id)])
	return out

static func _named(id: String, n: int) -> String:
	return ItemCatalog.label(id) + (" ×%d" % n if n > 1 else "")

## 売る画面の i 番目の行を選ぶ：売る（all なら全部）か、買い戻す。
func choose_sell(i: int, all := false) -> bool:
	var row: Array = rows()[i]
	var id: String = row[0]
	if i == 0 and not last_sold.is_empty():
		var back := Selling.buy_back(run.inventory, last_sold)
		if back:
			_say("%sを買い戻した" % _named(id, last_sold["n"]))
			last_sold = {}
			run.check_goal()
			bought.emit(id)
		else:
			_say("お金が足りない")
		refresh()
		return back
	var r := Selling.sell(run.inventory, id, all)
	if r.is_empty():
		_say("装備している物は売れない" if ItemCatalog.exists(id) else "%d本そろうと売れる" % Selling.lot(id))
		return false
	last_sold = r
	_say("%sを %dGで売った" % [_named(id, r["n"]), r["money"]])
	sold.emit(id)
	refresh()
	return true

## i 番目の行を買う（鍛冶屋なら作る。売る画面なら売る）。
func choose(i: int) -> bool:
	if selling:
		return choose_sell(i)
	if forging:
		return choose_forge(i)
	var ok := false
	var id := ""
	if shop_id == "smith":
		id = Recipes.LIST[i][0]
		ok = Recipes.make(run.inventory, i)
		run.check_goal()
	else:
		id = Shop.STOCK[shop_id][i][0]
		ok = Shop.buy(run.inventory, shop_id, i)
	if ok:
		_say("%sを%s" % [ItemCatalog.name_of(id), "作った" if shop_id == "smith" else "買った"])
		bought.emit(id)
	else:
		if ItemCatalog.exists(id) and run.inventory.equipment.has(id):
			_say("もう持っている")
		elif ItemCatalog.is_key(id) and run.inventory.count(id) > 0:
			_say("もう持っている")
		else:
			_say("お金か素材が足りない" if shop_id == "smith" else "お金が足りない")
	refresh()
	return ok

func _item_text(id: String, n: int) -> String:
	var text := ItemCatalog.label(id)
	if n > 1:
		text += " ×%d" % n
	if ItemCatalog.exists(id):
		if run.inventory.equipment.has(id):
			text += "（持っている）"
		var t := ItemCatalog.trait_of(id)
		if ItemCatalog.slot(id) == Equipment.Slot.STAFF:
			var names: Array[String] = []
			for sp in ItemCatalog.spells(id):
				names.append(Magic.NAMES[sp])
			t = "・".join(names) + ("　" + t if t != "" else "")
		if t != "":
			text += "\n　" + t
	elif ItemCatalog.is_tool_item(id):
		text += "\n　" + ItemCatalog.trait_of(id)
	elif ItemCatalog.is_key(id):
		if run.inventory.count(id) > 0:
			text += "（持っている）"
		text += "\n　" + str(ItemCatalog.KEYS[id].get("short", ""))
	return text

func refresh() -> void:
	_title.text = Shop.NAMES.get(shop_id, "お店")
	_money.text = "お金 %dG" % run.inventory.money
	_tab_buy.text = "作る" if shop_id == "smith" else "買う"
	_tab_sell.text = "売る"
	_tab_forge.text = "鍛える"
	_tab_forge.visible = shop_id == "smith"
	_tab_forge.modulate = Color(1.0, 0.92, 0.6) if forging else Color(0.6, 0.6, 0.65)
	_tab_buy.modulate = Color(0.6, 0.6, 0.65) if selling or forging else Color(1.0, 0.92, 0.6)
	_tab_sell.modulate = Color(1.0, 0.92, 0.6) if selling else Color(0.6, 0.6, 0.65)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var rs := rows()
	if rs.is_empty():
		_label(_box, "売れる物を持っていない", Vector2.ZERO)
	for i in rs.size():
		var idx := i
		var id: String = rs[i][0]
		var b := _button(_box, rs[i][1], func(): choose(idx))
		b.icon = ItemIcons.texture(id)
		b.modulate = Color.WHITE if rs[i][2] else Color(0.55, 0.55, 0.6)  # 透かすと後ろの文字が見えるので、暗くするだけ
		if selling:
			if not (i == 0 and not last_sold.is_empty()) and rs[i][2] and run.inventory.count(id) >= Selling.lot(id) * 2:
				_corner_button(b, "All", "全部売る", false, func(): choose_sell(idx, true))
		elif shop_id == "smith" and not forging and ItemCatalog.exists(id) and not run.owns_gear(id):
			_goal_button(b, id)
		b.mouse_entered.connect(func(): tip.hover(id, 1, b, func():
			var y_off := b.size.y - 6.0 if b.global_position.y < 95.0 else -54.0
			return b.global_position + Vector2(120.0, y_off)))
		b.mouse_exited.connect(func(): tip.unhover(b))

## 行の右上の「目標」ボタン。選ぶと、材料の集まり具合が遊んでいる画面に出る（2026-12-24）。
func _goal_button(row: Button, id: String) -> void:
	var on := run.goal == id
	_corner_button(row, "Goal", "★目標" if on else "目標にする", on, func():
		run.set_goal(id)
		Sfx.play("ui_click")
		_say("%sを目標にした" % ItemCatalog.name_of(id) if run.goal == id else "目標を外した")
		refresh())

## 行の右上の小さいボタン。
func _corner_button(row: Button, node_name: String, text: String, on: bool, on_press: Callable) -> void:
	var g := Button.new()
	g.name = node_name
	g.text = text
	g.focus_mode = Control.FOCUS_NONE
	UiText.style_button(g)
	g.modulate = Color(1.0, 0.92, 0.6) if on else Color.WHITE
	row.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 1)
	g.pressed.connect(on_press)

func _tab(pos: Vector2, on_press: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.custom_minimum_size.x = 40.0
	b.focus_mode = Control.FOCUS_NONE
	UiText.style_button(b)
	b.pressed.connect(on_press)
	_panel.add_child(b)
	return b

func _say(text: String) -> void:
	_info.text = text
	_info_time = 2.0

func _process(delta: float) -> void:
	if not is_open():
		return
	_info_time = maxf(0.0, _info_time - delta)
	if _info_time <= 0.0 and _info != null:
		_info.text = "クリック：%s　%s／Esc：閉じる" % ["売る" if selling else ("鍛える" if forging else "作る" if shop_id == "smith" else "買う"), KeyBinds.label("interact")]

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

func _button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.x = ROW_W
	b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY  # 日本語の長文でも右にはみ出さず折り返す
	UiText.style_button(b)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
