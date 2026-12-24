extends GutTest
## 主人公のモデル（HeroModel）。手に持つ物と防具が、姿で分かる。

func _front_most(m: VoxelModel) -> int:
	var best := -1
	for z in m.size.z:
		for y in m.size.y:
			for x in m.size.x:
				if m.get_voxel(Vector3i(x, y, z)).a > 0.0:
					best = maxi(best, y)
	return best

func _top_most(m: VoxelModel) -> int:
	var best := -1
	for z in m.size.z:
		for y in m.size.y:
			for x in m.size.x:
				if m.get_voxel(Vector3i(x, y, z)).a > 0.0:
					best = maxi(best, z)
	return best

## どの姿も同じ大きさ（輪切りの数が変わらないので、上に出す鉄球やバーの位置がずれない）。大きさは偶数で、真ん中が体の真ん中
func test_same_size_for_all_looks():
	for held in ["", "ball_1", "ball_2", "sword_1", "bow_1", "staff_none_1", "staff_fire_9", "heal"]:
		var m := HeroModel.build(held, "")
		assert_eq(m.size, HeroModel.SIZE, held)
	assert_eq(HeroModel.SIZE.x % 2, 0)
	assert_eq(HeroModel.SIZE.y % 2, 0)

## 剣は前（+y）へ突き出していて、何も持たないときより前まである
func test_sword_points_forward():
	assert_gt(_front_most(HeroModel.build("sword_1", "")), _front_most(HeroModel.build("", "")))

## 杖は頭の横に立っていて、先の玉の色が杖の種類で違う
func test_staff_stands_up_with_colored_orb():
	var tip := HeroModel.STAFF_TIP
	assert_eq(HeroModel.build("", "").get_voxel(tip).a, 0.0)
	assert_eq(HeroModel.build("staff_none_1", "").get_voxel(tip).to_html(false), HeroModel.NONE_ORB.to_html(false))
	assert_eq(HeroModel.build("staff_fire_3", "").get_voxel(tip).to_html(false), HeroModel.FIRE_ORB.to_html(false))
	assert_eq(HeroModel.orb_color("staff_fire_2"), HeroModel.FIRE_ORB)
	assert_ne(HeroModel.orb_color("staff_ice_2"), HeroModel.NONE_ORB)

## 鉄球は両手で体の前に抱える。強い鉄球（ランク2）は赤黒い
func test_ball_held_in_front_with_both_hands():
	var c := Vector3i(HeroModel.BALL_CENTER)
	var ball := HeroModel.build("ball_1", "").get_voxel(c)
	var strong := HeroModel.build("ball_heavy", "").get_voxel(c)
	assert_eq(ball.a, 1.0)
	assert_gt(strong.r, strong.b * 1.5)
	assert_lt(ball.r, ball.b * 1.5)
	assert_eq(HeroModel.build("", "").get_voxel(c).a, 0.0)
	assert_gt(_front_most(HeroModel.build("ball_1", "")), _front_most(HeroModel.build("", "")))

## デザイン案（STYLES）はどれも同じ大きさで作れて、見た目が違う
func test_every_style_builds():
	var keep := HeroModel.style
	var looks := []
	for st in HeroModel.STYLES:
		HeroModel.style = st
		var m := HeroModel.build("ball_1", "")
		assert_eq(m.size, HeroModel.SIZE, st)
		looks.append(m.shape_hash())
	HeroModel.style = keep
	for i in looks.size():
		for j in range(i + 1, looks.size()):
			assert_ne(looks[i], looks[j])

## 一番前のボクセルの y（x が x_min〜x_max、z が z_max 以下の所だけ見る）
func _front_in(m: VoxelModel, x_min: int, x_max: int, z_max: int) -> int:
	for y in range(m.size.y - 1, -1, -1):
		for z in z_max + 1:
			for x in range(x_min, x_max + 1):
				if m.get_voxel(Vector3i(x, y, z)).a > 0.0:
					return y
	return -1

const LEFT := 23  ## 左足のある列（x の小さい側）
const RIGHT := 32

