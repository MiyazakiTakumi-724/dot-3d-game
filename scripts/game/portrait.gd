class_name Portrait
extends RefCounted
## 話す人の顔の絵（2026-12-26、ストーリーの作りこみ）【提案】。話す箱の上に 44×44 のドット絵で出す。
## 服・髪・飾りは ActorModels.PEOPLE の色をそのまま使うので、画面の中の人と同じ人に見える。すべてコードで描く。
## expr（表情）："" ふつう・smile 笑う・sad 悲しむ・surprise おどろく・anger 怒る・closed 目を閉じる。
## talk で口を開け、blink で まばたきする（DialogueBox が動かす）。

const SIZE := 44
const EXPRS := ["", "smile", "sad", "surprise", "anger", "closed"]
const INK := Color("2a1f2e")
const SHADE := Color("3a3560")
const LIGHT := Color("fff2d0")
const SUN := Vector3(-0.5, -0.66, 0.56)
## 人でないものの顔
const SPECIAL := ["king", "eye", "bright"]
const HERO := {"cloth": Color("2e6bd4"), "trim": Color("ffd257"), "hair": Color("ecc054"), "cape": Color("c8403c"), "iris": Color("2f66e8"), "helm": true}

static var _cache := {}

static func has(look: String) -> bool:
	return look == "hero" or look in SPECIAL or ActorModels.has_person(look)

static func texture(look: String, expr := "", talk := false, blink := false) -> Texture2D:
	var key := "%s/%s/%s/%s" % [look, expr, talk, blink]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(image(look, expr, talk, blink))
	return _cache[key]

static func image(look: String, expr := "", talk := false, blink := false) -> Image:
	var c := _Canvas.new()
	if look == "king":
		_king(c, expr)
	elif look in SPECIAL:
		_eye(c, expr, blink)
	else:
		_person(c, HERO if look == "hero" else ActorModels.PEOPLE.get(look, ActorModels.PEOPLE["traveler"]), look, expr, talk, blink)
	c.outline(INK)
	return c.over_background(_back(look))

static func _back(look: String) -> Color:
	return {"king": Color("3a1c3c"), "eye": Color("2c2458"), "bright": Color("2c2458"), "garde": Color("6a4a3c"), "lina": Color("7a5a3e"), "dan": Color("6a5638"),
		"hunter": Color("3a5a48"), "spirit": Color("3a4a6a"), "ancient": Color("5a5040")}.get(look, Color("4a5a68"))

# ---------------------------------------------------------------- 人

