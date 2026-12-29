## ボスなど大きいものの絵の元を作る（2026-12-26）：立体の模型を正面と横から写して PNG にする。gen.py が半分に縮めて使う。
## 使い方：godot --headless -s tools/flat_art/dump.gd （/tmp/flat に書く）→ python3 tools/flat_art/gen.py /tmp/flat → godot --headless --import
extends SceneTree
const LOOKS := {"king": ["", "raise"], "king_torn": ["", "raise"], "snake": ["", "raise"], "magma": ["", "raise"], "roland": ["", "raise"], "knight": ["", "raise"], "wolf": [""], "giant": ["", "raise"], "giant_free": ["", "raise"], "bell": [""], "sack": [""], "bars": [""], "lantern": [""], "lantern_off": [""], "boulder": [""], "door": [""], "lamp": [""], "lamp_off": [""], "grave": [""], "bundle": [""], "wrap": [""], "flowers": [""], "helmet": [""], "backgate": [""], "backgate_open": [""], "firewood": [""]}
var feet := {}  # 絵の名前 -> 足もとの点から下へ出ている高さ（本当の画面のpx）。下げた剣の先など
## 向きごとの絵（DirModel）は、その向きの1枚をそのまま使う。0 手前・4 右・8 うしろ。
func dir_image(m: DirModel, side: String) -> Image:
	var k: int = {"f": 0, "s": 4, "b": 8}[side]
	var r := Rect2i(m.rects[k])
	var index := m.sheet.tex.get_image()
	var pal := m.sheet.palette.get_image()
	var ox := roundi(m.offs[k].x)
	var half := maxi(-ox, ox + r.size.x)  # 足もとが、絵の真ん中に来るように（剣などが片側へ出ていても ずれない）
	var out := Image.create(half * 2, r.size.y, false, Image.FORMAT_RGBA8)
	for y in r.size.y:
		for x in r.size.x:
			var i := roundi(index.get_pixel(r.position.x + x, r.position.y + y).r * 255.0)
			if i > 0:
				out.set_pixel(half + ox + x, y, Color(pal.get_pixel(i, 0), 1.0))
	return out
func flat(m: VoxelModel, side: String) -> Image:
	if m is DirModel:
		return dir_image(m, side)
	var s := m.slices()
	var w := s[0].get_width(); var d := s[0].get_height(); var h := s.size()
	var out := Image.create(w if side != "s" else d, h, false, Image.FORMAT_RGBA8)
	for z in h:
		if side != "s":
			for x in w:
				for i in d:
					var y := i if side == "b" else d - 1 - i  # b はうしろから
					var c := s[z].get_pixel(x, y)
					if c.a > 0.5:
						out.set_pixel(w - 1 - x if side == "b" else x, h - 1 - z, c); break
		else:
			for y in d:
				for x in range(w - 1, -1, -1):
					var c := s[z].get_pixel(x, y)
					if c.a > 0.5:
						out.set_pixel(y, h - 1 - z, c); break
	return out
func _init() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/flat")
	for l in LOOKS:
		for p in LOOKS[l]:
			for side in ["f", "s", "b"]:
				var m := ActorSprite.model_for(l, p)
				if m == null: continue
				var name_ := "%s-%s-%s" % [l, p if p != "" else "stand", side]
				if m is DirModel:
					var k: int = {"f": 0, "s": 4, "b": 8}[side]
					feet[name_] = m.offs[k].y + m.rects[k].size.y
				flat(m, side).save_png("/tmp/flat/%s.png" % name_)
	FileAccess.open("/tmp/flat/feet.json", FileAccess.WRITE).store_string(JSON.stringify(feet))
	quit()
