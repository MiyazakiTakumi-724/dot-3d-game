class_name SceneOverlay
extends Node2D
## イベントシーンの、世界の上に描くもの（2026-12-22）：上下の黒い帯・頭の上の感情の印・光の粒・胸の小さな灯り（2026-12-26）。
## 座標はゲームの画面（320×180）。

const W := 0.5  ## 本当の画面の1px
const BAR := 13.0
## 感情の印（7×7 の点の絵）
const GLYPHS := {
	"!": ["..##...", "..##...", "..##...", "..##...", ".......", "..##...", "......."],
	"?": [".###...", "#..##..", "...##..", "..##...", ".......", "..##...", "......."],
	"note": ["...###.", "...#.#.", "...#...", ".###...", ".###...", ".......", "......."],
	"heart": [".#.#...", "#####..", "#####..", ".###...", "..#....", ".......", "......."],
	"anger": ["#..#...", ".##....", "....##.", ".##....", "#..#...", ".......", "......."],
	"tear": ["..#....", "..#....", ".###...", ".###...", ".###...", ".......", "......."],
	"zzz": ["####...", "..#....", ".#.....", "####...", ".......", ".......", "......."],
	"light": ["..#....", "#.#.#..", ".###...", "#####..", ".###...", "#.#.#..", "..#...."],
}
const GLYPH_COLORS := {"!": Color("e0402a"), "?": Color("2a5ac0"), "note": Color("2f8a4a"), "heart": Color("e84a6a"),
	"anger": Color("d0301a"), "tear": Color("3a8ae0"), "zzz": Color("5a5a8a"), "light": Color("e8a010"), "dots": Color("3a3440")}

var camera: StackCamera
var bars := 0.0  ## 黒い帯の出ぐあい（0〜1）
var bars_want := 0.0
## 感情の印 [ActorSprite, 種類, 経った秒, 出しておく秒, 待った秒]
var _emotes: Array = []
## その人の印が画面の外に出てしまうか（Cutscene が渡す）。出てしまう間は、カメラがよけるのを少し待ってから印を出す（2026-12-27）
var emote_cut := Callable()
const EMOTE_WAIT := 0.5
## 自分で歩く場面の、行き先の印 [ワールド, 高さpx]（なければ null。2026-12-26）
var goal = null
var head_up := 0.0  ## 平らなドット絵の人は少し背が高いので、印をその分上げる（2026-12-26 の見本）
var _t := 0.0
## 胸の小さな灯り（命令 ember）：人の id → [ActorSprite, いまの強さ, なっていく強さ]。embers_at は、その人の胸が画面のどこか（描かないなら null）
var embers := {}
var embers_at := Callable()
## 光の粒 [ワールド, 高さpx, 速さ(ワールド), 上がる速さ, 経った秒, 寿命, 色, 向かう先(ActorSprite か null)]
var _grains: Array = []

func emote(who: ActorSprite, kind: String, seconds: float) -> void:
	for e in _emotes.duplicate():
		if e[0] == who:
			_emotes.erase(e)
	_emotes.append([who, kind, 0.0, seconds, 0.0])

func has_emote(who: ActorSprite) -> bool:
	return _emotes.any(func(e): return e[0] == who)

## 印を頼まれたが、カメラがよけるのを待っていて、まだ出していないか。
func emote_held(who: ActorSprite) -> bool:
	return _emotes.any(func(e): return e[0] == who and e[2] == 0.0)

func clear() -> void:
	_emotes.clear()
	_grains.clear()
	embers.clear()

## 胸の小さな灯りを、強さ k にする（0 で消える）。
func ember(id: String, who: ActorSprite, k: float, now := false) -> void:
	var from: float = embers[id][1] if embers.has(id) else 0.0
	embers[id] = [who, k if now else from, k]

## 粒を出す。spread は広がる速さ、rise は上がる速さ、to があればそこへ集まる。
func grains(at: Vector2, h: float, n: int, color: Color, spread: float, rise: float, life: float, to: ActorSprite = null) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * spread * randf_range(0.3, 1.0)
		_grains.append([at + v * 0.1, h + randf_range(0.0, 14.0), v, rise * randf_range(0.5, 1.2), 0.0, life * randf_range(0.7, 1.15), color.lerp(Color.WHITE, randf() * 0.35), to])

