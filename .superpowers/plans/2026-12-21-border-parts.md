# Border Parts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `--border-style=STYLE:PARTS` draws only the parts of STYLE named by the letters `tblrc` (`nswe` for `tblr`); see the revision at the end of the spec.

**Architecture:** `App::ansicolumn::Border->style` splits `STYLE:PARTS`, takes the template of STYLE, and builds a derived style hash by mechanical string rules (spec "Rules"), which becomes `__CURRENT__`.  Nothing else in ansicolumn changes: the derived hash has the same shape as any style.

**Tech Stack:** Perl 5.14 (as the module now), Minilla, Test::More, `t/ac.pm` (runs `script/ansicolumn`).

**Spec:** `.superpowers/specs/2026-12-21-border-parts-design.md`

## Global Constraints

- Letters: `t` `b` `l` `r` (top, bottom, left, right) and `n` `s` `w` `e` (`n`=`t`, `s`=`b`, `w`=`l`, `e`=`r`); the two sets may be mixed; any other letter dies with `STYLE:PARTS: Unknown border part.\n` (e.g. `box:x: Unknown border part.`).
- `STYLE:` with no letters removes every side, width kept.
- The width of every string of the style is kept, except `center` of a style where `center` ne `right` . `left` (it is rebuilt as kept-right-part . kept-left-part).
- Junctions are not corrected (`box:rb` gives `┘─`).
- With all four letters, the style is used unchanged.
- `-` and `_` in the style name are the same, as now (`heavy-box:r`).
- Do not commit `Changes`.

## Review Focus

- `--border=box:rb` (the style given to `--border`, not `--bs`) must work too → test in Task 1.
- A top label (`--label N=...`) with `t` removed: no top line, so the label is not shown, and no error → test in Task 1.
- `random:r`: a random style, then the parts → not tested (random); the code path is the same split.
- Styles without `left`/`right` keys (`line`, `hline`): removing `l`/`r` changes nothing, no warning → test `line:t` in Task 1.
- Uppercase letters (`box:RB`): not in the spec; they die as unknown parts (case-sensitive), like style names.

---

### Task 1: Parts in `Border->style`

**Files:**
- Modify: `lib/App/ansicolumn/Border.pm` (`sub style`, new `sub _parts`)
- Modify: `minil.toml` (`[FileGatherer] exclude_match` gains `'^\.superpowers/'`)
- Test: `t/17_border_parts.t`

**Interfaces:**
- Produces: `App::ansicolumn::Border->new->style("box:rb")` returns the object with `__CURRENT__` set to the derived style; `_parts(\%style, $letters) -> \%derived` (private).

- [ ] **Step 1: Write the failing test `t/17_border_parts.t`** (header as `t/08_label.t`: `use lib './t'; use ac;`, `$ENV{HOME} = File::Spec->rel2abs('t/home')`).  Input `join '', map "$_\n", 1..12`; common options `-C2 -w40 --label S=' %n/%N '` (trailing spaces are stripped by `ac`):

  - `box:rb` with `-P6 --border --bs box:rb`: the output starts with these 7 lines
    ```
      1                │  6                │
      2                │  7                │
      3                │  8                │
      4                │  9                │
      5                │  10               │
    ──────── 1/3 ──────┘──────── 2/3 ──────┘
      11               │
    ```
  - `box:se` gives the same output as `box:rb`; `box:rbe` as well (repeated side).
  - `box:tbr` with `-P6`: first 6 lines
    ```
    ───────────────────┐───────────────────┐
      1                │  5                │
      2                │  6                │
      3                │  7                │
      4                │  8                │
    ──────── 1/3 ──────┘──────── 2/3 ──────┘
    ```
  - `box:r` with `-P6`: first line `  1                │  7                │`, no line matches `/[─┐┘]/`.
  - `box:tblr` output eq `box` output; `box:` output has no line matching `/[─│┌┐└┘]/`, and its longest line is as wide as the longest of `box`.
  - `heavy-box:r`: some line matches `/┃/`, none `/[┏┓┗┛━]/`.
  - `--border=box:rb` (no `--bs`) output eq the `box:rb` output.
  - `box:rb` with `--label N=' %F '`: no error (exit 0), first line has no `─`.
  - `line:t`: output eq `line` output.
  - `box:x`: exit status non-zero and stderr matches `/box:x: Unknown border part\./` (use `ac` with `->update` and check `->status`, or run `system` with `2>&1` captured; follow what `t/90_help_status.t` does).

