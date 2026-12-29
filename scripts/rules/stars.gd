class_name Stars
extends RefCounted
## ★の挑戦（2026-12-24 やりこみ要素）【提案】。docs/superpowers/specs/2026-12-24-replay-and-debug.md。
## 一度できたことを、もっとうまくやる目標。★は冒険の状態（RunState）だけを見て数えるので、前のセーブでも遊んだ分がそのまま数に入る。
## - 魔物：種類ごとに 5・20・50体倒すと★。★1つにつき、その魔物へのダメージ＋3%
## - ダンジョン：抜ける・時間内に抜ける・無傷で抜ける
## - ぬしの再戦：勝つ・時間内に勝つ・無傷で勝つ（再戦はクリアのあと）
## - 試練の階段：こえた階　- ぬしの連戦：勝ちぬく・時間内・難しい　- 地方：踏破率100%
## 数がたまると、ごほうび（REWARDS）。装い（LOOKS）は、記録のページで着がえる。

const KILL_TIERS := [5, 20, 50]
const MASTERY := 0.03

## ダンジョンの時間（秒）
const DUNGEON_TIME := {"mt": 210, "gr": 180, "cs": 180, "lv": 210, "mv": 180}
const TRIAL_FLOORS := [5, 10, 15, 20, 25, 30, 40, 50]

## 何番目までの★がたまると、何がもらえるか：[★の数, [[品物の id, 数], ...], 装い（なければ ""）]
const REWARDS := [
	[10, [[Trial.STONE, 5]], ""],
	[20, [["skill_book", 1]], ""],
	[35, [[Trial.STONE, 8]], "c_night"],
	[50, [["skill_book", 1], [Trial.STONE, 10]], ""],
	[70, [["ancient_crystal", 3]], "c_dusk"],
	[90, [["skill_book", 2], [Trial.STONE, 15]], ""],
	[110, [["ancient_crystal", 5]], "c_light"],
]

## 装い（HeroModel.STYLES の id → 要る★の数）。形は「青い帽子と赤いえり巻き」（2026-12-29 のユーザーの決定）のままで、色だけが違う。
const DEFAULT_LOOK := "c"

# 記録の名前（RunState.feats。次の周でも残る）
static func dungeon_done(key: String) -> String:
	return "dun_done:" + key

static func dungeon_best(key: String) -> String:
	return "dun_best:" + key

static func dungeon_safe(key: String) -> String:
	return "dun_safe:" + key

static func boss_safe(g: String) -> String:
	return "boss_safe:" + g

static func reward_flag(n: int) -> String:
	return "star_reward:%d" % n

# ---------------------------------------------------------------- 魔物

static func kind_stars(run: RunState, kind: int) -> int:
	var n := int(run.kills.get(kind, 0))
	return KILL_TIERS.filter(func(t): return n >= t).size()

## 次の★まで、あと何体か（★3つなら 0）。
static func kind_left(run: RunState, kind: int) -> int:
	var n := int(run.kills.get(kind, 0))
	for t in KILL_TIERS:
		if n < t:
			return t - n
	return 0

## その魔物に与えるダメージの倍率。
static func mastery(run: RunState, kind: int) -> float:
	return 1.0 + MASTERY * kind_stars(run, kind)

# ---------------------------------------------------------------- ダンジョン・ぬし・試練・連戦

## [抜けた, 時間内, 無傷]
static func dungeon(run: RunState, key: String) -> Array[bool]:
	var best := run.feat(dungeon_best(key))
	var done := run.feat(dungeon_done(key)) > 0 or run.feat(Shrine.PREFIX + key) > 0
	return [done, best > 0 and best <= int(DUNGEON_TIME[key]), run.feat(dungeon_safe(key)) > 0]

## 再戦の時間の目標（秒）。体力の多い ぬしほど長い。双子は2体。
static func boss_time(g: String) -> int:
	return roundi(float(BossKind.DATA[g][0]) * (2.0 if g == "双子" else 1.0) * 0.022) * 10

static func boss_best(run: RunState, g: String) -> int:
	return ceili(float(run.flags.get(RunState.REMATCH_BEST + g, 0.0)))

## [勝った, 時間内, 無傷]（再戦だけ）
static func boss(run: RunState, g: String) -> Array[bool]:
	var best := boss_best(run, g)
	return [best > 0, best > 0 and best <= boss_time(g), run.feat(boss_safe(g)) > 0]

static func trial(run: RunState) -> Array[bool]:
	var out: Array[bool] = []
	for n in TRIAL_FLOORS:
		out.append(run.feat(Trial.BEST) >= n)
	return out

## [勝ちぬいた, 時間内, 難しいで]
static func rush(run: RunState) -> Array[bool]:
	var best := run.feat(BossRush.BEST_TIME)
	return [best > 0, best > 0 and best <= BossRush.GOAL_TIME, run.feat(BossRush.HARD) > 0]

static func count(marks: Array[bool]) -> int:
	return marks.count(true)