static func _person(c: _Canvas, o: Dictionary, look: String, expr: String, talk: bool, blink: bool) -> void:
	var skin: Color = o.get("skin", ActorModels.SKIN)
	var hair: Color = o["hair"]
	var cloth: Color = o["cloth"]
	var trim: Color = o["trim"]
	var kid: bool = float(o.get("s", 1.0)) < 0.85
	var old: bool = hair.s < 0.12 and hair.v > 0.8
	var woman: bool = o.get("long_hair", false) or look in ["hunter", "granny", "child"]
	var dy := 2 if kid else 0
	var f := Vector2(22, 21 + dy)  # 顔の真ん中
	var r := Vector2(11.4, 11.0) if kid else (Vector2(10.4, 11.6) if woman else Vector2(11.0, 12.0))
	# うしろの髪・マント・荷物
	if o.get("long_hair", false):
		c.ell(f + Vector2(0, 5), Vector2(14.5, 18), hair.darkened(0.16))
	if o.get("tail", false):
		c.ell(f + Vector2(12.5, -5), Vector2(4.6, 4.2), hair)
		c.ell(f + Vector2(15.0, 3), Vector2(3.4, 8), hair.darkened(0.08))
		c.rect(Rect2i(32, int(f.y) - 6, 2, 4), trim)
	if o.has("cape"):
		c.ell(Vector2(22, 45), Vector2(22, 13), (o["cape"] as Color))
	# 肩と首
	var wide := 14.0 if kid or woman else 17.0 * float(o.get("belly", 1.0))
	c.ell(Vector2(22, 46), Vector2(wide, 11.5), cloth)
	if o.has("vest"):
		c.half(Vector2(22, 46), Vector2(wide, 11.5), o["vest"], 5.0)
	if o.get("armor", false):
		c.ell(Vector2(22, 46), Vector2(11, 9), ActorModels.STEEL)
		for s: int in [-1, 1]:
			c.ell(Vector2(22 + s * 14, 41), Vector2(6.5, 5.2), ActorModels.STEEL)
			c.ell(Vector2(22 + s * 14, 44), Vector2(6.8, 1.6), trim)
	if o.has("apron"):
		c.rect(Rect2i(15, 40, 14, 4), o["apron"])
		c.rect(Rect2i(15, 36, 2, 5), o["apron"])
		c.rect(Rect2i(27, 36, 2, 5), o["apron"])
	c.rect(Rect2i(18, 31, 9, 6), skin.lerp(SHADE, 0.34))
	c.ell(Vector2(22, 37), Vector2(7.5, 2.4), trim)
	# 耳と顔
	for s: int in [-1, 1]:
		c.ell(f + Vector2(s * (r.x - 0.2), 2.5), Vector2(2.2, 3.0), skin.lerp(SHADE, 0.12))
	if not kid:
		c.ell(f + Vector2(0, 5.5), Vector2(r.x * 0.72, r.y * 0.62), skin.lerp(SHADE, 0.1))  # あご
	c.ell(f, r, skin)
	_features(c, f, o, expr, talk, blink, skin, hair, kid, woman, old)
	if o.get("beard", false):
		_beard(c, f, r, hair, o.get("long_beard", false), talk or expr == "surprise")
	# 前の髪
	if not (o.has("hood") or o.has("scarf") or o.has("helm")):
		_bangs(c, f, r, hair, kid, woman, look)
	if o.has("hood"):
		c.ring(f + Vector2(0, -1), r + Vector2(4.5, 5.0), r + Vector2(-0.6, -1.5), o["hood"], 14)
	if o.has("scarf"):
		c.arc_cap(f + Vector2(0, -1), r + Vector2(2.4, 3.0), hair, -3.0)
		c.arc_cap(f + Vector2(0, -2), r + Vector2(3.0, 3.4), o["scarf"], -4.0)
		c.ell(f + Vector2(0, 14), Vector2(4.0, 2.4), o["scarf"])
	if o.has("hat"):
		var hat: Color = o["hat"]
		c.arc_cap(f + Vector2(0, -8), Vector2(11.5, 11.0), hat, 0.0)
		c.ell(f + Vector2(0, -7.4), Vector2(20, 3.4), hat.darkened(0.05))
		c.rect(Rect2i(int(f.x) - 11, int(f.y) - 12, 23, 2), trim)
	if o.has("helm"):
		_helm(c, f, r, hair)

