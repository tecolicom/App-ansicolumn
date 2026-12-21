# --inset（枠と余白を分ける） Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ボーダースタイルは線だけを持ち、線と本文のあいだの余白は `--inset=L[,R]`（デフォルト左 1、右 0）で別に決める。

**Architecture:** `App::ansicolumn::Border` が、パートの選択と組み合わせを済ませた線だけのハッシュ（`__LINES__`）と余白（`__INSET__`）を持ち、余白をつけた文字列を `__CURRENT__` に作る。ansicolumn の幅の計算、ラベル、描画は `__CURRENT__` を今のまま使う。組み込みのスタイルの定義は、一度だけスクリプトで余白を取り除いて書き換える。

**Tech Stack:** Perl 5.14+（ansicolumn）、Minilla、bash（mdee）、Getopt::EX::Hashed（`has`）。

**Spec:** `.superpowers/specs/2026-12-21-border-inset-design.md`

## Global Constraints

- 余白は枠を付けたとき（`$obj->{BORDER}` があるとき）だけ。枠なしの列の並べ方は変えない。
- `--inset=N` は左右とも N、`--inset=L,R` は左 L、右 R。`--inset` なしは左 1、右 0。
- `--bs` と余白は独立。`none` でも余白は同じ。パートを詰めても消えるのは線だけ。
- 余白の桁は、上の行では上の線の文字（上の線がなければ空白）、中の行では空白、下の行では下の線の文字で埋める。
- 余白とみなす桁（定義の書き換え）: 中の行で空白で、上の行で空白か上の線の文字、下の行で空白か下の線の文字。left は末尾から、right は先頭から、center は両側から数える。全部が余白なら線は `''`。
- 枠の外側の空白（c-box2 の `" /* "` の先頭など）は線として残す。
- `--ask-geometry` と `Border->geometry`: left、center、right は線だけの桁数、余白は `inset=L,R`（枠なしは `inset=0,0`）。right の次、width の前に出す。span の意味は今と同じ。
- nup は自分で none を選ぶとき（`-A` で 1 ペイン、`--bs` なし）だけ `--inset=0` を ansicolumn に渡す。
- mdee は 1 ペインで `--bs none` を渡すとき、`--inset=0` も ansicolumn に渡す。
- commit は各リポジトリでローカルに。push はユーザーの了承を得てから。Changes と cpanfile は commit しない。POD を直したら `minil build` のあと `git checkout META.json`。
- commit メッセージの最後は `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。`Claude-Session:` 行は入れない。

## Review Focus

1. ページごとのリスト（`[[...],[...]]`）を持つスタイル（`add_style` や `STYLE+STYLE` の `_combine` が作る）にも余白がつくこと — Task 1 のテストで確かめる。
2. `--inset` を付けても枠がなければ出力は変わらないこと — Task 1。
3. ラベル（`--label`）が余白を含めた枠の上に今と同じ規則で載り、行の幅が変わらないこと — Task 1。
4. `box:tb+vbar:c` のすき間（`───│ ───`）がなくなること — Task 2。
5. 不正な `--inset`（`-1`、`a`、`1,2,3`）は `"$v: Invalid inset.\n"` で止まること — Task 1。

---

### Task 1: Border に余白を持たせ、`--inset` を足す（デフォルトはまだ 0,0）

組み込みの定義を書き換える前なので、このタスクではデフォルトを 0,0 にして、今の出力を変えない。

**Files:**
- Modify: `lib/App/ansicolumn/Border.pm`（`new`、`style`、`get`、`geometry`、新しい `inset` と `_inset`）
- Modify: `lib/App/ansicolumn.pm`（`has inset`、`--border` の設定、`ask_geometry_out`）
- Create: `t/20_border_inset.t`
- Modify: `t/18_ask_geometry.t`、`t/19_border_combine.t`（`inset=0,0` を足すだけ）

**Interfaces:**
- Produces:
  - `$border->inset($l, $r)` → `$obj`（`__CURRENT__` を作り直す）。引数なしなら `($l, $r)` を返す。
  - `$border->style($s)` は線だけのハッシュを `__LINES__` に入れてから `_inset` を呼ぶ。
  - `$border->geometry` → `(top, bottom, left, center, right, inset => "L,R")`。left、center、right は `__LINES__` の行 0 の `length`。
  - ansicolumn の `has inset => ' =s '`（デフォルトなし）。

- [ ] **Step 1: 失敗するテストを書く** — `t/20_border_inset.t`。線だけのテスト用スタイルを `add_style` で足し、組み込みの定義に頼らない。

```perl
use App::ansicolumn::Border;
App::ansicolumn::Border->add_style(
    t_lines => { top => '-', left => '|', center => '|', right => '|', bottom => '-' },
    t_pages => { top => '-', center => [ [ 'a' ], [ 'b' ] ], bottom => '-' },
);
my $b = App::ansicolumn::Border->new('t_lines');
is_deeply [ $b->inset ], [ 0, 0 ], 'inset is 0,0 by default (until the styles lose the margin)';
$b->inset(1, 1);
is $b->get('left', 1),   '| ',   'left: line + left margin';
is $b->get('center', 1), ' | ',  'center: right margin + line + left margin';
is $b->get('right', 1),  ' |',   'right: right margin + line';
is $b->get('left', 0),   '|-',   'margin on the top row is the top line';
is $b->get('center', 2), '-|-',  'margin on the bottom row is the bottom line';
$b->inset(2, 0);
is $b->get('center', 1), '|  ',  'inset 2,0';
is_deeply { $b->geometry },
    { top => 1, bottom => 1, left => 1, center => 1, right => 1, inset => '2,0' },
    'geometry: the lines and the inset apart';
