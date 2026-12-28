class_name KingModel
extends RefCounted
## 闇の王の形（2026-12-28 作り直し。ユーザーの指摘「何をおさえているのか分からない」「ローランと模型が似ている」）【提案】。
## ローラン（鋼の大鎧・赤い房・まっすぐな大剣）と、かげの形で見分けられるようにした：背が高く、枝角のかぶとで、すそのちぎれた黒い衣。
## 体の半分ずつが ちがう：
## ・右うで：塔の光に のまれた うで。黒い結晶におおわれて太く、紫のすじが光り、ぎざぎざの黒い剣と ひとつになっている。
## ・左うで：まだ ガルドのもの。青い そでと革の こて、人の手の色。
## 戦いの構え（hold）と、ひざをついた姿（strain）では、右うでが剣をふりあげ、左手が 首のうしろから その右うでを つかんで とめている。
## 正面からは ふりかぶっただけに見え、うらへまわると、左手が見える。
## かぶとは 割れず、顔は さいごまで出ない（ユーザーの決定）。
## variant：""（いま。外とうは ちぎれている）・cloak（あの夜まで。長い外とう）・rest（剣をはなし、結晶が くずれた）・empty（中に だれも いない よろい）

const S := 2.1
const ARMOR := Color("38324c")
const EDGE := Color("6a6190")
const ROBE := Color("43366a")
const ROBE_DARK := Color("282040")
const CLOTH := Color("4c2164")
const CLOTH_DARK := Color("2c1440")
const CRYSTAL := Color("191624")
const VIOLET := Color("b066ff")
const HOT := Color("ecd0ff")
const ANTLER := Color("d8ccb4")
const SLEEVE := Color("5573b4")
const LEATHER := Color("8a5a36")
const HAND := Color("f2c890")
const SILVER := Color("8f98ac")

## 姿ごとの、手足（Figure.POSES に重ねる）と 剣の向き
const HOLDING := {"twist": -0.12, "hand_r": Vector3(3.0, -0.4, 12.4), "hand_l": Vector3(-15.0, -4.2, 6.0)}
const SWORD_UP := Vector3(0.42, 0.12, 0.95)
const POSES := {
	"": [{"hand_r": Vector3(3.0, 3.0, -7.0), "hand_l": Vector3(1.8, 1.6, -7.8)}, Vector3(0.62, 0.62, -0.42)],
	"wind": [{"hand_r": Vector3(2.4, -2.6, 9.8), "hand_l": Vector3(3.0, 3.0, -4.0), "twist": -0.45}, Vector3(0.3, -0.7, 0.9)],
	"hit": [{"hand_r": Vector3(-1.0, 10.0, -1.0), "hand_l": Vector3(3.0, -4.0, -4.0)}, Vector3(-0.12, 1.0, 0.02)],
	"follow": [{"hand_r": Vector3(-6.0, 8.0, -7.0), "hand_l": Vector3(2.5, -3.0, -5.0)}, Vector3(-1.0, 0.55, -0.1)],
	"cast": [{"hand_r": Vector3(1.0, 7.0, 3.0), "hand_l": Vector3(2.0, -1.5, -6.5)}, Vector3(0.0, 0.12, 1.0)],
	"hurt": [{"hand_r": Vector3(5.0, 3.0, -2.0)}, Vector3(0.9, 0.3, 0.3)],
	"kneel": [{"hand_r": Vector3(-1.0, 7.0, -3.0), "hand_l": Vector3(0.0, 4.0, -7.0), "lean": 3.0, "head": Vector2(1.2, -1.0)}, Vector3(0, 0.05, -1.0)],
	"cover": [{"hand_r": Vector3(3.0, 3.0, -7.0), "hand_l": Vector3(-6.0, 6.8, 5.4), "head": Vector2(0.3, -0.6), "lean": 0.6}, Vector3(0.62, 0.62, -0.42)],
	"grip": [{"hand_r": Vector3(3.0, 3.0, -7.0), "hand_l": Vector3(-4.2, 7.0, 0.4), "head": Vector2(0.6, -0.6)}, Vector3(0.62, 0.62, -0.42)],
}

