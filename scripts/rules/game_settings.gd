class_name GameSettings
extends RefCounted
## 設定（インベントリ画面の「設定」のページで変える）。難易度と、画面が白く光る演出の強さ。
## 簡単モードでは、敵から受けるダメージだけが半分になる（design.md 13章）。
## 光を弱める（2026-11-25 の設計 5章）：ブライトの光で画面が白くなるのを、弱く（0.4）できる。

## 難易度（2026-12-24 に「難しい」を足した。前は easy_mode だけ）。難しい：受けるダメージが1.5倍、敵の体力が1.25倍（FieldAfter.toughen）
const NORMAL := 0
const EASY := 1
const HARD := 2
var difficulty := NORMAL
var easy_mode: bool:
	get:
		return difficulty == EASY
	set(v):
		difficulty = EASY if v else (NORMAL if difficulty == EASY else difficulty)
var soft_flash := false
## 効果音の大きさ（0 なし・1 小・2 中・3 大。2026-11-26）
var sfx_level := 2
## 曲の大きさ（0 なし・1 小・2 中・3 大。2026-11-27）
var bgm_level := 2
## 全画面か（false ならウィンドウ。F11 でも切りかえる。2026-11-26）
var fullscreen := true
## 画面のゆれ（鉄球が落ちた・爆発など）。弱い人のために切れる（2026-11-26 独自の開発1）
var shake := true
## カメラを回している間だけ、時間がゆっくり進む（design.md 5章でユーザーが「後で付ける」と決めたもの。2026-11-26）
var slow_turn := false
## 回している間の時間の速さ
const SLOW_TURN_SCALE := 0.35
## キーの割り当て（2026-11-29）
var keys := KeyBinds.new()

## 設定は冒険とは別に、ここに保存する（どのセーブを選んでも同じ）
const FILE := "user://settings.json"

const SFX_NAMES := ["なし", "小", "中", "大"]

## 操作の一覧は、設定の「操作とキー」のページ（SettingsPanel と KeyBinds。2026-11-29 にキーを変えられるようにした）

## 画面を白くする光の強さ（0〜1）。
func flash_strength() -> float:
	return 0.4 if soft_flash else 1.0


# ---------------------------------------------------------------- 保存（2026-11-26 独自の開発1）

func to_dict() -> Dictionary:
	return {"easy_mode": easy_mode, "difficulty": difficulty, "soft_flash": soft_flash, "sfx_level": sfx_level, "bgm_level": bgm_level,
		"fullscreen": fullscreen, "shake": shake, "slow_turn": slow_turn, "keys": keys.to_dict()}

func load_dict(d: Dictionary) -> void:
	if d.has("difficulty"):
		difficulty = clampi(int(d["difficulty"]), NORMAL, HARD)
	else:
		easy_mode = bool(d.get("easy_mode", easy_mode))  # 前の設定のファイル
	soft_flash = bool(d.get("soft_flash", soft_flash))
	sfx_level = clampi(int(d.get("sfx_level", sfx_level)), 0, SFX_NAMES.size() - 1)
	bgm_level = clampi(int(d.get("bgm_level", bgm_level)), 0, SFX_NAMES.size() - 1)
	fullscreen = bool(d.get("fullscreen", fullscreen))
	shake = bool(d.get("shake", shake))
	slow_turn = bool(d.get("slow_turn", slow_turn))
	if d.get("keys") is Dictionary:
		keys.load_dict(d["keys"])

func save_file(path := FILE) -> bool:
	var dir := path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		var direct := FileAccess.open(path, FileAccess.WRITE)
		if direct == null:
			return false
		direct.store_string(JSON.stringify(to_dict(), "\t"))
		direct.close()
	return true

## 保存した設定を読む。ないか壊れていれば false（今の値のまま）。
func load_file(path := FILE) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return false
	var d: Dictionary = j.data
	load_dict(d)
	return true