$b->style('t_lines:tb');        # the edges closed: the margin stays
is $b->get('left', 1), '  ', 'a closed edge keeps the margin';
$b = App::ansicolumn::Border->new('t_pages')->inset(1, 0);
is $b->get('center', 1, 0), 'a ', 'a list for each page: page 1';
is $b->get('center', 1, 1), 'b ', 'a list for each page: page 2';
```

コマンドのテスト（同じファイル、`t/ac.pm` と `$ENV{HOME}='t/home'` は t/18 と同じ）:

```perl
sub ask { ac->new(@_, '--ask-geometry')->exec('') }
like ask(qw(-DB -w80 -C2 --bs=box --inset=2)), qr/ inset=2,2 /, '--inset=N is N,N';
like ask(qw(-DB -w80 -C2 --bs=box --inset=2,0)), qr/ inset=2,0 /, '--inset=L,R';
like ask(qw(-D -w80 -C2 --inset=2)), qr/ inset=0,0 width=80 panes=2 span=40$/, 'no border: no inset';
for my $bad (qw(-1 a 1,2,3)) {
    my $r = ac->new(qw(-B --inset), $bad)->exec('x');   # status and stderr as t/17 checks them
    # expect: fails, stderr "$bad: Invalid inset."
}
# no border: --inset changes nothing
is ac->new(qw(-C2 -w40 --inset=3))->exec($in), ac->new(qw(-C2 -w40))->exec($in), '--inset without border';
# a label on the border with an inset: the line keeps its width
my $l = ac->new(qw(-C2 -w40 -P5 --bs=box --inset=2), '--label=NW= %n ')->exec($in);
is length((split /\n/, $l)[0]), 40, 'label with inset: width kept';
```

`$in` は `join '', map "$_\n", 1..8`。失敗のときの書き方は t/17 の `heavy-box:x fails` と同じにする。

- [ ] **Step 2: 失敗を確かめる**

Run: `prove -l t/20_border_inset.t`
Expected: FAIL（`Can't locate object method "inset"` と、`Unknown option: inset`）

- [ ] **Step 3: Border を作る**

- `new` で `__INSET__ => [0, 0]` を入れてから `style`。
- `style`: 今 `__CURRENT__` に入れているハッシュを `__LINES__` に入れ（`top bottom left center right` のうち無いキーは `$obj->{space}` から補う）、`$obj->_inset` を呼ぶ。
- `_inset`: `__LINES__` から `__CURRENT__` を作る。行の扱いは `_parts` の `$rows` と同じ（`position % @list`、ページごとのリストはページごとに）。各行 `i`（0,1,2）の埋め字は、0 なら top（空なら空白）、1 なら空白、2 なら bottom（空なら空白）。left = 線 . 埋め字 x L、center = 埋め字 x R . 線 . 埋め字 x L、right = 埋め字 x R . 線。top と bottom はそのまま。
- `inset`: 引数があれば `__INSET__` を変えて `_inset`、`$obj` を返す。
- `get` の `__DEFAULT__` への逃げ道は残す（`__CURRENT__` は全部のキーを持つので通らない）。
- `geometry` は left、center、right を `__LINES__` の行 0 の `length` で数え、`inset => join(',', @inset)` を足す。

