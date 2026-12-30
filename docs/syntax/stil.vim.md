# Syntax highlighting

[Source](../../syntax/stil.vim) · [Developer guide](../README.md) · [Tests](../tests/syntax/test_stil.vim.md)

Edit this file to change which group Vim assigns to a token. The script
guards against duplicate loading with `b:current_syntax`, saves and restores
`'cpoptions'`, and sets case-sensitive matching. Its syntax-local word
characters are ASCII letters, digits and underscore. The user's
`'iskeyword'` still controls word motions. One load-time `try`/`finally`
restores `'cpoptions'` even on errors. It lets Vim report the original
failure and sets `b:current_syntax` only after all rules load successfully.

## Version declarations

The ordinary `STIL 1.0;` and `STIL 2.0;` forms use the block and number
rules. For an extension list, `stilExtensions` matches the declaration
together so a hidden version or brace cannot change the next line's
context. The match skips comments, strings and annotations before
accepting a closing brace. It can also reach the end of an unfinished
list while editing. The edition still comes from `g:stil_version`.

At a nonzero column limit the match can start at the beginning of a
line with spaces and block comments before `STIL`, even when the last
comment closes on a later line. Define
it after the comment matches to give it priority at that position.
The contained comment rules color the prefix. Reuse `stilRoutineBrace`
to color both delimiters on display even when Vim skips the opening
brace during replay.

If a hidden opening quote splits a string, `stilExtensionQuote` restores
the string on the next line. Check the previous line for an unpaired
quote and the line before that for a possible opening quote. A closing
brace in the recovered text requires a closing quote on the same line
and a complete extension suffix. More distant or ambiguous delimiters
can still defeat this local check.

## Header strings

If a gap crosses `synmaxcol`, start the search at the last visible
column. Look for a field name, a dot or the end of a comment before
accepting a new segment. This protects literal comment openers and words
such as `V` that would otherwise win at column one.
Leave the surrounding whitespace and the separating dot
outside the visible string. When a block comment spans the limit,
`stilHeaderGap` keeps visible comments and the dot in their own groups.
Register these matches after standalone comments so they win ties.

For a direct jump, `s:metadata` checks the preceding row and, when
needed, the row before it for Title or Source. Skip complete statements
and runs of comments, dots and quoted segments in batches.
A field can precede the opening quote on a separate row.
The previous row can also continue an open comment or string.
Test the prefix before searching for the closing quote.
`s:metaTail` requires the next dot or semicolon after any intervening
whitespace and comments. Use the same condition to end a spurious
block comment or annotation. Register the string after the expression
rules so a contraction stays inside the string. A more distant opener or
several hidden boundaries can still leave too little context for
recovery.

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

Vim can skip individual assignments while replaying up to 32 complete
flat vectors off screen. Keep the separate Cap limit of 16. Check data
before and after each batch boundary, including rows split after `=`.
Match each additional vector body atomically so Vim can release the
regex stack for its wrapped rows before examining the next vector.
`stilFlatContents` handles visible tokens. End this region
before a closing brace on its own line. At column one `stilRoutineBrace`
colors the brace. If a line runs past the column limit, `s:wrapLimit`
allows the batch to continue at a newline immediately after an equals
sign. Other hidden separators use the general vector rules so a missed
semicolon cannot carry an assignment across the next brace.
A change affecting both paths needs examples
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

`s:targetGap` lets a name start in the whitespace before a hidden
first segment. A visible segment on the following line can then
complete a call target or a statement reference. Reuse the bounded
dotted suffix for readbacks and references. A single repeated group
can exhaust Vim’s regex budget on a long path. A fresh statement can
open a quoted name just after another wrapped reference closes.

When Vim skips the keyword or a qualifier, `stilPending` restores the
expected reference or call target. This includes the table or domain
after `InheritWaveformTable` and `InheritScanStructures`.
Check the previous line only when its end reaches the column limit.
Skip each family of references unless its keyword appears on that line.
This quick check can see a keyword in a string or comment, so always
verify the full prefix before restoring a reference.
Consume complete statements, comments
and annotation text in batches, then an optional label, the keyword
and any name prefix. A comment or annotation from the preceding row
can end after a path, semicolon or quoted text. Check for its closer
outside paired quotes before skipping that prefix.

An unquoted name followed immediately by optional spaces and a
semicolon uses a simple reference match. A domain followed by a
brace can introduce a definition. In this case `stilSpecResume`,
`stilGroupsResume` and `stilRoutinesResume` reuse the header rules
from the corresponding visible blocks. Leave a semicolon in column
one outside the resumed header. An immediate Selector brace starts
`stilSpecBody` directly.

When a hidden opening quote leaves a semicolon on the next line,
first check for a quote on the previous long row. Confirm the keyword
and opening quote before scanning forward for the closing quote.
Bound that search by the size of one quoted segment, including line
breaks. A visible keyword already started its header. Only a hidden
keyword needs to restore that header after the quote.

