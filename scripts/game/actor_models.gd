class_name ActorModels
extends RefCounted
## 町の人・商人・ストーリーの人（母リナ・父ダン・騎士ガルド・昔の人）の形と、塔の上の目（ブライト）・村の灯り（2026-12-22、
## 2026-12-23 に人を作り直した：主人公と同じ等身と骨組み（Figure）で、顔・手・服の飾りを付け、4コマで歩く）【提案】。
## 前は +y、上は +z。ボクセル1つは Props.VOXEL_SCALE（本当の画面の1px）。一度作った形は使い回す。

const SIZE := Vector3i(44, 44, 46)
const SKIN := Color("f2c8a2")
const GOLD := Color("f2c14e")
const STEEL := Color("aab4c4")
const WOOD := Color("8a5a34")

## 服の色と飾り。cloth 服・trim ふち・hair 髪・pants ズボン。s 背の高さ・hunch 前かがみ・belly 胴の太さ・
## skirt 長い服・apron 前かけ・cape マント・armor 鎧・hat つばの広い帽子・hood 頭巾・scarf ずきん・beard ひげ・long_hair 長い髪・tail 結んだ髪・bun おだんご・
## vest 上着・crown 小さな王冠・pack 荷物・hold 手に持つ物（cane 杖・hammer 金づち）・bow 背中の弓・smile 笑った目
const PEOPLE := {
	"lina": {"cloth": Color("efe6f2"), "trim": Color("e0a040"), "hair": Color("c98a34"), "skirt": true, "long_hair": true, "apron": Color("c9708a"), "iris": Color("4a8a5a")},
	"dan": {"cloth": Color("9a5a3a"), "trim": Color("d8c090"), "hair": Color("4a3222"), "beard": true, "vest": Color("5f4a38"), "belly": 1.08, "iris": Color("6a4a2a")},
	"garde": {"cloth": Color("4a6cb4"), "trim": Color("f2c14e"), "hair": Color("94602c"), "cape": Color("b83a3a"), "armor": true, "iris": Color("3a6ab0")},
	"kid": {"cloth": Color("2e6bd4"), "trim": Color("ffd257"), "hair": Color("ecc054"), "s": 0.8, "iris": Color("2f66e8")},
	"ancient": {"cloth": Color("d8ccb0"), "trim": Color("8a6a40"), "hair": Color("5a4a3a"), "skirt": true, "hood": Color("bfae8c")},
	"ancient_red": {"cloth": Color("b0503a"), "trim": Color("e0c080"), "hair": Color("4a2a1a"), "armor": true},
	"ancient_blue": {"cloth": Color("3f5fa0"), "trim": Color("c0d0f0"), "hair": Color("2f2a3e"), "armor": true},
	"hunter": {"cloth": Color("5a8a4a"), "trim": Color("d8b060"), "hair": Color("7a3e26"), "cape": Color("35603c"), "tail": true, "bow": true, "pants": Color("6a4a34"), "iris": Color("3f9a5a")},
	"mt_kid": {"cloth": Color("5a72a0"), "trim": Color("d0b070"), "hair": Color("5a3e2a"), "s": 0.78, "pants": Color("5a4a3a"), "iris": Color("6a4a34")},
	"elder": {"cloth": Color("7d5a96"), "trim": Color("e0b860"), "hair": Color("ece8e2"), "skirt": true, "beard": true, "long_beard": true, "hold": "cane", "hunch": 1.0},
	"smith": {"cloth": Color("c9b48c"), "trim": Color("8a5a34"), "hair": Color("5a3524"), "apron": Color("6a4a38"), "hold": "hammer", "belly": 1.05, "pants": Color("4a4458")},
	"child": {"cloth": Color("e07a4a"), "trim": Color("fff0c0"), "hair": Color("7a4a2a"), "s": 0.76, "tail": true, "skirt": true, "iris": Color("8a5a2a")},
	"mina": {"cloth": Color("e07a4a"), "trim": Color("fff0c0"), "hair": Color("7a4a2a"), "s": 0.95, "tail": true, "skirt": true, "apron": Color("f4e6c4"), "iris": Color("8a5a2a")},
	"granny": {"cloth": Color("a5746a"), "trim": Color("e8d8c0"), "hair": Color("dcd8d2"), "s": 0.92, "skirt": true, "scarf": Color("b8484c"), "apron": Color("ece2cc"), "hold": "cane", "hunch": 2.6, "smile": true},
	"traveler": {"cloth": Color("5a72a0"), "trim": Color("d0b070"), "hair": Color("5a3e2a"), "hat": Color("8a6238"), "cape": Color("46547c"), "pants": Color("5a4a3a")},
	"miner": {"cloth": Color("8a7a5a"), "trim": Color("d8a850"), "hair": Color("3a2a22"), "hat": Color("c08a34"), "pants": Color("4a4040"), "hold": "hammer"},
	"foreman": {"cloth": Color("7a4634"), "trim": Color("e0b050"), "hair": Color("6a6058"), "beard": true, "vest": Color("4a3428"), "belly": 1.12, "pants": Color("3e3638"), "arm_r": 2.2},
	"king_kid": {"cloth": Color("f0ead8"), "trim": Color("f2c14e"), "hair": Color("d8a860"), "s": 0.74, "cape": Color("a83446"), "skirt": true, "crown": true, "iris": Color("5a7ab0")},
	"young": {"cloth": Color("b07a5a"), "trim": Color("e8d0a0"), "hair": Color("7a4a34"), "skirt": true, "long_hair": true, "apron": Color("e0d4b8"), "iris": Color("6a5a3a")},
	"gr_kid": {"cloth": Color("6a9a58"), "trim": Color("e0c880"), "hair": Color("604028"), "s": 0.78, "pants": Color("5a4a3a"), "iris": Color("5a4a2a")},
	# 灯りの中にいる、昔の灯り守たち（2026-12-26 夜、StoryMina の _behind）。リナの家の人なので、金のふちの白い服
	"keeper_old": {"cloth": Color("dcd2e4"), "trim": Color("e0a040"), "hair": Color("e4e0dc"), "s": 0.96, "skirt": true, "long_hair": true, "apron": Color("8a6a9a"), "iris": Color("4a8a5a")},
	"keeper_man": {"cloth": Color("d8d0c4"), "trim": Color("e0a040"), "hair": Color("a8743a"), "beard": true, "skirt": true, "vest": Color("6a5a7a"), "iris": Color("4a8a5a")},
	"keeper_maid": {"cloth": Color("e8dcc8"), "trim": Color("e0a040"), "hair": Color("8a5a2a"), "s": 0.95, "skirt": true, "tail": true, "apron": Color("5a7a9a"), "iris": Color("4a8a5a")},
	# 昔の村へ 食べ物をうばいに来た人たちと、凍えた子（2026-12-26 夜、StoryMina）
	"raider": {"cloth": Color("5e5a58"), "trim": Color("a08a68"), "hair": Color("3a2e28"), "beard": true, "vest": Color("6e5238"), "pants": Color("45403e"), "cape": Color("7a6a54"), "iris": Color("5a4a3a")},
	"raider2": {"cloth": Color("6a5648"), "trim": Color("b09a78"), "hair": Color("5a4636"), "hood": Color("7a705e"), "pants": Color("45403e"), "iris": Color("4a5a5a")},
	"old_kid": {"cloth": Color("8a7a66"), "trim": Color("c0ae8c"), "hair": Color("5a4632"), "s": 0.72, "scarf": Color("8c6a5a"), "iris": Color("5a4a3a")},
	# 子どものころの 父ダン（つぎの当たった服）・母リナと、ダンが食べさせていた子（ミナの父）
	"dan_kid": {"cloth": Color("8a7660"), "trim": Color("5a4a3a"), "hair": Color("4a3222"), "s": 0.8, "vest": Color("5f5040"), "pants": Color("4e463e"), "iris": Color("6a4a2a")},
	"lina_kid": {"cloth": Color("efe6f2"), "trim": Color("e0a040"), "hair": Color("c98a34"), "s": 0.78, "skirt": true, "tail": true, "iris": Color("4a8a5a")},
	"baker": {"cloth": Color("e6d2ac"), "trim": Color("b8743c"), "hair": Color("6a4028"), "hat": Color("f6f2ea"), "apron": Color("fbf8f0"), "beard": true, "belly": 1.15, "pants": Color("7a5a40")},  # パン屋（白い ぼうしと前かけ）
	"tot": {"cloth": Color("6fa8cc"), "trim": Color("d8c8a0"), "hair": Color("7a4a2a"), "s": 0.66, "iris": Color("8a5a2a")},
	"spirit": {"cloth": Color("a5c8ee"), "trim": Color("e4f2ff"), "hair": Color("d4e8ff"), "skirt": true, "long_hair": true, "skin": Color("dceeff")},
	"merchant0": {"cloth": Color("5c9048"), "trim": Color("e8c878"), "hair": Color("6a4028"), "hat": Color("c09a54"), "pack": true, "belly": 1.14, "smile": true, "apron": Color("e8dcc0")},
	"merchant1": {"cloth": Color("a84444"), "trim": Color("d8c090"), "hair": Color("2f2630"), "vest": Color("5a3a34"), "beard": true, "belly": 1.1, "pack": true},
	"merchant2": {"cloth": Color("6a56a4"), "trim": Color("f0c860"), "hair": Color("4a3a58"), "hat": Color("4f3f80"), "pack": true, "cape": Color("8a6ab8"), "smile": true},
	"merchant3": {"cloth": Color("cfc0a4"), "trim": Color("8a5a34"), "hair": Color("4a2e22"), "apron": Color("5c3f32"), "beard": true, "belly": 1.2, "hold": "hammer", "arm_r": 2.4},
}
const VILLAGERS := ["hunter", "elder", "smith", "child", "granny", "traveler", "spirit", "mina"]
const POSES := ["", "step_l", "pass_l", "step_r", "pass_r", "raise", "reach", "sword", "kneel", "hurt"]

