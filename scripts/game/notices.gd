class_name Notices
extends Control
## 遊んでいる間のお知らせ（2027-01-02）。画面の真ん中に文字だけを出していたのが見にくかったので、3つに分けた。
## 帯（BAND）：大事な知らせ。上の真ん中。重なったら順番に出すので、消えない。エリアの名前も、空いていればここに出す。
## 札（CARD）：拾った物と小さな知らせ。右に3つまで。同じ物は数を足す。入りきらない分は、空くまで待つ。
## 枠（PROMPT）：できない理由と「F：話す」。手に持つ物の箱のすぐ上の小さな枠。最後の1つだけ。

enum Kind { PROMPT, BAND, CARD }

const MAX_CARDS := 3
const HURRY := 2.2  ## 次の帯が待っているときは、この秒で替わる
const SLIDE := 0.18

const BAND_Y := 38.0
const DEATH_Y := 70.0
const CARDS_Y := 44.0  ## 右の列（実績と札）は、方位のすぐ下から
const CARDS_LOW := 134.0  ## ここより下は、手に持つ物の箱と小さな枠の場所
const MAX_W := 288.0  ## 1行の幅。これより長い言葉は折る
const BG := Color(0.07, 0.06, 0.09, 0.88)
const GOLD := Color("ffd54a")
const SUB := Color("e4e9f4")
const CARD_EDGE := Color("7ab8f0")
const KEY_CAP := Color("f0e6c0")
## 行の頭に置かない字
const NO_HEAD := "、。！？）」』ーっゃゅょッャュョ…　 "

var field: Node

var _bands: Array[Dictionary] = []
var _cards: Array[Dictionary] = []
var _small := ""
var _small_t := 0.0
var _in_scene := false
var _column_y := CARDS_Y

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(320, 180)

func post(text: String, seconds: float, kind: Kind) -> void:
	match kind:
		Kind.BAND:
			for b in _bands:
				if b["text"] == text:
					return
			_bands.append(band_of(text, seconds))
		Kind.CARD:
			_add_card({"id": "", "text": text, "sub": "", "amount": 0, "t": 0.0, "life": seconds})
		_:
			_small = text
			_small_t = seconds

## 拾った物の札。同じ物の札が出ていれば、数を足す。
func got(id: String, amount: int, sub := "", seconds := 2.5) -> void:
	for c in _cards:
		if c["id"] == id:
			c["amount"] += amount
			c["text"] = _card_text(id, c["amount"])
			c["sub"] = sub
			c["life"] = c["t"] + seconds
			return
	_add_card({"id": id, "text": _card_text(id, amount), "sub": sub, "amount": amount, "t": 0.0, "life": seconds})

static func _card_text(id: String, amount: int) -> String:
	return "お金 ＋%d" % amount if id == ItemCatalog.MONEY else "%s ×%d" % [ItemCatalog.name_of(id), amount]

func _add_card(c: Dictionary) -> void:
	_cards.append(c)

static func card_lines(c: Dictionary) -> PackedStringArray:
	return (c["text"] + ("" if c["sub"] == "" else "\n" + c["sub"])).split("\n")

static func card_height(c: Dictionary) -> float:
	return 7.0 + 11.0 * card_lines(c).size()

## いま出ている札。残りは、まだ出していない（時間も進めない）。
func cards() -> Array[Dictionary]:
	var y: float = column_top() + field.hud.toast_height()
	var n := 0
	while n < mini(_cards.size(), MAX_CARDS):
		y += card_height(_cards[n])
		if n > 0 and y > CARDS_LOW:
			break
		y += 2.0
		n += 1
	return _cards.slice(0, n)

## 右の列の上の端。帯が右まで届くときは、帯の下へよける。
func column_top() -> float:
	return maxf(CARDS_Y, band_bottom()) if not shown().is_empty() and band_size(shown()).x > 90.0 else CARDS_Y

## 帯（大事な知らせ・エリアの名前）の、すぐ下の高さ。帯がなければ 0。
func band_bottom() -> float:
	return 0.0 if shown().is_empty() else BAND_Y + band_size(shown()).y + 4.0

## 動いている途中の、右の列の上の端（実績の知らせ Hud もここに合わせる）。
func column_y() -> float:
	return _column_y

func clear() -> void:
	_bands.clear()
	_cards.clear()
	_small = ""
	_small_t = 0.0