A dot on the visible line keeps the same expected group. If the
closing quote and dot are both hidden, consume the dot and line
break with the string. Match a plain call target directly so the
closing quote cannot be taken for another opening quote. A brace after
a complete hidden call name uses the vector rules.

Vim can retain a literal `/*` beyond the column limit while losing the
keyword before it. When that happens the ordinary comment hands off
at the next line break. The new region carries the pending reference,
call or header to the first `*/`. This keeps the amount of state
independent of the comment length. A closer at the very start of the
continuation would overlap the region opener, so a separate match
consumes both characters and restores the same group.

Only the first line can trigger that handoff. `stilCommentTail`
protects later lines of an ordinary comment, including examples
with a second `/*`. A hidden opening quote before the apparent
comment can also return control to the wrapped string rule.

`s:Resume` uses the same one-byte lookbehind at the previous line break
to skip expensive recovery on short rows. Two callers pass an empty
guard. Include can cross the limit within the keyword, and a short
comment closer can follow a hidden Termination opener.

When a second vector starts past the column limit, `s:nextVector` checks
the preceding line for an unfinished header after complete statements.
Define that start after comments and annotations so they can occupy
column one. The first visible line can also start with a timed offset.

`s:Wrapped` greedily checks up to 16 separators. Each can be a line
break with an optional line comment or an inline block comment.
Only inline block comments apply inside a call grouped by line.
Keep a line-leading semicolon out of `stilFlatVector`. When a display
region starts midway through an assignment, it can lose the end and
color the next pin as data. Test by querying only visible bytes in order.
`stilTail` checks for a complete payload through its semicolon. Define it
after the comment rules so a comment at column one can begin the match.

Longer continuations use `s:assignmentStart` to recover a hidden equals
sign from the preceding line. Skip complete statements, quoted names,
comments and annotations before looking for the operator. A recovered
region starts at zero width. Put the operator match group after this
start so a flag or substitution in column one keeps its first byte.
Inside the assignment, `stilPayloadRows` groups up to 32 complete data
lines during replay. Readbacks, formulas, block comments and the final
semicolon use the ordinary payload rules.

In multi-bit blocks a semicolon separates values. `s:multi` skips
complete fields, including balanced inner blocks, and recovers a
hidden opening brace. Account for earlier flat vectors, leading
comments and quoted or qualified labels. A hidden semicolon can also
end an ordinary assignment immediately before the new block. Give
this start priority over `stilTail`, which stops at the first semicolon.
Keep `stilMultiRows` in the parent region's token list so other
regions skip the batch check. Leave a trailing Ann or ANN for the
annotation rule on the next line.

Design 2005 readbacks and raw events can start beyond the limit.
Check for a flag after the assignment, skipping complete names and
comments. Consume one readback name with its optional selector or one
contiguous raw event list. An indexed readback must stay in the
assignment even though it looks like the start of a new pin.

If a hidden assignment starts with a parenthesized repeat, length or
decimal operand, `stilFormulaTail` can restore the formula on the next
line. The preceding-line check skips quoted names, comments and complete
inner pairs. More deeply nested parentheses crossing the column limit
can remain ambiguous.

After a hidden brace, `s:recover` releases timed and multi-bit data
when a new assignment follows. It accepts a pin alone before a wrapped
equals sign and ignores braces inside comments on either side.
A second block can continue on the next
line. The enclosing vector uses `s:closed` to skip text terminated by a
semicolon, closing brace or annotation end. The `s:inner` check keeps
the vector open when a line starts and ends just one nested block.
It skips comments, annotations and quoted names on both sides of the
closing brace. This leaves the next visible brace for the vector.

Check the whole next name before deciding whether a pin follows.
Both a pin and a pattern label can contain a dot. Check for the hidden
brace before scanning comments for a pin to avoid repeating the search
on every comment line. Batch comments and dotted segments to bound
regex stack usage even with thousands of comments.

`stilTimedRows` groups up to 32 complete lines of simple offset data.
One line can carry a single assignment or up to 32 assignments in braces.
The display rule includes `stilTimed` and trailing line comments.
The flat vector rule accepts one final complete offset using the same
grammar. For a braced offset it must find both the inner and outer
closing braces. This avoids replaying each hidden end separately.

For split rows, ordinary and timed assignments share `s:assignmentEnd`
to detect a new pin or offset after a hidden semicolon.
`s:pairEnd` also releases a visible offset whose assignment finished
past the limit. While looking for a new offset, `s:priorOffset` skips
an earlier timed block through its closing brace. Stopping at the first
semicolon would lose the remaining pairs in that block.

