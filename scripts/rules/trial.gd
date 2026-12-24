class_name Trial
extends RefCounted
## 試練の階段（2026-12-24 やりこみ要素）【提案】。docs/superpowers/specs/2026-12-24-replay-and-debug.md。
## はじまりの町の門から入り、どこまでも上る。階の魔物をすべて倒すと、灯りの加護を1つ選んで次の階へ。上るほど敵が強く、多くなる。
## 加護はその挑戦の間だけ。5階ごとに二つ名の魔物、10階ごとに ぬし の まぼろし。ときどき「掟」のある階がある。
## 落ちても倒れても お金は減らない（門の前に戻る）。一番高く上った階（RunState.feats の BEST）は残り、10階ごとに途中から始められる。
## 部屋は TrialFloor が作る。画面は FieldTrial。

const NAME := "試練の階段"
const PREFIX := "trial_"
const GATE_AREA := "town"
const GATE := Vector2i(31, 12)
## 一番高く こえた階（RunState.feats の名前。次の周でも残る）
const BEST := "trial_best"
const ELITE_EVERY := 5
const BOSS_EVERY := 10
const STONE := "ember_stone"  ## 灯り石（鍛え直しに使う）

## 階の見た目（10階ごとに変わる）と空気
const THEMES := [["shrine", "shrine"], ["tower", "shrine_cs"], ["mountain", "shrine"], ["mist", "shrine_mv"], ["lava", "shrine_lv"]]
const DARK_AIR := "trial_dark"

## 敵の種類 → 出はじめる階・出なくなる階
const KINDS := {
	EnemyKind.Kind.WEAK: [1, 14], EnemyKind.Kind.MELEE: [1, 26], EnemyKind.Kind.SHOOTER: [2, 99999],
	EnemyKind.Kind.LOBBER: [3, 99999], EnemyKind.Kind.FLYER: [3, 99999], EnemyKind.Kind.SHIELD: [4, 99999],
	EnemyKind.Kind.SPEAR: [4, 99999], EnemyKind.Kind.CHARGER: [5, 99999], EnemyKind.Kind.BEETLE: [6, 99999],
	EnemyKind.Kind.BOMBER: [6, 99999], EnemyKind.Kind.WASP: [7, 99999], EnemyKind.Kind.WOLF: [7, 99999],
	EnemyKind.Kind.SHADOW: [8, 99999], EnemyKind.Kind.MAGE: [8, 99999], EnemyKind.Kind.GOAT: [9, 99999],
	EnemyKind.Kind.GHOST: [11, 99999], EnemyKind.Kind.GAZER: [11, 99999], EnemyKind.Kind.MIMIC: [12, 99999],
	EnemyKind.Kind.DARK_KNIGHT: [14, 99999],
}

## ぬし の まぼろし に出てくる ぬし（平らな部屋でも戦える相手。倒したことのある ぬし だけ）
const PHANTOMS := ["岩転がしの巨人", "草むらの大蛇", "廃城の主", "岩窟のぬし", "溶岩洞のぬし", "女王蜂", "宝箱の王", "双子", "闇の王"]

## 灯りの加護：id → [名前, 説明, 重ねられる数]
const BOONS := {
	"atk": ["力の灯り", "つよさ＋3", 99],
	"def": ["守りの灯り", "受けるダメージ −2", 10],
	"hp": ["命の灯り", "最大いのち＋15%", 99],
	"heal": ["癒しの灯り", "いのちが 半分もどる", 99],
	"speed": ["風の灯り", "足の速さ＋8%", 4],
	"leech": ["吸いとる灯り", "敵を倒すと いのち＋3", 5],
	"high": ["高みの灯り", "高い所からの攻撃 ＋25%", 6],
	"push": ["崖の灯り", "崖落としが ＋40%", 4],
	"mana": ["月の灯り", "マナの戻り ＋60%", 4],
	"revive": ["よみがえりの灯り", "倒れても 1度 立ち上がる", 2],
}