func step(delta: float) -> void:
	_small_t = maxf(0.0, _small_t - delta)
	if not _bands.is_empty():
		var b := _bands[0]
		b["t"] += delta
		if b["t"] >= (minf(HURRY, b["life"]) if _bands.size() > 1 else b["life"]):
			_bands.pop_front()
	var out := cards()
	for c in out:
		c["t"] += delta
		if out.size() < _cards.size():
			c["life"] = minf(c["life"], maxf(HURRY, c["t"] + SLIDE))
	_cards = _cards.filter(func(c): return c["t"] < c["life"])

## 場面・会話・お店・全体マップの間は、出さないし時間も進めない（見ないうちに消えないように）。
func _process(delta: float) -> void:
	var scene := FieldScenes.playing(field)
	if scene and not _in_scene and band_on() and _bands[0]["subs"].is_empty() and _bands[0]["t"] > 0.5:
		_bands.pop_front()  # もう読めた1行だけの知らせは、場面のあとにもう一度は出さない
	_in_scene = scene
	if visible and not field.notices_hidden():
		step(delta / maxf(Engine.time_scale, 0.01))
	_column_y = move_toward(_column_y, column_top(), delta / maxf(Engine.time_scale, 0.01) * 200.0)
	queue_redraw()

func band() -> Dictionary:
	return {} if _bands.is_empty() else _bands[0]

func band_on() -> bool:
	return not _bands.is_empty()

func small() -> String:
	return _small if _small_t > 0.0 else ""

## いま帯の所に出す物：大事な知らせ。なければエリアの名前。
func shown() -> Dictionary:
	if band_on():
		return _bands[0]
	if field._title_time > 0.0 and field.area != null:
		var region: String = "" if field.area.region == "はじまりの地" or HomeArea.is_home(field.area.id) else field.area.region
		return {"title": field.area.title, "subs": [region] if region != "" else [], "t": 1.0, "life": 1.0 + field._title_time}
	return {}

static func band_of(text: String, seconds: float) -> Dictionary:
	var lines := text.split("\n")
	var head := fold(lines[0], UiText.LARGE_FONT, 12)
	var subs: Array[String] = head.slice(1)
	for i in range(1, lines.size()):
		subs.append_array(fold(lines[i], UiText.SMALL_FONT, 10))
	return {"text": text, "title": head[0], "subs": subs, "t": 0.0, "life": seconds}

