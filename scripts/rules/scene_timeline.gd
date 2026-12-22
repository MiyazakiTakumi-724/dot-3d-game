class_name SceneTimeline
extends RefCounted
## イベントシーンの進行（2026-12-22）。steps（[命令, 値…] の並び）を順に stage に始めさせ、終わるのを待って次へ進む。
## 命令の名前の終わりに & を付けると、終わるのを待たずに次へ進む（話しながら歩く、など）。["sync"] は、動いているものが全部終わるまで待つ。
## stage は begin(step) を持つもの。すぐ終わる命令なら {} を、続く命令なら {"tick": Callable(delta) -> bool（終わったら true）, "finish": Callable()} を返す。
## 描画に依存しないので単体テストできる。

var steps: Array = []
var stage: Object
var index := 0
## 動いている命令 [tick, finish, 待つか]
var _running: Array = []
var _sync := false

func _init(steps_: Array = [], stage_: Object = null) -> void:
	steps = steps_
	stage = stage_

## 最後の命令まで終わったか。& の命令は、まだ動いていても待たない（最後の言葉のあとに間があかないように）。
func is_done() -> bool:
	return index >= steps.size() and not _blocked()

func _blocked() -> bool:
	if _sync:
		if not _running.is_empty():
			return true
		_sync = false
	for r in _running:
		if r[2]:
			return true
	return false

func update(delta: float) -> void:
	for r in _running.duplicate():
		if r[0].call(delta):
			_running.erase(r)
	while index < steps.size() and not _blocked():
		_begin()

func _begin() -> void:
	var step: Array = steps[index].duplicate()
	index += 1
	var op: String = step[0]
	var wait := not op.ends_with("&")
	step[0] = op.trim_suffix("&")
	if step[0] == "sync":
		_sync = true
		return
	if step[0] == "wait":
		var left := [float(step[1])]
		_running.append([func(d: float) -> bool:
			left[0] -= d
			return left[0] <= 0.0, func(): pass, wait])
		return
	var task: Dictionary = stage.begin(step)
	if not task.is_empty():
		_running.append([task["tick"], task["finish"], wait])

## 残りを一気に終わらせる（とばす）。命令は全部、終わりの形まで進める。
func skip() -> void:
	_sync = false
	while true:
		for r in _running:
			r[1].call()
		_running.clear()
		if index >= steps.size():
			return
		_begin()
