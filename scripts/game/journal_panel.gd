class_name JournalPanel
extends Control
## 記録のページ（2026-11-26 独自の開発1）【提案】。インベントリ画面の「記録」。テラリアの図鑑やコアキーパーの記録のように、
## 見つけたもの・倒したものを読み返せる。欄：記憶のかけら（12。番号を押すと言葉）・魔物の図鑑（倒した数と弱点）・装飾品・
## 頼みごと（2026-12-24、Requests）・踏破（Completion）・挑戦（Stars。装いの着がえも）・実績（Achievements とボスを倒した時間）。

signal look_changed

enum Tab { FRAGMENTS, BESTIARY, CHARMS, REQUESTS, REGIONS, STARS, FEATS }

const TAB_NAMES := {Tab.FRAGMENTS: "かけら", Tab.BESTIARY: "図鑑", Tab.CHARMS: "装飾品", Tab.REQUESTS: "頼みごと",
	Tab.REGIONS: "踏破", Tab.STARS: "★の挑戦", Tab.FEATS: "実績"}

const SIZE := Vector2(304, 144)

var run: RunState
var world: WorldMap  ## 踏破のページに使う（field.gd が渡す）
var achievements := Achievements.new()  ## field.gd が同じものを渡す
var tab: Tab = Tab.FRAGMENTS
var selected_fragment := 0
var _tab_buttons := {}
var _frag_root: Control
var _frag_buttons: Array[Button] = []
var _frag_head: Label
var _frag_text: Label
var _list_root: Control
var _list_box: VBoxContainer
var _look_button: Button
var _scroll: ScrollContainer

func setup(r: RunState) -> void:
	run = r
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 6.0
	for t in TAB_NAMES:
		var tt: Tab = t
		_tab_buttons[t] = _button(self, TAB_NAMES[t], Vector2(x, 0), func(): show_tab(tt))
		x += TAB_NAMES[t].length() * 10.0 + 8.0
	# 記憶のかけら：左に番号（2列×6）、右に言葉
	_frag_root = Control.new()
	_frag_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frag_root)
	_frag_head = _label(_frag_root, "", Vector2(6, 18))
	for i in Story.FRAGMENTS.size():
		var n := i + 1
		var b := _button(_frag_root, "", Vector2(6 + (i / 6) * 44, 32 + (i % 6) * 17), func(): select_fragment(n))
		b.custom_minimum_size = Vector2(40, 15)
		_frag_buttons.append(b)
	_frag_text = _label(_frag_root, "", Vector2(96, 34))
	_frag_text.size = Vector2(204, 100)
	_frag_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	# 図鑑と装飾品：スクロールする行
	_list_root = Control.new()
	_list_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list_root)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.position = Vector2(6, 18)
	scroll.size = Vector2(292, 124)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_root.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 1)
	scroll.add_child(_list_box)
	_look_button = _button(_list_root, "", Vector2(6, 18), change_look)
	refresh()

## 次の装いに着がえる（★の挑戦の ごほうび）。
func change_look() -> void:
	Stars.change_look(run)
	Sfx.play("ui_click")
	look_changed.emit()
	refresh()

func show_tab(t: Tab) -> void:
	tab = t
	refresh()

func select_fragment(n: int) -> void:
	if run.flags.get(Story.fragment_flag(n), false):
		selected_fragment = n
	refresh()

func refresh() -> void:
	if run == null:
		return
	for t in _tab_buttons:
		_tab_buttons[t].modulate = Color(1.0, 0.92, 0.6) if t == tab else Color(1, 1, 1, 0.6)
	_frag_root.visible = tab == Tab.FRAGMENTS
	_list_root.visible = tab != Tab.FRAGMENTS
	_look_button.visible = tab == Tab.STARS and Stars.looks(run).size() > 1
	_look_button.text = "装いを かえる：%s" % HeroModel.STYLES[run.look]["title"]
	var top := 36.0 if _look_button.visible else 18.0
	_scroll.position.y = top
	_scroll.size.y = SIZE.y - 2.0 - top
	match tab:
		Tab.FRAGMENTS:
			_refresh_fragments()
		Tab.BESTIARY:
			_fill(bestiary_rows(run))
		Tab.CHARMS:
			_fill(charm_rows(run))
		Tab.REQUESTS:
			_fill(Requests.journal_rows(run))
		Tab.REGIONS:
			_fill(Completion.journal_rows(run, world) if world != null else [])
		Tab.STARS:
			_fill(Stars.journal_rows(run))
		Tab.FEATS:
			_fill(achievements.journal_rows(run))