static func _features(c: _Canvas, f: Vector2, o: Dictionary, expr: String, talk: bool, blink: bool, skin: Color, hair: Color, kid: bool, woman: bool, old: bool) -> void:
	var iris: Color = o.get("iris", Color("6a4a34"))
	var ey := int(f.y) + 1
	var brow := hair.darkened(0.45) if not old else Color("b8b0a8")
	var narrow: bool = o.get("smile", false) or old
	var blush := skin.lerp(Color("f07a68"), 0.42)
	for s: int in [-1, 1]:
		var ex := int(f.x) + s * 5  # 目の真ん中
		var shut := blink or expr == "closed" or (narrow and expr in ["", "smile", "sad"])
		if expr == "smile" or (narrow and expr == ""):  # 笑った目 ^
			for q in range(-2, 3):
				c.dot(ex + q, ey + (0 if absi(q) < 2 else 1) , INK)
				if absi(q) < 2:
					c.dot(ex + q, ey + 1, INK.lerp(skin, 0.7))
		elif shut:
			for q in range(-2, 3):
				c.dot(ex + q, ey + (2 if absi(q) < 2 else 1), INK)
		else:
			var h := 5 if kid or woman else 4
			var top := ey - 2
			if expr == "surprise":
				h += 1
				top -= 1
			elif expr in ["sad", "anger"]:
				h -= 1
				top += 1
			for q in range(-2, 3):
				c.dot(ex + q, top, INK)
				for y in h:
					c.dot(ex + q, top + 1 + y, Color("fffaf2"))
			if woman:
				c.dot(ex + s * 3, top, INK)
				c.dot(ex + s * 3, top - 1, INK)
			var iw := 1 if expr != "surprise" else 1
			for y in h:
				for q in range(-iw, iw + 1):
					if expr == "surprise" and (y == 0 or y == h - 1):
						continue
					c.dot(ex + q, top + 1 + y, iris.darkened(0.35) if y < 1 else (iris if y < h - 1 else iris.lightened(0.3)))
			c.dot(ex, top + 2, INK)
			c.dot(ex, top + 3, INK if h > 3 else iris)
			c.dot(ex - 1, top + 1, Color.WHITE)
			if expr == "sad":
				c.dot(ex + s, top + h, Color("d8f0ff"))
			for q in range(-1, 2):
				c.dot(ex + q, top + h + 1, INK.lerp(skin, 0.62))
		# まゆ
		for q in range(-2, 3):
			var by := ey - 5
			var inner := -q * s  # +2 が鼻の側
			match expr:
				"sad":
					by += -1 if inner >= 1 else (1 if inner <= -1 else 0)
				"anger":
					by += 2 if inner >= 1 else (0 if inner <= -1 else 1)
				"surprise":
					by -= 2
				"smile":
					by -= 1 if absi(q) < 2 else 0
				_:
					by += 0 if absi(q) < 2 else (1 if inner < 0 else 0)
			c.dot(ex + q, by, brow)
			if not woman and not kid:
				c.dot(ex + q, by + 1, brow.lerp(skin, 0.3))
		for q in 3:
			c.dot(ex + s * 1 - 1 + q, ey + 5, blush)
			if q < 2 and (kid or woman or expr == "smile"):
				c.dot(ex + s * 1 - 1 + q, ey + 6, blush.lerp(skin, 0.4))
	c.dot(int(f.x), ey + 4, skin.lerp(SHADE, 0.3))
	c.dot(int(f.x) + 1, ey + 4, skin.lerp(SHADE, 0.18))
	if old:
		for s: int in [-1, 1]:
			c.dot(int(f.x) + s * 8, ey + 3, skin.lerp(SHADE, 0.28))
			c.dot(int(f.x) + s * 4, ey + 6, skin.lerp(SHADE, 0.24))
			c.dot(int(f.x) + s * 5, ey + 7, skin.lerp(SHADE, 0.24))
	# 口
	var mx := int(f.x)
	var my := ey + 7
	var red := Color("8a3038")
	var lip := Color("b85850")
	if expr == "surprise":
		c.rect(Rect2i(mx - 1, my - 1, 3, 4), red)
		c.rect(Rect2i(mx - 1, my + 1, 3, 1), Color("e08078"))
	elif talk:
		c.rect(Rect2i(mx - 2, my - 1, 5, 1), INK.lerp(red, 0.4))
		c.rect(Rect2i(mx - 2, my, 5, 2), red)
		c.rect(Rect2i(mx - 1, my + 2, 3, 1), Color("e08078"))
	else:
		match expr:
			"smile":
				c.rect(Rect2i(mx - 2, my + 1, 5, 1), lip)
				c.dot(mx - 3, my, lip)
				c.dot(mx + 3, my, lip)
			"sad":
				c.rect(Rect2i(mx - 1, my, 3, 1), lip)
				c.dot(mx - 2, my + 1, lip)
				c.dot(mx + 2, my + 1, lip)
			"anger":
				c.rect(Rect2i(mx - 2, my, 5, 1), INK.lerp(lip, 0.4))
				c.dot(mx - 3, my + 1, lip)
				c.dot(mx + 3, my + 1, lip)
			_:
				c.rect(Rect2i(mx - 1, my, 3, 1), lip)

