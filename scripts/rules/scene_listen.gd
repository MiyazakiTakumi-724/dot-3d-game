class_name SceneListen
extends RefCounted
## イベントシーンで、話していない人の向きを決める（2026-12-26、ユーザーの指摘「しゃべっている人以外にも気を使って」）。
## ・だれかが話しはじめると、そばに立っている人は、話している人のほうを向く。
## ・場面の中で わざと向きを決めた人（face）は、次に だれかが話しおわるまで そのまま（目をそらす・遠くを見る、など）。
## ・["watch", 相手] のあいだは、立っている人が みんな その相手を目で追う（村に入ってきた黒い王など）。
## ・["still", id の並び] の人は、だれが話しても動かない（壁の外にいる・背中を向けて こらえている）。
## ・塔の目の声が聞こえるのは、灯りの瞳を持つ主人公だけ。まぼろしの中の人たちは ふりむかない。
## 絵に依存しないので単体テストできる。使うのは Cutscene。

const REACH_PX := 160.0  ## 声がとどく所（10マス）
const POSES := ["", "raise", "reach"]  ## 立っている姿。ひざをつく・倒れている人は動かさない
## 人ではない look（物・けもの・ぬし・目）。守り神の小さな蛇は、人といっしょに向く
const NOT_PEOPLE := ["eye", "eyelet", "king", "king_torn", "king_rest", "king_empty", "bright", "giant", "giant_free", "snake", "magma", "magmalet", "roland", "roland_rest", "wolf", "boar", "knight", "slime", "ghost"]

static func is_person(look: String) -> bool:
	return look not in NOT_PEOPLE and look not in ActorSprite.PROP_LOOKS and not StoryProps.has(look)

static func can_turn(a: SceneActor) -> bool:
	return is_person(a.look) and not a.still and not a.hidden and a.alpha > 0.5 and not a.is_walking() and a.pose in POSES

## 話しはじめ：聞く人の向きを変える。people は同じ世界にいる SceneActor の並び。向きを変えた人の id を返す。
static func listen(people: Array, speaker: SceneActor) -> Array:
	var out := []
	for a: SceneActor in people:
		if a == speaker or speaker.look in ["eye", "eyelet"] and a.look != "hero":
			continue
		if a.held:
			a.held = false
			continue
		if a.watching != null or not can_turn(a) or a.pos.distance_to(speaker.pos) > REACH_PX:
			continue
		if a.facing.dot((speaker.pos - a.pos).normalized()) < 0.9:
			out.append(a.id)
		a.face(speaker.pos - a.pos)
	return out

## 目で追う：毎フレーム呼ぶ。
static func watch(people: Array) -> void:
	for a: SceneActor in people:
		if a.watching != null and a != a.watching and can_turn(a):
			a.face(a.watching.pos - a.pos)

## 相手のほうを向いていないか（点検の道具 tools/scene_audit.gd が使う）。
static func looks_away(a: SceneActor, at: Vector2) -> bool:
	return is_person(a.look) and not a.still and not a.hidden and a.alpha > 0.5 and a.pose in POSES and a.pos.distance_to(at) > 4.0 and a.facing.dot((at - a.pos).normalized()) < 0.1
