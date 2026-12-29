class_name HeroModel
extends RefCounted
## 主人公の絵（2026-12-29 に、向きごとのドット絵へ作り直した。見た目はユーザーが選んだ「青い帽子と赤いえり巻き」。勇者らしい姿にはしない）。
## 絵は art/sprites/hero（形は tools/dot_mock/hero.py、動きは hero_clips.py）。動きの名前は「持ち物_動き」（sword_walk など）と、
## 持ち物の決まっている動き（slash・draw・cast・drink・climb…）。clip_of が、姿の名前（HeroAnim.pose）から選ぶ。
## 防具・剣・弓・鉄球・杖の玉・★の装いは、色の表の入れかえ（DirSheet の skin）で出す。

const VOXEL_SCALE := 0.5  ## = 1 / StackCamera.PIXEL_SCALE
## 両手で持った鉄球の場所（体の真ん中から前へ・足もとから上へ、ゲームの座標の px）と半径（絵の点）
const HAND_FORWARD_PX := 4.5
const HAND_LIFT_PX := 3.0
const BALL_RADIUS := 5.0

const POTION := Color("ff6fa8")
const GLASS_SHINE := Color("ffe6f1")

## 装いの名前（★の挑戦の ごほうび。色は絵の skins）。
const STYLES := {
	"c": {"title": "灯り守の旅じたく"},
	"c_night": {"title": "夜の旅人"},
	"c_dusk": {"title": "夕やけの旅人"},
	"c_light": {"title": "灯りの守り手"},
}
static var style := "c"

## 手に持つ物の種類ごとに、別の絵がある姿
const CARRY_POSES := {"": "idle", "walk": "walk", "crouch": "crouch", "sneak": "sneak", "hurt": "hurt", "dodge": "dodge"}
## その種類の物を持っているときだけの姿（ほかの物を持っていたら、立ち姿）
const ITEM_POSES := {"sword": ["slash", "slash2", "slash3"], "bow": ["draw", "draw_full", "draw_walk", "loose"], "staff": ["cast"]}
## 何を持っていてもできる姿（手の物はしまう。drink は薬、sword は場面で構える剣が、絵に入っている）
const FREE_POSES := ["release", "pickup", "drink", "fall", "land", "climb", "push", "die", "down", "raise", "reach", "kneel", "cover", "sword"]

## 杖の先の玉の色（杖の種類で決まる）。
const ORB_COLORS := {
	"staff_fire": Color("ff7a2e"), "staff_lava": Color("d8341e"), "staff_ice": Color("9fe0ff"), "staff_frost": Color("cfefff"),
	"staff_heal": Color("8fe39a"), "staff_dual": Color("d890e0"), "staff_thunder": Color("ffe35a"), "staff_star": Color("fff4c8"), "staff_storm": Color("6fd8d0"),
}
const NONE_ORB := Color("c8b6ff")

static func orb_color(staff_id: String) -> Color:
	for k in ORB_COLORS:
		if staff_id.begins_with(k):
			return ORB_COLORS[k]
	return NONE_ORB

## 手に持つ物（品物の id・"heal"・""）の種類。
static func kind_of(held: String) -> String:
	if held == "heal":
		return "heal"
	match ItemCatalog.slot(held) if ItemCatalog.exists(held) else -1:
		Equipment.Slot.BALL:
			return "ball"
		Equipment.Slot.SWORD:
			return "sword"
		Equipment.Slot.BOW:
			return "bow"
		Equipment.Slot.STAFF:
			return "staff"
	return "none"

## 色の入れかえの名前（装い・防具・持つ物の順）。もとの色のままの物は入れない。
static func skin_of(held: String, armor: String) -> Array:
	var names := DirSheet.skins_of("hero")
	var out := []
	for id: String in [style, armor, held]:
		if names.has(id):
			out.append(id)
		elif id.begins_with("staff_"):  # 杖はランクが付くので、種類の名前で（staff_ice_3 → staff_ice）
			for n: String in names:
				if id.begins_with(n):
					out.append(n)
					break
	return out

static func sheet(held := "", armor := "") -> DirSheet:
	return DirSheet.of("hero", skin_of(held, armor))

## 姿 pose のときに使う動きの名前。
static func clip_of(held: String, pose: String) -> String:
	if pose in FREE_POSES:
		return pose
	var k := kind_of(held)
	if CARRY_POSES.has(pose):
		return k + "_" + CARRY_POSES[pose]
	if pose in ITEM_POSES.get(k, []):
		return pose
	return k + "_idle"

## 姿の1コマ（持ち物の画面・場面・テスト）。step_l などの前の名前も使える。
static func build(held: String, armor: String, pose := "") -> VoxelModel:
	var s := sheet(held, armor)
	if DirAnim.WALK_AT.has(pose):
		var w := clip_of(held, "walk")
		return s.frame(w, int(DirAnim.WALK_AT[pose] * s.count(w)))
	return DirAnim.still(s, clip_of(held, pose))

## 地面に落ちている鉄球（手に持つ鉄球と同じ絵・同じ色）。
static func ball_model(id: String) -> VoxelModel:
	return DirSheet.of("ball", [id] if DirSheet.skins_of("ball").has(id) else []).frame("idle", 0)
