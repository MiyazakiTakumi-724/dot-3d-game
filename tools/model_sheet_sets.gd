extends RefCounted
## model_sheet.gd が並べる模型（輪切りのものだけ。主人公・人・敵・ぬしは向きごとの絵なので tools/dot_mock/look.py で見る）。

const NO := Color(0, 0, 0, 0)

static func rows(set_name: String, only: String, opt: Dictionary) -> Array:
	var angles: Array = []
	for a in String(opt["angles"]).split(","):
		angles.append(float(a))
	var out: Array = []
	match set_name:
		"props":
			var list := ["bonfire", "brazier", "chest", "chest_open", "grave", "gate", "statue", "crack_rock", "target", "seal", "bars", "plate", "crystal", "signboard", "boulder", "eye_rune", "home_bed", "home_lamp", "house_lantern", "pillar_support", "gaze_statue", "home_bookshelf", "home_desk", "home_table", "home_plant", "home_rug", "pillar"]
			var row: Array = []
			for n in list:
				if only == "" or n in only.split(","):
					row.append([Callable(Props, n).call(), angles[0], 1.0, NO])
					if row.size() == int(opt["cols"]):
						out.append(row)
						row = []
			if not row.is_empty():
				out.append(row)
		"gimmicks":  # 2026-12-29 に入れかえた仕掛け
			var list: Array = [["tree"], ["tree", true], ["tree_falling", 0.34], ["tree_falling", 0.67], ["tree_falling", 1.0], ["stump"],
				["log_piece", 16], ["log_piece", 16, true], ["log_piece", 8, true, true], ["board", 0], ["board", 1], ["board", 2], ["board", 0, true], ["board", 2, true],
				["arch"], ["arch", true], ["dry_grass", 0], ["dry_grass", 1], ["ash", 0], ["tank", -1, -1, Vector2i(0, 1)], ["tank", 1, 1, Vector2i(0, 1)], ["wave", 0]]
			var row: Array = []
			for n: Array in list:
				if only == "" or n[0] in only.split(","):
					for a in angles:
						row.append([Callable(GimmickProps, n[0]).callv(n.slice(1)), a, 1.0, Player.OUTLINE_COLOR])
				if row.size() >= int(opt["cols"]):
					out.append(row)
					row = []
			if not row.is_empty():
				out.append(row)
		"story":
			var row: Array = []
			for n in StoryProps.NAMES + TaleProps.NAMES:
				if only == "" or n in only.split(","):
					for a in angles:
						row.append([StoryProps.model(n), a, 1.0, Player.OUTLINE_COLOR])
				if row.size() >= int(opt["cols"]):
					out.append(row)
					row = []
			if not row.is_empty():
				out.append(row)
		"terrain":
			var list := [Terrain.tree_model(0), Terrain.tree_model(1), Terrain.pine_model(0), Terrain.deadtree_model(0), Terrain.bush_model(0), Terrain.rock_model(0), Terrain.rock_model(1), Terrain.rock_model(2), Terrain.tree_model(2), Terrain.wall_model(), Terrain.tallgrass_model(0), Terrain.stonewall_model(0), Terrain.stonewall_model(1), Terrain.stonewall_model(2), Terrain.column_model(0), Terrain.well_model(), Terrain.house_model(0, 0, 0), Terrain.house_model(1, 1, 0)]
			for i in range(0, list.size(), int(opt["cols"])):
				out.append(list.slice(i, i + int(opt["cols"])).map(func(m): return [m, angles[0], 1.0, NO]))
	return out