func _refresh_fragments() -> void:
	if selected_fragment > 0 and not run.flags.get(Story.fragment_flag(selected_fragment), false):
		selected_fragment = 0
	var got := Story.fragment_count(run.flags)
	_frag_head.text = "記憶のかけら　%d / %d　（幻の橋の向こうにある）" % [got, Story.FRAGMENTS.size()]
	for i in _frag_buttons.size():
		var n := i + 1
		var have: bool = run.flags.get(Story.fragment_flag(n), false)
		_frag_buttons[i].text = ("%d ★" % n) if have else ("%d ？" % n)
		_frag_buttons[i].disabled = not have
		_frag_buttons[i].modulate = Color(1.0, 0.92, 0.6) if n == selected_fragment else Color.WHITE
	if selected_fragment > 0:
		_frag_text.text = Story.fragment(selected_fragment, Story.flags(run)["garde_known"])
	elif got > 0:
		_frag_text.text = "番号を押すと、かけらの記憶を読み返せる。"
	else:
		_frag_text.text = "まだひとつも見つけていない。\n床の瞳の印を探し、その目が向く方を画面の上にして見てみよう。"
	if run.flags.get(Story.BAD_END_FLAG, false) and got < Story.FRAGMENTS.size() and selected_fragment <= 0:
		_frag_text.text += "\n全体マップに、残るかけらの印がともっている。"

func _fill(rows: Array) -> void:
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	for r in rows:
		var l := _label(_list_box, r[0], Vector2.ZERO)
		l.custom_minimum_size.x = 276.0
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		if r[1]:
			l.modulate = Color(1, 1, 1, 0.45)

## 魔物の図鑑の行 [文字, うすく出すか]。倒したことのない魔物は名前を伏せる。
static func bestiary_rows(r: RunState) -> Array:
	var out: Array = []
	var seen := 0
	for k in EnemyKind.DATA:
		if int(r.kills.get(k, 0)) > 0:
			seen += 1
	out.append(["倒した魔物の種類　%d / %d" % [seen, EnemyKind.DATA.size()], false])
	for k in EnemyKind.DATA:
		var n := int(r.kills.get(k, 0))
		if n == 0:
			out.append(["？？？", true])
			continue
		var weak: Array = []
		var resist: Array = []
		for src in EnemyKind.AFFINITY.get(k, {}):
			var m: float = EnemyKind.AFFINITY[k][src]
			(weak if m > 1.0 else resist).append(BossGuard.SOURCE_NAMES.get(src, src))
		var stars := Stars.kind_stars(r, k)
		var line := "%s　×%d　%s" % [EnemyKind.DATA[k][0], n, "★".repeat(stars) + "☆".repeat(3 - stars)]
		if stars < 3:
			line += "（あと%d体）" % Stars.kind_left(r, k)
		if not weak.is_empty():
			line += "　弱点：" + "・".join(weak)
		if not resist.is_empty():
			line += "　効きにくい：" + "・".join(resist)
		if EnemyKind.knock_mult(k) <= 0.0:
			line += "　押せない"
		line += "\n　落とす：" + Loot.kind_materials_text(k)
		if RareDrops.OF.has(k):
			var rare: String = RareDrops.OF[k]
			line += "　まれに：" + (ItemCatalog.label(rare) if r.owns_gear(rare) else "？？？")
		out.append([line, false])
	return out

const CHARM_PLACES := {Charms.QUIVER: "町の道具屋にありそうだ", Charms.STONE: "山岳の古い祠の奥にありそうだ",
	Charms.ANKLET: "草原の古い祠の奥にありそうだ", Charms.CREST: "廃城の からくり蔵の奥にありそうだ",
	Charms.EMBER: "溶岩の 炉の奥にありそうだ", Charms.MIRROR: "霧の谷の 社の奥にありそうだ",
	Charms.CUP: "試練の階段の 20階を はじめてこえると", Charms.BELL: "試練の階段の 30階を はじめてこえると"}

## 装飾品の行。持っていない物は、ありかの手がかりだけ。
static func charm_rows(r: RunState) -> Array:
	var out: Array = [["装飾品　%d / %d　（持っているだけで効く）" % [Charms.owned(r.inventory), Charms.ALL.size()], false]]
	for id in Charms.ALL:
		if Charms.has(r.inventory, id):
			out.append(["%s：%s" % [ItemCatalog.name_of(id), ItemCatalog.KEYS[id]["info"].trim_prefix("装飾品。")], false])
		else:
			out.append(["？？？　" + CHARM_PLACES.get(id, "幻の橋の向こうにありそうだ"), true])
	return out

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
	UiText.style_button(b)
	b.text = text
	b.position = pos
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
