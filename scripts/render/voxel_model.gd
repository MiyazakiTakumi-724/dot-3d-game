class_name VoxelModel
extends RefCounted
## ボクセルの形。slices() で下から順の輪切り画像を作る。

var size: Vector3i:
	set(v):
		size = v
		_voxels.clear()
		_textures = []
		_non_empty = PackedInt32Array()
		_atlas = {}
var _voxels: Dictionary = {}  # Vector3i -> Color
var _textures: Array[ImageTexture] = []
var _non_empty := PackedInt32Array()
var _atlas: Dictionary = {}
## 輪切りの画像から直接作ったとき（地形の柱など。ボクセルを1つずつ置くより何倍も速い）の画像
var _images: Array[Image] = []

## 下から順の輪切りの画像から作る（大きさは画像の大きさと枚数）。
static func from_images(images: Array[Image]) -> VoxelModel:
	var m := VoxelModel.new()
	m.size = Vector3i(images[0].get_width(), images[0].get_height(), images.size())
	m._images = images
	return m

## 輪切りを縦に並べた1枚の絵（atlas と同じ並び、RGBA8）のデータから作る（VoxelGrid）。used は輪切りごとの、空でなければ1。
## 画像とテクスチャは、描くときに初めて作る（作るのは別のスレッドでもよい）。
static func from_sheet(s: Vector3i, data: PackedByteArray, used: PackedByteArray) -> VoxelModel:
	var m := VoxelModel.new()
	m.size = s
	m._sheet = data
	for z in s.z:
		if used[z] != 0:
			m._non_empty.append(z)
	return m

var _sheet := PackedByteArray()
## 描く絵（atlas）を作ったあとは、元のデータを縮めてしまっておく（ボスは1つ3MBあり、全部で400MBになっていた。2026-12-24）。
## 1点の色などを聞かれたときだけ、元に戻す。
var _zip := PackedByteArray()
var _zip_size := 0
var _in_atlas := false  ## 輪切りの画像を捨てて、atlas だけ持っている（地形）

func _unzip() -> void:
	if not _zip.is_empty():
		_sheet = _zip.decompress(_zip_size, FileAccess.COMPRESSION_ZSTD)
		_zip = PackedByteArray()
	elif _in_atlas:
		_in_atlas = false
		var whole: Image = (_atlas["tex"] as Texture2D).get_image()
		for z in size.z:
			_images.append(whole.get_region(Rect2i(0, z * (size.y + 1), size.x, size.y)))

## 形のしるし（同じ形なら同じ数。テストと、見た目が変わったかの確かめに使う）。
func shape_hash() -> int:
	_unzip()
	return hash(_sheet)

