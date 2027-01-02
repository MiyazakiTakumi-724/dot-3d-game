class_name ActorModels
extends RefCounted
## 町の人・旅の商人・イベントシーンの人の絵と、場面だけの物（目・灯り・光る玉・小さな物）の模型。
## 人は、向きごとに描いたドット絵（2026-12-29、ユーザーが「人系は完璧」と言った見た目）。形は tools/dot_mock/ の people.py と folk.py。
## 目や灯りのような物は、前のまま輪切りの模型。

const GOLD := Color("f2c14e")

## 人の名前（look）→ art/sprites の名前。書いていない人は、同じ名前の絵
const SHEETS := {"hunter": "sena", "smith": "miro", "child": "hana"}
const PEOPLE := ["hunter", "elder", "smith", "child", "granny", "mina", "ancient_red", "ancient_blue", "mt_kid", "traveler", "miner", "foreman", "young",
	"spirit", "merchant0", "merchant1", "merchant2", "merchant3"]

static var _cache := {}

static func has_person(look: String) -> bool:
	return look in PEOPLE

## 人の絵。知らない名前は旅人。
static func sheet(look: String) -> DirSheet:
	if not has_person(look):
		look = "traveler"
	return DirSheet.of(SHEETS.get(look, look))

## 人の1コマ（pose：立つ・step_l など歩く・raise 手をあげる・reach 手を出す・sword 剣をかまえる・kneel ひざをつく・cover 目をかくす・hurt・down 倒れる）。
static func person(look: String, pose := "") -> VoxelModel:
	return DirAnim.still(sheet(look), pose)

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

## 村の灯り：石の台の上のランプ。火がともっている。
static func lantern() -> VoxelModel:
	var key := "lantern"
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
		VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.5), Vector3(3.6, 3.6, 5.0), Color("ff9a2e"))
		VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.0), Vector3(2.6, 3.9, 3.4), Color("fff0a0"))
		_cache[key] = m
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
