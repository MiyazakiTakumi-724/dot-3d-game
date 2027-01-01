class_name Achievements
extends RefCounted
## 実績（2026-12-24）【提案】。docs/superpowers/specs/2026-12-24-volume-push.md 4章。
## 冒険の状態（RunState）だけを見て決めるので、後から足しても、前のセーブですぐ解除される。
## 解除したものはセーブの枠とは別に user://achievements.json に残す（どの枠で取っても残る）。
## Steam の実績の id（api）は LIST の id をそのまま使う。Steam へ送るのは SteamBridge。

const FILE := "user://achievements.json"

const HIDDEN_BOSSES := ["岩窟のぬし", "溶岩洞のぬし", "女王蜂", "宝箱の王"]
const REMATCH_GOAL := 5
const BONFIRE_GOAL := 10

## [id（Steam の API 名）, 名前, 説明]
const LIST := [
	["LEVEL_10", "一人前の狩人", "レベル10になる"],
	["LEVEL_20", "歴戦の冒険者", "レベル20になる"],
	["LEDGE_1", "足元に ご用心", "崖から落として 敵を倒す"],
	["LEDGE_50", "崖の支配者", "崖から落として 50体倒す"],
	["HIGH_30", "重さより 高さ", "2段以上から落とした鉄球で 30体倒す"],
	["BREAK_10", "構えくずし", "ボスの構えを 10回崩す"],
	["BOSS_GIANT", "岩棚の巨人", "岩転がしの巨人 ムートを倒す"],
	["BOSS_SERPENT", "草むらの大蛇", "大蛇 シルヴァを倒す"],
	["BOSS_LAVA", "満ち引きの主", "満ち引きする溶岩 イグナを倒す"],
	["BOSS_CASTLE", "王の間の静けさ", "廃城の主 ローランを倒す"],
	["BOSS_HIDDEN", "かくれた ぬしたち", "隠れたぬしを 4体とも倒す"],
	["BOSS_DARK", "霧が晴れる", "闇の騎士を倒す"],
	["CLEAR", "俺は勇者じゃない！", "ブライトを倒し、終わりまで見る"],
	["FRAG_1", "はじめの記憶", "記憶のかけらを 見つける"],
	["FRAG_ALL", "ひとりの 記憶", "記憶のかけらを すべて集める"],
	["CHARM_ALL", "宝さがし", "装飾品を すべて集める"],
	["SHRINE_MT", "山の祠", "山の祠を抜ける"],
	["SHRINE_GR", "風まかせ", "風の祠を抜ける"],
	["SHRINE_CS", "からくり破り", "古城の からくり蔵を抜ける"],
	["SHRINE_LV", "炉の底から", "火口の炉を抜ける"],
	["SHRINE_MV", "もうひとりの自分", "写し身の社を抜ける"],
	["REQUEST_1", "たのまれごと", "頼みごとを 1つかなえる"],
	["REQUEST_ALL", "町の頼れる人", "頼みごとを すべてかなえる"],
	["RANK_5", "鍛冶屋の誇り", "ランク5の装備を 手に入れる"],
	["BEASTS", "魔物博士", "すべての種類の魔物を 倒す"],
	["BONFIRE_10", "灯をつなぐ", "10か所の たき火で休む"],
	["REMATCH_5", "ぬしと もう一度", "再戦で ぬしを 5回倒す"],
	["TRIAL_10", "十段の突破", "試練の階段の 10階をこえる"],
	["TRIAL_30", "階段の頂", "試練の階段の 30階をこえる"],
	["ELITE_10", "二つ名狩り", "二つ名の魔物を 10体倒す"],
	["FORGE_5", "鍛えに鍛えて", "装備を ＋5まで鍛える"],
	["REGION_1", "すみずみまで", "どこかの地方の 踏破率を100%にする"],
	["REGION_ALL", "大陸の踏破者", "すべての地方の 踏破率を100%にする"],
	["DUNGEON_STAR", "からくりの達人", "ダンジョンを1つ、時間内と無傷の 両方で抜ける"],
	["BOSS_SAFE", "指一本 ふれさせず", "再戦で ぬしに無傷で勝つ"],
	["RUSH", "ぬしの連戦", "すべての ぬしに 続けて勝つ"],
	["STAR_50", "五十の星", "★を50 ためる"],
	["STAR_100", "百の星", "★を100 ためる"],
	["CYCLE_2", "ふたたび 旅路へ", "次の周を はじめる"],
	["HARD_CLEAR", "きびしい夜を こえて", "難易度「難しい」で ブライトを倒す"],
]

static var path := FILE

## 解除したもの（id → true）
var unlocked := {}