func set_voxel(p: Vector3i, c: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < size.x and p.y < size.y and p.z < size.z:
		_voxels[p] = c
		if not _textures.is_empty():
			_textures = []  # 使い回している側の配列は空にしない（新しい配列にする）
		if not _non_empty.is_empty():
			_non_empty = PackedInt32Array()
		if not _atlas.is_empty():
			_atlas = {}

## そのボクセルを消す。
func remove_voxel(p: Vector3i) -> void:
	if _voxels.erase(p):
		if not _textures.is_empty():
			_textures = []
		if not _non_empty.is_empty():
			_non_empty = PackedInt32Array()
		if not _atlas.is_empty():
			_atlas = {}

## 置いてあるボクセルの数。
func count() -> int:
	_unzip()
	if _sheet.is_empty():
		return _voxels.size()
	var n := 0
	for i in range(3, _sheet.size(), 4):
		if _sheet[i] != 0:
			n += 1
	return n

## 置いてあるボクセル（位置 → 色）。読むだけに使う（VoxelGrid で作った模型では空。count と get_voxel を使う）。
func voxels() -> Dictionary:
	return _voxels

## 同じ形の写し（輪切りの画像は作り直す）。
func copy() -> VoxelModel:
	var m := VoxelModel.new()
	m.size = size
	m._voxels = _voxels.duplicate()
	return m

## 箱 from〜to（両端を含む）の中のボクセルを、offset だけずらす（ずらした先にあったものは上書き）。
func move_box(from: Vector3i, to: Vector3i, offset: Vector3i) -> void:
	var moved := {}
	for z in range(from.z, to.z + 1):
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var p := Vector3i(x, y, z)
				if _voxels.has(p):
					moved[p + offset] = _voxels[p]
					_voxels.erase(p)
	for q: Vector3i in moved:
		set_voxel(q, moved[q])
	_textures = []
	_non_empty = PackedInt32Array()
	_atlas = {}

## そのボクセルの色。何もなければ透明。
func get_voxel(p: Vector3i) -> Color:
	_unzip()
	if not _sheet.is_empty():
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= size.x or p.y >= size.y or p.z >= size.z:
			return Color(0, 0, 0, 0)
		var i := ((p.z * (size.y + 1) + p.y) * size.x + p.x) * 4
		return Color8(_sheet[i], _sheet[i + 1], _sheet[i + 2], _sheet[i + 3])
	if not _images.is_empty():
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= size.x or p.y >= size.y or p.z >= size.z:
			return Color(0, 0, 0, 0)
		return _images[p.z].get_pixel(p.x, p.y)
	return _voxels.get(p, Color(0, 0, 0, 0))

## 空でない輪切り画像の番号一覧（描画で完全に透明な段を飛ばすため）。
func non_empty() -> PackedInt32Array:
	if _non_empty.is_empty() and size.z > 0:
		var out := PackedInt32Array()
		if not _voxels.is_empty():
			var seen := PackedByteArray()
			seen.resize(size.z)
			for p: Vector3i in _voxels:
				seen[p.z] = 1
			for z in size.z:
				if seen[z] != 0:
					out.append(z)
		elif not _images.is_empty():
			for z in _images.size():
				if _images[z].get_used_rect().has_area():
					out.append(z)
		_non_empty = out
	return _non_empty

## 輪切りの画像をテクスチャにしたもの。同じモデルを使うスプライト同士で共有する（作り直しは形が変わったときだけ）。
## VoxelGrid で作った模型は、いつも1枚の絵（atlas）で描くので、輪切りごとのテクスチャは作らない（中身は null で、数だけ合わせる）。
func textures() -> Array[ImageTexture]:
	_unzip()
	if _textures.is_empty() and not _sheet.is_empty():
		_textures.resize(size.z)
	if _textures.is_empty():
		for img in slices():
			_textures.append(ImageTexture.create_from_image(img))
	return _textures

## 輪切りを縦に1枚の絵へまとめたもの（1px のすき間つき。スプライトの描く回数を減らす）。
func atlas() -> Dictionary:
	if _atlas.is_empty() and not _sheet.is_empty():
		var whole := Image.create_from_data(size.x, size.z * (size.y + 1), false, Image.FORMAT_RGBA8, _sheet)
		_atlas = _pack(whole)
		_zip_size = _sheet.size()
		_zip = _sheet.compress(FileAccess.COMPRESSION_ZSTD)
		_sheet = PackedByteArray()
	elif _atlas.is_empty() and size.x > 0 and size.y > 0 and size.z > 0:
		var imgs := slices()
		var h := imgs.size() * (size.y + 1) - 1
		var sheet := Image.create(size.x, maxi(1, h), false, Image.FORMAT_RGBA8)
		for i in imgs.size():
			sheet.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, Vector2i(size.x, size.y)), Vector2i(0, i * (size.y + 1)))
		_atlas = {"tex": ImageTexture.create_from_image(sheet), "slice": Vector2i(size.x, size.y), "count": imgs.size()}
		if not _images.is_empty():
			non_empty()
			_images = []
			_in_atlas = true
	return _atlas

