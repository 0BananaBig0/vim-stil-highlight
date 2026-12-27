# Syntax highlighting

[Source](../../syntax/stil.vim) · [Developer guide](../README.md) · [Tests](../tests/syntax/test_stil.vim.md)

Edit this file to change which group Vim assigns to a token. The script
guards against duplicate loading with `b:current_syntax`, saves and restores
`'cpoptions'`, and sets case-sensitive matching. Its syntax-local word
characters are ASCII letters, digits and underscore. The user's
`'iskeyword'` still controls word motions.

## Follow a token

```stil
Waveforms { pin { LV { '5ns' L/V; } } }
V { pin=V; }
```

| Location | Path through the rules | Expected group |
|---|---|---|
| `LV` | `Waveforms` opens `stilWaves`, then `stilMapping` accepts a character list | `stilWaveformChar` |
| `V` after the slash | `stilEvents` accepts an event list. `stilEventSlash` requests the next event | `stilEvent` |
| Leading `V` on line two | A statement requests the `@stilVector` cluster | `stilStatement` |
| `V` after the equals sign | `stilAssignment` admits `@stilPayload` inside a vector | `stilData` |

Place the cursor on the token and inspect the group, the enclosing
regions, then the final highlight link.

```vim
:echo synIDattr(synID(line('.'), col('.'), 1), 'name')
:echo map(synstack(line('.'), col('.')), 'synIDattr(v:val, "name")')
:echo synIDattr(synIDtrans(synID(line('.'), col('.'), 1)), 'name')
```

If the first result is correct but the color is unexpected, inspect
`:verbose highlight stilData` or the relevant group. Default links near
the end of the source allow colorscheme overrides.

## Choose the rule to edit

| Change | Search the source for |
|---|---|
| Edition-specific vocabulary | `g:stil_version` and the 1999 and 2023 branches near the top |
| Quoted or dotted names, separators and comments | `s:QualifiedName`, `s:gap`, `@stilNames`, `@stilTrivia` and `stilReference` |
| Time expressions and subwaveforms | `@stilExprTokens`, `stilWaveTime`, `stilSubwaveRef` and `stilSubwaveEvents` |
| Vector flags, readbacks, integer expressions and timed assignments | `@stilPayload`, `@stilFormulaTokens`, `stilReadback` and `stilTimed` |
| Nested statements and extension blocks | `@stilStatementBodies`, `@stilCharacterBodies` and the parent region, such as `stilBistFields` |
| Long rows or incorrect colors after a jump | `stilFlatVector`, `stilFlatHead`, `stilCapture` and `stilRestart` |

## Add a contextual keyword

Start with the [coverage evidence](../coverage.md) and a failing example.
For example, `Slope` is a property in `ADCUnits u { Slope Negative; }`
and a name in `Signals { Slope In; }`. Find the parent region in the
syntax stack. An unambiguous field can follow the existing
`contained containedin=stilUnitFields` declarations. When punctuation
decides the role, look at the guarded matches for `TestType` or `Cap`.

Use `nextgroup` when a keyword determines what comes next. The loop
creating groups ending in `Gap` handles intervening comments for selected
transitions. Exercise spaces, comments, newlines, the closing delimiter
and the following statement. If a new public group is necessary, give
it a default link and describe it in the [Vim reference](../vim-stil-highlight.txt).

## Check long patterns

Vim can skip individual assignments while replaying complete flat rows
off screen. `stilFlatContents` handles visible tokens. Complex rows use
the general vector rules. A change affecting both paths needs examples
for each, including the token after the vector.

`stilCallRows` starts at the target after Call or Macro. It groups up
to 16 complete calls across lines. On a dense line, stop at the first
complete call so the next statement can match independently. For a
standalone target, `stilCallFields` also stops at its semicolon.
The first dot and opening brace can each start
a new line. `stilCallFields` restores the visible target and argument
roles one line at a time. Leave split argument lists to the vector
regions. `stilCallBody` starts at a visible target when the opening
brace is hidden. It shares `@stilVectorTokens` with `stilVector` so
ordinary vectors never search for procedure names.

