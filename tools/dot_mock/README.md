# 向きごとのドット絵のモック（2026-12-28）

ユーザーの感想「モデルとモーションがどうも納得いかない・主人公は勇者みたいな見た目にはしない・モブの髪の毛が微妙・もっとドットの良さを生かしたモデルにしたい・モックだけくれ」に答えて作った見本。
**ゲーム本体では使っていない。** 案が決まるまでは【提案】で、ここの絵をゲームに入れるときは、あらためて設計を書く。

- 考え方：人・敵・木は、輪切りを回すのをやめて、16の向きを1枚ずつのドット絵にする。地面・崖・家は輪切りのまま。
- 絵の作り方：`sdf.cpp` が形（玉・棒・箱・すそ）を向きごとに描き、`dotkit.py` が1点ごとに色を多数決で決めて、材料ごとに6段の色・重なりの線・ふちを付ける。
- 主人公は `hero.py` の b「青い帽子と赤いえり巻き」（2026-12-29 04:30 にユーザーが決めた。a と c は選ばれなかった案）。動きは `anim.py` に12（立つ・歩く・剣・弓・杖・鉄球・薬・よける・しゃがむ・飛び降り・やられ・倒れる）。
- 町の人は `people.py`、敵19種は `foes.py`・`foes2.py`（人の形）・`foes3.py`（けもの・虫・お化け）、ぬし12体は `bosses.py`（闇の王だけ `foes.py`）、木・岩・たき火は `nature.py`。だれが どの動きを もつかは `clips.py`。
- 「残りもモックで見てから」（2026-12-29 04:32 のユーザーの決定）：ゲーム本体に入れるのは、ユーザーが全部を見て、よいと言ってから。
- 敵の大きさは `clips.py` の `BIG`。描く細かさ（1点＝本当の画面の1px）は変えずに、形だけ大きくする。

```sh
g++ -O3 -march=native -ffast-math -shared -fPIC -o /tmp/sdf.so tools/dot_mock/sdf.cpp
xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/dot_mock/capture.gd -- --out=/tmp/mock/bg          # 本物の画面を32の向きで写す
xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/dot_mock/capture.gd -- --out=/tmp/mock/bg --old    # 今の模型を立たせたもの
cd tools/dot_mock && python3 atlas.py /tmp/mock/a                     # 絵を作る（全部で40分ほど。名前を書くとその人だけ。ふちで切れると「はみ出し」と出る）
python3 build_page.py /tmp/mock/bg /tmp/mock/a /tmp/mock/page --bg    # 動かせるページ（page.html・mock.js）にまとめる。/tmp/mock/a は , で区切って いくつでも（後ろが勝つ）
```
