# 向きごとのドット絵を作る道具（2026-12-29）

主人公・人・敵・ぬし・木・岩・火の絵（`art/sprites/`）は、ここの形から焼いて作る。**`art/sprites/` は生成物なので、直すときはここを直して焼き直す。**
設計とユーザーの決定は `docs/superpowers/specs/2026-12-29-dot-models.md`。はじめはモックの道具だったので、置き場所の名前が dot_mock のまま。

- 考え方：輪切りを回すのをやめて、16の向きを1枚ずつのドット絵にする。地面・崖・家・宝箱などの物は輪切りのまま。
- `sdf.cpp` が形（玉・棒・箱・すそ）を向きごとに描き、`dotkit.py` が1点ごとに色を多数決で決めて、材料ごとに6段の色・重なりの線・ふちを付ける。1点は、いつも本当の画面の1px。

| ファイル | 中身 |
|---|---|
| `body.py`・`parts.py` | 骨組みと、髪・すそ・えり巻きなどの部品 |
| `hero.py`・`hero_clips.py`・`anim.py` | 主人公の形（b「青い帽子と赤いえり巻き」）と動き |
| `people.py`・`folk.py`・`scene_clips.py` | 町の人6人（ユーザーが「完璧」と言った。見た目を変えない）・そのほかの人・場面の姿 |
| `foes.py`・`foes2.py`・`foes3.py`・`bosses.py`・`extra.py` | 敵・ぬし・小鬼や かぶとなど |
| `nature.py` | 木・茂み・岩・枯れ木・炎 |
| `clips.py`・`game_clips.py` | 敵とぬしの動き（コマ・時間・当たる瞬間） |
| `grain.py`・`skins.py` | 点の模様。**闇の王とクロノだけに使う**（ユーザーの決定） |
| `game_cast.py` | ゲームに出す名前の一覧（名前 → 形・動き・大きさ） |
| `export.py` | 焼いて `art/sprites/<名前>.png` と `.json` に書く。`look.py` は、ゲームに入れる前に見る |

```sh
g++ -O3 -march=native -ffast-math -shared -fPIC -o /tmp/sdf.so tools/dot_mock/sdf.cpp   # はじめに1回
cd tools/dot_mock
JOBS=4 python3 export.py mt_kid            # その名前だけ（人は5秒、ぬしは1〜3分。名前を書かないと全部で40分ほど）
JOBS=4 python3 export.py --fresh goblin    # 前に焼いたコマ（/tmp/bake）を捨てて焼き直す。形を直したあとはこれ
python3 look.py goblin attack 0,4,8 3      # 絵を /tmp/look_goblin_attack.png に並べて見る（向き 0 手前・4 右・8 うしろ・12 左）
cd ../..; godot --headless --import        # 焼いたあとに必ず
```

- 「はみ出し」と出たら、絵が切れている。`game_cast.py` の w・h・cy を広げる。
- ゲームの中での動きは `tools/strip.gd`（主人公・敵・ぬしを、こま送りで1枚に並べる）、場面は `tools/scene_shots.gd`（せりふごとに写して並べる）で見る。
- 人の色や髪を変えたら、平らな絵の人（`tools/flat_art/people.py`）も同じ色に直す。大きい物の平らな絵は `tools/flat_art/dump.gd` と `gen.py` で作り直す。
