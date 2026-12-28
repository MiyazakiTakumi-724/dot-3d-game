## ボスなど大きいものの絵の元を作る（2026-12-26）：立体の模型を正面と横から写して PNG にする。gen.py が半分に縮めて使う。
## 使い方：godot --headless -s tools/flat_art/dump.gd （/tmp/flat に書く）→ python3 tools/flat_art/gen.py /tmp/flat → godot --headless --import
extends SceneTree
const LOOKS := {"lina": ["", "reach", "kneel", "raise", "step_l", "pass_l", "step_r", "pass_r"], "hero": ["", "step_l", "pass_l", "step_r", "pass_r", "raise"], "kid": ["", "step_l", "pass_l", "step_r", "pass_r", "raise", "reach"], "dan": ["", "raise", "step_l", "step_r"], "child": ["", "step_l", "pass_l", "step_r", "pass_r", "raise"], "king": ["", "raise", "sword"], "king_torn": ["", "raise"], "snake": ["", "raise"], "magma": ["", "raise"], "roland": ["", "raise", "sword"], "knight": ["", "raise"], "wolf": [""], "granny": [""], "smith": ["", "raise", "reach"], "mt_kid": ["", "raise", "reach"], "giant": ["", "raise", "sword"], "giant_free": ["", "raise"], "bell": [""], "sack": [""], "bars": [""], "traveler": ["", "raise", "reach"], "elder": ["", "raise", "reach"], "lantern": [""], "lantern_off": [""], "eye": ["open"], "boulder": [""], "fire": [""], "door": [""], "lamp": [""], "lamp_off": [""], "grave": [""], "bundle": [""], "wrap": [""], "flowers": [""], "helmet": [""], "backgate": [""], "backgate_open": [""], "firewood": [""]}
func flat(m: VoxelModel, side: String) -> Image:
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
				flat(m, side).save_png("/tmp/flat/%s-%s-%s.png" % [l, p if p != "" else "stand", side])
	quit()