`s:Resume` checks the preceding line before looking across up to 1,024
empty lines. Its region starts at column one. The first character keeps
its usual color and the previous pair's hidden terminator cannot also
end this region. Define `stilTimed` after `stilAssignment` to give a
column-one equals sign after a hidden offset the correct role.
Define `stilTimedTail` after `stilTail` so a wrapped event list
following a hidden `@20 io=` takes precedence over ordinary data.
`stilTimedWrap` restores the block around an event list when Vim misses
the opening brace. If an earlier line supplied the offset, `stilTimed`
can hand off directly to `stilTimedBlock` or `stilTimedValue`. A new
offset skips the preceding assignment check.

`stilRoutineList` can start after a hidden domain brace. A complete
`stilRoutineHead` selects `stilRoutineTail` after a hidden routine brace.
Keep nested blocks separate from the outer body. The same three braces
can end a vector and two loops or a vector, a shift and a routine. The
outer end checks the previous opener before leaving the routine.
A bare name followed by a semicolon cannot define a routine. If it
follows a hidden closing brace, release both the list and its header.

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
lists, subwaveform definitions and short routines. Each row must be safe to
skip during replay. Vim commits the match at each line end to avoid
stacking backtracking choices across dense rows. Visible lines use the
corresponding fields, such as `stilDeclarationFields`, with their normal
token rules. Check both a complete row and an unfinished one when
changing the patterns. For table selections and shifts, its optional
scope attaches `stilScanRows` to the routine regions that contain TOP.
At column one, keywords take precedence over the row match. Test both
indented and unindented shifts.

`stilGroupRows` groups complete SignalGroups assignments. A quoted
expression can contain many quoted pins. `s:terms` skips each closed
name or block comment before looking for the next apostrophe. Keep
`stilGroupValue` after `stilExpression` so a complete expression wins
when the rest of the assignment extends onto another line. Its display
match reuses the ordinary expression colors. A split expression still
uses the multiline region.

At a nonzero column limit, `s:attributeStart` checks the preceding line
for an opening brace beyond the limit. It accepts comments and simple
completed fields after that brace. Flat nested blocks can contain up to
five fields. In 2023 mode `stilClockList` contains the signal references
in Timing. Each reference opens `stilClockFields`. A clock in Signals
opens those fields directly. Only the fields use the hidden closing
brace check, so a sibling named Gated stays inside the clock list.
When the opener is hidden, a following Period identifies the field
block. A simple signal reference can precede it on the opener's line.
Skip comments and complete Ann or ANN records before Period in bounded
runs. If a trailing comment or annotation spans the hidden terminator's
line, the next attribute or pin can end the field region at the start
of a line or just after the comment or annotation.
The separate `FreeRunning` extension uses the same closing brace check
in both editions. Use `nextgroup` after that keyword. Checking for a
second match via `containedin=stilAttributes` slowed ordinary pin lists.

The declaration and group batches accept complete nested clock blocks.
`stilClockPinRows` batches up to 32 simple single-line clock definitions
in Timing. At a nonzero column limit `stilClockRow` can also span lines
between fields. Its display rule `stilClockLine` resolves individual
tokens. The span ends at the clock's closing brace, before any trailing
comment or annotation. More complex bodies use the regions. Keep `stilClockRow` and
`stilTail` in their parents' token lists. Extra `containedin` checks
for these matches slowed replay even on plain vectors.

`stilSpecBody` and `stilSpecFields` share the clause 19 token rules.
When spaces put a single opening brace beyond `synmaxcol`, start the
body at the gap. When the name reaches the limit or several blocks
open together, check the previous line before matching the first row.
Each additional hidden brace opens a separate region at column one,
up to the three levels of Spec, section and limit block. Selector
headers can carry runs of complete selections.

A declaration, standalone statement or named block can end stale
nesting. Start the search at column one or at a literal comment or
annotation closer. Using `lc=2` includes the previous two bytes in
the search and avoids testing every byte of a long gap for whitespace.
Keep Category, Variable and all four Selector choices in scope.

Each of the 32 rows in a greedy match holds up to 32 inline entries or
one wrapped limit block. The latter can span five lines, with one break
before each limit and the closing brace. Use `stilRoutineBrace` to color
the braces independently on displayed lines. An incomplete match falls
back to the nested regions.

Inside each expression, `s:timeTerms` consumes runs of plain
text separated by quoted names, block comments or division operators.
It commits every 128 separators to bound regex stack use. A line comment
stops the scan. Split assignments use the nested regions.

For a complete expression, `s:quoted` checks the same tokens from the
opening apostrophe for both the start and the end. This protects an
apostrophe inside a name or comment even when the real end is beyond
`synmaxcol`. For a continuation, `s:timeEnd` looks for a hidden closing
apostrophe on the preceding line. Prefer complete names and comments so
a literal `//` inside one cannot hide the closing delimiter. If the line
begins inside a name or comment, scan forward to the closing double quote
or `*/` and check the suffix for unmatched terminators. Avoid a lookbehind
at every slash in a long division chain. A new declaration header can
also end a stale header or body if Vim missed a closing brace.

