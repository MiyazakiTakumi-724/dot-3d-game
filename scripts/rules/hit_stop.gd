class_name HitStop
extends RefCounted
## ヒットストップ（2026-11-29、桜井さんの原則 #003・#047）。当たった瞬間に世界をほとんど止めて、手応えを出す。
## 止める長さはダメージ・高さ（鉄球が落ちた段数、崖から落とした段数）・倒したかで決まる。
## 重なったときは足さずに長い方にする。field.gd が Engine.time_scale に入れる（火花とゆれは本当の時間で動く）。

const SCALE := 0.04  ## 止めている間の時間の速さ（0 だと全部が止まって固まって見えるので、ほんの少しだけ動かす）
const BASE := 0.045  ## 一番弱い一撃でも止める秒数
const PER_DAMAGE := 0.003
const PER_LEVEL := 0.02  ## 落ちた段数1つにつき
const KILL := 0.03  ## 倒した一撃
const MAX := 0.15
const BOSS_KILL := 0.45  ## ボスを倒したとき
const PLAYER_HURT := 0.06  ## 自分が当たったとき
const PLAYER_DOWN := 0.35  ## 自分がやられたとき

var remaining := 0.0

static func for_hit(damage: int, levels := 0, killed := false) -> float:
	return minf(MAX, BASE + PER_DAMAGE * maxi(0, damage) + PER_LEVEL * maxi(0, levels) + (KILL if killed else 0.0))

func hit(seconds: float) -> void:
	remaining = maxf(remaining, seconds)

## real_delta は本当の時間（止めている間も同じ速さで減る）。
func update(real_delta: float) -> void:
	remaining = maxf(0.0, remaining - real_delta)

func active() -> bool:
	return remaining > 0.0

func time_scale() -> float:
	return SCALE if active() else 1.0