- [ ] **Step 4: ansicolumn を作る**

- `has inset => ' =s ' ;` を `border_style` の次に。
- `## --border` の設定で、`--inset` があれば `^(\d+)(?:,(\d+))?\z` で読み（1 つなら左右同じ）、合わなければ `die "$v: Invalid inset.\n"`。Border を作ったあと `->inset($l, $r)`。
- `ask_geometry_out`: `inset` を right の次に出す。枠がなければ `inset=0,0`。

- [ ] **Step 5: テストを通す**

Run: `prove -l t/20_border_inset.t`
Expected: PASS

- [ ] **Step 6: t/18 と t/19 の期待値に `inset=0,0` を足し、全体を通す**

`--ask-geometry` の期待値の `right=N` のあとに ` inset=0,0` を足す。`Border->geometry` の `is_deeply` には `inset => '0,0'` を足す。ほかの値は変えない。

Run: `prove -l t`
Expected: `Result: PASS`

- [ ] **Step 7: Commit**

```bash
git add lib/App/ansicolumn/Border.pm lib/App/ansicolumn.pm t/18_ask_geometry.t t/19_border_combine.t t/20_border_inset.t
git commit -F - <<'EOF'
Keep the margin of the border apart, and give it by --inset

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 2: 組み込みのスタイルから余白を取り除き、デフォルトを 1,0 にする

**Files:**
- Modify: `lib/App/ansicolumn/Border.pm`（`%template` の文字列、`__INSET__` のデフォルト、POD の DESCRIPTION）
- Modify: `lib/App/ansicolumn/default.pm`（star、square）
- Modify: `script/ansicolumn`（`--inset` の項目と SYNOPSIS、`--border-style` の説明、myheart の例）
- Modify: テストの期待値（下の Step 4）
- Scratch: `/private/tmp/claude-502/s/536219847290/scratchpad/strip-margin.pl`（commit しない）

**Interfaces:**
- Consumes: Task 1 の `inset`、`geometry`、`__LINES__`。
- Produces: 線だけの組み込みスタイル。`new` のデフォルトの余白は `[1, 0]`。

- [ ] **Step 1: 失敗するテストを書く** — `t/20_border_inset.t` に足す。

```perl
my $d = App::ansicolumn::Border->new('box');
is_deeply [ $d->inset ], [ 1, 0 ], 'inset is 1,0 by default';
is_deeply { $d->geometry }, { top=>1, bottom=>1, left=>1, center=>2, right=>1, inset=>'1,0' }, 'box holds the lines only';
is $d->get('center', 1), '││ ', 'box looks as before';
for my $s (App::ansicolumn::Border->new->styles) {      # no built-in style keeps a margin
    my $g = { App::ansicolumn::Border->new($s)->inset(0, 0)->geometry };
    # left: the middle row does not end with a space unless the column is a line (see Global Constraints)
}
```

最後のループは、`strip-margin.pl` と同じ規則で「余白とみなす桁がもう残っていない」ことを確かめる（規則の関数はテストの中に書く）。ほかに:

- `vbar`: `get('center', 1)` が `'│ '` のまま、`get('left', 1)` が `' '`（左に 1 桁あく）。
- `fat-frame`: `get('right', 1)` が `'█'`（右の余白がなくなる）。
- `right-bracket`: right の 3 行が `'┐'`、`'│'`、`'┘'`。
- t/19: `box:tb+vbar:c` の 1 行目は `qr/^─+│─+$/`（すき間なし）、2 行目は `qr/^ 1 +│ 5/`。

- [ ] **Step 2: 失敗を確かめる**

Run: `prove -l t/20_border_inset.t t/19_border_combine.t`
Expected: FAIL（box の geometry が left=2、デフォルトが 0,0 など）

- [ ] **Step 3: 定義を書き換えるスクリプトを書いて走らせる**

`strip-margin.pl` は Border.pm の `%template = ( ... );` の範囲だけを書き換える。

1. 書き換える前の Border.pm を読み込み、`%template`（heavy の派生と別名は除く。ソースに書いてある名前だけ）の各スタイルとパートについて、Global Constraints の規則で、先頭から取る桁数と末尾から取る桁数を決める。行は `position % @list` で 3 行にして判定する。right-bracket と heavy-right-bracket の right の下の行は、先に `" ┘"` に直してから判定する。
2. ソースのスタイルのブロックの中で、パートの値（文字列か `[ ... ]`）の文字列リテラルを順に置き換える。コメント（`#` から行末）の中の文字列は飛ばす。
3. 書き換えたあとの Border.pm を読み込み直し、どのスタイルにも余白とみなす桁が残っていないことと、各パートの文字列が手順 1 で計算したものと同じことを確かめる。
4. `# "\x{2577} "` のような、文字コードを書いたコメントは、リテラルから空白を取ったところだけ手で直す。