## 「★☆★」
static func text(marks: Array[bool]) -> String:
	return "".join(marks.map(func(b): return "★" if b else "☆"))

# ---------------------------------------------------------------- 合計と ごほうび

static func beasts_total(run: RunState) -> int:
	var n := 0
	for k in EnemyKind.DATA:
		n += kind_stars(run, k)
	return n

static func total(run: RunState) -> int:
	var n := beasts_total(run) + count(trial(run)) + count(rush(run)) + Completion.done_count(run)
	for d in Shrine.DUNGEONS:
		n += count(dungeon(run, d["key"]))
	for g in BossKind.DATA:
		n += count(boss(run, g))
	return n

static func most() -> int:
	return EnemyKind.DATA.size() * KILL_TIERS.size() + Shrine.DUNGEONS.size() * 3 + BossKind.DATA.size() * 3 \
		+ TRIAL_FLOORS.size() + 3 + Completion.REGIONS.size()

## 次の ごほうび の行（もうなければ空）。
static func next_reward(run: RunState) -> Array:
	var n := total(run)
	for r in REWARDS:
		if n < r[0]:
			return r
	return []

static func reward_text(r: Array) -> String:
	var parts: Array[String] = []
	if r[2] != "":
		parts.append("装い「%s」" % HeroModel.STYLES[r[2]]["title"])
	for p in r[1]:
		parts.append(ItemCatalog.name_of(p[0]) + ("×%d" % p[1] if p[1] > 1 else ""))
	return "・".join(parts)

## まだもらっていない ごほうび をもらう。もらった行を返す。
static func claim(run: RunState) -> Array:
	var out := []
	var n := total(run)
	for r in REWARDS:
		if n >= r[0] and run.feat(reward_flag(r[0])) == 0:
			run.add_feat(reward_flag(r[0]))
			for p in r[1]:
				run.take_drop(p[0], p[1])
			out.append(r)
	return out

# ---------------------------------------------------------------- 装い

## 着られる装い（はじめの装いが先）。
static func looks(run: RunState) -> Array[String]:
	var out: Array[String] = [DEFAULT_LOOK]
	for r in REWARDS:
		if r[2] != "" and run.feat(reward_flag(r[0])) > 0:
			out.append(r[2])
	return out

## 次の装いに着がえる。
static func change_look(run: RunState) -> String:
	var list := looks(run)
	run.look = list[(list.find(run.look) + 1) % list.size()]
	return run.look

# ---------------------------------------------------------------- 記録のページ

static func _time(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]

## 記録のページの行 [文字, うすく出すか]。
static func journal_rows(run: RunState) -> Array:
	var out: Array = [["★　%d / %d" % [total(run), most()], false]]
	var next := next_reward(run)
	if not next.is_empty():
		out.append(["　★%dで：%s" % [next[0], reward_text(next)], false])
	out.append(["魔物　%d / %d\n　種類ごとに 5・20・50体で★。★1つで ダメージ＋3%%" % [beasts_total(run), EnemyKind.DATA.size() * KILL_TIERS.size()], false])
	out.append(["ダンジョン（抜ける・時間内・無傷）", false])
	for d in Shrine.DUNGEONS:
		var m := dungeon(run, d["key"])
		var best := run.feat(dungeon_best(d["key"]))
		var line := "　%s　%s　%s以内" % [text(m), d["name"], _time(DUNGEON_TIME[d["key"]])]
		out.append([line + ("　最短 %s" % _time(best) if best > 0 else ""), not m[0]])
	out.append(["試練の階段（こえた階）\n　%s" % "　".join(TRIAL_FLOORS.map(func(n): return "%s%d" % ["★" if run.feat(Trial.BEST) >= n else "☆", n])), false])
	out.append(["ぬしの再戦（勝つ・時間内・無傷）" + ("" if run.cleared or run.cycle > 0 else "　クリアのあと たき火から"), false])
	for g in BossKind.DATA:
		var known := run.is_boss_defeated(g) or run.cycle > 0
		var m := boss(run, g)
		var best := boss_best(run, g)
		out.append(["　%s　%s" % [text(m), "%s　%s以内%s" % [BossKind.title(g, true), _time(boss_time(g)), "　最短 %s" % _time(best) if best > 0 else ""] if known else "？？？"], not m[0]])
	var rb := run.feat(BossRush.BEST_TIME)
	var rush_line := "　%s　%s以内" % [text(rush(run)), _time(BossRush.GOAL_TIME)]
	if rb > 0:
		rush_line += "　最短 %s" % _time(rb)
	elif run.feat(BossRush.BEST_COUNT) > 0:
		rush_line += "　これまで %d体" % run.feat(BossRush.BEST_COUNT)
	out.append(["ぬしの連戦（勝ちぬく・時間内・難しいで）\n" + rush_line, rb <= 0])
	out.append(["地方の踏破　%d / %d（「踏破」のページ）" % [Completion.done_count(run), Completion.REGIONS.size()], false])
	return out