static func build(pose: String, variant := "") -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(140, 132, 122))
	var held := pose in ["hold", "strain"]
	var free := variant in ["rest", "empty"]  # 塔の光が切れて、結晶が くずれたあと
	var hollow := variant == "empty"
	var fg := figure(g, pose)
	fg.legs()
	if variant == "cloak":
		fg.cape(CLOTH, CLOTH_DARK, 1.5 * S, 7.0, 11.0)
	elif not hollow:
		fg.cape(CLOTH, CLOTH_DARK, 14.0 * S, 6.5, 8.5, Color(0, 0, 0, 0), 0.6)
	_robe(g, fg)
	fg.torso(ARMOR)
	_chest(g, fg, free)
	_left_arm(g, fg, held, hollow)
	_right_arm(g, fg, free, SWORD_UP if held else (POSES.get(pose, POSES[""])[1] as Vector3))
	_helm(g, fg, hollow)
	if pose == "grip":  # にぎった札と、切れた赤いひも
		fg.upper()
		g.box(fg.hand_l + Vector3(0, 1.6, 2.6) * S, Vector3(1.7, 0.8, 1.9) * S, Color("b98350"))
		g.limb(fg.hand_l + Vector3(0.4, 1.8, -1.4) * S, fg.hand_l + Vector3(0.9, 2.2, -5.4) * S, 0.55 * S, 0.45 * S, Color("d8343c"))
	return g

## 骨組み（手足の行き先）。hold は振りかぶり、strain は ひざをついたまま。どちらも、左手の行き先は 右うでの上。
static func figure(g: VoxelGrid, pose: String) -> Figure:
	var over: Dictionary = (POSES.get(pose, POSES[""])[0] as Dictionary).duplicate()
	var base: String = {"cover": "", "grip": ""}.get(pose, pose)
	if pose == "strain":
		over = HOLDING.merged({"lean": 1.2})
		base = "kneel"
	elif pose == "hold":
		over = HOLDING.merged({"lean": -0.6, "sink": 1.6, "foot_l": Vector2(4.0, 0.0), "foot_r": Vector2(-4.0, 0.0)})
		base = "wind"
	elif pose.begins_with("walk"):  # 剣が重くて、右うでは あまり ふれない
		over = {"hand_r": Vector3(3.0, 3.0 + (1.0 if pose == "walk0" else (-1.0 if pose == "walk2" else 0.0)), -7.0)}
	return Figure.new(g, {"pants": ARMOR, "boots": ARMOR.lightened(0.05), "leg": 10.5, "torso": 13.0, "width": 6.0, "depth": 4.4, "head_r": 5.2,
		"leg_r": 2.1, "arm_r": 1.7, "s": S, "back": -1.0}, base, over)

## すそのちぎれた、長い衣：腰から下がる ほそい布の束。長さが まちまちで、足もとが見えかくれする。
static func _robe(g: VoxelGrid, fg: Figure) -> void:
	fg.lower()
	var top := fg.hip_z + 2.5 * S
	for i in 18:
		var a := i * TAU / 18.0
		var ragged := 0.5 + 0.5 * sin(i * 2.4)
		var foot := maxf(1.5, 2.0 * S * ragged + 1.0)
		var r := (8.6 + 1.2 * ragged) * S
		var from := Vector3(fg.cx + cos(a) * 5.2 * S, fg.cy + sin(a) * 4.0 * S, top)
		var to := Vector3(fg.cx + cos(a) * r, fg.cy + sin(a) * r * 0.82, foot)
		g.limb(from, to, 1.9 * S, (0.7 + 0.8 * ragged) * S, ROBE if i % 2 == 0 else ROBE_DARK)
	g.lathe(Vector2(fg.cx, fg.cy), [[top - 1.0 * S, 6.2 * S], [top + 1.4 * S, 5.9 * S]], EDGE, 0.8)

## 胸：あばらのような よろいと、塔の目の印（rest・empty では とじている）
static func _chest(g: VoxelGrid, fg: Figure, shut: bool) -> void:
	fg.upper()
	for i in 4:
		var z := fg.chest.z + (i * 2.3 - 3.6) * S
		var w := (4.6 + i * 0.35) * S
		for side: int in [-1, 1]:
			g.limb(Vector3(fg.cx + side * 0.6 * S, fg.cy + 4.0 * S, z), Vector3(fg.cx + side * w, fg.cy + 1.4 * S, z + 1.6 * S), 0.8 * S, 0.6 * S, EDGE)
	var eye := fg.chest + Vector3(0, 4.4, 2.4) * S
	g.ell(eye, Vector3(3.5, 1.5, 2.2) * S, CRYSTAL)
	if shut:
		g.paint(eye + Vector3(0, 1.4, 0) * S, Vector3(2.8, 1.2, 0.35) * S, EDGE)
		return
	g.paint(eye + Vector3(0, 1.4, 0) * S, Vector3(2.7, 1.4, 1.4) * S, VoxelGrid.glow(VIOLET))
	g.paint(eye + Vector3(0, 1.4, 0) * S, Vector3(0.7, 1.6, 1.5) * S, VoxelGrid.glow(Color("fff4ff")))

