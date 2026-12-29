class_name DirModel
extends VoxelModel
## 向きごとに描いた絵の1コマ（2026-12-29、ユーザーがモックで決めた見た目）。
## 人・敵・ぬし・木は、輪切りを回すのではなく、16の向きから描いたドット絵を、カメラと体の向きに合わせて出し分ける。
## 絵の元は tools/dot_mock/（export.py が art/sprites/ に作る）。StackSprite.set_model にそのまま渡せる。

const DIRS := 16
const STICKY := 0.035  ## 向きのさかいで絵がちらつかないように、これだけ越えるまで前の絵のままにする（ラジアン）

var sheet: DirSheet
var clip := ""
var index := 0
var rects: Array[Rect2] = []   ## 向きごとの、絵の中の場所（大きさ0は、何も描かない）
var offs: Array[Vector2] = []  ## 向きごとの、足もとから左上までのずれ（本当の画面のpx）
var low: Array[Vector2] = []   ## 向きごとの、足もとの高さでの左右の はば（x 左・y 右）
var _reach_dir := {}

## 模型の画面での回転（turn - カメラ）から、絵の番号。0 は手前向き、番号が増えると画面の右まわり（右向き＝4）。
static func dir_of(rot: float) -> int:
	return posmod(roundi(-rot / TAU * DIRS), DIRS)

## 前の番号 was から、はっきり変わったときだけ新しい番号にする。
static func steady(rot: float, was: int) -> int:
	if was >= 0 and absf(wrapf(-rot - was * TAU / DIRS, -PI, PI)) < PI / DIRS + STICKY:
		return was
	return dir_of(rot)

func non_empty() -> PackedInt32Array:
	return PackedInt32Array([0, size.z - 1]) if size.z > 1 else PackedInt32Array([0])

func atlas() -> Dictionary:
	return {"tex": sheet.tex, "slice": Vector2i(size.x, size.y), "count": size.z}

func count() -> int:
	return size.x * size.z

func shape_hash() -> int:
	return hash([sheet.key, clip, index])

func get_voxel(_p: Vector3i) -> Color:
	return Color(0, 0, 0, 0)

## 画面の16の向き（右から時計まわり）へ、絵が地面の上をどこまで のびているか（本当の画面のpx）。上（うしろ）は 0。
func reach_at(k: int) -> PackedFloat32Array:
	if _reach_dir.has(k):
		return _reach_dir[k]
	var out := PackedFloat32Array()
	out.resize(REACH_DIRS)
	var down := maxf(0.0, offs[k].y + rects[k].size.y)
	for i in REACH_DIRS:
		var d := Vector2.from_angle(TAU * i / REACH_DIRS)
		if d.y < -0.1:
			continue
		var side := low[k].y if d.x > 0.0 else low[k].x
		out[i] = 1.0 / sqrt(pow(d.x / maxf(side, 0.1), 2) + pow(maxf(d.y, 0.0) / maxf(down, 0.1), 2))
	_reach_dir[k] = out
	return out

func reach() -> PackedFloat32Array:
	return reach_at(0)
