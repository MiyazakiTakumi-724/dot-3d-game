class_name Awareness
extends RefCounted
## 敵が主人公に気づく・見失う（2026-11-30 感知範囲の調整【提案】）。
## 見つける距離（notice）に入ると気づき、そのあとは notice × LOSE_MULT まで追う（境目で行ったり来たりしない）。
## 追う距離の外に GIVE_UP 秒いると見失って、ふだんの歩き方に戻る。攻撃されると、どこからでも HURT_ALERT 秒は寄ってくる。
## 気づく前は技も使わない（画面の外から撃たれたり、ナイフを投げられたりしない）。

const LOSE_MULT := 1.6
const GIVE_UP := 2.5
const HURT_ALERT := 5.0
## 見つける距離の上限（ゲームの座標のpx）。画面の半分の高さ（90）くらいで、画面の外の敵は気づかない
const SCREEN_CAP := 96.0
## 撃たれたあとに寄ってくる距離
const HURT_RANGE := 999.0

var notice := 60.0
var alert := false
## 今のフレームで気づいたか（「！」を出す合図）
var just_noticed := false
var _lost := 0.0
var _hurt := 0.0

func _init(notice_range := 60.0) -> void:
	notice = notice_range

## 1フレーム進める。dist は主人公までの距離。気づいているかを返す。
func update(delta: float, dist: float) -> bool:
	var was := alert
	_hurt = maxf(0.0, _hurt - delta)
	if _hurt > 0.0:
		alert = true
		_lost = 0.0
	elif not alert:
		alert = dist <= notice
		_lost = 0.0
	elif dist <= notice * LOSE_MULT:
		_lost = 0.0
	else:
		_lost += delta
		if _lost >= GIVE_UP:
			alert = false
			_lost = 0.0
	just_noticed = alert and not was
	return alert

## 攻撃された。
func hurt() -> void:
	_hurt = maxf(_hurt, HURT_ALERT)

## はじめから、ずっと気づいている（試練の階段の「狩りの掟」）。
func hunt() -> void:
	_hurt = INF

## 主人公へ寄っていく距離（気づいていなければ0）。
func chase_range() -> float:
	if not alert:
		return 0.0
	if _hurt > 0.0:
		return HURT_RANGE
	return notice * LOSE_MULT
