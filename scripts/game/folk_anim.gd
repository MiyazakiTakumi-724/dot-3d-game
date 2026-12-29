class_name FolkAnim
extends RefCounted
## 町の人・商人の、ふだんの動き（2026-12-29）：息をして立ち、ときどき その人の しぐさをして、歩くときは足を出す。

const STRIDE := 20.0  ## 歩く絵の1まわりで進む距離（px）
const EVERY := Vector2(4.0, 9.0)  ## しぐさと しぐさの間の秒
const TIMES := 2  ## しぐさを続けてくり返す回数

var sheet: DirSheet
var _anim := DirAnim.new()
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _gest := 0.0

## seed_ を変えると、しぐさをする時がずれる（みんな同時に動かない）。
func _init(look: String, seed_ := 0) -> void:
	sheet = ActorModels.sheet(look)
	_rng.seed = hash([look, seed_])
	_wait = _rng.randf_range(0.5, EVERY.y)

## 次のコマ。moving 歩いているか、walked 歩いた距離。
func step(delta: float, moving := false, walked := 0.0) -> DirModel:
	if moving:
		_gest = 0.0
		_anim.step("walk", delta)
		return _anim.pick(sheet, walked / STRIDE)
	if _gest > 0.0:
		_gest -= delta
	elif sheet.has_clip("gest"):
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(EVERY.x, EVERY.y)
			_gest = sheet.seconds("gest") * TIMES
	_anim.step("gest" if _gest > 0.0 else "", delta)
	return _anim.pick(sheet)
