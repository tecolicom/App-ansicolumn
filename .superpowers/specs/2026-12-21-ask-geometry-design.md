# --ask-geometry: ansicolumn に枠とペインの寸法を問い合わせる

## なぜ

mdee は 1 ペインあたりの枠の幅を 3 桁と決め打ちして fold 幅を計算して
いる（`script/mdee` の `_border=3`）。これは box と heavy-box にしか
合わない。細い枠（frame:rbc、vbar）ではペインの右が空き、太い枠
（c-box、fat-box）では ansicolumn が行を折り直す。

寸法を知っているのは ansicolumn なので、ansicolumn に聞く。perl 以外の
コマンド（mdee は bash）からも使えるように、コマンドオプションにする。

## 決めたこと

- オプション名は `--ask-geometry`。入力を読まず、寸法を出力して終わる。
- 出力は `key=value` を空白で区切った 1 行（bash の `eval` や `read` で
  読める）。文字列は出さず、数だけを出す。
- 枠の寸法は `App::ansicolumn::Border` のメソッドが返し、オプションは
  それに ansicolumn のレイアウトの結果を足して出力する。

## 出力

    $ ansicolumn -DBP -w80 -C2 --bs=heavy-box --ask-geometry
    top=1 bottom=1 left=2 center=3 right=1 width=80 panes=2 span=37 height=...

- top, bottom: 上下の線の行数（0 か 1）
- left, center, right: 左右とペインの間の桁数
- width: 全体の幅
- panes, span: ペイン数と 1 ペインの幅。入力によって決まる場合
  （ペイン数を指定せず、`-S` もないとき）は出さない
- height: ページの高さ。決まっていない（`-P` も `--height` もない）
  ときは出さない
- 枠を付けないとき（`--border` 等なし）は、枠の値はすべて 0
- パートの指定（`frame:rbc` など）は反映された値が出る

## Border のメソッド

`$border->geometry` が `(top => 0|1, bottom => 0|1, left => N,
center => N, right => N)` を返す。幅は ansicolumn がペインの幅を
計算するとき（`border_width`）と同じく、0 行目の文字列の `length` で
数える。こうするとレイアウトに使われる値と必ず一致する。

## mdee 側（別のリリース）

mdee は nup 経由で `--ask-geometry` を呼び、`fold_width = span −
run-in` にする。nup が決めるデフォルトのスタイルや、ユーザーの nup の
設定も反映される。古い ansicolumn（オプションなし）では今までどおり
3 を使う。nup 経由の呼び方は mdee の作業のときに調べる。

## 順番

ansicolumn（このメモ）→ 必要なら nup → mdee。
