extends GutTest
## 会話の文字が流れる音（2027-01-02）：人ごとに高さが違う。語りと看板は鳴らさない。

var box: DialogueBox

func before_each() -> void:
	Sfx.clear_history()
	box = DialogueBox.new()
	add_child_autofree(box)
	box.setup()
	box.set_process(false)

## 文字を1つずつ出す（鳴らす間の短さの決まりに かからないように、音の時計は毎回戻す）。
func _type(text_len: int) -> int:
	var n := 0
	for i in text_len:
		Sfx._last.clear()
		var before := Sfx.count("talk")
		box.reveal(1.0)
		n += Sfx.count("talk") - before
	return n

func test_everyone_has_their_own_voice() -> void:
	assert_eq(Voice.pitch(""), 0.0, "語りは鳴らさない")
	for name_ in ["看板", "道しるべ"]:
		assert_eq(Voice.pitch(name_), 0.0, name_)
	assert_eq(Voice.pitch("塔の目"), Voice.pitch("ブライト"), "名前が分かる前と後で、同じ声")
	assert_gt(Voice.pitch("ハナ"), Voice.pitch("ミナ"))
	assert_gt(Voice.pitch("ミナ"), Voice.pitch("主人公"))
	assert_gt(Voice.pitch("主人公"), Voice.pitch("町長のバルド"))
	assert_gt(Voice.pitch("町長のバルド"), Voice.pitch("闇の騎士"))
	assert_gt(Voice.pitch("闇の騎士"), Voice.pitch("塔の目"))

## 悪い夢と、まだ持ち主の分からないかけらの声から、闇の騎士だと分からないようにする（ユーザー 2027-01-02）。
func test_the_voice_does_not_give_the_dark_knight_away() -> void:
	for name_ in ["？？？", "記憶の声", "ノイズまじりの記憶", "古い記憶"]:
		assert_ne(Voice.pitch(name_), Voice.pitch("闇の騎士"), name_)
		assert_ne(Voice.pitch(name_), Voice.pitch("主人公"), name_)

func test_everyone_who_speaks_is_heard() -> void:
	for a in Story.PEOPLE:
		for p in Story.PEOPLE[a]:
			if p["name"] != "" and not Story.is_object(p["look"]):
				assert_gt(Voice.pitch(p["name"]), 0.0, p["name"])

func test_letters_make_a_sound_as_they_appear() -> void:
	var line := "あのパン、うちの味だよ。ほら、食べて。"
	box.show_line("ミナ", line)
	var n := _type(line.length())
	assert_between(n, 4, line.length() / 2)
	assert_eq(box.voice, Voice.pitch("ミナ"))

func test_narration_dots_and_skipping_are_silent() -> void:
	box.show_line("", "数日後、二人は広場で向かい合った。")
	assert_eq(_type(20), 0, "語り")
	box.show_line("ミナ", "…………。")
	assert_eq(_type(5), 0, "だまっている間")
	box.show_line("ミナ", "あのパン、うちの味だよ。")
	Sfx.clear_history()
	box.reveal_all()
	assert_eq(Sfx.count("talk"), 0, "とばしたら鳴らさない")

func test_town_talk_has_it_too() -> void:
	box.open("町長のバルド", ["おお、もう歩けるのか。"])
	assert_gt(_type(11), 1)
	box.open("看板", ["この先、草原。"])
	assert_eq(_type(8), 0)

## 聞こえる大きさ：前は小さすぎて聞こえなかった。画面の音（ui_open）と同じくらいにする。
func test_the_sound_is_loud_enough_to_hear() -> void:
	assert_gt(_power("talk", DialogueBox.TALK_DB), _power("ui_open", -6.0) * 0.7)

func _power(name_: String, db: float) -> float:
	var peak := 0.0
	for v in SfxSynth.render(name_):
		peak = maxf(peak, absf(v))
	return peak * db_to_linear(db)