## 歩く姿：step_l は x の小さい側の足を前へ、もう片方を後ろへ出す。step_r はその逆。大きさは同じ
func test_step_poses_move_legs():
	for held in ["", "sword_1", "ball_1"]:
		var stand := HeroModel.build(held, "")
		var l := HeroModel.build(held, "", "step_l")
		var r := HeroModel.build(held, "", "step_r")
		assert_eq(l.size, HeroModel.SIZE)
		assert_gt(_front_in(l, LEFT, LEFT + 2, 2), _front_in(stand, LEFT, LEFT + 2, 2), held)
		assert_lt(_front_in(l, RIGHT - 1, RIGHT, 2), _front_in(stand, RIGHT - 1, RIGHT, 2), held)
		assert_gt(_front_in(r, RIGHT - 1, RIGHT, 2), _front_in(stand, RIGHT - 1, RIGHT, 2), held)
		assert_lt(_front_in(r, LEFT, LEFT + 2, 2), _front_in(stand, LEFT, LEFT + 2, 2), held)

## 足の間のコマでは、片方の足を引き上げている
func test_passing_poses_lift_a_foot():
	var l := HeroModel.build("", "", "pass_l")
	assert_gt(_front_in(l, LEFT, LEFT + 2, 0), -1, "着いている足")
	assert_eq(_front_in(l, RIGHT - 1, RIGHT + 1, 1), -1, "引き上げた足")

## 鉄球を放した姿：両手を前と外へ広げていて、鉄球はもうない
func test_release_pose_has_open_hands_and_no_ball():
	var m := HeroModel.build("", "", "release")
	assert_eq(m.get_voxel(Vector3i(HeroModel.BALL_CENTER)).a, 0.0)
	assert_gt(_front_in(m, 12, 20, 16), _front_in(HeroModel.build("", ""), 12, 20, 16))

## 地面の鉄球は、手に持つ鉄球と同じ細かさ・同じ色
func test_ground_ball_matches_held_ball():
	var m := HeroModel.ball_model("ball_1")
	assert_eq(m.size, Vector3i.ONE * HeroModel.BALL_BOX)
	assert_eq(HeroModel.BALL_BOX % 2, 0)  # 偶数（真ん中に置いたとき半ピクセルずれない）
	assert_gt(HeroModel.BALL_BOX, HeroModel.BALL_RADIUS * 2.0)
	assert_same(HeroModel.ball_model("ball_1"), m)  # 使い回す
	assert_ne(HeroModel.ball_model("ball_heavy"), m)

## 防具を着ると、胸に鎧の色が出る
func test_armor_shows_on_body():
	assert_ne(HeroModel.build("", "").shape_hash(), HeroModel.build("", "armor_1").shape_hash())

## 同じ姿は作り直さずに使い回す（輪切りの画像を共有する）
func test_same_look_is_cached():
	assert_same(HeroModel.build("bow_1", "armor_1"), HeroModel.build("bow_1", "armor_1"))
	assert_ne(HeroModel.build("bow_1", ""), HeroModel.build("bow_1", "armor_1"))

## 動きの姿：持つ物ごとの姿（剣を引く・振る・振り抜く・突く、弓を引く、杖をふるう、薬を飲む）は、立ち姿と違い、大きさは同じ
func test_item_poses_differ_from_stand():
	var cases := {"sword_1": ["slash_wind", "slash", "slash_follow", "thrust"], "bow_1": ["draw", "draw_full"], "staff_none_1": ["cast"], "heal": ["drink"]}
	for held in cases:
		assert_eq(HeroModel.item_poses(held), cases[held])
		for pose in cases[held] + ["hurt", "dodge"]:
			var m := HeroModel.build(held, "", pose)
			assert_eq(m.size, HeroModel.SIZE, pose)
			assert_ne(m.shape_hash(), HeroModel.build(held, "").shape_hash(), pose)

## 剣を振ると、刃が前へ伸びてから反対側へ抜ける。杖をふるうと玉が前の上へ
func test_pose_details():
	assert_gt(_front_most(HeroModel.build("sword_1", "", "slash")), _front_most(HeroModel.build("sword_1", "", "slash_follow")))
	assert_eq(HeroModel.build("staff_fire_3", "", "cast").get_voxel(Vector3i(HeroModel.CAST_ORB)).a, 1.0)
	assert_eq(HeroModel.build("staff_fire_3", "").get_voxel(Vector3i(HeroModel.CAST_ORB)).a, 0.0)

## よじ登る姿は両手が肩より上。倒れた姿は横たわっている（前後に長く、低い）
func test_climb_and_down():
	var climb := HeroModel.build("", "", "climb")
	assert_gt(_front_in(climb, 18, 21, 30), _front_in(HeroModel.build("", ""), 18, 21, 12))
	var down := HeroModel.build("", "", "down")
	assert_lt(down.size.z, HeroModel.SIZE.z)