## 左うで：青い そで・革の こて・人の手。held では、首のうしろを通って 右うでを つかむ。
static func _left_arm(g: VoxelGrid, fg: Figure, held: bool, hollow: bool) -> void:
	fg.upper()
	var a := fg.shoulder_l
	var b := fg.hand_l
	var sleeve := ARMOR if hollow else SLEEVE
	var bend := Vector3(-2.0, -5.4, 1.6) * S if held else Vector3(-1.4, -1.0, 0.0) * S
	g.limb2(a, b, bend, 2.1 * S, 1.8 * S, sleeve)
	var elbow := (a + b) * 0.5 + bend
	g.limb(elbow.lerp(b, 0.35), elbow.lerp(b, 0.86), 2.0 * S, 1.9 * S, EDGE if hollow else LEATHER)
	g.ell(a + Vector3(-0.8, 0, 0.8) * S, Vector3(3.0, 3.0, 2.3) * S, EDGE if hollow else SILVER)
	g.ell(b, Vector3.ONE * 2.3 * S, EDGE if hollow else HAND)
	if held:  # ゆびが、右うでの むこうへ まわって にぎる
		for i in 4:
			g.limb(b + Vector3(0.6, -0.8, (i - 1.5) * 1.3) * S, b + Vector3(3.6, 0.6, (i - 1.5) * 1.5 + 0.4) * S, 0.8 * S, 0.7 * S, HAND)

## 右うで：黒い結晶に のまれた 太いうでと、ひとつになった ぎざぎざの剣。free なら結晶は くずれ、ふつうの うで。
static func _right_arm(g: VoxelGrid, fg: Figure, free: bool, d: Vector3) -> void:
	fg.upper()
	var a := fg.shoulder_r
	var b := fg.hand_r
	if free:
		g.limb2(a, b, Vector3(1.4, -1.0, 0.0) * S, 2.0 * S, 1.8 * S, ARMOR.lightened(0.08))
		g.ell(a + Vector3(0.8, 0, 0.8) * S, Vector3(3.0, 3.0, 2.3) * S, EDGE)
		g.ell(b, Vector3.ONE * 2.1 * S, EDGE)
		return
	var bend := Vector3(2.4, -0.8, -0.4) * S
	var elbow := (a + b) * 0.5 + bend
	g.limb2(a, b, bend, 3.3 * S, 3.0 * S, CRYSTAL)
	g.ell(a + Vector3(1.2, 0, 0.6) * S, Vector3(4.4, 4.0, 3.6) * S, CRYSTAL.lightened(0.06))
	for t: Vector3 in [Vector3(1.0, -1.0, 11.0), Vector3(5.0, -1.6, 9.0), Vector3(8.2, -0.6, 4.6), Vector3(3.2, -4.6, 7.0)]:  # 肩の結晶
		var root := a + Vector3(1.4, 0, 1.6) * S
		g.limb(root, root + t * S, 1.7 * S, 0.4, CRYSTAL.lightened(0.1))
		g.limb(root + t * S * 0.55, root + t * S, 0.9 * S, 0.4, VoxelGrid.glow(VIOLET))
	for k in 3:  # うでを走る、紫のすじ
		for i in 9:
			var t := i / 8.0
			var p := a.lerp(elbow, t * 2.0) if t < 0.5 else elbow.lerp(b, t * 2.0 - 1.0)
			var turn := k * TAU / 3.0 + sin(i * 1.7) * 0.5
			g.paint(p + Vector3(cos(turn), sin(turn), 0.2) * 3.1 * S, Vector3.ONE * 0.62 * S, VoxelGrid.glow(VIOLET))
	g.ell(b, Vector3.ONE * 3.3 * S, CRYSTAL.lightened(0.12))
	_blade(g, b, d.normalized())