- [ ] **Step 2: Run it** — `prove -l t/17_border_parts.t` → FAIL (`box:rb: Unknown style.`).

- [ ] **Step 3: Implement.**  In `style`: after `tr[-][_]`, `my($name, $parts) = split /:/, $s, 2;` validate `$parts` with `/^[tblrnswe]*\z/` or `die "$s: Unknown border part.\n"`; map `nswe` to `tblr`; look up `$obj->{$name}` (return undef if missing, as now); if `$parts` is defined and does not contain all of `tblr`, set `__CURRENT__` from `_parts($obj->{$name}, $parts)`, else as now.  `random` keeps working with parts (`random:r` picks a style, then applies the parts).

  `_parts(\%style, $letters)`, on a copy (`Clone::clone`):
  1. Normalize `left`, `center`, `right` to 3-element lists (top, middle, bottom row): a string → `[s, s, s]`; a list of 1 → three of it; of 2 → `[a, b, b]`.  A list of lists (per page) is handled element by element.  A missing key stays missing (style without that edge).
  2. For each row `i`, the blank of width `w` is: row 0 `fill(top, w)`, row 1 `' ' x w`, row 2 `fill(bottom, w)`, where `fill(f, w)` is `f` repeated and cut to `w` columns (`f` empty → spaces).
  3. When the style has both `left` and `right`, `center[i]` is taken as `cr = right[i]` (right part of a pane) and `cl = left[i]` (left part of the next).  For box this is exactly `center[i]`; for a style like `frame` it rebuilds the center (spec "Left to the builder").  When `left` or `right` is missing, `center` is not touched by `l`/`r`.
  4. Without `l`: `left[i]` and `cl` become blanks of their widths.  Without `r`: `right[i]` and `cr` become blanks.  Then `center[i] = cr . cl`.
  5. Without `t`: `top = ''` and row 0 of `left`, `center`, `right` = row 1.  Without `b`: `bottom = ''` and row 2 = row 1.

  Widths with `Text::ANSI::Fold::Util::ansi_width` (already a dependency).  Add `'^\.superpowers/'` to `exclude_match` in `minil.toml`.

- [ ] **Step 4: Run** `prove -l t/17_border_parts.t` → PASS; `prove -l t` → all PASS.

- [ ] **Step 5: Commit** `git add lib/App/ansicolumn/Border.pm t/17_border_parts.t minil.toml && git commit -m "Choose the sides of a border style by STYLE:PARTS"` (with the `Co-Authored-By:` line, no `Claude-Session:`).

### Task 2: Documentation

**Files:**
- Modify: `script/ansicolumn` (POD `=item B<--border-style>`, around line 558), then `minil build` (README.md)
- Modify: `~/Git/tecolicom/App-nup/script/nup` (POD `=item B<--bs>`, line 776), then `minil build` there

**Interfaces:**
- Consumes: the `STYLE:PARTS` syntax of Task 1.

- [ ] **Step 1: ansicolumn POD.**  After the paragraph on `random`, add: a style may be followed by `:` and the sides to draw, `t` `b` `l` `r` (top, bottom, left, right) or `n` `s` `w` `e`; the others are left blank, the width is kept, and corners are not joined; labels need the line they are on.  Example block:
  ```
  --bs=box:rb       right side and bottom line
  --bs=heavy-box:r  right side only
  ```
- [ ] **Step 2: nup POD** of `--bs`: one sentence, "A style may be followed by the sides to draw, as C<box:rb> (right and bottom); see L<ansicolumn>."
- [ ] **Step 3: Verify** `podchecker script/ansicolumn` and `podchecker ~/Git/tecolicom/App-nup/script/nup` → no errors; `minil build` in both; `prove -l t` in App-ansicolumn → PASS.
- [ ] **Step 4: Commit** each repo separately: ansicolumn `git add script/ansicolumn README.md && git commit -m "Describe STYLE:PARTS of --border-style"`; nup `git add script/nup lib/App/nup.pm README.md && git commit -m "Mention the sides of the border style in --bs"`.  nup's commit waits for the ansicolumn release only in the push (do not push either without asking).