`__INSET__` のデフォルトを `[1, 0]` にする。default.pm の star と square を `[ "★", "☆" ]` と `[ "■", "□" ]` にする。

- [ ] **Step 4: 差分を目で確かめ、テストの期待値を直す**

Run: `git diff --stat lib/App/ansicolumn/Border.pm; git diff lib/App/ansicolumn/Border.pm | grep '^[-+]' | head -200`
Expected: 文字列から空白（と、上下の線の文字の 1 桁）が取れただけ。線の文字が消えたり増えたりしていない。

`prove -l t` で失敗するテストを 1 つずつ見て、次のように直す。

- 枠そのものを調べていないテスト（`--border=none` を使う t/01、t/06 など）: オプションに `--inset=0` を足して、今の期待値を残す。
- 枠を調べるテスト（t/17、t/18、t/19、t/08_label、t/03 の parallel-baseline など）: 新しい出力を見て、違いが余白の規則で説明できることを確かめてから、期待値を新しい値にする。t/18 の期待値は次のとおり。
  - heavy-box: `top=1 bottom=1 left=1 center=2 right=1 inset=1,0 width=80 panes=2 span=37 height=20`
  - frame:rbc: `top=0 bottom=1 left=0 center=1 right=1 inset=1,0 width=80 panes=2 span=38`
  - 枠なし: `... right=0 inset=0,0 width=80 panes=2 span=40`
  - -S20 box: `top=1 bottom=1 left=1 center=2 right=1 inset=1,0 width=80 panes=3 span=17`
  - c-box: `top=1 bottom=1 left=2 center=5 right=2 inset=1,0 width=80 panes=2 span=34`
  - `Border->geometry` の frame:rbc: `{ top=>0, bottom=>1, left=>0, center=>1, right=>1, inset=>'1,0' }`

説明できない違いが出たら、規則か実装の誤りとして調べる（期待値を合わせない）。

- [ ] **Step 5: POD を直す**

- `script/ansicolumn`:
  - `--inset`=I<L>[,I<R>] の項目を `--border-style` の近くに。内容は「枠の線と本文のあいだの余白。数が 1 つなら左右とも同じ。デフォルトは 1,0。枠を付けたときだけ使う。スタイルとは独立で、none でもパートを詰めても余白は残る。余白の桁は上下の線の行では線の文字で埋まる」。
  - SYNOPSIS に `--inset=#[,#]` と短い説明。
  - `--border-style` の説明に「スタイルは線だけを持ち、余白は `--inset` で決まる」を足す。
  - myheart の例の文字列から末尾の空白を取る。
- `Border.pm` の DESCRIPTION に「文字列は線だけを持つ。線と本文のあいだの余白は C<inset> でつく」を足す。

Run: `podchecker script/ansicolumn; minil build >/dev/null 2>&1; git checkout META.json`
Expected: `pod syntax OK.`

- [ ] **Step 6: 全体を通す**

Run: `prove -l t`
Expected: `Result: PASS`

- [ ] **Step 7: Commit してインストールする**

```bash
git add -u && git commit -F - <<'EOF'
Take the margin out of the border styles, and leave a column on the left by default

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
cpanm -n -q .
```

---

### Task 3: nup

**Files:**
- Modify: `~/Git/tecolicom/App-nup/lib/App/optex/up.pm`（none を選ぶところ、`--geometry` のキー、POD）
- Modify: `~/Git/tecolicom/App-nup/script/nup`（`--geometry` の例）
- Modify: `~/Git/tecolicom/App-nup/t/03_up_run.t`

**Interfaces:**
- Consumes: ansicolumn の `--inset` と、`--ask-geometry` の `inset=L,R`。
- Produces: `nup --geometry` の答えに `inset=L,R`（right の次）。mdee の Task 4 が読む。

- [ ] **Step 1: 失敗するテストを書く** — t/03_up_run.t の 'geometry of the panes' の期待値を直す。