## 掟：id → [名前, 説明]
const LAWS := {
	"high": ["高みの掟", "高い所からの攻撃は1.5倍　同じ高さからは半分"],
	"blade": ["刃の掟", "剣と鉄球は1.5倍　矢と魔法は半分"],
	"wind": ["矢羽の掟", "矢と魔法は1.5倍　剣と鉄球は半分"],
	"cliff": ["崖の掟", "突き飛ばす力が2倍　落ちた痛みも2倍"],
	"gale": ["疾風の掟", "魔物の足が 速い"],
	"stone": ["岩肌の掟", "魔物の いのちが 1.5倍"],
	"hunt": ["狩りの掟", "魔物が はじめから こちらに気づいている"],
	"dark": ["闇の掟", "部屋が 暗い"],
}
const LAW_FROM := 3
const LAW_CHANCE := 0.5

const HEAL_PER_FLOOR := 0.12  ## 階をこえると戻る いのち（最大の割合）
const FALL_HURT := 0.25       ## 奈落に落ちたときに減る いのち（最大の割合）
const SKIP_PICKS := 4         ## 途中から始めるとき、10階ぶんごとにもらえる加護の数

var rng := RandomNumberGenerator.new()
var run_seed := 0
var from := 1          ## 始めた階
var floor_no := 1
var boons := {}        ## id → 数
var law := ""
var cleared := false   ## 今の階の敵をすべて倒したか
var picks := 0         ## まだ選んでいない加護の数
var offers: Array = [] ## 今出している加護の id
var kills := 0
var revives_used := 0
var best_before := 0

static func is_trial(area_id: String) -> bool:
	return area_id.begins_with(PREFIX)

static func area_id(n: int) -> String:
	return PREFIX + str(n)

static func floor_of(id: String) -> int:
	return int(id.trim_prefix(PREFIX)) if is_trial(id) else 0

static func near_gate(id: String, cell: Vector2i) -> bool:
	return id == GATE_AREA and absi(cell.x - GATE.x) <= 1 and cell.y == GATE.y + 1

static func step_cell() -> Vector2i:
	return GATE + Vector2i.DOWN

static func theme(n: int) -> String:
	return THEMES[(n - 1) / 10 % THEMES.size()][0]

static func air_of(n: int, a_law: String, a_theme: String) -> String:
	if a_law == "dark":
		return DARK_AIR
	return "shrine_lv" if a_theme == "lava" else THEMES[(n - 1) / 10 % THEMES.size()][1]

## 敵のレベル。10階でLv7、20階でLv13、30階でLv19。
static func level(n: int) -> int:
	return 2 + int((n - 1) * 0.6)

## 敵の数。3体から8体まで。
static func count(n: int) -> int:
	return mini(8, 3 + n / 6)

static func is_boss_floor(n: int) -> bool:
	return n % BOSS_EVERY == 0

static func is_elite_floor(n: int) -> bool:
	return n % ELITE_EVERY == 0

## その階に出る敵の種類。shoots は、浮いている敵に届く武器（弓か杖）を持っているか。
static func pool(n: int, shoots: bool) -> Array:
	return KINDS.keys().filter(func(k): return n >= KINDS[k][0] and n <= KINDS[k][1] and (shoots or not EnemyKind.flies(k)))

## 途中から始められる階（1階と、こえた10階ごとの次）。
static func starts(best: int) -> Array[int]:
	var out: Array[int] = [1]
	for n in range(BOSS_EVERY, best + 1, BOSS_EVERY):
		out.append(n + 1)
	return out

## 階をこえるたびの ごほうび。
static func clear_reward(n: int) -> Array:
	var out: Array = [[ItemCatalog.MONEY, 10 + 4 * n], [STONE, 1 + (1 if is_elite_floor(n) else 0) + n / 15]]
	if n % 3 == 0:
		out.append(["potion_m" if n < 15 else "potion_l", 1])
	return out

## はじめて その階をこえたときの ごほうび（なければ空）。
static func first_reward(n: int) -> Array:
	match n:
		5:
			return [["refined_shard", 2], ["potion_m", 2]]
		10:
			return [["skill_book", 1], ["power_crystal", 1]]
		15:
			return [["power_crystal", 2], ["elixir", 1]]
		20:
			return [[Charms.CUP, 1]]
		25:
			return [["ancient_crystal", 2], ["skill_book", 1]]
		30:
			return [[Charms.BELL, 1], ["star_shard", 3]]
	if n > 30 and n % 10 == 0:
		return [["skill_book", 1], ["star_shard", 3], ["ancient_crystal", 2]]
	return []

# ---------------------------------------------------------------- 1回の挑戦

