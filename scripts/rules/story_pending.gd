class_name StoryPending
extends RefCounted
## まだ流していない、ボスを倒したあとの場面（2027-01-02）。
## 進み具合の印は倒した瞬間に付けて自動セーブするが、場面は2〜3秒あとに始まる。その間にやめても場面が失われないように、
## 倒したボスを run.flags に覚えておき、つづきから始めたときに、倒した場所から流す（FieldScenes.resume_pending）。

## run.flags のキー（中身はボスの group）
const KEY := "pending_scene"

static func group(flags: Dictionary) -> String:
	return String(flags.get(KEY, ""))

static func put(flags: Dictionary, boss_group: String) -> void:
	flags[KEY] = boss_group

static func clear(flags: Dictionary) -> void:
	flags.erase(KEY)

## ボス boss_group がいるエリアと、そのマス（{"area", "cell"}）。いなければ空。
static func place(world: WorldMap, boss_group: String) -> Dictionary:
	for id in world.ids():
		for b in world.area(id).bosses:
			if BossKind.group(b[1]) == boss_group:
				return {"area": id, "cell": b[0]}
	return {}