static func _beard(c: _Canvas, f: Vector2, r: Vector2, hair: Color, long: bool, open: bool) -> void:
	var by := int(f.y) + 8
	for y in range(by, 44 if long else int(f.y + r.y) + 4):
		var k := float(y - by) / (16.0 if long else 8.0)
		var w := lerpf(r.x * 0.98, 2.0 if long else r.x * 0.5, k * k)
		for x in range(int(f.x - w), int(f.x + w) + 1):
			var dx := absf(x - f.x)
			if y < by + 5 and dx < 4.0 - (y - by) * 0.4 and y >= by:
				continue  # 口のまわり
			c.dot(x, y, c.tone(hair, 0.5 - (x - f.x) / r.x * 0.5 - k * 0.6 + (0.25 if (x + y / 2) % 3 == 0 else 0.0)))
	for x in range(int(f.x) - 4, int(f.x) + 5):  # 口ひげ
		c.dot(x, by - 1 + (1 if absi(x - int(f.x)) > 2 else 0), hair.darkened(0.12))
	if open:
		c.rect(Rect2i(int(f.x) - 2, by + 1, 5, 2), Color("8a3038"))

## 前の髪：頭の上をおおい、ひたいに ぎざぎざの毛先を落とす。
static func _bangs(c: _Canvas, f: Vector2, r: Vector2, hair: Color, kid: bool, woman: bool, look: String) -> void:
	var out := r + Vector2(2.0, 2.6)
	var fringe := [3, 5, 6, 4, 2, 4, 6, 7, 5, 3, 1, 2, 4, 6, 7, 5, 3, 5, 6, 4, 2] if not woman else [8, 7, 6, 5, 4, 3, 2, 1, 1, 0, 1, 2, 3, 4, 5, 6, 6, 7, 8, 8, 9]
	if look in ["dan", "smith"]:
		fringe = [4, 3, 2, 2, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 1, 2, 2, 3, 4, 5]
	for x in range(int(f.x - out.x), int(f.x + out.x) + 1):
		var u := (x - f.x) / out.x
		var top := f.y - 1.0 - out.y * sqrt(maxf(0.0, 1.0 - u * u))
		var i := clampi(roundi((u * 0.5 + 0.5) * 20.0), 0, 20)
		var end := f.y - 9.0 + int(fringe[i]) * (0.95 if kid else 0.8)
		if absf(u) > 0.86:
			end = f.y + (8.0 if woman else 3.0)
		for y in range(int(top), int(end) + 1):
			var strand := 0.28 if (x * 2 + y) % 7 < 2 else 0.0
			var shine := 0.5 if absf((y - top) - 4.0 - absf(u) * 3.0) < 1.2 and u < 0.45 else 0.0
			c.dot(x, y, c.tone(hair, 0.55 - u * 0.7 - (y - top) * 0.05 + strand + shine))
		if absf(u) < 0.86 and int(fringe[i]) > 3:
			c.dot(x, int(end) + 1, INK.lerp(hair, 0.55))
	if not woman:  # はねた毛先
		for q in 3:
			var x := int(f.x) - 6 + q * 6
			c.dot(x, int(f.y - out.y) - 2, hair)
			c.dot(x + 1, int(f.y - out.y) - 2, hair.darkened(0.1))

