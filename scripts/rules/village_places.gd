class_name VillagePlaces
extends RefCounted
## 灯りの村の中の場所（2026-12-27）。場面の舞台（SceneSets の village・ruin）と、ガルドと戦う村の跡（エリア mv_5）で、同じ数を使う。
## マスは舞台の座標。歩ける地図では field_cell で OFFSET だけずれ、高さは LIFT だけ上がる（gen.py の village_ruin と同じ）。

const AREA := "mv_5"
const OFFSET := Vector2i(4, 5)
const LIFT := 1

const GATE := Vector2i(11, 1)  ## 裏口（主人公の家の うら。跡では、ここから入る。はじまりの StoryOpening.GATE と同じ）
const FIRE := Vector2(14.5, 8.0)  ## 広場の火
const KING := Vector2i(17, 10)  ## ガルドの待つ所（もえつきた火の そば）
## 焼けた家（がれきは、登れる高い足場になる）
const HOUSES: Array[Rect2i] = [Rect2i(8, 3, 4, 3), Rect2i(18, 3, 4, 3), Rect2i(9, 15, 3, 3), Rect2i(18, 15, 3, 3)]
## お墓（ガルドが剣の先で ほった。父と母は となりどうし）
const GRAVE_DAN := Vector2i(13, 5)
const GRAVE_LINA := Vector2i(14, 5)
const GRAVE_ALL := Vector2i(16, 5)

static func field_cell(c: Vector2i) -> Vector2i:
	return c + OFFSET
