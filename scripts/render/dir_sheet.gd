class_name DirSheet
extends RefCounted
## 1人（1匹）ぶんの、向き16 × コマの絵（art/sprites/<名前>.png と .json。tools/dot_mock/export.py が作る）。
## 絵の1点は色の番号で、色は palette から取る（dir.gdshader）。skins で、よそおい・鉄球や杖の玉の色を入れかえられる。

const FOLDER := "res://art/sprites/"
const SHADER := preload("res://scripts/render/dir.gdshader")
const ROW := 8  ## 1枚ぶんの数：絵の中の x・y・幅・高さ、足もとからのずれ x・y、足もとの高さの左・右

static var _sheets := {}  ## key -> DirSheet
static var _files := {}   ## 名前 -> {tex, json}
static var _loading := {}  ## 名前 -> 読みこみ中の仕事の番号

var key := ""
var file := ""
var tex: Texture2D
var palette: ImageTexture
var material: ShaderMaterial  ## この絵を描くときの材質（同じ絵どうしで使い回す）
var clips := {}
var _frames := {}

static func exists(name: String) -> bool:
	return _files.has(name) or FileAccess.file_exists(FOLDER + name + ".json")

## name の絵。skin は入れかえる色の名前（json の skins）を、かける順に。
static func of(name: String, skin: Array = []) -> DirSheet:
	var k := name if skin.is_empty() else name + "|" + "|".join(skin)
	if not _sheets.has(k):
		var s := DirSheet.new()
		s._setup(name, skin, k)
		_sheets[k] = s
	return _sheets[k]

## 先に、別のスレッドで読んでおく（エリアに入る前など）。
static func warm(name: String) -> void:
	if _files.has(name) or _loading.has(name) or not exists(name):
		return
	ResourceLoader.load_threaded_request(FOLDER + name + ".png")
	var box := {}
	_loading[name] = [WorkerThreadPool.add_task(func(): box["json"] = _read(name)), box]

## もう読んであるか、別のスレッドで読んでいる途中か。
static func is_warm(name: String) -> bool:
	return _files.has(name) or _loading.has(name)

## names の絵を手放す（前のエリアのぬしの絵など、大きい絵を、いつまでも持たない）。まだ描いている物があれば、それが消えるまでは残る。
static func forget(names: Array) -> void:
	for k: String in _sheets.keys():
		if (_sheets[k] as DirSheet).file in names:
			_sheets.erase(k)
	for n: String in names:
		_files.erase(n)

static func _read(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FOLDER + name + ".json"))

## その絵で使える、色の入れかえの名前。
static func skins_of(name: String) -> Array:
	return (_load(name)["json"]["skins"] as Dictionary).keys() if exists(name) else []

static func _load(name: String) -> Dictionary:
	if not _files.has(name):
		var path := FOLDER + name + ".png"
		var d := {}
		if _loading.has(name):
			WorkerThreadPool.wait_for_task_completion(_loading[name][0])
			d["json"] = _loading[name][1]["json"]
			d["tex"] = ResourceLoader.load_threaded_get(path)
			_loading.erase(name)
		else:
			d["json"] = _read(name)
			d["tex"] = load(path)
		_files[name] = d
	return _files[name]

func _setup(name: String, skin: Array, k: String) -> void:
	file = name
	key = k
	var d := _load(name)
	tex = d["tex"]
	var j: Dictionary = d["json"]
	for c: String in j["clips"]:
		var s: Dictionary = j["clips"][c]
		if not s["ms"] is PackedInt32Array:  # はじめて使うときに、軽い形へ直す
			s["ms"] = PackedInt32Array(s["ms"])
			s["r"] = PackedInt32Array(s["r"])
		clips[c] = s
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	var pal: Array = j["pal"]
	for i in range(1, pal.size()):
		img.set_pixel(i, 0, Color(pal[i] as String))
	for sk: String in skin:
		var over: Dictionary = j["skins"].get(sk, {})
		for i: String in over:
			img.set_pixel(int(i), 0, Color(over[i] as String))
	palette = ImageTexture.create_from_image(img)
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("palette", palette)
	material.set_shader_parameter("sheet", tex.get_size())

func has_clip(c: String) -> bool:
	return clips.has(c)

func count(c: String) -> int:
	return (clips[c]["ms"] as PackedInt32Array).size()

func ms(c: String) -> PackedInt32Array:
	return clips[c]["ms"]

## 動き c を1回するのにかかる秒。
func seconds(c: String) -> float:
	var all := 0
	for m in ms(c):
		all += m
	return all / 1000.0

## くり返すときに戻るコマ。くり返さない（さいごのコマで止まる）なら -1。
func loop_from(c: String) -> int:
	return int(clips[c].get("loop", -1))

## 攻撃の動きの分け目：x は振り出すコマ、y は当たるコマ。なければ (0, 0)
func cut(c: String) -> Vector2i:
	var a: Array = clips[c].get("cut", [0, 0])
	return Vector2i(int(a[0]), int(a[1]))

## 動き c の i 番目のコマ（終わりまで行くと、はじめに戻る）。
func frame(c: String, i: int) -> DirModel:
	var n := count(c)
	i = posmod(i, n)
	var k := "%s:%d" % [c, i]
	if _frames.has(k):
		return _frames[k]
	var m := DirModel.new()
	m.sheet = self
	m.clip = c
	m.index = i
	var r: PackedInt32Array = clips[c]["r"]
	var wide := 2
	var tall := 1
	for d in DirModel.DIRS:
		var a := (d * n + i) * ROW
		var size := Vector2(r[a + 2], r[a + 3])
		var off := Vector2(r[a + 4], r[a + 5])
		m.rects.append(Rect2(Vector2(r[a], r[a + 1]), size))
		m.offs.append(off)
		m.low.append(Vector2(r[a + 6], r[a + 7]))
		if size.x > 0.0:
			wide = maxi(wide, ceili(maxf(-off.x, off.x + size.x)) * 2)
			tall = maxi(tall, ceili(-off.y))
	m.size = Vector3i(wide, wide, tall)
	_frames[k] = m
	return m
