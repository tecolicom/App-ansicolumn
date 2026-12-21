# Border Parts: Choosing Which Sides of a Border Style Are Drawn, Design

Date: 2026-12-21

Status: short design, approved; revised to t b l r c (see the end).

## Intent

Inside a terminal multiplexer that draws its own pane frames (herdr),
nup's `heavy-box` frames make a second frame inside the first, and the
screen looks cluttered.  Rather than adding a style for every shape
(right line only, right line and bottom, ...), the user wants to take
an existing style and say which of its sides are drawn.

## Goals

- `--border-style=STYLE:PARTS` draws only the sides named in PARTS.
- PARTS are letters, in two sets which may be mixed:
  - `t` `b` `l` `r`: top, bottom, left, right
  - `n` `s` `w` `e`: north, south, west, east (`n`=`t`, `s`=`b`,
    `w`=`l`, `e`=`r`)
- Examples: `box:rb` = `box:se` (right side and bottom line),
  `heavy-box:r` (right side only), `box:tbr`.
- nup passes `--bs` to ansicolumn as it is, so `nup --bs=box:rb` and
  `NUP_OPTS=--bs=box:rb` work without a change to nup.

## Non-goals

- Correct junction characters.  With the left side removed, box gives
  `┐─` and `┘─` where `┬`/`┴` would join better; the user accepts
  this ("まずは ┐─ になっても構わない").
- A shorter width: the width of the style is kept; a removed side
  becomes blank (or the horizontal line), not narrower.

## Approaches

- A. New named styles (`post`, `rack`, `shelf`).  One name per shape;
  tried first, set aside by the user for B.
- **B. Parts on an existing style (chosen).**  Mechanical rules on the
  strings of the style, so every style with left/right edges gets the
  variants.
- C. Computing the junctions from the line directions of box-drawing
  characters.  Right junctions, but works only for box-drawing styles
  and is more code; the user said this is overthinking it for now.

## Rules (verified on `box` by a throwaway script)

A style has `top`, `bottom` (fill strings) and `left`, `center`,
`right`, each with a string for the top row, middle rows and bottom
row.  For box, `center` is `right` followed by `left`
(`┐` + `┌─` = `┐┌─`).

- No left: the left edge (`left`, and the left part of `center`) is
  replaced, on the top and bottom rows by the fill of `top`/`bottom`
  repeated to its width, on middle rows by spaces.
- No right: the same for the right edge (`right`, and the right part
  of `center`).
- No top: `top` becomes empty, and the top row of `left`, `center`,
  `right` takes the middle row's string (the first line of text is
  otherwise drawn with the corner characters).
- No bottom: the same for `bottom` and the bottom row.
- Labels (page numbers, `--label S=...`) go on the bottom line as
  before; without a bottom line they are not shown.

Result for `box:rb`:

```
  1                │  6                │
  2                │  7                │
──────── 1/3 ──────┘──────── 2/3 ──────┘
```

## Errors

- A letter other than `tblrnswe` after `:`: error, as an unknown
  style is now (`box:x: Unknown border part.`).
- `STYLE:` with no letters: all sides removed (same as no border lines,
  width kept).  (Builder's call.)

## Left to the builder

- How `center` is split into its right and left parts for styles where
  it is not `right` . `left` (e.g. `frame`, whose panes share one
  line): when all four parts are given, the style is used unchanged;
  otherwise the split may rebuild `center` as right part + left part.
- Where the parsing goes (`Border->style`, or `ansicolumn.pm` before
  it), caching, tests (box with each single part removed, `:r`, `:rb`,
  nswe = tblr, an unknown letter, heavy-box).
- POD of `--border-style` in `script/ansicolumn`, and nup's POD of
  `--bs` mentioning `STYLE:PARTS`.
- `minil.toml`: `[FileGatherer] exclude_match = ['^\.superpowers/']`.

## Revision (2026-12-21): t b l r c

The user simplified the parts to five letters, each naming one string
of the style, after seeing that `center` is the string between every
two panes (also in `-L` mode):

- `t` `b`: the `top` and `bottom` lines, as before.
- `l` `r`: the `left` and `right` strings, that is the outer edges at
  the left and right end; `c`: the `center` string between the panes.
  `nswe` stay as `tblr`; `c` has no compass letter.
- A removed `left`, `right` or `center` becomes the top or bottom line
  on those rows and spaces on the middle rows (width kept).  `center`
  is no longer split into a right and a left part.
- All five letters: the style unchanged.

The shape of the right line on every pane comes from a style with one
line between the panes, `frame`: `frame:rc`, `frame:rbc` (with the
page numbers, joined as `┴` and `┘`), `frame:tbrc`.  `box:rc` gives
`││` between the panes, as box has two lines there.

This replaces "Rules" and the `box:rb` examples above.

## Revision (2026-12-21): `::` and `-`

- `STYLE::PARTS` closes up the removed `left`, `right` and `center`:
  they become empty, and the panes get the columns (the user: removing
  is also for a larger area).  `STYLE:PARTS` keeps the width, as
  before.
- `-` at the start of PARTS names the parts to remove instead:
  `heavy-box:-c` is `heavy-box:tblr`, `frame::-l` is `frame::tbrc`.
  The style name ends at the first `:`, so a `-` there does not meet
  the `-` of the names.

## Revision (2026-12-21): `STYLE:DRAW:BLANK`

Replaces the `::` revision above.  The user wanted `:c` to mean the
same as `:c:`, so the letters after the first colon always name the
parts to draw:

- `STYLE:DRAW:BLANK`: the parts in DRAW are drawn, the parts in BLANK
  are left blank, and the others are closed up.  Without the second
  colon, BLANK is empty: `frame:rbc` = `frame:rbc:`.
- Closed up: `top`/`bottom` not drawn; `left`/`right`/`center` empty,
  and the panes get their columns.
- Blank: `top`/`bottom` a line of spaces (labels are shown on it, and
  the lines drawn go through it); `left`/`right`/`center` keep their
  width (the top or bottom line on those rows if drawn, spaces
  between).
- `-` at the start of DRAW names the parts not to draw.