If Vim skipped the opening apostrophe, `s:exprPrefix` checks the
previous row for an unmatched one beyond the column limit. Test the
row length and the presence of an apostrophe before walking complete
expressions, quoted names, annotations and comments in greedy batches.
A single assignment sign can follow a completed signal expression.
Keep comparison operators inside the expression.

`s:exprResume` restores the expression before leading comments get
priority. A statement terminator or brace before the next apostrophe
can signal that the hidden delimiter closed an earlier expression.
Ignore that evidence inside a continued name or block comment. If
whitespace or a run of comments spans the column limit and the next line
could close the parent first, `s:gapStart` starts the region from the gap.
A closing apostrophe at column one uses `s:exprClose` so the start match cannot
consume the end. Keep `stilWaveTime` separate so its parent can choose
a character list or waveform event.

A visible closing apostrophe from an earlier row can precede an
assignment or a semicolon. In that case `s:past` can cross the
boundary before looking for another opener. After a hidden delimiter,
`s:stop` skips intervening whitespace and comments and checks up to
two more plain lines for evidence such as a stray `*/`. This keeps
a contraction in a comment from opening an expression. When Vim has
lost the enclosing block, `stilExprTail` can still select a following
event or assignment. A continued expression takes priority so a
division inside it keeps its operator color.

In timing definitions, `s:eventStart` can open the event list at the
waveform characters when the opening brace lies past the column limit.
Skip complete blocks on that line first. If the whole list is hidden,
check the preceding line for an unfinished block after visible braces
or indentation. `s:eventEnd` recognizes
a new character list after an unfinished event. Exclude the annotation
opener `{*`. Two adjacent hidden braces can end both an event list and
its pin mapping. Only `s:mapEnd` releases the pin at the next name.
The outer `s:waveEnd` waits for a declaration header. This keeps a
following pin in Waveforms. SubWaveforms can also end at Waveforms.

Match up to 32 complete InheritWaveform statements together. At pin
level `stilWaveInherit` expects a waveform name. Inside a character
definition `stilCharInherit` uses `stilInheritedChar` for the final
character list. The two matches include the semicolon, even when it
falls beyond the column limit. Comments and successive inline Ann or
ANN records may separate statements. `stilInheritQuote` handles a
quoted name whose opening quote was hidden, including a segment
following another split name. The newline belongs to the next statement so
a new batch can start before its indentation.

Inside SubWaveforms, `stilSubwaveEvents` checks the preceding line for a
hidden opening brace followed by an unfinished event list. A hidden
closing brace may share its line with the next opener. Recover at a
visible label followed by Duration or at Waveforms, even after a
multiline comment or annotation. Keep the timed row pattern
shared with Waveforms and the display rules separate. In a definition,
`D/U[0]` selects an event and only Waveforms can invoke a subwaveform.

On a direct jump, two complete pin mappings, Duration definitions,
character blocks or timed repeats can identify the table. For ordinary
timed events, check two to eight rows followed by the closing brace
and another character block or Duration definition. A time followed
by an event distinguishes a character block from a vector assignment
or a Termination override. Vim can restore one region at a time.
Start with the table and re-enter the mapping and events as needed
at the start of the next row. This preserves the pin after the next
closing brace.