## 主人公の羽根かぶと。
static func _helm(c: _Canvas, f: Vector2, r: Vector2, hair: Color) -> void:
	c.arc_cap(f + Vector2(0, -1), r + Vector2(3.0, 4.0), Color("b8c2d2"), -3.0)
	for x in range(int(f.x) - 12, int(f.x) + 13):
		c.dot(x, int(f.y) - 5, ActorModels.GOLD.darkened(0.1))
		c.dot(x, int(f.y) - 4, ActorModels.GOLD)
	c.rect(Rect2i(int(f.x) - 1, int(f.y) - 16, 3, 12), ActorModels.GOLD)
	for q in 7:
		c.dot(int(f.x) - 9 + q * 3, int(f.y) - 3 + q % 2, hair)
		c.dot(int(f.x) - 9 + q * 3, int(f.y) - 2, hair.darkened(0.1))
	for s: int in [-1, 1]:
		for q in 9:
			c.rect(Rect2i(int(f.x) + s * (13 + q / 3) - 1, int(f.y) - 8 - q, 3, 2), Color("f8f4ea") if q % 3 != 2 else Color("d0d4e4"))

# ---------------------------------------------------------------- 黒いよろいの王・塔の目

static func _king(c: _Canvas, expr: String) -> void:
	var iron := Color("4a4660")
	c.ell(Vector2(22, 47), Vector2(21, 14), Color("5a2438"))
	c.ell(Vector2(22, 46), Vector2(12, 10), iron)
	for s: int in [-1, 1]:
		c.ell(Vector2(22 + s * 15, 40), Vector2(7.5, 6.0), iron)
		for q in 11:  # 角
			var p := Vector2(22 + s * (10.0 + 6.0 * sin(q * 0.22)), 14.0 - q)
			c.ell(p, Vector2(2.6 - q * 0.18, 1.6), Color("8a849a"))
	c.ell(Vector2(22, 21), Vector2(12, 13.5), iron)
	c.ell(Vector2(22, 27), Vector2(8.5, 9.0), iron.darkened(0.12))
	c.rect(Rect2i(21, 7, 3, 12), Color("8a849a"))
	c.rect(Rect2i(12, 19, 21, 5), Color("120c18"))
	c.rect(Rect2i(21, 24, 3, 10), Color("120c18"))
	var glow := Color("e0482e") if expr != "sad" else Color("ffd98a")  # ガルドの心が もどりかけると、目の色が やわらぐ
	for s: int in [-1, 1]:
		for q in 5:
			c.dot(22 + s * (3 + q), 21 - (q / 2 if expr != "sad" else -q / 3), glow)
			c.dot(22 + s * (3 + q), 22 - (q / 2 if expr != "sad" else -q / 3), glow.darkened(0.3))

static func _eye(c: _Canvas, expr: String, blink: bool) -> void:
	var m := Vector2(22, 22)
	c.ell(m, Vector2(20.5, 20.5), Color("6a5a9a"))
	var lid := 0.06 if expr == "closed" or blink else ({"sad": 0.5, "surprise": 1.0, "anger": 0.55, "smile": 0.5}.get(expr, 0.8) as float)
	for y in SIZE:
		for x in SIZE:
			var p := (Vector2(x, y) - m) / 17.0
			if absf(p.x) >= 1.0:
				continue
			var gap := lid * 0.72 * (1.0 - p.x * p.x)
			var up := gap
			if expr == "anger":
				up = gap - 0.10 + absf(p.x) * 0.12
			if p.y > -up and p.y < gap:
				var d := Vector2(p.x, p.y).length()
				var col := Color("fff6e0").darkened(0.12 if p.y < -up + 0.1 else 0.0)
				if d < 0.16:
					col = Color("1a1030")
				elif d < 0.22:
					col = Color("fff2b0")
				elif d < 0.5:
					col = Color("ffb52e").lerp(Color("e0561e"), (d - 0.22) / 0.28)
				elif d < 0.56:
					col = Color("5a2a50")
				c.dot(x, y, col)
			elif p.y > -up - 0.09 and p.y < gap + 0.09:
				c.dot(x, y, Color("ffe08a") if lid > 0.1 else Color("241a44"))
	if lid > 0.4:
		c.dot(18, 18, Color.WHITE)

# ---------------------------------------------------------------- 描く道具