`s:Wrapped` greedily checks up to 16 separators. Each can be a line
break with an optional line comment or an inline block comment.
Only inline block comments apply inside a call grouped by line.
Keep a line-leading semicolon out of `stilFlatVector`. When a display
region starts midway through an assignment, it can lose the end and
color the next pin as data. Test by querying only visible bytes in order.
`stilTail` checks for a complete payload through its semicolon. Define it
after the comment rules so a comment at column one can begin the match.

The hidden closing brace check groups complete statements, annotations
and comments with `s:RepeatBatches`. Keep the next-pin guard separate so closing a multi-bit
value does not end its parent. Force the hidden brace check before
looking through comments for a pin. Otherwise replay scans a run of
comments once per line. Check both editions after changing the pattern.
Vim limits the number of counted groups in each regex.

`stilRoutineList` can start after a hidden domain brace. A complete
`stilRoutineHead` selects `stilRoutineTail` after a hidden routine brace.
Keep nested blocks separate from the outer body. The same three braces
can end a vector and two loops or a vector, a shift and a routine. The
outer end checks the previous opener before leaving the routine.

For a complete multiline body, `stilRoutineSpan` starts at the routine
brace and uses `keepend` to stop at the matched close. It accepts up to
16 items. A shift split across lines can have up to 32 flat steps.
Single-line shifts and routines use `s:RepeatBatches` to process up
to 128 steps at a time. Both paths share `s:item`. Table selections and
standalone Call and Macro statements reuse the same dotted name rule.
Block comments and annotations must close on the line where they begin.
Incomplete matches, loops and more complex statements fall
back to the nested regions. Keep `stilRoutineBrace` local to the display
rules. Adding braces to `stilDelimiter` would affect all uses of
`@stilNames`.

`s:BatchRows` matches up to 32 complete lines in declarations, Spec,
Selector, termination overrides, scan lists, waveform mappings, event
lists and short routines. Each row must be safe to
skip during replay. Vim commits the match at each line end to avoid
stacking backtracking choices across dense rows. Visible lines use the
corresponding fields, such as `stilDeclarationFields`, with their normal
token rules. Check both a complete row and an unfinished one when
changing the patterns. For table selections and shifts, its optional
scope attaches `stilScanRows` to the routine regions that contain TOP.
At column one, keywords take precedence over the row match. Test both
indented and unindented shifts.

`stilSpecBody` and `stilSpecFields` share the clause 19 token rules.
The greedy match accepts up to 32 assignments, limit blocks or selections
per line. Inside each expression it can skip two strings, annotations,
block comments or division signs in any combination. A single check for
comment openers handles any remaining divisions without stacking a regex
match per operator. More complex rows use the nested
regions. A new declaration header can end a stale header or body when
Vim misses a brace beyond `synmaxcol`.

Base mappings, scan lists and burst domain references share a check for
hidden semicolons. Termination, ScanCellType and braced ScanCells share
the closing brace check. The braced list starts at the ScanCells keyword
so a hidden opening brace cannot leave the list in IEEE mode. Check both
the second record and the property after the list when changing this rule.

Keep `stilTerminationRows` after `stilExpression` so a signal expression
in column one can use the complete row. A closing brace on the same
line or extra entries can prevent batching. In that case
`stilTerminationValue` confines a complete expression to its own span.
For split domain references, `s:burstEnd` also recognizes the next
burst statement at the start of a line. Label matching commits the
first segment before scanning dotted suffixes in bounded groups.

For a suspected synchronization bug, compare a jump in a fresh buffer
with `:syntax sync fromstart`. For a column-limit bug, compare
`:setlocal synmaxcol=48` with `:setlocal synmaxcol=0`, running
`:setlocal syntax=stil` after each change. Some matches use the limit
when the script loads. Use the [benchmark workloads](../codex-handoff.md#benchmark-reference)
to measure the effect on ordinary and wrapped rows.
