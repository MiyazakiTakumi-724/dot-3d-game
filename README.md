# 俺は勇者じゃない！

高低差と、自由に回せるカメラで戦う、見下ろしのアクションゲーム。地面は輪切りのドット絵を重ね（sprite stacking）、人と敵は16の向きから描いたドット絵で見せる。Godot 4.7 / GDScript。

## 動かし方

1. Godot 4.7 をインストールして、このフォルダの `project.godot` を開く。
2. F5 で実行。

操作はゲームの中の「設定 → 操作とキーの割り当て」で見られて、変えられる。はじめの割り当ては次のとおり。

| 操作 | キー |
|---|---|
| 移動 | WASD / 矢印 |
| 手に持つ物を使う | 左クリック |
| 手に持つ物を選ぶ（鉄球・剣・弓・杖・道具） | 1〜5 |
| カメラを回す | 右ドラッグ / Q・E |
| 話す・開ける・たき火から移る | F |
| 記憶の残り火 | G |
| 鉤縄 | R |
| 持ち物 / 地図 / 止める | Tab / M / Esc |

## テスト

```
./run_tests.sh                 # 全部（GUT 9.5.0 を addons/gut に同梱）
./run_tests.sh test_story.gd   # 1ファイル
```

Windows では `godot` の代わりに、Godot の実行ファイルで `--headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit` を動かす。

## 書き出し

エディタの「プロジェクト → エクスポート」で、エクスポートテンプレートを入れてから「Windows Desktop」を書き出す（`build/windows/` に出力）。

## 文書

仕様は `docs/design.md`、開発の決まりとファイルの構成は `CLAUDE.md`。
