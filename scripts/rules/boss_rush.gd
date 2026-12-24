class_name BossRush
extends RefCounted
## ぬしの連戦（2026-12-24 やりこみ要素）【提案】。クリアのあと、たき火から。倒したことのある ぬし と、続けて戦う。
## 1体ごとに いのちが少し戻る。倒れるか、ぬしの間から出ると おわり。時間は戦っている間だけ数える。画面は FieldAfter。

const ORDER := ["草むらの大蛇", "岩転がしの巨人", "女王蜂", "満ち引きする溶岩", "廃城の主", "宝箱の王",
	"溶岩洞のぬし", "岩窟のぬし", "双子", "らせん塔の番人", "闇の王", "ブライト"]
const HEAL := 0.4          ## 1体倒すごとに戻る いのち（最大の割合）
const WAIT := 4.0          ## 次の ぬしの間へ移るまで（秒）
const GOAL_TIME := 1080    ## ★の時間（秒。ぬしが全部そろっているとき）
const MONEY := 100
const FINISH := [["ember_stone", 15], ["ancient_crystal", 3]]

# 記録の名前（RunState.feats）
const BEST_COUNT := "rush_count"
const BEST_TIME := "rush_time"
const HARD := "rush_hard"

var list: Array[String] = []
var won := 0
var time := 0.0
var wait := 0.0  ## 次へ移るまでの残り（戦っている間は 0）

static func of(run: RunState, areas: Dictionary) -> BossRush:
	var r := BossRush.new()
	for g in ORDER:
		if run.is_boss_defeated(g) and areas.has(g):
			r.list.append(g)
	return r

func current() -> String:
	return list[won] if won < list.size() else ""

func finished() -> bool:
	return won >= list.size()

## 今の ぬしに勝った。記録を付け、もらえるものを返す。勝ちぬいたら時間も（全部の ぬしと戦ったときだけ）。
func win(run: RunState, seconds: float, hard: bool) -> Array:
	won += 1
	time += seconds
	if won > run.feat(BEST_COUNT):
		run.feats[BEST_COUNT] = won
	var out: Array = [[ItemCatalog.MONEY, MONEY], [Trial.STONE, 1]]
	if finished():
		out.append_array(FINISH)
		if list.size() == ORDER.size():
			var t := maxi(1, ceili(time))
			var best := run.feat(BEST_TIME)
			if best == 0 or t < best:
				run.feats[BEST_TIME] = t
			if hard:
				run.feats[HARD] = 1
	else:
		wait = WAIT
	for p in out:
		run.take_drop(p[0], p[1])
	return out
