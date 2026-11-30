class_name ItemTip
extends ColorRect
## 品物にカーソルを合わせたときに出す、詳しい説明の箱（2026-11-25 夜の設計 2章）。
## 持ち物のページ・装備のページ・お店の画面で使う。hover(…) でしばらく合わせると出し（show_item はすぐ出す）、hide_tip() で消す。

const PAD := Vector2(4, 3)
const MAX_W := 170.0

var _title: Label
var _body: Label
## 今出している品物の id（テスト用）
var item_id := ""
## 装備のレベルの制限を見るのに使う（なければ制限を出さない）
var stats: PlayerStats
## スクロールしている間（と止まってから少しの間）は説明を出さない（2026-11-26 の3回目の直し）。
## 止まってからカーソルを動かすと、そのとき重なっている品物の説明がまた出る。
const QUIET_SECONDS := 0.35
var quiet_time := 0.0
var _hover: Control = null
var _hover_id := ""
var _hover_count := 0
var _hover_at: Callable

func _init() -> void:
	color = Color(0.03, 0.04, 0.06, 0.96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	_title = UiText.label()
	_title.position = PAD
	add_child(_title)
	_body = UiText.label()
	_body.position = PAD + Vector2(0, 12)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.modulate = Color(0.85, 0.9, 1.0)
	add_child(_body)
	hide()

## 箱に出す文：[1行目, 本文]。
func texts(id: String, count := 0) -> Array:
	var head := ItemCatalog.label(id)
	if ItemCatalog.exists(id):
		head += "　ランク%d" % ItemCatalog.rank(id)
		head += "　%s" % Equipment.NAMES[ItemCatalog.slot(id)]
	elif count > 1:
		head += " ×%d" % count
	var body := ItemCatalog.describe(id)
	if ItemCatalog.exists(id):
		var r := ItemCatalog.rank(id)
		var base := "つよさ＋%d" % Equipment.rank_attack(r)
		if ItemCatalog.slot(id) == Equipment.Slot.ARMOR:
			base = "いのち＋%d" % (r * Equipment.HP_PER_ARMOR_RANK + int(ItemCatalog.trait_value(id, "hp", 0)))
		body = base + "\n" + body
	return [head, body]

## 品物の説明を、画面の点 at のそばに出す（画面からはみ出さないようにずらす）。left なら at の左に出す。
## 箱の幅は文字に合わせ、MAX_W より長い行は折り返す（2026-11-30。前は折り返す本文の幅を正しく測れず、
## 箱がせまいまま文字が右へはみ出していた）。
func show_item(id: String, count := 0, at := Vector2.ZERO, left := false) -> void:
	item_id = id
	var t := texts(id, count)
	_title.text = t[0]
	_title.modulate = ItemIcons.rank_color(id).lightened(0.45) if ItemCatalog.exists(id) else Color.WHITE
	_body.text = t[1]
	_title.size = Vector2.ZERO
	# 折り返さないときの幅を測ってから、箱の幅を決めて折り返す
	_body.autowrap_mode = TextServer.AUTOWRAP_OFF
	_body.custom_minimum_size = Vector2.ZERO
	_body.size = Vector2.ZERO
	var inner := maxf(_title.get_minimum_size().x, minf(MAX_W - PAD.x * 2, _body.get_minimum_size().x))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = inner
	_body.size = Vector2(inner, 0)
	var w := ceilf(inner + PAD.x * 2)
	var h := ceilf(_body.position.y + _body.get_combined_minimum_size().y + PAD.y)
	size = Vector2(w, h)
	var p := Vector2(at.x - w - 4.0, at.y) if left else at + Vector2(10, 8)
	if not left and p.x + w > SCREEN.x - EDGE:
		p.x = at.x - w - 6.0
	p.x = clampf(p.x, EDGE, SCREEN.x - EDGE - w)
	p.y = clampf(p.y, EDGE, SCREEN.y - EDGE - h)
	position = p - (get_parent().global_position if get_parent() is Control else Vector2.ZERO)
	show()

## 画面（ゲームの座標）の大きさと、ふちからあける幅
const SCREEN := Vector2(320, 180)
const EDGE := 2.0

func hide_tip() -> void:
	item_id = ""
	hide()

## カーソルを合わせてから説明が出るまでの秒（2026-11-30 ユーザーの指摘：カーソルを一定時間合わせたときだけ出す）。
const HOVER_DELAY := 0.5
## 説明が出るまでの残りの秒。負なら待っていない。
var _wait := -1.0
var _hover_left := false

## カーソルが anchor（品物のボタン）に乗った。HOVER_DELAY 秒そのままなら説明を出す。where は説明を出す画面の点を返す。
## left なら where の左に出す（装備のページ）。
func hover(id: String, count: int, anchor: Control, where: Callable, left := false) -> void:
	hide_tip()
	_hover = anchor
	_hover_id = id
	_hover_count = count
	_hover_at = where
	_hover_left = left
	_wait = HOVER_DELAY

## カーソルが anchor から出た。
func unhover(anchor: Control) -> void:
	if anchor == _hover:
		_hover = null
		_wait = -1.0
		hide_tip()

## 一覧がスクロールした。説明を消し、少しの間は出さない。
func on_scrolled() -> void:
	quiet_time = QUIET_SECONDS
	_wait = -1.0
	hide_tip()

func _process(delta: float) -> void:
	# 当たったときのヒットストップで時間がゆっくりになっても、本当の秒で数える
	var real := delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	quiet_time = maxf(0.0, quiet_time - real)
	if _wait >= 0.0 and quiet_time <= 0.0:
		_wait -= real
		if _wait < 0.0:
			_show_hover()

## スクロールが止まってからカーソルを動かすと、そのとき重なっている品物を待ち直す。
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and quiet_time <= 0.0 and not visible and _wait < 0.0 and _hover != null:
		_wait = HOVER_DELAY

func _show_hover() -> void:
	_wait = -1.0
	if _hover == null or not is_instance_valid(_hover) or not _hover.is_visible_in_tree():
		return
	show_item(_hover_id, _hover_count, _hover_at.call(), _hover_left)

## カーソルを合わせると tip に説明が出る、アイコンの箱（20×20）。count が1より大きければ右下に数。
static func make_slot(id: String, count: int, tip: ItemTip, on_press := Callable(), dim := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(20, 20)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = ItemIcons.texture(id)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var frame := ItemIcons.rank_color(id)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.12, 0.14, 0.19) if st != "hover" else Color(0.22, 0.26, 0.34)
		box.border_color = frame if st != "hover" else frame.lightened(0.4)
		box.set_border_width_all(1)
		box.set_content_margin_all(1)
		b.add_theme_stylebox_override(st, box)
	if dim:
		b.modulate = Color(1, 1, 1, 0.4)
	if count > 1:
		var l := UiText.label()
		l.text = str(count) if count < 1000 else "999+"
		l.position = Vector2(0, 10)
		l.size = Vector2(20, 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	if tip != null:
		b.mouse_entered.connect(func(): tip.hover(id, count, b, func(): return b.global_position + Vector2(b.size.x, 0)))
		b.mouse_exited.connect(func(): tip.unhover(b))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b