static func begin(at: int, best: int, a_seed: int) -> Trial:
	var t := Trial.new()
	t.run_seed = a_seed
	t.rng.seed = hash([a_seed, "run"])
	t.from = at
	t.floor_no = at
	t.best_before = best
	t.picks = (at - 1) / BOSS_EVERY * SKIP_PICKS
	return t

## その階の中身を作る。defeated は倒したことのある ぬし の名前。
func make_floor(n: int, shoots: bool, defeated: Array) -> TrialFloor:
	var r := RandomNumberGenerator.new()
	r.seed = hash([run_seed, n, "enemies"])
	var kinds: Array = []
	var boss := ""
	if is_boss_floor(n):
		var list := PHANTOMS.filter(func(b): return b in defeated)
		if not shoots:
			list.erase("女王蜂")
		if not list.is_empty():
			boss = list[r.randi_range(0, list.size() - 1)]
	if boss == "":
		var from_pool := pool(n, shoots)
		var k := count(n) - (1 if is_elite_floor(n) else 0)
		var kinds_n := mini(from_pool.size(), 2 + n / 8)  # 1つの階に出る種類は少なめに（顔ぶれで階の色が出る）
		var pick: Array = []
		while pick.size() < kinds_n:
			var x = from_pool[r.randi_range(0, from_pool.size() - 1)]
			if not x in pick:
				pick.append(x)
		for i in k:
			kinds.append(pick[i % pick.size()])
	return TrialFloor.make(run_seed, n, kinds, level(n), boss)

## その階の掟（なければ空）。形に合わない掟は出さない。
func law_for(n: int, shoots: bool, layout: String) -> String:
	if n < LAW_FROM or is_elite_floor(n):
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = hash([run_seed, n, "law"])
	if r.randf() >= LAW_CHANCE:
		return ""
	var list: Array = LAWS.keys()
	if not shoots:
		list.erase("wind")
	if layout in ["tide", "columns"]:
		list.erase("high")  # 高い所が少ない
	return list[r.randi_range(0, list.size() - 1)]

## 加護を3つ出す（もう重ねられないものは出さない）。
func offer() -> Array:
	var list: Array = BOONS.keys().filter(func(b): return boon(b) < BOONS[b][2])
	offers = []
	while offers.size() < mini(3, list.size()):
		var b: String = list[rng.randi_range(0, list.size() - 1)]
		if not b in offers:
			offers.append(b)
	return offers

func boon(id: String) -> int:
	return int(boons.get(id, 0))

func take(id: String) -> void:
	boons[id] = boon(id) + 1
	picks = maxi(0, picks - 1)
	offers = []

static func boon_text(id: String) -> String:
	return "%s：%s" % [BOONS[id][0], BOONS[id][1]]

func atk() -> int:
	return boon("atk") * 3

func def() -> int:
	return boon("def") * 2

func hp_mult() -> float:
	return 1.0 + 0.15 * boon("hp")

func speed() -> float:
	return 0.08 * boon("speed")

func mana_mult() -> float:
	return 1.0 + 0.6 * boon("mana")

func push_mult() -> float:
	return (1.0 + 0.4 * boon("push")) * (2.0 if law == "cliff" else 1.0)

func can_revive() -> bool:
	return revives_used < boon("revive")

## 攻撃の倍率。levels は、敵よりどれだけ高い所からか（同じ高さなら0）。
func damage_mult(source: String, levels: int) -> float:
	var m := 1.0
	if levels > 0:
		m += 0.25 * boon("high")
	match law:
		"high":
			m *= 1.5 if levels > 0 else 0.5
		"blade":
			m *= 1.5 if source in ["sword", "ball"] else (0.5 if source in ["arrow", "magic"] else 1.0)
		"wind":
			m *= 1.5 if source in ["arrow", "magic"] else (0.5 if source in ["sword", "ball"] else 1.0)
	return m

## 階をこえた：新しい記録なら true。
func clear(run: RunState) -> bool:
	cleared = true
	picks += 1
	if floor_no <= run.feat(BEST):
		return false
	run.feats[BEST] = floor_no
	return true

## 画面の上に出す1行。
func title(left: int) -> String:
	var text := "試練 %d階" % floor_no
	text += "　光に触れて 次の階へ" if cleared else "　のこり %d" % left
	return text