class _Canvas extends RefCounted:
	var px: Array[Color] = []

	func _init() -> void:
		px.resize(SIZE * SIZE)
		px.fill(Color(0, 0, 0, 0))

	func dot(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
			px[y * SIZE + x] = c

	func rect(r: Rect2i, c: Color) -> void:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				dot(x, y, c)

	## 明るさ k（0 影〜1 光）を4段階にして、影は青紫、光は暖かい白へ寄せる。
	func tone(c: Color, k: float) -> Color:
		if k > 0.86:
			return c.lerp(LIGHT, 0.34)
		if k > 0.42:
			return c
		if k > 0.12:
			return c.lerp(SHADE, 0.24)
		return c.lerp(SHADE, 0.44)

	func ell(m: Vector2, r: Vector2, c: Color) -> void:
		for y in range(int(m.y - r.y) - 1, int(m.y + r.y) + 2):
			for x in range(int(m.x - r.x) - 1, int(m.x + r.x) + 2):
				var u := (x - m.x) / r.x
				var v := (y - m.y) / r.y
				var d := u * u + v * v
				if d <= 1.0:
					dot(x, y, tone(c, 0.12 + 0.88 * maxf(0.0, Vector3(u, v, sqrt(1.0 - d)).dot(SUN))))

	## 前の開いた上着：真ん中から inner より外だけ塗る。
	func half(m: Vector2, r: Vector2, c: Color, inner: float) -> void:
		for y in range(int(m.y - r.y), SIZE):
			for x in SIZE:
				var u := (x - m.x) / r.x
				var v := (y - m.y) / r.y
				if u * u + v * v <= 1.0 and absf(x - m.x) > inner:
					dot(x, y, tone(c, 0.6 - u * 0.5))

	## 頭のてっぺんから、m.y + cut までをおおう半分のだ円（帽子・ずきん・かぶと）。
	func arc_cap(m: Vector2, r: Vector2, c: Color, cut: float) -> void:
		for y in range(int(m.y - r.y), int(m.y + cut) + 1):
			for x in range(int(m.x - r.x), int(m.x + r.x) + 1):
				var u := (x - m.x) / r.x
				var v := (y - m.y) / r.y
				var d := u * u + v * v
				if d <= 1.0:
					dot(x, y, tone(c, 0.12 + 0.88 * maxf(0.0, Vector3(u, v, sqrt(1.0 - d)).dot(SUN))))

	## 頭巾：外のだ円から中のだ円をぬいた輪。down だけ下までのばす。
	func ring(m: Vector2, r: Vector2, hole: Vector2, c: Color, down: int) -> void:
		for y in range(int(m.y - r.y), mini(SIZE, int(m.y + r.y) + down)):
			for x in range(int(m.x - r.x), int(m.x + r.x) + 1):
				var u := (x - m.x) / r.x
				var v := minf(0.0, (y - m.y) / r.y)
				var a := (x - m.x) / hole.x
				var b := (y - m.y - 1.0) / hole.y
				if u * u + v * v <= 1.0 and a * a + b * b > 1.0:
					dot(x, y, tone(c, 0.62 - u * 0.55 + v * -0.2))

	func outline(ink: Color) -> void:
		var src := px.duplicate()
		for y in SIZE:
			for x in SIZE:
				if src[y * SIZE + x].a > 0.0:
					continue
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < SIZE and q.y < SIZE and src[q.y * SIZE + q.x].a > 0.0:
						px[y * SIZE + x] = ink
						break

	func over_background(back: Color) -> Image:
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				var c := px[y * SIZE + x]
				if c.a <= 0.0:
					var k := 1.0 - y / float(SIZE)  # 上がほんのり明るい
					var band := floorf(k * 5.0 + (0.5 if (x + y) % 2 == 0 else 0.0)) / 5.0
					c = back.darkened(0.35).lerp(back.lightened(0.12), band)
				img.set_pixel(x, y, c)
		return img