static var _cache := {}

static func has_person(look: String) -> bool:
	return PEOPLE.has(look)

## 人の形。pose は step_l → pass_l → step_r → pass_r（歩く）・raise（両手を上げる）・reach（前へ手を出す）・kneel（片ひざをつく）・sword（剣を構える）・down（倒れる）。
static func person(look: String, pose := "") -> VoxelModel:
	var key := look + "/" + pose
	if not _cache.has(key):
		var g := _person(PEOPLE.get(look, PEOPLE["traveler"]), "" if pose == "down" else pose)
		_cache[key] = (g.laid_down() if pose == "down" else g).model()
	return _cache[key]

static func _person(o: Dictionary, pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(SIZE)
	var s: float = o.get("s", 1.0)
	var cloth: Color = o["cloth"]
	var trim: Color = o["trim"]
	var hair: Color = o["hair"]
	var skin: Color = o.get("skin", SKIN)
	var hold: String = o.get("hold", "") if not pose in ["raise", "reach", "sword"] else ""
	var over := {}
	if hold == "cane":
		over = {"hand_r": Vector3(1.6, 5.0, -4.6)}
	elif hold == "hammer":
		over = {"hand_r": Vector3(2.0, 3.6, -5.4)}
	var kid := s < 0.85
	var fg := Figure.new(g, {"pants": o.get("pants", Color("54423a")), "boots": Color("4a3226"), "leg": 7.4, "torso": 10.0, "width": 5.2, "depth": 4.3,
		"belly": o.get("belly", 1.0), "head_r": 7.4 if not kid else 8.6, "arm_r": o.get("arm_r", 1.85), "leg_r": 2.2, "s": s, "hunch": o.get("hunch", 0.0)}, pose, over)
	fg.legs()
	if o.has("cape"):
		fg.cape(o["cape"], (o["cape"] as Color).darkened(0.25), 4.0 * s, 5.4, 7.8, trim)
	fg.torso(cloth)
	if o.get("skirt", false):
		fg.skirt(cloth, trim, 1.6, 7.8 * s, 5.0 * s, fg.hip_z + 4.0 * s)
	else:
		fg.skirt(cloth, trim, fg.hip_z - 1.6 * s, 6.4 * s * float(o.get("belly", 1.0)), 5.2 * s * float(o.get("belly", 1.0)), fg.hip_z + 3.0 * s)
	fg.upper()
	if o.has("vest"):  # 前の開いた上着
		for side: int in [-1, 1]:
			g.paint(fg.chest + Vector3(side * 4.4, 0, 0) * s, Vector3(3.3, 8.0, 7.0) * s, o["vest"])
		g.paint(fg.chest + Vector3(0, -4, 0) * s, Vector3(8, 4, 8) * s, o["vest"])
	fg.belt(Color("5a3a28"), trim)
	if o.has("apron"):
		fg.lower()
		g.paint(Vector3(fg.cx, fg.cy + 6.5 * s, fg.hip_z - 1.0), Vector3(4.6, 5.5, 7.5) * s, o["apron"])
		fg.upper()
		g.paint(fg.chest + Vector3(0, 5.0, 0.5) * s, Vector3(3.2, 3.6, 4.4) * s, o["apron"])
	if o.get("armor", false):
		g.ell(fg.chest + Vector3(0, 0.8, 1.2) * s, Vector3(5.6, 4.6, 4.4) * s, STEEL)
		g.paint(fg.chest + Vector3(0, 5.4, 1.6) * s, Vector3(1.4, 1.8, 2.2) * s, trim)
	if o.get("pack", false):  # 背負った荷物
		var at := fg.chest + Vector3(0, -7.8, 1.0) * s
		g.box(at, Vector3(6.6, 3.6, 7.4) * s, Color("a87444"), Basis.IDENTITY, 2.0)
		g.box(at + Vector3(0, -0.3, 0) * s, Vector3(6.9, 3.6, 0.8) * s, Color("6e4526"), Basis.IDENTITY, 0.8)
		g.limb(at + Vector3(-7.0, 0, 9.4) * s, at + Vector3(7.0, 0, 9.4) * s, 2.5 * s, 2.5 * s, Color("e0d4b8"))
		for side: int in [-1, 1]:
			g.limb(at + Vector3(side * 4.0, 0, 9.4) * s, at + Vector3(side * 4.4, 0, 9.4) * s, 2.8 * s, 2.8 * s, Color("8a4a3a"))
	if o.get("bow", false):  # 背中の弓と矢筒
		var b := fg.chest + Vector3(0, -7.0, 2.0) * s
		for i in 15:
			var t := (i - 7) / 7.0
			g.ell(b + Vector3(t * 7.0, -1.8 + 2.4 * t * t, t * 9.0) * s, Vector3.ONE * 0.95, WOOD)
		g.limb(b + Vector3(4.0, 0.8, 6.0) * s, b + Vector3(1.0, 0.4, -4.0) * s, 1.7, 1.5, Color("6a3f28"))
		for i in 3:
			g.limb(b + Vector3(3.4 + i, 0.8, 6.5) * s, b + Vector3(3.8 + i * 1.1, 0.6, 9.5) * s, 0.5, 0.8, Color("f4f1ea"))
	fg.arms(cloth.lightened(0.05), skin, -1, trim if o.get("armor", false) else cloth.darkened(0.18))
	if o.get("armor", false):
		fg.pauldrons(STEEL, 2.8, trim)
	_face(fg, o, skin, hair, trim, s, pose)
	fg.upper()
	var h := fg.hand_r
	match hold:
		"cane":
			fg.lower()
			var top := fg.body_xf * h + Vector3(0, 0, 4.0 if o.get("hunch", 0.0) > 2.0 else 11.0)
			g.limb(Vector3(top.x, top.y + 0.8, 0.5), top, 0.9, 1.0, WOOD)
			g.ell(top, Vector3(1.8, 1.8, 1.6), GOLD if o.get("long_beard", false) else WOOD.lightened(0.15))
		"hammer":
			var d := Vector3(0.1, 0.8, 0.7).normalized()
			g.limb(h - d * 1.5, h + d * 5.0, 0.9, 0.9, WOOD)
			g.box(h + d * 6.0, Vector3(3.0, 1.5, 1.6), Color("8f97a6"), Basis.IDENTITY, 0.6)
			g.ell(h, Vector3.ONE * 2.0, skin)
	if pose == "sword":
		fg.blade(h, Vector3(0.1, 0.75, 0.65), 11.0, 1.4, Color("e8eef6"), GOLD)
		g.ell(h, Vector3.ONE * 2.0 * s, skin)
	return g

static func _face(fg: Figure, o: Dictionary, skin: Color, hair: Color, trim: Color, s: float, pose: String) -> void:
	var g := fg.g
	fg.upper()
	g.ell(Vector3(fg.cx, fg.cy, fg.shoulder_l.z + 1.0 * s), Vector3(4.2, 4.0, 1.4) * s, trim)  # えり
	var hd := fg.head
	var r := fg.head_radius()
	var lim := int(hd.y)
	var z := roundi(hd.z)
	if o.get("long_hair", false):
		g.limb(hd + Vector3(0, -4.0, 0) * s, hd + Vector3(0, -7.0, -12.0) * s, 6.2 * s, 3.6 * s, hair.darkened(0.12))
	g.ell(hd, r, skin)
	if o.get("smile", false) or pose == "hurt":
		for side: int in [-1, 1]:
			for q in 3:
				var x := roundi(fg.cx + side * (2.2 + q) - 0.5)
				g.front_rect(x, x, z - 1 + (1 if q == 1 else 0), z - 1 + (1 if q == 1 else 0), VoxelGrid.glow(Color("3a2430")), lim)
	else:
		fg.eyes(Color("32243a"), o.get("iris", Color("6a4a34")), 0.9, 0.42, 3)
	fg.cheeks()
	var white := hair.get_luminance() > 0.75
	if not white or o.has("scarf"):
		fg.mouth(Color("b4605a"), 1, -3.6)
	var covered := o.has("hood") or o.has("scarf")
	if not covered:
		fg.hair(hair, hair.darkened(0.2), 6.6 if s < 0.85 else 4.9)
	else:
		fg.hair(hair, hair.darkened(0.2), 4.2)
	fg.upper()
	if o.get("beard", false):
		g.ell(hd + Vector3(0, r.y * 0.62, -3.9 * s), Vector3(r.x * 0.74, 2.7 * s, 2.0 * s), hair)
		if o.get("long_beard", false):
			g.limb(hd + Vector3(0, r.y * 0.75, -4.0 * s), hd + Vector3(0, r.y * 0.9, -10.5 * s), 3.4 * s, 1.0, hair)
	if o.get("tail", false):
		g.ell(hd + Vector3(0, -r.y - 0.6, 2.0) , Vector3(1.8, 1.4, 1.8) * s, trim)
		g.limb(hd + Vector3(0, -r.y - 1.4, 2.0), hd + Vector3(0, -r.y - 4.4, -5.0) * Vector3(1, 1, s), 2.6 * s, 0.9, hair)
	if o.has("hood"):
		g.ell(hd + Vector3(0, -0.8, 0.4) * s, r + Vector3(1.7, 1.4, 1.5) * s, o["hood"], Vector4(0, -1, 0.45, -(hd.y - 0.6) + 0.45 * hd.z))
		g.ell(Vector3(fg.cx, fg.cy - 0.5, fg.shoulder_l.z + 1.2 * s), Vector3(6.8, 5.4, 2.4) * s, o["hood"])
	if o.has("scarf"):
		g.ell(hd + Vector3(0, -0.8, 0.5) * s, r + Vector3(1.3, 1.1, 1.3) * s, o["scarf"], Vector4(0, -1, 0.6, -(hd.y - 1.4) + 0.6 * hd.z))
		g.ell(hd + Vector3(0, 4.6, -6.0) * s, Vector3(2.4, 1.6, 1.4) * s, o["scarf"])
		g.limb(hd + Vector3(-6.0, 2.0, -3.5) * s, hd + Vector3(0, 4.6, -6.0) * s, 1.5 * s, 1.5 * s, o["scarf"])
		g.limb(hd + Vector3(6.0, 2.0, -3.5) * s, hd + Vector3(0, 4.6, -6.0) * s, 1.5 * s, 1.5 * s, o["scarf"])
	if o.get("crown", false):
		for i in 36:
			var a := i * TAU / 36.0
			g.ell(hd + Vector3(cos(a) * 6.0, sin(a) * 5.6, 5.6) * s, Vector3(1.0, 1.0, 1.7), GOLD)
		for i in 6:
			var a := i * TAU / 6.0 + PI / 6.0
			g.limb(hd + Vector3(cos(a) * 6.0, sin(a) * 5.6, 6.6) * s, hd + Vector3(cos(a) * 6.6, sin(a) * 6.2, 11.0) * s, 1.2, 0.5, GOLD)
	if o.has("hat"):  # つばは後ろへ少し傾ける（顔が見えるように）
		var hat: Color = o["hat"]
		var tilt := Basis(Vector3(1, 0, 0), 0.30)
		var at := hd + Vector3(0, -1.6, 5.0) * s
		for i in 52:
			var a := i * TAU / 52.0
			for q in 4:
				g.ell(at + tilt * Vector3(cos(a) * (6.6 + q * 1.3), sin(a) * (6.2 + q * 1.1), 0), Vector3(1.1, 1.1, 0.95), hat.darkened(0.06))
		g.ell(at + tilt * Vector3(0, 0, 0.8), Vector3(7.0, 6.6, 6.0) * s, hat, Vector4(0, 0, 1, at.z - 1.5))
		for i in 40:
			var a := i * TAU / 40.0
			g.ell(at + tilt * Vector3(cos(a) * 6.8, sin(a) * 6.4, 1.6), Vector3(0.9, 0.9, 1.0), trim)

## 塔の上の目（ブライト）。state：closed・half・open・crack（ひびが入って開いている）。前（+y）と少し上を見る。
static func eye(state := "open") -> VoxelModel:
	var key := "eye/" + state
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(48, 48, 48)
		var lid := {"closed": 0.0, "half": 0.34}.get(state, 0.8) as float
		var c := Vector3(23.5, 23.5, 23.5)
		var gaze := Vector3(0.0, 0.86, 0.5).normalized()
		var up := Vector3(0.0, -0.5, 0.86)
		var shell := Color("6a5a9a")
		for z in 48:
			for y in 48:
				for x in 48:
					var v := Vector3(x, y, z) - c
					var r := v.length()
					if r > 22.0 or r < 18.5:
						continue
					var n := v / r
					var front := n.dot(gaze)
					var col := shell.lerp(Color("3a2f68"), 0.5 - 0.5 * n.z)
					if VoxelDraw.hash3(x / 3, y / 3, z / 3, 7) == 0:
						col = col.lightened(0.12)
					if front > 0.42:
						var h := n.dot(up)  # まぶたの上下
						var w := n.x
						var gap := lid * sqrt(maxf(0.0, 1.0 - w * w * 1.25))
						if absf(h) < gap:
							var a := acos(clampf(front, -1.0, 1.0))
							col = Color("fff6e0")
							if a < 0.20:
								col = Color("1a1030")
							elif a < 0.27:
								col = Color("fff2b0")
							elif a < 0.52:
								col = Color("ffb52e").lerp(Color("e0561e"), (a - 0.27) / 0.25)
							elif a < 0.57:
								col = Color("5a2a50")
							if state == "crack" and absf(w - 0.16 * sin(h * 17.0) - h * 0.35) < 0.045:
								col = Color("3a0820")
						elif absf(h) < gap + 0.07:
							col = Color("ffe08a") if lid > 0.0 else Color("241a44")
					m.set_voxel(Vector3i(x, y, z), col)
		_cache[key] = m
	return _cache[key]

## 村の灯り：石の台の上のランプ。lit で火がともる。
static func lantern(lit := true) -> VoxelModel:
	var key := "lantern/%s" % lit
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 42)
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 9.0, 0, 3, Color("8a8a92"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 7.0, 4, 6, Color("a0a0a8"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 3.0, 7, 18, Color("7a7a84"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 6.0, 19, 20, GOLD)
		for a in 4:
			var v := Vector2.from_angle(a * PI / 2 + PI / 4) * 5.2 + Vector2(11.5, 11.5)
			VoxelDraw.fill(m, Vector3i(roundi(v.x), roundi(v.y), 21), Vector3i(roundi(v.x), roundi(v.y), 31), GOLD.darkened(0.2))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 6.5, 32, 33, GOLD)
		VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 34), Vector3(5, 5, 4), GOLD.darkened(0.15), func(p): return p.z >= 34)
		m = VoxelShade.apply(m)
		if lit:
			VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.5), Vector3(3.6, 3.6, 5.0), Color("ff9a2e"))
			VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.0), Vector3(2.6, 3.9, 3.4), Color("fff0a0"))
		_cache[key] = m
	return _cache[key]