static func met(id: String, run: RunState) -> bool:
	match id:
		"LEVEL_10":
			return run.stats.level >= 10
		"LEVEL_20":
			return run.stats.level >= 20
		"LEDGE_1":
			return run.feat("ledge_kill") >= 1
		"LEDGE_50":
			return run.feat("ledge_kill") >= 50
		"HIGH_30":
			return run.feat("high_kill") >= 30
		"BREAK_10":
			return run.feat("guard_break") >= 10
		"BOSS_GIANT":
			return run.is_boss_defeated("岩転がしの巨人")
		"BOSS_SERPENT":
			return run.is_boss_defeated("草むらの大蛇")
		"BOSS_LAVA":
			return run.is_boss_defeated("満ち引きする溶岩")
		"BOSS_CASTLE":
			return run.is_boss_defeated("廃城の主")
		"BOSS_HIDDEN":
			return HIDDEN_BOSSES.all(func(b): return run.is_boss_defeated(b))
		"BOSS_DARK":
			return run.is_boss_defeated(Story.DARK_KING)
		"CLEAR":
			return run.cleared
		"FRAG_1":
			return Story.fragment_count(run.flags) >= 1
		"FRAG_ALL":
			return Story.fragment_count(run.flags) >= Story.FRAGMENTS.size()
		"CHARM_ALL":
			return Charms.owned(run.inventory) >= Charms.ALL.size()
		"SHRINE_MT", "SHRINE_GR", "SHRINE_CS", "SHRINE_LV", "SHRINE_MV":
			return run.feat(id.to_lower()) >= 1
		"REQUEST_1":
			return run.feat("request") >= 1
		"REQUEST_ALL":
			return Requests.done_count(run) >= Requests.LIST.size()
		"RANK_5":
			return Equipment.Slot.values().any(func(s): return run.inventory.equipment.items(s).any(func(i): return ItemCatalog.rank(i) >= 5))
		"BEASTS":
			return EnemyKind.DATA.keys().all(func(k): return int(run.kills.get(k, 0)) > 0)
		"BONFIRE_10":
			return run.bonfire_areas().size() >= BONFIRE_GOAL
		"REMATCH_5":
			return run.feat("rematch") >= REMATCH_GOAL
		"TRIAL_10":
			return run.feat(Trial.BEST) >= 10
		"TRIAL_30":
			return run.feat(Trial.BEST) >= 30
		"ELITE_10":
			return run.feat("elite_kill") >= 10
		"FORGE_5":
			return run.feat("forge_max") >= 1
		"REGION_1":
			return Completion.done_count(run) >= 1
		"REGION_ALL":
			return Completion.done_count(run) >= Completion.REGIONS.size()
		"DUNGEON_STAR":
			return Shrine.DUNGEONS.any(func(d): return Stars.count(Stars.dungeon(run, d["key"])) == 3)
		"BOSS_SAFE":
			return BossKind.DATA.keys().any(func(g): return run.feat(Stars.boss_safe(g)) > 0)
		"RUSH":
			return run.feat(BossRush.BEST_TIME) > 0
		"STAR_50":
			return Stars.total(run) >= 50
		"STAR_100":
			return Stars.total(run) >= 100
		"CYCLE_2":
			return run.cycle >= 1
		"HARD_CLEAR":
			return run.feat("hard_clear") >= 1
	return false

## 新しく解除したもの（LIST の行）を返す。
func check(run: RunState) -> Array:
	var out := []
	for a in LIST:
		if not unlocked.has(a[0]) and met(a[0], run):
			unlocked[a[0]] = true
			out.append(a)
	return out

func save_file() -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"unlocked": unlocked.keys()}))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK

## 保存したものを足す（ないか壊れていれば、そのまま）。
func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary or not j.data.get("unlocked") is Array:
		return
	for id in j.data["unlocked"]:
		if LIST.any(func(a): return a[0] == str(id)):
			unlocked[str(id)] = true

## 記録のページの行 [文字, うすく出すか]。下に、ボスを倒した時間も出す。
func journal_rows(run: RunState) -> Array:
	var out: Array = [["実績　%d / %d" % [unlocked.size(), LIST.size()], false]]
	for a in LIST:
		out.append(["%s%s：%s" % ["★ " if unlocked.has(a[0]) else "　", a[1], a[2]], not unlocked.has(a[0])])
	if run.cycle > 0:
		out.append(["%d周目" % (run.cycle + 1), false])
	var names := run.marks.keys()
	names.sort_custom(func(a, b): return run.marks[a] < run.marks[b])
	if not names.is_empty():
		out.append(["ぬしを倒した時間（遊んだ時間）", false])
	for n in names:
		var best := float(run.flags.get(RunState.REMATCH_BEST + str(n), 0.0))
		var label := String(BossKind.DISPLAY_KIND.get(str(n), str(n)))
		out.append(["　%s　%s%s" % [SaveGame.time_text(run.marks[n]), label, "　再戦 %d秒" % ceili(best) if best > 0.0 else ""], false])
	return out