Before restarting, `s:SampleEnd` checks for an enclosing annotation,
comment or quoted signal. Skip whole lines without an asterisk or
double quote. Timing rows accept trailing block comments directly.
An unmatched quote can end an embedded sample even when a comment
precedes the signal direction. In that case let Vim look farther
back for the enclosing string or annotation. Vector rows still
check the following field or brace. The
[measurements](../coverage.md#timing-tables-on-direct-jumps-against-93c062b)
cover long tables and ordinary editing workloads.

Both event lists accept a visible slash even when the previous event
is beyond `synmaxcol`. In Waveforms, `stilEventLead` and `stilRepeatLead`
start at the beginning of a line or after a delimiter. A one-byte
lookback lets a label, a closing apostrophe, a comment terminator,
an opening brace or a semicolon introduce a hidden clause. The rules
match through a hidden slash or repeat count and any following comments.
The last slash selects an event, while a repeat selects a name.
The lookahead limits this recovery to spellings that could take either
role in the selected edition. Keep `stilLeadTime` active during replay
so a quoted comment opener cannot affect the next statement.

For two-line clauses, `stilEventPairRows` handles a single event code
on each side of a slash and `stilRepeatPairRows` handles a repeat
followed by a name that could also be an event. Match up to 32 pairs
and color each line on display. Comments between the operands and
more complex references still use the rules above.

Timing replay can start at a pin mapping, a character block or an event
line. Try up to 32 simple time clauses first, including labels and
relative times. Reject comments within a clause. After the last
semicolon, `s:BatchRows` accepts a trailing line comment. For more complex
character blocks, skip complete expressions, strings, annotations and
block comments before looking for a closing brace. Commit each complete
block before trying the next one. Unfinished blocks use the multiline
regions. `@stilCharItems` supplies the same visible tokens in both paths
without including the row match itself.

Use literal comment openers in the `nextgroup` clusters. Even when Vim
misses a full line match past the column limit, it can still find the
opener. In `/**//**/` the two middle slashes belong to different block
comments. Commit each closing delimiter before matching the next block
and keep the single-comment region for multiline text.

After Base, `stilBaseMapping` matches the radix and the complete list
through its semicolon. Start before the whitespace so a hidden Hex or
Dec can still select waveform characters on the next line. The first
radix starts `stilRadix`. Later occurrences of Hex and Dec are data.
The enclosing match stops at the semicolon even when a multiline
comment or annotation follows on the same line.

When the end of Base itself is hidden, `stilBaseLead` checks the start
of the line or the text after a brace or semicolon. Check this position
before scanning comments. A deferred lookbehind retried long prefixes.
Define the rule after the comment rules so a leading comment can be
part of the match. After a split comment, annotation or hidden
semicolon, Vim may have skipped the entire prefix. `stilBaseTail`
checks the preceding line for a hidden Base and its radix before
scanning the continuation. The four-byte allowance also covers Base
straddling the limit. This recovery needs the radix on the previous
line and alphanumeric data at the start of the current line.

`stilBaseComment` and `stilBaseLine` keep comment
ends separate from the end of the mapping. Complete flat declarations
with inline block comments can use the usual batches of up to 32 lines.
For a block with only a mapping and optional Alignment,
`stilBaseAttributes` skips searches for labels and other statements.
A comment after the mapping uses the general attribute rules.

When the Include keyword crosses or follows the column limit,
`stilNestedInclude` checks the preceding line for an unfinished statement.
It skips completed statements and opening block headers in greedy batches.
A row without braces or semicolons only needs a check for leading whitespace
and comments. The prefix may also finish a wrapped comment, annotation
or quoted filename before Include. Requiring a filename keeps literal
Include data independent.
The rule takes priority over `stilTail` because a block type on a line by
itself can look like vector data. A split IfNeed operand also keeps an
enclosing Spec or Selector open. Limit this exception to the 17 block
types so a user statement after a commented example can end the region.

For a wrapped block comment, only the first closing delimiter can resume
the statement. Check the following token and reject a second close
within 132 bytes before testing the first close on the whole row.
This avoids repeated searches of the preceding row for each assignment
in a vector. For a hidden opening quote, check for the closing
quote on the continuation and up to 1,024 more lines. Recovery needs
the Include keyword on the preceding line. A longer gap before the
end of a hidden comment can lose this context.

The fallback `stilBase` region, scan lists, nested includes and burst
domain references share a check for hidden semicolons. For a multiline filename,
`s:includeEnd` also checks the remaining quoted segments and optional
IfNeed clause after a closing quote. Ignore apparent terminators inside
comments after Include, a dot or IfNeed. A line starting with a comment
opener takes the comment interpretation even in an ambiguous path.

After Ann or ANN, `stilAnnotationRun` greedily groups 2–64 complete
records on successive lines. `stilAnnotationLine` applies the existing
statement and pragma rules on display. The enclosing match stops at
the last closing delimiter so a vector on the same line remains visible.
An atomic match stops at the first `*}` in each record, including those
with other asterisks. For up to 32 consecutive records of two to four
lines without embedded asterisks, `stilWrappedRun` groups the headers
and leaves each annotation region active. Avoid `keepend` on that outer
match because it can keep a quoted value open through later records.

If Vim sees a hidden `{*` without the marker that follows it,
`stilPragmaTail` checks the preceding line for an unfinished opener.
Inside a pragma, `stilPragmaHead` recovers a hidden marker at the
end of a line. Visible and recovered markers both use
`@stilAfterPragma` to find the kind across blank lines. Ordinary
annotations retain their own TODO and spelling rules.

`stilPragmaString` counts quotes from the character containing the last
visible byte. This also handles a cut inside a UTF-8 character. An even
count leaves the state unchanged. An odd count starts or ends a value.
When the opener itself is hidden, `stilPragmaHidden` counts from its
marker on the preceding line. A second marker inside a value stays text.
Define this recovery after `stilOptionRows` so an open value takes
precedence over a group of lines that look like options.

A marker, kind or option can span the column where Vim would normally
check for hidden quotes. In that case `stilPragmaWrap` or
`stilPragmaKindWrap` colors the field with its usual group and checks
the suffix for an odd quote count. Define these regions after
`stilPragmaString` so the field wins if it starts in the last column.
Keep kind matching confined to the position after a marker.

`stilOptionRows` batches up to 32 option lines that have at most 16
complete quoted values each. Asterisks and open quotes leave the row
to the regular rules.

Termination, ScanCellType and braced ScanCells share
the closing brace check. The braced list starts at the ScanCells keyword
so a hidden opening brace cannot leave the list in IEEE mode. Check both
the second record and the property after the list when changing this rule.

When the entire ScanCellType keyword is past the column limit,
`s:cellPrefix` checks the preceding row for an unfinished definition.
Skip completed definitions and require a pin field or conditional
after any leading comments, annotations and Include statements.
This keeps labels such as `CellIn:` and `CellOut.part:` out of the
pin rules. The recovery check groups tokens in runs of up to 128.
It tolerates incomplete punctuation in the type and filename. The
visible header check uses the stricter name and filename patterns.

For a wrapped quote reuse `stilInheritQuote`. A literal `/*` or a
leading `}` inside the name must leave control with the quoted text.
If a pin field still needs an operand, `stilPinResume` treats even
CellOut as a pin name until the first unquoted semicolon. Pass control
back to `stilCell` after that. A multiline comment can interrupt either
state.

The header can also be visible while CellIn or CellOut falls past
the limit. When Vim still knows the cell, `s:insidePin` checks
the last unfinished field. An earlier hidden semicolon ends the
previous field. A comment can cover the start of the continuation.
Define `stilCellComment` before `stilNestedInclude` so a leading
comment after IfNeed leaves its block type visible. Once the
comment continues past the first newline, `stilCommentTail` keeps
pasted examples inside it.

If visiting the column limit dropped the cell itself, check the
preceding field row for a header, even if the header was visible.
For a split declaration also check the row immediately above the
field for a standalone ScanCellType header and opening brace.
Consume indentation atomically so a failed comment check cannot
retry every shorter prefix.

Visiting every column of a long line can discard an enclosing comment,
annotation or string. Check for a bare closer after up to 1,024 simple
pin rows before treating them as a new definition. A comment or
annotation closer immediately after a long sample header also takes
priority if a new block opens on that row before a quote or closing
brace. This is a local heuristic. Without the following block, a
sample can look like an unfinished field. Exercise both direct
jumps and sequential `synID()` calls when changing these rules.

If a scan name or comment spans lines, the line containing a hidden
terminator can lack an opening quote or comment marker. At nonzero
`synmaxcol`, a reserved scan field can end the preceding list.
Ann and Include also end the unbraced form. In a braced list they
remain statements inside the list. Check for the annotation opener
before treating uppercase ANN as a statement.

`stilScanNameRows` groups names in clock lists, cell lists and the
shared UserKeywords and UserFunctions region. Avoid batching a leading
comment or possible statement because its operand can start on another
line. Use the same reserved words to end a stale unbraced list and
to exclude statement headers from the row matcher. Keep braced
ScanCells on the narrower scan-field check.

For a hidden scan keyword or a ScanIn or ScanOut operand that starts
past the column limit, check the byte position of the previous newline.
Look for the literal `Scan` on that line before parsing the prefix.
Skip complete fields, names, comments and annotations in runs
of up to 128 tokens. An unfinished field starts the appropriate list
on the next line. Its start consumes a character so an earlier hidden
semicolon cannot immediately end it. Define the regions after the
extension, comment and annotation matches. A column-one cell named
IddqTestPoint then stays a name, and a leading comment or Ann stays
inside the braced list. Ann uses a match because a Vim keyword would
take priority over the recovered region. End a recovered ScanOut
reference before the optional STARC Pseudo type.
For a hidden ScanCells, check up to 16 following lines for a brace
after whitespace, complete comments and annotations.

A quoted scan name can contain a literal `/*`. Check whether the
opening quote was hidden, even if the scan keyword was visible.
For a real comment following a hidden keyword, `s:commentTargets`
records which group continues after the first `*/`. A clock or cell
list uses `stilScanResume`. A brace, optionally after more comments and
annotations, selects `stilScanBrace`. Match a complete annotation up
to the first `*}` before looking for the brace. An immediate `Pseudo`
belongs to the completed ScanOut field and cannot start a new list.
If the opening brace was already hidden,
`stilRecordResume` keeps the remaining records together. Each rule
uses the corresponding scan field boundaries to release the list.

When a split annotation follows a hidden scan list header, use
`s:noteTargets` to remember whether the opening brace has appeared.
The next row continues the annotation until the first `*}`, even
when it takes more than 16 lines. A closer in column one can overlap
the start, so it has a separate match. In an ordinary annotation,
`stilNoteTail` prevents a pasted scan example from starting a list.
After the closer, look ahead through comments and annotations to
decide whether a brace follows. Start the region on the current row
so Vim retains it when the brace sits on a later line.

In braced records, a cell and its type can occupy different lines.
Batch complete lines even if the semicolon comes with the type. A cold
jump needs stronger evidence. Look for two CT-prefixed records or
two inverted records with quoted names. For ordinary quoted names
with a type, require two to eight records and a scan field after
the closing brace. A single pair of names can still end an ordinary
IEEE list.

Before restarting, check for the end of an enclosing annotation or
block comment. Skip this check if the next 1,024 lines including
the current line contain no asterisk. Otherwise commit one row at a
time, including quoted records and type continuations. Keep a possible
outer closing marker visible even inside an apparent line comment.

`stilUserDecl` groups up to 16 declarations. Each must finish on its
own line. The matcher reuses the name-list tokens so quotes and block
comments can hide a semicolon. Only the gap between declarations can
include a trailing line comment. `stilUserFields` applies the token
colors on display. Keep the match bounded by the final semicolon so
the next statement on that line can start immediately.

When a UserKeywords or UserFunctions declaration starts beyond
`synmaxcol`, `s:userStart` checks the preceding row for an unfinished
list. Skip complete earlier statements only when the row contains
a semicolon or closing brace. A bare keyword after IfNeed belongs
to the Include statement. Share the checks for wrapped comments
and quoted text with Include. A row without quotes needs no search
for a split string. Give the recovered list priority over comments
at column one so the names after them stay in the list. When a gap
before the keyword spans the column limit, start there if a block
comment continues on the next row. Without that gap, a comment
extending beyond the next row can lose the declaration context.

The user and scan clock lists share `s:listEnds`. A wrapped name
can have only its closing quote on a row with a hidden semicolon.
First exclude a real line comment after a complete quoted name.
Require list tokens after the apparent closing quote and paired quotes in any
trailing line comment. Otherwise a literal semicolon and two
slashes inside a quoted name can release the list prematurely.
A comment marker before the first quote or a stray quote in a
trailing comment can still make this case ambiguous.

`stilScanRecordRows` tries quoted records first, then complete
records with indexes or inline comments. Commit each record at its
semicolon. Keep the narrower `s:record` for synchronization so a bare
identifier and a semicolon cannot restart a braced list on a jump.

Keep `stilTerminationRows` after `stilExpression` so a signal expression
in column one can use the complete row. A closing brace on the same
line or extra entries can prevent batching. In that case
`stilTerminationValue` confines a complete expression to its own span.

For a missed Termination opener, first check for the literal keyword
on the preceding line. Consume complete flat statements in batches,
leaving the final open block for the ordinary termination rules.
When PatList and its entry also start beyond the limit, restore their
regions from the outside in. Vim can keep the Termination nextgroup
while losing the outer list, so that group must also admit
`stilTermList`. A visible pending keyword can reuse the split list
anchors at column one and after a wrapped comment.

A comment can start beside the hidden opener. Resume after its first
closer or on the next line when the closer ends the row. Share
`s:attributeEnd` with visible entries so a second, hidden closing brace
returns to the enclosing list.

A cold jump near the end of a long list uses `s:termRow` again. Within
the first 1,024 lines, let Vim find earlier context. Beyond that, check
for a termination value and a nearby closing brace before trying the
full row match. Require PatList and a possible name after a burst
override. For a nested override, require an entry close, a final
pattern, both enclosing braces and a following top-level keyword or
annotation. This avoids treating the end of a procedure at EOF as a
burst. A procedure with an identical continuation can still match.
For an entry, `stilPatResume` restores the list. Its two contained
regions consume the override and entry braces separately. Keep the
embedded text check shared with pin declarations.

For split domain references, `s:execEnd` and `s:burstEnd` recognize
the next statement even after a comment. Keep the lists separate.
A Selector can precede Timing in PatternExec, while Procedures can
precede Start in PatternBurst. Uppercase ANN needs an annotation opener.
Label matching checks only the immediately preceding byte for an
ASCII dot, then commits the first segment before scanning dotted
suffixes. An unlimited lookbehind at every possible name can make
long declaration lines take quadratic time.

The label and function matches use `keepend` to contain quoted
segments. A function can start matching on the preceding whitespace
and use `\zs` to leave the whitespace out of its color. After a hidden
Period terminator, `s:exprEnd` recognizes the next table field or
annotation. A complete single-mapping Waveforms block can use
`stilWaveRow` to confine all three closing braces to the same line.

The Signals and PatList rules share `stilDeclarationRows`. A direction
introduces pin attributes. A brace after a pattern name introduces
overrides. For the latter, `s:patBody` greedily scans runs of plain
text separated by up to 32 strings, comments, inline annotations
or nested blocks. Only the nested level needs signal expressions
for Termination. Keep the alternatives disjoint so a malformed row
can fall back without retrying different ways to split a name.

When the opening brace is beyond `synmaxcol`, `s:blockHead` checks the
preceding line for a list header. Skip complete statements and flat
blocks before the header. A PatternBurst can still be open when PatList
starts. SignalGroups needs a definition brace after its optional domain
to distinguish it from a reference. `s:blockOpen` accepts complete
entries with semicolons or flat attribute blocks after that brace.
The resumed regions share their normal end rules. The attribute rule
must leave the list opener alone, even after a reference on the same
line. Deeper hidden nesting can still lose context.

When the header is on an earlier line, use the pending declaration
or SignalGroups region. Check only at column one and just after the
first block comment closer. Separate start patterns let Vim skip
unrelated characters. A single alternation can retry the full suffix
at each space. Require the hidden brace and consume complete entries
only through the end of the row.

A bare brace or a single name before the brace can also introduce
attributes. Look for a field or override after up to 16 gaps, allowing
a comment or annotation to span up to three rows. Longer spans can
fall back to attribute coloring. A preceding list keyword can rule
out an attribute opener, including across one blank or comment row.
Use a following block to confirm FreeRunning and a terminator to
identify a possible ScanClock attribute. Longer gaps before ambiguous
names can lose this distinction. If a pin, group assignment or pattern
name precedes the gap and only comments or annotations remain before
the closing brace, start the region in the gap before that closer can
end the list.

For a jump near the end of Signals, require two to eight rows with
directions and up to 32 declarations per row. The closing brace must
lead to EOF, a top-level keyword or a new vector with an assignment.
Skip up to three complete inline annotations or simple includes.
Both can also follow multi-bit data. Check for an enclosing comment,
annotation or string terminator. A multiline annotation can hide
that evidence, so it prevents this restart within the lookahead.
Bare group assignments and pattern names can look like vector data
when the header is more than 1,024 lines away. Use
`:syntax sync fromstart` to replay from the start in that buffer.

When the closing brace is hidden, `s:entryEnd` checks for an override
or an entry sharing a line with PatList or an annotation. `s:patEnd` checks for
the list's own closing brace. Commit leading comments before testing
the first word. Otherwise a comment before Termination can hide its
role and two closing braces can end the list one level too early.

When a vector opener is alone on its line, a timed assignment or
timed block immediately below can confirm a restart. Check for a
closing comment, annotation or quoted signal after the timed row so
an embedded example does not change the enclosing highlight.

For a direct jump near the end of a multi-bit block, check two to
eight complete rows for a closing brace followed by another pin
assignment or a numeric offset. First check for a possible brace,
comment or blank line in that range. Only then check individual
values. Commit each row greedily and batch inline block comments.
Allow up to three short gaps before the brace, equals sign or value,
and four before the pin, where Ann and Tessent ANN can also occur.
A gap can be a line break with an optional line comment or a block
comment spanning up to three lines. An annotation can also span
three lines here. Additional inline comments before a pin or value
use the normal batched match. Require
the start of a data value after the equals sign to exclude quoted
SignalGroups expressions. A pair of closing braces can also end
a PatList and its PatternBurst, so it provides insufficient evidence.

Vim restores one region at a synchronization point. Restore the
vector first and enter its inner data region on the next row. This
keeps the next pin inside the vector after the inner brace closes.
The [jump measurements](../coverage.md#multi-bit-data-on-direct-jumps-against-ccf6825)
include the cost of looking for a continuation in ambiguous rows.

For wrapped values without internal semicolons, look for a digit,
`#`, `%` or a scan flag at the start of a row. Letters alone can
be timed events or names. Check for a semicolon two to eight lines
ahead before reading individual rows. A pin or offset before the
closing brace identifies a regular assignment. A recognized pattern
statement after the brace can also confirm it. Restart the vector
and let `stilTail` handle the remaining value. A pin or offset just
after the brace instead identifies a multi-bit block. Re-enter it
on the next row using `stilMultiResume`. See the
[scan jump tests and costs](../coverage.md#wrapped-scan-values-and-cell-records-against-8096b9a).

For the Design 2005 raw-event extension, check the previous line
for a hidden `\e` before matching any comments. Vim can evaluate
a lookbehind after the rest of a pattern. The enclosing lookahead
forces the flag check first. Define the recovered match after the
comment rules so a comment in column one cannot hide the next event.

For a suspected synchronization bug, compare a jump in a fresh buffer
with `:syntax sync fromstart`. For a column-limit bug, compare
`:setlocal synmaxcol=48` with `:setlocal synmaxcol=0`, running
`:setlocal syntax=stil` after each change. Some matches use the limit
when the script loads. Use the [benchmark workloads](../codex-handoff.md#benchmark-reference)
to measure the effect on ordinary and wrapped rows.