func step(delta: float) -> void:
	_t += delta
	bars = move_toward(bars, bars_want, delta * 3.0)
	for e in _emotes.duplicate():
		if e[2] == 0.0 and is_instance_valid(e[0]):
			if e[4] < EMOTE_WAIT and emote_cut.is_valid() and emote_cut.call(e[0]):
				e[4] += delta
				continue
			Sfx.play("emote_" + ("up" if e[1] in ["!", "note", "heart", "light"] else "down"), null, -8.0)
		e[2] += delta
		if e[2] > e[3] or not is_instance_valid(e[0]):
			_emotes.erase(e)
	for id in embers.keys():
		var m: Array = embers[id]
		if not is_instance_valid(m[0]) or (m[1] <= 0.0 and m[2] <= 0.0):
			embers.erase(id)
			continue
		m[1] = move_toward(m[1], m[2], delta * 1.6)
	for g in _grains.duplicate():
		g[4] += delta
		if g[4] >= g[5]:
			_grains.erase(g)
			continue
		g[0] += g[2] * delta
		g[1] += g[3] * delta
		if g[7] != null and is_instance_valid(g[7]):
			var k := pow(clampf(g[4] / g[5], 0.0, 1.0), 2.0)
			var a: SceneActor = g[7].actor
			g[0] = (g[0] as Vector2).lerp(a.pos, k * 0.35)
			g[1] = lerpf(g[1], a.height * StackSprite.LEVEL_PX + 9.0, k * 0.35)
		else:
			g[2] *= 1.0 - minf(1.0, delta * 1.5)
	queue_redraw()

func _draw() -> void:
	if embers_at.is_valid():
		for id in embers:
			var m: Array = embers[id]
			var at = embers_at.call(id, m[0]) if is_instance_valid(m[0]) else null
			if at != null:
				HeartLights.draw_one(self, at, m[1] * (m[0] as ActorSprite).actor.alpha, _t + (m[0] as ActorSprite).actor.pos.x * 0.13, camera.zoom if camera != null else 1.0)
	if camera != null:
		for g in _grains:
			var p := camera.to_view(camera.world_to_screen(g[0], g[1]))
			var k: float = g[4] / g[5]
			var s := W * (3.0 if k < 0.35 else (2.0 if k < 0.75 else 1.0))
			draw_rect(Rect2((p / W).round() * W - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(g[6], 1.0 - k * k))
	if goal != null and camera != null:
		var g := camera.to_view(camera.world_to_screen(goal[0], goal[1] + 27.0))
		g.y -= 2.0 + 2.0 * sin(_t * 5.0)
		g = (g / W).round() * W
		for i in 5:  # 下を向いた金色の三角
			draw_rect(Rect2(g + Vector2(-5.5 + i, i - 1.0), Vector2(11.0 - i * 2.0, 2.5)), Color("2a2230"))
		for i in 5:
			draw_rect(Rect2(g + Vector2(-4.5 + i, i - 0.5), Vector2(9.0 - i * 2.0, 1.0)), Color("ffd860"))
	for e in _emotes:
		if e[2] > 0.0 and is_instance_valid(e[0]) and e[0].visible:
			_draw_emote(camera.to_view(e[0].head() - Vector2(0, head_up)), e[1], e[2])
	if bars > 0.0:
		draw_rect(Rect2(0, 0, 320, BAR * bars), Color.BLACK)
		draw_rect(Rect2(0, 180.0 - BAR * bars, 320, BAR * bars), Color.BLACK)

## 吹き出しと印。出るときに少しはねる。
func _draw_emote(head: Vector2, kind: String, t: float) -> void:
	var pop := 3.0 * sin(PI * minf(1.0, t / 0.22))
	var o := ((head + Vector2(-6.5, -15.0 - pop)) / W).round() * W
	var ink := Color("2a2230")
	draw_rect(Rect2(o + Vector2(1, 0), Vector2(11, 12)), ink)
	draw_rect(Rect2(o + Vector2(0, 1), Vector2(13, 10)), ink)
	draw_rect(Rect2(o + Vector2(1, 1), Vector2(11, 10)), Color("fffaf0"))
	draw_rect(Rect2(o + Vector2(5, 12), Vector2(3, 1)), ink)
	draw_rect(Rect2(o + Vector2(5.5, 11), Vector2(2, 1.5)), Color("fffaf0"))
	draw_rect(Rect2(o + Vector2(6, 13), Vector2(1, 1)), ink)
	var c: Color = GLYPH_COLORS.get(kind, ink)
	if kind == "dots":
		for i in 3:
			if t > 0.18 * i:
				draw_rect(Rect2(o + Vector2(2.5 + i * 3.0, 5.5), Vector2(2, 2)), c)
		return
	var rows: Array = GLYPHS.get(kind, GLYPHS["!"])
	var w := 0
	for r: String in rows:
		w = maxi(w, r.rstrip(".").length())
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				draw_rect(Rect2(o + Vector2(6.5 - w * 0.5 + x, 2.5 + y), Vector2.ONE), c)