static func width_of(text: String, font: Font, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

static func band_size(b: Dictionary) -> Vector2:
	var w := width_of(b["title"], UiText.LARGE_FONT, 12)
	for s in b["subs"]:
		w = maxf(w, width_of(s, UiText.SMALL_FONT, 10))
	return Vector2(maxf(128.0, ceilf(w) + 24.0), 20.0 + 12.0 * b["subs"].size())

## 幅に入らない行を折る。言葉の切れ目（空白・読点・カッコの前）があれば、そこで折る。
static func fold(line: String, font: Font, font_size: int, width := MAX_W) -> Array[String]:
	var out: Array[String] = []
	var rest := line
	while width_of(rest, font, font_size) > width:
		var n := rest.length()
		while n > 1 and width_of(rest.left(n), font, font_size) > width:
			n -= 1
		var cut := n
		for i in range(n, maxi(n - 12, 1), -1):
			if rest[i - 1] in "、。　 ！" and not rest[i] in NO_HEAD or rest[i] in "（「":
				cut = i
				break
		while cut > 1 and rest[cut] in NO_HEAD:
			cut -= 1
		out.append(rest.left(cut))
		rest = rest.substr(cut)
	out.append(rest)
	return out

## 「F：話す（ミナ）」を、キーの名前と言葉に分ける。キーで始まっていなければ、キーは空。
static func split_key(line: String, key: String) -> Array:
	return [key, line.substr(key.length() + 1)] if line.begins_with(key + "：") else ["", line]

# ---------------------------------------------------------------- 描く

func _draw() -> void:
	if field == null or field.player == null or field.notices_hidden():
		return
	var dead: String = field.death_text()
	if dead != "":
		var d := band_of(dead, 9.0)
		d["t"] = 1.0
		_draw_band(d, DEATH_Y)
		return
	var s := shown()
	if not s.is_empty():
		_draw_band(s, BAND_Y)
	_draw_cards()
	_draw_prompt(field.prompt_text())

func _text(pos: Vector2, text: String, color: Color, large := false, width := -1.0) -> void:
	var f: Font = UiText.LARGE_FONT if large else UiText.SMALL_FONT
	var s := 12 if large else 10
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(f, pos, text, align, width, s, 2, Color(UiText.OUTLINE_COLOR, color.a))
	draw_string(f, pos, text, align, width, s, color)

static func _fade(d: Dictionary) -> float:
	return clampf(d["t"] / SLIDE, 0.0, 1.0) * clampf((d["life"] - d["t"]) / SLIDE, 0.0, 1.0)

func _draw_band(b: Dictionary, y: float) -> void:
	var k := _fade(b)
	var box := band_size(b)
	var at := Vector2(roundf((320.0 - box.x) * 0.5), y)
	# 真ん中から左右に開く
	var w := roundf(box.x * (0.4 + 0.6 * k))
	var bar := Rect2(roundf((320.0 - w) * 0.5), y, w, box.y)
	draw_rect(bar, Color(BG, BG.a * k))
	draw_rect(Rect2(bar.position, Vector2(w, 1)), Color(GOLD, k))
	draw_rect(Rect2(bar.position + Vector2(0, box.y - 1), Vector2(w, 1)), Color(GOLD, k))
	_text(at + Vector2(0, 14), b["title"], Color(Color("ffe9a0"), k), true, box.x)
	for i in b["subs"].size():
		_text(at + Vector2(0, 27 + 12 * i), b["subs"][i], Color(SUB, k), false, box.x)

func _draw_cards() -> void:
	var y: float = roundf(_column_y) + field.hud.toast_height()
	for c in cards():
		var lines := card_lines(c)
		var x0 := 21.0 if c["id"] != "" else 6.0
		var w := 0.0
		for l in lines:
			w = maxf(w, width_of(l, UiText.SMALL_FONT, 10))
		w = ceilf(w) + x0 + 8.0
		var h := card_height(c)
		var at := Vector2(roundf(317.0 - w * _fade(c)), y)
		draw_rect(Rect2(at, Vector2(w, h)), BG)
		draw_rect(Rect2(at + Vector2(w - 2, 0), Vector2(2, h)), CARD_EDGE)
		if c["id"] != "":
			draw_texture(ItemIcons.texture(c["id"]), at + Vector2(2, 1))
		for i in lines.size():
			_text(at + Vector2(x0, 13 + 11 * i), lines[i], Color.WHITE if i == 0 else SUB)
		y += h + 2.0

func _draw_prompt(text: String) -> void:
	if text == "":
		return
	var rows: Array = []
	var w := 0.0
	var key: String = field._k("interact")
	var turn := "%s/%s" % [field._k("cam_left"), field._k("cam_right")]
	for line in text.split("\n"):
		for part in fold(line, UiText.SMALL_FONT, 10):
			var r := split_key(part, key)
			if r[0] == "":
				r = split_key(part, turn)
			rows.append(r)
			w = maxf(w, _row_width(r))
	var h := 4.0 + 12.0 * rows.size()
	var box := Rect2(roundf((320.0 - w) * 0.5) - 6.0, field.hud.name_top() - 3.0 - h, w + 12.0, h)
	draw_rect(box, BG)
	for i in rows.size():
		var r: Array = rows[i]
		var x := roundf((320.0 - _row_width(r)) * 0.5)
		var y := box.position.y + 2.0 + 12.0 * i
		if r[0] != "":
			var kw := ceilf(width_of(r[0], UiText.SMALL_FONT, 10)) + 6.0
			draw_rect(Rect2(x, y, kw, 12), KEY_CAP)
			draw_rect(Rect2(x, y + 11, kw, 1), KEY_CAP.darkened(0.4))
			draw_string(UiText.SMALL_FONT, Vector2(x + 3, y + 9), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.1, 0.09, 0.12))
			x += kw + 4.0
		_text(Vector2(x, y + 9), r[1], Color.WHITE)

static func _row_width(r: Array) -> float:
	var w := ceilf(width_of(r[1], UiText.SMALL_FONT, 10))
	return w if r[0] == "" else w + ceilf(width_of(r[0], UiText.SMALL_FONT, 10)) + 10.0