## 山小屋の場面の小さな物（2026-12-26）：bread パン・plate 木の皿・cairn 積んだ石・pebble 投げる小石。
static func thing(kind: String) -> VoxelModel:
	var key := "thing/" + kind
	if not _cache.has(key):
		var g := VoxelGrid.new(Vector3i(24, 24, 24))
		var rock := Color("93959c")
		match kind:
			"bread":
				g.ell(Vector3(11.5, 11.5, 4), Vector3(6.5, 4.5, 4), Color("d8944a"))
				for i in 3:
					g.paint(Vector3(7.5 + i * 4, 11.5, 7.5), Vector3(1.0, 4, 1.4), Color("f6d8a0"))
			"plate":
				g.ell(Vector3(11.5, 11.5, 1.6), Vector3(9, 9, 2.2), WOOD.lightened(0.15))
				g.paint(Vector3(11.5, 11.5, 3.4), Vector3(6.5, 6.5, 1.6), WOOD.darkened(0.2))
			"cairn":
				g.rock(Vector3(11.5, 11.5, 3), Vector3(7, 6, 3.6), rock, 3)
				g.rock(Vector3(11, 12, 8.5), Vector3(5, 4.6, 3), rock.lightened(0.08), 5)
				g.rock(Vector3(12, 11.5, 13), Vector3(3.2, 3, 2.6), rock.darkened(0.06), 7)
			_:
				g.rock(Vector3(5, 5, 5), Vector3(3.6, 3.6, 3.2), rock, 2)
		_cache[key] = g.model()
	return _cache[key]

## 光る小さな玉（灯りのかけら・黒い光のかけら）。
static func mote(c: Color) -> VoxelModel:
	var key := "mote/" + c.to_html()
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(12, 12, 12)
		VoxelDraw.ellipsoid(m, Vector3(5.5, 5.5, 5.5), Vector3(5, 5, 5), c)
		VoxelDraw.ellipsoid(m, Vector3(5.5, 7.0, 6.5), Vector3(3, 3, 3), c.lightened(0.55))
		_cache[key] = m
	return _cache[key]
