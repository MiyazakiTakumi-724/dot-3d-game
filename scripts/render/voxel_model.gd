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

## 置いてあるボクセル（位置 → 色）。読むだけに使う。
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
func textures() -> Array[ImageTexture]:
	if _textures.is_empty():
		for img in slices():
			_textures.append(ImageTexture.create_from_image(img))
	return _textures

## 輪切りを縦に1枚の絵へまとめたもの（1px のすき間つき。スプライトの描く回数を減らす）。
func atlas() -> Dictionary:
	if _atlas.is_empty() and size.x > 0 and size.y > 0 and size.z > 0:
		var imgs := slices()
		var h := imgs.size() * (size.y + 1) - 1
		var sheet := Image.create(size.x, maxi(1, h), false, Image.FORMAT_RGBA8)
		for i in imgs.size():
			sheet.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, Vector2i(size.x, size.y)), Vector2i(0, i * (size.y + 1)))
		_atlas = {"tex": ImageTexture.create_from_image(sheet), "slice": Vector2i(size.x, size.y), "count": imgs.size()}
	return _atlas

func slices() -> Array[Image]:
	if not _images.is_empty():
		return _images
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