## 輪切りごとに、色のある所だけを切り取って1枚の絵につめる（ボスのように大きい模型で、何もない所まで描かないように。2026-12-23）。
## rects は絵の中の場所、offs は輪切りの左上からのずれ。
func _pack(whole: Image) -> Dictionary:
	var n := size.z
	var rects: Array[Rect2] = []
	var offs: Array[Vector2] = []
	var cuts: Array[Rect2i] = []
	var spots: Array[Vector2i] = []
	var area := 0
	var widest := 1
	for z in n:
		var from := Rect2i(0, z * (size.y + 1), size.x, size.y)
		var used := whole.get_region(from).get_used_rect() if _non_empty.has(z) else Rect2i()
		offs.append(Vector2(used.position))
		cuts.append(Rect2i(from.position + used.position, used.size))
		area += (used.size.x + 1) * (used.size.y + 1)
		widest = maxi(widest, used.size.x)
	var width := clampi(ceili(sqrt(area * 1.15)), widest, 2048)
	var at := Vector2i.ZERO
	var row := 0
	for c in cuts:
		if at.x + c.size.x > width:
			at = Vector2i(0, at.y + row + 1)
			row = 0
		spots.append(at)
		rects.append(Rect2(at, c.size))
		row = maxi(row, c.size.y)
		at.x += c.size.x + 1
	var sheet := Image.create(width, maxi(1, at.y + row), false, Image.FORMAT_RGBA8)
	for z in n:
		if cuts[z].size.x > 0:
			sheet.blit_rect(whole, cuts[z], spots[z])
	return {"tex": ImageTexture.create_from_image(sheet), "slice": Vector2i(size.x, size.y), "count": n, "rects": rects, "offs": offs}

## 足元から見て、16の向き（模型の +x から時計まわり）へ、体が地面の上をどこまで のびているか（ボクセル。2026-12-26）。
## 高い所ほど、画面では上に描かれて手前の地面にかからないので、その高さの分を引く。
## 蛇のしっぽや、大きなぬしの足が、手前のマスの地面に塗りつぶされないように、描く順（StackSprite.sort_depth_of）で使う。
const REACH_DIRS := 16
var _reach := PackedFloat32Array()

func reach() -> PackedFloat32Array:
	if not _reach.is_empty():
		return _reach
	var a := atlas()
	var rects: Array = a.get("rects", [])
	var offs: Array = a.get("offs", [])
	var half := Vector2(size.x, size.y) * 0.5
	var out := PackedFloat32Array()
	out.resize(REACH_DIRS)
	var boxes := []  # [中心, 半分の大きさ, 高さ]
	if rects.is_empty():
		boxes.append([Vector2.ZERO, half, 0.0])
	for z in rects.size():
		var sz: Vector2 = rects[z].size
		if sz.x > 0.0:
			boxes.append([offs[z] + sz * 0.5 - half, sz * 0.5, float(z)])
	for k in REACH_DIRS:
		var d := Vector2.from_angle(TAU * k / REACH_DIRS)
		var best := 0.0
		for b in boxes:
			var c: Vector2 = b[0]
			var h: Vector2 = b[1]
			best = maxf(best, c.dot(d) + minf(absf(d.x) * h.x + absf(d.y) * h.y, maxf(h.x, h.y)) - b[2])
		out[k] = best
	_reach = out
	return _reach

func slices() -> Array[Image]:
	_unzip()
	if not _images.is_empty():
		return _images
	if not _sheet.is_empty():
		var step := size.x * (size.y + 1) * 4
		var parts: Array[Image] = []
		for z in size.z:
			parts.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, _sheet.slice(z * step, z * step + size.x * size.y * 4)))
		return parts
	var out: Array[Image] = []
	for z in size.z:
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		out.append(img)
	for p: Vector3i in _voxels:
		out[p.z].set_pixel(p.x, p.y, _voxels[p])
	return out

static func box(box_size: Vector3i, c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	m.size = box_size
	for z in box_size.z:
		for y in box_size.y:
			for x in box_size.x:
				m.set_voxel(Vector3i(x, y, z), c)
	return m

static func sphere(radius: int, c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var d := radius * 2
	m.size = Vector3i(d, d, d)
	var center := Vector3(radius, radius, radius) - Vector3(0.5, 0.5, 0.5)
	for z in d:
		for y in d:
			for x in d:
				if Vector3(x, y, z).distance_to(center) <= radius - 0.25:
					# 上の段ほど少し明るくして立体感を出す
					m.set_voxel(Vector3i(x, y, z), c.lightened(0.04 * z))
	return m