```perl
qr/^device=tty width=80 lines=\d+ panes=2 top=1 bottom=1 left=1 center=2 right=1 inset=1,0 span=37(?: height=\d+)?$/  # heavy-box
qr/ panes=2 top=0 bottom=1 left=0 center=1 right=1 inset=1,0 span=38(?: |$)/   # --bs=frame:rbc
qr/ panes=1 top=0 bottom=0 left=0 center=0 right=0 inset=0,0 span=80(?: |$)/   # -A, one column: nup passes --inset=0
qr/ panes=2 top=1 bottom=1 left=1 center=2 right=1 inset=1,0 span=37(?: |$)/   # --lateral
```

足すもの: `-A` で 1 ペインに `--bs=none` を明示したときは `inset=1,0`（nup が選んだのではないので余白は残る）。

- [ ] **Step 2: 失敗を確かめる**

Run: `prove -l t/03_up_run.t`
Expected: FAIL（`inset` がない、-A の span が 79）

- [ ] **Step 3: 作る**

- `$border_style` を決めるところで、`--bs` がなく none を選んだかどうかを変数に持ち、そのときは `@ac_opts` に `--inset=0` を足す。
- `--geometry` で出すキーを `qw(top bottom left center right inset span height)` にする。
- POD（up.pm と script/nup）の `--geometry` の例を `left=1 center=2 right=1 inset=1,0` にし、`inset` の説明（線と本文のあいだの左と右の余白）を足す。

- [ ] **Step 4: 通す**

Run: `prove -l t/03_up_run.t`、続けて `prove -l t`
Expected: `Result: PASS`。`--bs=none` を使うほかのテストが余白で失敗したら、そのテストの目的が枠でなければ ansicolumn への `--inset=0` を足して今の期待値を残す。

- [ ] **Step 5: Commit してインストールする**

```bash
minil build >/dev/null 2>&1; git checkout META.json
git add -u && git commit -F - <<'EOF'
Use the whole width with no border, and tell the inset by --geometry

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
cpanm -n -q .
```

---

### Task 4: mdee

**Files:**
- Modify: `~/Git/tecolicom/App-mdee/script/mdee`（`run_column`、`pane_span`）
- Modify: `~/Git/tecolicom/App-mdee/t/29_border_geometry.t`

**Interfaces:**
- Consumes: Task 3 の `_geom[inset]`（`"L,R"`）。

- [ ] **Step 1: 失敗するテストを書く** — t/29 に足す。

- 1 ペインで枠なし（`-C1`）: fold の幅が今と同じ 76（`--inset=0` が渡るので）。
- `pane_span` の式（span がない答え）: `_geom` に `left=1 center=2 right=1 inset=1,0` があり span がないとき、`-w 80 -C2` で 37。`inset` がないとき（`left=2 center=3 right=1`）も 37。式のテストは `pane_span` を直接呼べないので、nup の代わりに答えを返す偽の nup を PATH の先頭に置いて確かめる（t/29 の偽 herdr と同じやり方）。
- 期待値が変わるもの（c-box、`-C1 --bs=frame:rbc`）は、Task 2 の span の変化（c-box は 33 → 34、frame:rbc の左の余白 0 → 1）から計算した値にする。

- [ ] **Step 2: 失敗を確かめる**

Run: `prove -l t/29_border_geometry.t`
Expected: FAIL（-C1 が 75 になる、など）

- [ ] **Step 3: 作る**

- `run_column`: `_no_border` のときは `--column-opts` の後ろに `--inset=0` も入れる。
- `pane_span` の式: `_geom[inset]` を `il,ir` に分け（なければ 0,0）、`L=left+il`、`C=center+il+ir`、`R=right+ir` にして今の式に入れる。コメントも直す。

- [ ] **Step 4: 通す**

Run: `prove -l t`
Expected: 前からある 2 件（`-T a4 --no-image` と `-T tty`）のほかに失敗がない。

- [ ] **Step 5: Commit してインストールする**

```bash
git add -u && git commit -F - <<'EOF'
Keep the whole width for a single pane, and count the inset nup tells

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
cpanm -n -q .
```

---

## 最後に

- 3 つのリポジトリで `prove -l t` を走らせ、結果を報告する。
- 表示の確認: `box`、`vbar`、`fat-frame`、`box:tb+vbar:c`、`--inset=1`、`--inset=0` を `-C2 -w40 -P5` で出して見せる。
- push とリリース（ansicolumn → nup → mdee）は、ユーザーの了承を得てから。