## ぎざぎざの黒い剣：ふちが紫に光る。
static func _blade(g: VoxelGrid, h: Vector3, d: Vector3) -> void:
	var flat := d.cross(Vector3(0, 1, 0) if absf(d.z) > 0.6 else Vector3(0, 0, 1)).normalized()  # 立てた剣は、正面と うらから 刃の広い面が見える
	var thick := flat.cross(d).normalized()
	var b := Basis(flat, d, thick)
	const LEN := 17
	for i in LEN:
		var t := float(i) / (LEN - 1)
		var w := lerpf(4.6, 1.6, t * t) + (1.7 if i % 4 == 1 else (0.7 if i % 4 == 2 else 0.0))
		var at := h + d * (5.0 + i * 2.35)
		g.box(at, Vector3(w + 0.9, 1.4, 0.8), VoxelGrid.glow(VIOLET), b)
		g.box(at, Vector3(w, 1.5, 1.3), CRYSTAL.lightened(0.1), b)
		g.box(at, Vector3(maxf(0.5, w * 0.16), 1.5, 1.6), VoxelGrid.glow(HOT if i % 3 == 0 else VIOLET), b)
	g.limb(h + d * (5.0 + LEN * 2.35 - 1.0), h + d * (5.0 + LEN * 2.35 + 4.0), 1.6, 0.4, VoxelGrid.glow(VIOLET))
	for side: int in [-1, 1]:  # つばの とげ
		g.limb(h + d * 4.0, h + d * 7.0 + flat * side * 9.0, 1.9, 0.5, CRYSTAL.lightened(0.14))

## かぶと：面長で、たて長の十字のすきま（顔は見えない）。上へ ひろがる枝角。
static func _helm(g: VoxelGrid, fg: Figure, hollow: bool) -> void:
	fg.upper()
	helm(g, fg.head, S, hollow)

## 頭 hd に かぶとを組む（地面に のこる かぶと StoryProps も、同じ形を使う）。
static func helm(g: VoxelGrid, hd: Vector3, s: float, dark: bool) -> void:
	g.ell(hd + Vector3(0, 0, 0.6) * s, Vector3(5.2, 5.4, 6.0) * s, ARMOR.lightened(0.05))
	g.limb(hd + Vector3(0, 2.4, -1.0) * s, hd + Vector3(0, 3.6, -5.2) * s, 3.4 * s, 1.5 * s, ARMOR.lightened(0.1))  # とがった あご
	g.limb(hd + Vector3(0, 3.6, 5.4) * s, hd + Vector3(0, -4.4, 5.0) * s, 1.0 * s, 1.0 * s, EDGE)
	var slit := VoxelGrid.glow(Color("0c0912"))
	var light := VoxelGrid.glow(Color("231c30") if dark else VIOLET)
	var z := roundi(hd.z)
	var lim := int(hd.y)
	g.front_rect(roundi(hd.x - 3.6 * s), roundi(hd.x + 3.6 * s), z - 1, z + 2, slit, lim)
	g.front_rect(roundi(hd.x - 0.8 * s), roundi(hd.x + 0.8 * s), z - roundi(4.0 * s), z + 2, slit, lim)
	g.front_rect(roundi(hd.x - 2.8 * s), roundi(hd.x + 2.8 * s), z, z + 1, light, lim)
	g.front_rect(roundi(hd.x - 0.4), roundi(hd.x + 0.4), z - roundi(3.2 * s), z + 1, light, lim)
	for side: int in [-1, 1]:  # 枝角（横から見ても 枝に見えるよう、枝先は 前と うしろへも のばす）
		var root := hd + Vector3(side * 3.6, -0.8, 3.8) * s
		var mid := root + Vector3(side * 5.4, -2.0, 4.4) * s
		var tip := mid + Vector3(side * 1.4, 0.6, 8.4) * s
		g.limb(root, mid, 1.35 * s, 1.15 * s, ANTLER)
		g.limb(mid, tip, 1.15 * s, 0.4 * s, ANTLER)
		for q: Array in [[0.55, Vector3(-side * 0.6, 0.6, 5.0)], [1.0, Vector3(side * 4.8, 0.4, 3.0)], [1.5, Vector3(-side * 2.6, 0.8, 4.0)], [0.9, Vector3(0, 5.0, 4.2)], [1.35, Vector3(0, -5.0, 3.2)]]:
			var k: float = q[0]
			var p := root.lerp(mid, k) if k <= 1.0 else mid.lerp(tip, k - 1.0)
			g.limb(p, p + (q[1] as Vector3) * s, 0.9 * s, 0.35 * s, ANTLER)
