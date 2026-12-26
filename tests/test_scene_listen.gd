extends GutTest
## イベントシーンで、話していない人の向き（2026-12-26、ユーザーの指摘「しゃべっている人以外にも気を使って」）。

func _man(id: String, cell: Vector2, facing: Vector2, look := "smith") -> SceneActor:
	var a := SceneActor.new()
	a.id = id
	a.look = look
	a.pos = SceneActor.center(cell)
	a.facing = facing
	return a

func test_bystanders_turn_to_the_speaker():
	var a := _man("a", Vector2(5, 5), Vector2.DOWN)
	var b := _man("b", Vector2(8, 5), Vector2.DOWN)
	assert_eq(SceneListen.listen([a, b], a), ["b"])
	assert_almost_eq(b.facing, Vector2.LEFT, Vector2.ONE * 0.01)
	assert_almost_eq(a.facing, Vector2.DOWN, Vector2.ONE * 0.01, "話している人は、そのまま")

func test_some_people_do_not_turn():
	var a := _man("a", Vector2(5, 5), Vector2.DOWN)
	var far := _man("far", Vector2(20, 5), Vector2.DOWN)
	var down := _man("down", Vector2(6, 5), Vector2.DOWN)
	down.pose = "down"
	var still := _man("still", Vector2(7, 5), Vector2.DOWN)
	still.still = true
	var thing := _man("thing", Vector2(8, 5), Vector2.DOWN, "firewood")
	assert_eq(SceneListen.listen([a, far, down, still, thing], a), [])

## わざと向きを変えた人は、つぎの一言まで そのまま
func test_a_chosen_look_is_kept_once():
	var a := _man("a", Vector2(5, 5), Vector2.DOWN)
	var b := _man("b", Vector2(8, 5), Vector2.DOWN)
	b.held = true
	assert_eq(SceneListen.listen([a, b], a), [])
	assert_eq(SceneListen.listen([a, b], a), ["b"])

func test_watching_follows_someone_who_walks():
	var king := _man("king", Vector2(5, 12), Vector2.UP, "king")
	var b := _man("b", Vector2(5, 5), Vector2.UP)
	b.watching = king
	SceneListen.watch([king, b])
	assert_almost_eq(b.facing, Vector2.DOWN, Vector2.ONE * 0.01)
	king.pos = SceneActor.center(Vector2(12, 5))
	SceneListen.watch([king, b])
	assert_almost_eq(b.facing, Vector2.RIGHT, Vector2.ONE * 0.01)

## 塔の目の声が聞こえるのは、主人公だけ
func test_only_the_hero_hears_the_eye():
	var eye := _man("eye", Vector2(5, 1), Vector2.DOWN, "eye")
	var hero := _man("hero", Vector2(5, 5), Vector2.DOWN, "hero")
	var b := _man("b", Vector2(8, 5), Vector2.DOWN)
	assert_eq(SceneListen.listen([eye, hero, b], eye), ["hero"])
