class_name TownRaid
extends RefCounted
## 町への襲撃（2027-01-02）。地方のぬしを2体倒したあと、町に戻ると起きる。ハナとおばあさんを守って戦う。

## 守りきったことを覚える run.flags のキー
const DONE := "raid_done"
const REGION := 2

## 次に町へ戻ると起きるか。闇の騎士を倒したあと（前のセーブ）では起きない。
static func due(run: RunState) -> bool:
	return Story.region_count(run) >= REGION and not run.flags.get(DONE, false) and not Story.midpoint(run)
