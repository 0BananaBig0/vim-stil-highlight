# STIL highlighting coverage

The original tables use `973dc3e` as their baseline. Follow-up checks
name their own revisions. “Kept” means the example already received the expected color.
“Fixed” identifies a changed role or a previously unrecognized form.
The [Vim tests](../tests/syntax/test_stil.vim) exercise both settings of
`g:stil_version`. An editor match cannot establish parser acceptance or
ATPG behavior.

## Header strings against 3fe4d80

At a nonzero column limit Vim can skip the opening double quote
of a Header value. The next quote can then hide later fields, History
annotations and pattern data. A literal comment opener in a string
can also start a real comment. The [regression cases](../tests/syntax/test_stil.vim)
produced 812 failed assertions in each editor on 3fe4d80.

| Rule | Evidence (printed pages) | Check |
|---|---|---|
| Character strings | IEEE 1450-1999 §6.7 p. 58 and 2023 §6.8 p. 65 | Treat a quoted segment as a unit. Allow up to 1,024 characters including both quotes. Keep the separating dot outside the string. |
| Header fields | 1999 §§9.1–9.2 p. 71 and 2023 §§9.2–9.3 pp. 77–78 | Resume Title and Source across a line break. Preserve a single quoted Date and the next field. Neither edition permits an embedded newline or NUL in Date. |
| Literal punctuation | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | Treat comments between segments as whitespace. Keep comment and annotation markers inside a quoted value literal. |
| History | 1999 §§9, 13 pp. 71, 74 and 2023 §§9, 13 pp. 77–78, 81 | Restore the block and the annotation text after the closing quote. |
| Tessent compatibility | [Tool examples](#tool-forms) | Check the following uppercase ANN, pragma kind, IddqTestPoint and vector payload in both modes. |

Independent review caught two cases in the first fix. Comments can
appear on either side of a concatenation dot, even across a line break.
A closing quote beyond the limit can also precede `Source "../tool"`.
The next opening quote in this example belongs to Source. The expanded
tests produced 344 failed assertions in Vim on d098ec5.

The checks cover direct jumps and visiting the long line before reading
the next token. Stress probes with `maxmempattern=256` included 50,000
spaces, 10,000 comments and 4,000 concatenated segments. The limit on
one segment guides the search for the closing quote. The plugin does
not diagnose oversized strings, invalid dates or duplicate headers.
The [clause matrix](#ieee-1450) separates highlighting from parser checks.

I timed the final syntax lookup after loading each buffer, using
`syntax sync fromstart` except for jumps. Each Header case ends with
`IddqTestPoint` and a vector whose payload must have the data color.
The wrapped values use 56 spaces before the quote at a 48-column
limit or 3,010 at a 3,000-column limit. These repeated headers stress
the matcher. A valid file has at most one Header. The baseline can
skip work by coloring the rest of the file as a string or comment.

Median milliseconds from nine alternating pairs using
`taskset -c 4 vim -Nu NONE -i NONE -n -es -S /dev/stdin` in Vim 9.2.

| Input | 3fe4d80 | Updated |
|---|---:|---:|
| 20,000 vectors | 227.97 | 228.56 |
| 20,000 wrapped vectors | 391.43 | 371.43 |
| 3,000 waveform rows | 43.94 | 42.67 |
| 100 jumps into 20,000 vectors | 39.70 | 44.68 |
| 40 scan calls with 96 data rows each | 58.85 | 61.02 |
| 500 one-line headers | 124.90 | 129.58 |
| 200 wrapped Title values | 51.86 | 59.81 |
| 200 wrapped Source values with literal /* | 4.92 | 63.30 |
| 40 Title values after 3,010 spaces | 264.90 | 236.41 |
| 200 Title values split after a dot | 52.62 | 72.98 |
| 200 Title examples in line comments | 57.88 | 58.19 |

Median wall time across all workloads was 2 s before and 2.03 s
after. Median peak memory was 17132 and 16808 KiB respectively.
Other tests shared the host. Small differences can be scheduling noise.
The matcher adds no file reads or subprocesses.

Starting at one column avoids retrying the prefix at every word
boundary. The matcher consumes whitespace greedily and commits
complete tokens in batches. The 40 wide Title cases took about 28 ms
less. Restoring 200 Source strings with literal comment openers cost
about 58 ms extra and 200 split values took about 20 ms longer.
The baseline skipped later statements in these cases.

## Wrapped expressions against 4968184

When an opening apostrophe fell beyond `synmaxcol`, Vim could interpret
the closing apostrophe as a new opener. A later measurement, vector or
waveform event then took the color of a name. The new tests produced
258 failed assertions on the baseline. They check both editions at
column limits 48 and 3000 and with the limit disabled.

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Quoted names, comments and annotations | 1999 §§6.5, 6.8, 13 pp. 58–59, 74 and 2023 §§6.6, 6.9, 13 pp. 65–66, 81 | Skip literal apostrophes. Preserve a quoted comment opener and punctuation inside a continued block comment. |
| Signal and timing expressions | 1999 §§6.13–6.14 pp. 61–63 and 2023 §§6.14–6.15 pp. 68–70 | Recover a skipped opener and color the closing delimiter even in column one. Keep comparisons separate from assignments. |
| SignalGroups and Termination | 1999 §§15.1, 17.1 pp. 77, 82 and 2023 §§15.2, 17.2 pp. 85, 90 | Recognize signal names within the expression and the termination value after it. |
| Timing and Spec | 1999 §§18.1, 19.1 pp. 84–86, 94 and 2023 §§18.2, 19.2 pp. 92–95, 103–104 | Restore time units and return to the waveform character list, event list or next table field. |
| Vectors and timed data | 1999 §§21.1, 21.3 pp. 100, 102 and 2023 §§21.2, 21.4 pp. 108, 110 | Return to data or event coloring after the signal expression. |
| Free-running clocks | 2023 §§14.2, 22.13–22.14 pp. 82, 116–117 | Check Gated after Period and signal names in the start and stop statements in 2023 mode. |
| Tessent measurement | [Tool forms](#tool-forms) | Keep `IddqTestPoint` as a name inside an expression and a statement after the expression. |

Each editor compared visible tokens after the first line with unlimited
width in both editions. Per edition, the cases included 80 continuations,
65 punctuation and literal cases, 21 operator cases and 35 cases where
comments pushed the opener beyond column 48. With `maxmempattern=256`,
stress checks included 50,000 spaces, 10,000 comments, 10,000 names and
4,000 completed expressions before the opener.

Independent review of 187457e found that a lookup past the column
limit could discard the enclosing syntax. A delayed semicolon or a
contraction inside a block comment could then hide the next statement.
An earlier expression could also close on the same row as a new
opener. The tests now cover each case on a direct jump and after
visiting the long line. They check the local role and the following
Tessent measurement and vector.

The [recovery rules](syntax/stil.vim.md) inspect the preceding row.
Several unfinished constructs beyond the limit can still be ambiguous.
Highlighting cannot establish whether names resolve, expressions
evaluate correctly or a tester accepts a pattern.
The [clause matrix](#ieee-1450) and [tool forms](#tool-forms) describe
the scope of the audit.

Replay times below are medians in milliseconds from nine alternating
pairs in Vim 9.2 on CPU 4. After filling each buffer and loading syntax,
I timed the final syntax lookup with synchronization from the start.
Jumps used the normal synchronization window. Each expression example
ended with a Tessent measurement and a vector. The updated version had
to return the data group for the final vector. The baseline could
miscolor that vector, so those times include incorrect work.

| Input | 4968184 | Updated |
|---|---:|---:|
| 20,000 vectors | 210.34 | 220.63 |
| 20,000 wrapped vectors | 346.49 | 363.54 |
| 3,000 waveform rows | 42.68 | 42.42 |
| 100 jumps into 20,000 vectors | 40.60 | 40.50 |
| 40 scan calls with 96 data rows each | 55.25 | 57.47 |
| 20 indented ScanCellType blocks | 235.65 | 257.74 |
| 1,000 complete Spec blocks | 524.20 | 541.17 |
| 1,000 wrapped Period expressions with visible openers | 224.03 | 243.93 |
| 400 complete Period expressions past column 48 | 117.21 | 134.78 |
| 400 wrapped Period expressions past column 48 | 162.85 | 173.04 |
| 400 wrapped Period expressions with a split comment | 137.98 | 284.41 |
| 40 wrapped Period expressions past column 3000 | 1307.71 | 314.09 |
| 1,000 adjacent comments before one opener | 36.19 | 40.96 |
| 10,000 adjacent comments before one opener | 258.10 | 286.25 |

The complete workload took 4.96 s before and 4.28 s after.
Median peak memory was 17116 and 17432 KiB respectively.
Other tests ran concurrently on the same host. Small differences
can reflect scheduling noise. No file reads or external processes
were added to syntax recovery.

A trial that checked behind every space took 8.94 s on the 40 wide
expressions. The retained matcher checks the column limit or the
beginning of a comment run. The main remaining cost is restoring
expressions containing split comments. Replaying 400 of those took
about 146 ms longer. The existing column and synchronization limits
are unchanged.

## Header detection against 59917bc

| Rule | Evidence | Result |
|---|---|---|
| Case and whitespace | IEEE 1450-1999 §§6.1–6.2 p. 55 and 2023 §§6.2–6.3 p. 62 | Accept spaces, tabs and newlines between tokens. Keep the keyword case-sensitive even with a mixed-case filename. |
| Comment boundaries | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | A line comment stops at the first newline. A block comment stops at the first closing marker. Ignore apparent declarations inside comments. |
| Leading statement | 1999 §8 p. 70 and 2023 §§8.1–8.3 pp. 76–77 | Recognize 1.0 and 2.0 at the start of an SPF file after whitespace and comments. Keep a later STIL statement from selecting the filetype. |
| Extension opener | [Tool forms](#tool-forms) | Accept a brace after the version, including a header with Design 2005. Extension compatibility is separate from the base declaration grammar. |
| Filetype choice | [Plugin requirements](requirements.md) | Retain an existing filetype on read or creation for all three suffixes. Only sniff the shared SPF suffix on read. |

With `regexpengine=1`, the old detector could consume intervening
text between two line comments and accept a later declaration.
With `maxmempattern=256` it also raised E363 on legal headers
with 8,183 spaces, an 8,170-character comment or 2,045 adjacent
comments. Each case now passes under all three engine settings.
The tests check the last permitted byte and line and the first
excluded byte and line.

Review of eda0166 found another source of false line breaks.
Vim represents embedded NUL bytes as newlines inside a line of text.
The detector now keeps those bytes distinct from actual line breaks.
They cannot end a line comment, hide a declaration on the following
line or separate STIL from its version. This is a detection safeguard
for the shared suffix. IEEE 1450-1999 §7.3 p. 70 and 2023 §7.3 p. 76
describe ASCII source files.

In Vim and gVim 9.2 the extra checks covered 330 header layouts
per engine and 1,152 suffix and filetype combinations per editor,
including repeated registration. The full plugin tests check both
language modes. File detection does not select the edition.

I measured nine alternating trials of the old detector, the same
header pattern forced to Vim's NFA engine, and the new detector.
The new pattern greedily consumes whitespace, commits at the first
comment terminator and batches up to 128 comments. A complete first
line returns immediately. The byte and line limits are unchanged.

Median times in ms use Vim 9.2 on CPU 4. Each trial ran
`taskset -c 4 vim -Nu NONE -i NONE -n -es -S /dev/stdin` with only
the detector sourced. After filling the buffer, the timed loop
cleared the local filetype and ran
`doautocmd <nomodeline> vim_stil_highlight BufRead test.spf`.
Each row used 150 detections, or 60 for the 1 MiB cases. Checks
verified the final filetype. Modelines and syntax loading were
excluded from these timings.

| Input | 59917bc | Forced NFA | Updated |
|---|---:|---:|---:|
| STIL 1.0 on one line | 2.49 | 3.36 | 3.10 |
| Line comment then a commented header | 3.74 | 4.05 | 6.45 |
| First-line declaration followed by 64 vectors | 45.53 | 37.91 | 4.77 |
| First-line declaration then a 1 MiB vector | 4.20 | 4.17 | 1.70 |
| Declaration and 1 MiB on the same line | 4.62 | 3.73 | 3.85 |
| 8,183 spaces before STIL | 82.76 | 80.60 | 8.91 |
| 2,045 adjacent comments | 60.81 | 65.77 | 55.07 |
| Block comment with 8,170 letters | 67.92 | 64.00 | 11.61 |
| Unclosed block with 8,100 stars | 66.02 | 73.87 | 33.99 |
| Unrelated text across 64 lines | 40.62 | 39.41 | 86.27 |
| Declaration on line 64 | 43.02 | 40.50 | 83.61 |

Median process time fell from 0.43 to 0.31 s. Median peak RSS
fell from 14,304 to 13,224 KiB. These inputs favor first-line
declarations and long comments. Checking 64 short lines cost about
0.27 to 0.30 ms more per file. If late headers dominate a workload,
revisit the prefix loop. Vim still copies an individual long line
before truncating it for the match.

The syntax file is unchanged. In a separate nine-pair check,
20,000 vectors took 127.09 and 136.92 ms, 20,000 wrapped vectors
217.43 and 217.61 ms, 3,000 waveform rows 25.65 and 29.28 ms and
100 jumps 28.80 and 25.31 ms. The detector does not run during
these syntax lookups. No editing speedup is claimed.

## Wrapped cell pins against a25efb0

| Rule | Evidence | Result |
|---|---|---|
| CellIn and CellOut | [Tessent scan fixtures](#tool-forms) and STARC SSTAG 6.20 PDF p. 143 | If the type is visible and the field is hidden, keep its operand a name through the semicolon. Recognize the next field and the following measurement and vector. |
| Comments and quoted names | IEEE 1450-1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Distinguish a comment before the pin from a literal `/*` in its wrapped name. Protect a leading `}` inside that name. |
| Include and Ann | 1999 §§10, 13 pp. 71–72, 74 and 2023 pp. 78–79, 81 | Preserve the block type after IfNeed and a leading comment. Ignore apparent field names in annotation text. |

The cell syntax comes from extension examples. The IEEE references
cover the surrounding language. The [clause matrix](#ieee-1450)
records the checks and limits for both editions.

On a25efb0 the new tests produced 488 failed assertions per editor.
A single runaway comment can affect many later assertions. Vim and
gVim now pass with both editions at column limits 0, 48 and 3,000.
The tests cover direct jumps and visiting each column of a long
header. Additional comparisons against unlimited highlighting cover
63 layouts of pin fields per edition. Both editors also passed
the [keyword checks](#ieee-1450) and the 12 documented Tessent
pragma kinds with both Ann and ANN. With a 256 KiB regex budget,
the probes included 50,000 spaces, 10,000 comments and 4,000 fields.

The review cases failed 104 assertions per editor on 0f80630.
A field can follow a standalone header on the row above. A pasted
example can also end with an unfinished field just before a comment
or annotation closer. The new checks preserve the following vector
in both cases. For a pasted example, this depends on seeing the new
block on the same row as the closer. If that evidence and the
surrounding syntax state are both missing, the pin role is ambiguous.

The old prefix check could retry the same indentation one space at
a time when a comment rule failed. A greedy atomic match consumes
that run once. Recovery uses the preceding field row and, for a split
header, the row just above it. It adds no file access.

The comparison used nine alternating pairs on CPU 4 in Vim 9.2.
The table gives median replay times in ms. In the first two workloads,
56 spaces separate the opening brace from CellIn at a 48-column limit.
The next row starts with a pin named CellOut followed by a real
CellOut field. The comment variant adds a TODO and a closing marker
before the pin. The third workload places a header and an open
comment after 3,010 spaces at a limit of 3,000. The remaining inputs
repeat the [previous comparison](#scan-cell-definitions-against-e40d941).

| Workload | a25efb0 | Updated |
|---|---:|---:|
| 400 wrapped pins | 77.79 | 102.42 |
| 400 wrapped pins after comments | 89.80 | 192.67 |
| 20 indented headers with comments | 833.44 | 131.90 |
| 1,000 visible cell definitions | 134.04 | 147.11 |
| 400 hidden cell definitions | 116.89 | 120.14 |
| 400 definitions with a comment | 206.41 | 153.80 |
| 400 definitions with a pragma | 237.63 | 194.11 |
| 40 hidden definitions at limit 3,000 | 243.07 | 252.28 |
| 400 annotations before the brace | 166.24 | 166.19 |
| 400 annotations inside the brace | 198.73 | 208.46 |
| 1,000 ordinary annotations | 41.36 | 44.93 |
| 400 inherited tables | 117.26 | 113.78 |
| 400 master clock lists | 202.54 | 202.24 |
| 400 braced cell lists | 174.33 | 176.30 |
| 1,000 ordinary scan chains | 192.93 | 189.01 |
| 400 comments after a qualifier | 113.71 | 112.90 |
| 400 wrapped quoted names | 90.36 | 84.79 |
| 400 split Selector references | 82.74 | 81.75 |
| 400 split Category references | 84.35 | 87.61 |
| 400 split Procedures references | 101.65 | 89.95 |
| 400 split SignalGroups references | 91.14 | 97.07 |
| 400 split MacroDefs references in entries | 140.37 | 137.32 |
| 40 long Selector references | 184.42 | 189.54 |
| 20 dense reference lines | 90.44 | 92.38 |
| 1,500 short PatternExec blocks | 123.73 | 124.45 |
| 1,500 Procedures blocks | 137.30 | 136.74 |
| 40 scan calls | 31.71 | 29.94 |
| 20,000 vectors | 111.36 | 112.40 |
| 20,000 wrapped vectors | 196.61 | 186.13 |
| 3,000 waveform rows | 21.18 | 22.68 |
| 100 vector jumps | 23.77 | 21.29 |
| 100 typed cell jumps | 31.18 | 29.55 |
| 100 quoted pin jumps | 39.79 | 37.44 |
| 100 indexed cell jumps | 51.13 | 50.10 |


For 20 deeply indented headers with comments, median replay time
fell by about 84%. The hidden-header comment and pragma cases also
improved. Recovering a wrapped pin added about 0.06 ms per field
and about 0.26 ms with an intervening comment. The baseline missed
the pin role in both cases. Simple vectors took about 1% longer and
wrapped vectors about 5% less time. Median process time fell from
5.36 to 4.61 s and median peak RSS fell from 17,936 to 17,640 KiB.
These workloads deliberately include long indentation. Their combined
time depends on the mix of inputs.

## Scan cell definitions against e40d941

| Rule | Evidence | Result |
|---|---|---|
| Pin fields and inversion | [Tessent scan fixtures](#tool-forms) and STARC SSTAG 6.20 PDF p. 143 | Restore CellIn and CellOut after a hidden ScanCellType header. Keep the quoted master pin, colon, inversion and pin name in the definition. Release the next measurement and vector. |
| Comments and names | IEEE 1450-1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Distinguish a real comment from `/*` in a wrapped name. Leave cell-like labels and examples inside protected text alone. |
| Include and Ann | 1999 §§10, 13 pp. 71–72, 74 and 2023 pp. 78–79, 81 | Keep a leading Include, annotation or Tessent pragma in the definition, even if the first pin appears after a multiline comment. |
| Vector and Condition | 1999 §§21–22.3 pp. 100–104 and 2023 pp. 108–112 | Keep the assignment data in consecutive V and C statements across batch boundaries. Check the following standalone IddqTestPoint. |

ScanCellType is an extension. The combination of vendor and STARC
examples tests compatibility in Vim. The IEEE clauses establish the
surrounding lexical conventions. See the [clause matrix](#ieee-1450)
and the [tool examples](#tool-forms) for the separate sources.

The new tests exposed 1,332 failed assertions per editor on e40d941.
A single open comment or string can account for many later failures.
Both editors passed in both modes at column limits 0, 48 and 3,000.
Additional checks compared long prefixes with unlimited replay,
including wrapped names and prior definitions. Stress tests used
a 256 KiB regex budget, 50,000 spaces, 10,000 comments or name
segments and 4,000 leading annotations, Includes or fields. Direct
jumps over comments and annotations up to 800 lines also passed.

Review of 0000b31 exposed three cases. A leading `}` inside a
wrapped pin stays quoted. A pending pin field can use CellOut as a
name until the semicolon. After Vim visits every column of a long
line, a bare closing marker following simple pin rows can identify
a pasted example inside a comment, annotation or string.

A stress test on 64 vectors with 15 commented assignment rows per
vector exposed Vim error E363 at 256 KiB. Matching each additional
vector body atomically keeps earlier rows off the regex stack. This
test now passes along with the cell cases in both editors.

I compared greedy batches of 16 and 32 simple vectors with the
atomic match in seven alternating pairs. Median time for 20,000
vectors fell from 169.85 to 147.54 ms. For 20,000 wrapped vectors
it fell from 295.64 to 255.14 ms. The separate Cap and call limits
are unchanged. The larger batch adds no file access.

The full comparison used nine alternating pairs on CPU 4 in Vim 9.2
with the suites idle. The table gives median replay times in ms.
Each cell definition ends with CellIn and an inverted CellOut.
Hidden headers follow 56 spaces at a 48-column limit or 3,010 spaces
at a 3,000-column limit. The comment and pragma rows place two extra
lines before the pins. I checked the property, pin name and data in
the following vector. The remaining inputs repeat the [previous
comparison](#scan-annotations-against-336710e).

| Workload | e40d941 | Updated |
|---|---:|---:|
| 1,000 visible cell definitions | 141.34 | 159.62 |
| 400 hidden cell definitions | 92.67 | 136.47 |
| 400 definitions with a comment | 73.16 | 216.83 |
| 400 definitions with a pragma | 87.33 | 251.79 |
| 40 hidden definitions at limit 3,000 | 203.48 | 262.06 |
| 400 annotations before the brace | 149.26 | 175.46 |
| 400 annotations inside the brace | 186.53 | 201.67 |
| 1,000 ordinary annotations | 48.10 | 49.15 |
| 400 inherited tables | 109.60 | 118.47 |
| 400 master clock lists | 193.23 | 220.72 |
| 400 braced cell lists | 171.36 | 178.29 |
| 1,000 ordinary scan chains | 190.19 | 193.60 |
| 400 comments after a qualifier | 112.16 | 112.21 |
| 400 wrapped quoted names | 84.87 | 96.31 |
| 400 split Selector references | 85.85 | 87.55 |
| 400 split Category references | 80.39 | 90.58 |
| 400 split Procedures references | 88.70 | 99.25 |
| 400 split SignalGroups references | 86.06 | 100.47 |
| 400 split MacroDefs references in entries | 139.79 | 147.76 |
| 40 long Selector references | 176.26 | 213.81 |
| 20 dense reference lines | 84.21 | 100.21 |
| 1,500 short PatternExec blocks | 145.65 | 140.19 |
| 1,500 Procedures blocks | 137.98 | 162.52 |
| 40 scan calls | 31.92 | 37.82 |
| 20,000 vectors | 134.35 | 126.15 |
| 20,000 wrapped vectors | 206.38 | 210.94 |
| 3,000 waveform rows | 24.87 | 24.28 |
| 100 vector jumps | 21.16 | 26.75 |
| 100 typed cell jumps | 32.16 | 31.67 |
| 100 quoted pin jumps | 41.86 | 41.86 |
| 100 indexed cell jumps | 58.88 | 52.74 |

Against e40d941, plain vectors took about 6% less time and wrapped
vectors took about 2% more. Recovering cell definitions with comments
and pragmas added about 0.36 and 0.41 ms per definition. A hidden
header after 3,010 spaces added about 1.46 ms. Median process time
rose from 3.74 to 4.52 s and median peak RSS from 17,176 to 17,396 KiB.
These results favor the larger batch on simple vectors. They also
show an overall cost for the added recovery checks. Revisit prefix
scanning if long hidden headers are common in production.

## Scan annotations against 336710e

| Rule | Evidence | Highlighting result |
|---|---|---|
| Ann text | 1999 §13 p. 74 and 2023 §13 p. 81 | Stop at the first `*}`. Ignore a pasted scan example in ordinary annotation text. |
| Scan references | 1999 §20.1 pp. 98–99 and 2023 §20.2 pp. 106–107 | Distinguish lists from single ScanIn and ScanOut operands. Release a completed list before the next property, measurement or vector. |
| Braced ScanCells and ANN | [Tool examples](#tool-forms), STARC SSTAG 6.20 PDF pp. 141–146 and [Tessent pragmas](#split-tessent-pragmas-against-966ba93) | Preserve the pragma option and both cell types after a hidden scan header, including when earlier fields or comments fill the visible line. |

IEEE §13 allows Ann where a statement may appear. An annotation
between a keyword and its brace is an extra compatibility test.
The combined examples do not establish Siemens parser acceptance.

The focused tests exposed 136 incorrect cell types per editor on
336710e. Both editions passed at column limits 0, 48 and 3,000
after the fix. Independent review found that a complete inline Ann
before a multiline ANN could make both cell types look like statements.
The expanded tests caught 48 incorrect roles per editor on fa42e68.
Both orders now share the matcher for complete inline annotations.

Separate probes with a 256 KiB regex budget included
800-line annotations, 50,000 spaces, 10,000 adjacent comments and
4,000 preceding fields. The [clause checks](#ieee-1450) still cover
115 vocabulary entries in 1999 and 125 in 2023. I also rechecked all
12 documented pragma kinds in both modes.

A keyword check now skips unrelated reference rules before Vim
replays a long statement prefix. During development, three
alternating pairs of the reference, scan and annotation workloads
took a median 3.01 seconds with the check and 3.35 seconds without it.
The check only rejects candidates. A match still needs the complete
prefix, including quoted text and comments.

I ran nine alternating pairs in Vim 9.2 on CPU 4 with the test
suites idle. Times are medians in milliseconds. Each new scan case
starts after six ScanLength fields at a 48-column limit. The first
places Ann before the brace and the second places a Tessent variable
pragma inside the list. Both check the cell type and a following
vector. The ordinary annotations span three lines. Other workloads
repeat the [previous comparison](#inheritance-and-scan-references-against-9e2aba6).

| Workload | 336710e | Updated |
|---|---:|---:|
| 400 annotations before the brace | 59.50 | 160.13 |
| 400 annotations inside the brace | 79.97 | 183.93 |
| 1,000 ordinary annotations | 29.02 | 43.95 |
| 400 inherited tables | 125.79 | 112.52 |
| 400 master clock lists | 232.69 | 191.20 |
| 400 braced cell lists | 194.78 | 172.57 |
| 1,000 ordinary scan chains | 191.27 | 192.18 |
| 400 comments after a qualifier | 116.09 | 107.65 |
| 400 wrapped quoted names | 106.08 | 81.28 |
| 400 split Selector references | 80.94 | 80.42 |
| 400 split Category references | 84.99 | 79.84 |
| 400 split Procedures references | 93.94 | 83.77 |
| 400 split SignalGroups references | 97.04 | 83.48 |
| 400 split MacroDefs references in entries | 145.15 | 133.73 |
| 40 long Selector references | 192.61 | 185.44 |
| 20 dense reference lines | 80.33 | 82.47 |
| 1,500 short PatternExec blocks | 123.37 | 132.02 |
| 1,500 Procedures blocks | 135.48 | 142.00 |
| 40 scan calls | 29.93 | 32.80 |
| 20,000 vectors | 117.82 | 138.70 |
| 20,000 wrapped vectors | 203.06 | 209.25 |
| 3,000 waveform rows | 20.84 | 21.94 |
| 100 vector jumps | 21.72 | 21.80 |
| 100 typed cell jumps | 30.53 | 30.21 |
| 100 quoted pin jumps | 38.69 | 40.94 |
| 100 indexed cell jumps | 54.29 | 56.09 |

Recovering the previously missed annotations added about 0.25 ms
per list before the brace and 0.26 ms inside it. The clock lists
and braced lists with comments took about 18% and 11% less time.
Ordinary annotations and simple vectors took longer. Median time for
the full comparison went from 3.17 to 3.13 s and median peak RSS
from 17,044 to 17,680 KiB. The small overall difference is within
run-to-run variation.

## Inheritance and scan references against 9e2aba6

| Rule | Evidence | Result |
|---|---|---|
| Timing table inheritance | 1999 §18.1 pp. 84–85 and 2023 §18.2 pp. 92–93 | Preserve the table name after an optional timing domain, dot or comment. Recover a wrapped quoted name and stop at its closing quote. |
| Scan endpoints | 1999 §20.1 pp. 98–99 and 2023 §20.2 pp. 106–107 | Keep `ScanIn` and `ScanOut` operands as names after a long prefix. Keep a following measurement separate. |
| Scan clock and cell lists | Same scan clauses | Restore the unfinished list after a multiline comment even when earlier statements or comments cross the column limit. Stop at the semicolon. |
| Comment markers in names | 1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Treat `/*` within a quoted operand as text. Preserve a subsequent statement and vector. |
| Scan inheritance | Existing [Design 2005 fixture](#design-2005-extensions) for §14.1 | Apply the same name handling to `InheritScanStructures` in both modes. |
| Braced ScanCells | [Tessent compatibility fixtures](#tool-forms) and STARC SSTAG 6.20 PDF pp. 141–146 | Allow a comment before the opening brace or between records. Keep the second record in the list, including after `ANN`. These combinations exercise highlighting. Vendor acceptance remains unverified. |

The focused test produced 448 failed assertions per editor on the
baseline. Both editions passed after the fix at limits 0, 48 and
3,000. A missed closing quote can cause several failures. Separate
comparisons of 336 timing and scan layouts per edition and editor
matched unlimited highlighting at the sampled positions with a
48-column limit. A 256 KiB regex budget covered 50,000 spaces,
10,000 adjacent comments, 10,000 names or 4,000 typed cell records.

Independent review found three more cases on `583c531`. After a
hidden comment, accept additional block and line comments before a
Tessent list brace. Keep the optional STARC `Pseudo` type after a
completed ScanOut pin (SSTAG 6.20 PDF p. 146). Match through the
first annotation closer without exhausting Vim’s regex memory.
Tests cover a 10,000-character annotation and quoted, dotted and
plain pin names. Direct jumps spanning 20, 160 and 800 lines also
passed in both editions with limits 48 and 3,000.

I ran nine alternating pairs in Vim 9.2 on CPU 4 with the editor
suites idle. The table gives median replay times in milliseconds.
The inheritance rows placed 56 spaces before `InheritWaveformTable lib.`
at a 48-column limit. The clock cases followed 15 adjacent comments.
The braced cell cases followed six scan fields. Both lists contained
a wrapped comment. The ordinary chains used three lines with a length,
input, output and master clock. I checked the target role on each
revision and the data in a following vector. The remaining workloads
reuse the [multiline reference comparison](#multiline-references-against-76848de).

| Workload | 9e2aba6 | Updated |
|---|---:|---:|
| 400 inherited tables | 104.15 | 106.66 |
| 400 master clock lists | 105.81 | 217.18 |
| 400 braced cell lists | 55.79 | 187.32 |
| 1,000 ordinary scan chains | 172.72 | 180.16 |
| 400 comments after a qualifier | 106.35 | 110.65 |
| 400 wrapped quoted names | 87.89 | 85.83 |
| 400 split Selector references | 75.27 | 76.50 |
| 400 split Category references | 79.34 | 78.13 |
| 400 split Procedures references | 87.81 | 87.75 |
| 400 split SignalGroups references | 87.51 | 84.12 |
| 400 split MacroDefs references in entries | 132.54 | 130.00 |
| 40 long Selector references | 183.79 | 178.04 |
| 20 dense reference lines | 73.58 | 75.45 |
| 1,500 short PatternExec blocks | 119.14 | 125.76 |
| 1,500 Procedures blocks | 117.91 | 130.53 |
| 40 scan calls | 28.34 | 27.42 |
| 20,000 vectors | 113.09 | 117.36 |
| 20,000 wrapped vectors | 182.73 | 185.71 |
| 3,000 waveform rows | 20.76 | 21.62 |
| 100 vector jumps | 19.63 | 19.91 |
| 100 typed cell jumps | 29.02 | 28.17 |
| 100 quoted pin jumps | 37.63 | 35.98 |
| 100 indexed cell jumps | 52.26 | 49.98 |

The 23 workloads took a median of 2.36 seconds on the baseline
and 2.66 seconds after the fix, including editor startup (12.7%
longer). Peak RSS medians were 17,292 and 17,400 KiB. The largest
cost came from restoring lists that the baseline stopped tracking.
For example, 400 braced lists took 187 ms versus 56 ms. Revisit
the repeated comment checks if these layouts dominate real files.

The matcher checks the previous newline and looks for `Scan`
before parsing a long prefix. A five-pair trial of the fix took
2.84 seconds with this check versus 2.77 without it. I kept the
check for dense lines unrelated to scan operations. In a separate
seven-pair trial, 12 split Selector references after 250 Selector
statements each took 59.20 ms with the check versus 64.21 without.
With 300 preceding comments each, the same comparison took 117.70
versus 125.67 ms. These trials used a 48-column limit. The shortcut
adds no file access and keeps the 1,024-line sync window unchanged.

## Multiline references against 76848de

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Block comments | 1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Keep the pending name through blank lines and the first `*/`, including a closer in column one. |
| Quoted names | Same lexical clauses | Protect a semicolon or statement inside a wrapped segment when the opening quote is hidden. Resume a dotted name after its closing quote. The forward search is bounded by the 1,024-character string limit. |
| References and definitions | [Clause and page matrix below](#split-domain-references-against-0ecf2b8) | Check the continuing reference or header, a subsequent standalone statement and the next vector. Call and Macro can also take an argument block. |
| Tessent | [Tool forms](#tool-forms) and [pragma examples](#split-tessent-pragmas-against-966ba93) | Preserve the role of `IddqTestPoint` as a name, comment, string or measurement after `ANN`. These combinations test the editor. |

The focused regression produced 392 failed assertions per editor on
the baseline and zero after the fix across both editions and column
limits 0, 48 and 3,000. One missed quote can affect several checks.
Separate comparisons of sampled tokens at limits 48 and 0 agreed in
both editors and editions for 192 multiline reference layouts, 192
dense or split layouts, 192 immediate closers and 120 definitions.
Independent review added cases with an example inside an existing
comment, a literal `/*` inside a name and a closing quote and dot
past the limit. These exposed 56 failures per editor on `4bcd207`.
The fix keeps the outer comment active and resumes the next name.

Stress cases used a 256 KiB regex budget, 50,000 leading spaces, an
800-line comment and 490 short lines in a quoted name. These checks
replayed from the start. Separate jumps spanning 20, 160 and 800
lines passed with the normal 1,024-line synchronization window.
Jumping farther than that window can still lose context.

Vim 9.2 medians in milliseconds used nine alternating pairs on CPU 4.
The editor suites were idle. Each split reference used 56 spaces
before the keyword and a dotted prefix at a 48-column limit. The long
case used 3,010 spaces at 3,000 columns. The dense case used 250
Category statements before each split Selector. Each checked the
target and the following vector. Two new cases put `IddqTestPoint;`
inside a four-line comment after `W lib.` or quoted text after
`Selector`. The baseline lost the following vector in the quoted case.
Both runs checked each expected result for their revision.

| Workload | 76848de | Updated |
|---|---:|---:|
| 400 comments after a qualifier | 46.50 | 101.95 |
| 400 wrapped quoted names | 55.87 | 95.93 |
| 400 split Selector references | 74.81 | 72.29 |
| 400 split Category references | 71.29 | 75.95 |
| 400 split Procedures references | 78.61 | 78.42 |
| 400 split SignalGroups references | 80.46 | 82.35 |
| 400 split MacroDefs references in entries | 115.85 | 123.98 |
| 40 long Selector references | 151.28 | 171.75 |
| 20 dense reference lines | 58.84 | 77.14 |
| 1,500 short PatternExec blocks | 114.49 | 112.32 |
| 1,500 Procedures blocks | 119.58 | 110.36 |
| 40 scan calls | 27.65 | 26.92 |
| 20,000 vectors | 118.70 | 114.78 |
| 20,000 wrapped vectors | 183.89 | 186.74 |
| 3,000 waveform rows | 19.50 | 19.64 |
| 100 vector jumps | 20.65 | 17.75 |
| 100 typed cell jumps | 26.24 | 27.21 |
| 100 quoted pin jumps | 38.43 | 34.24 |
| 100 indexed cell jumps | 49.72 | 46.69 |

Median wall time for the 19 workloads rose from 1.75 to 1.84 seconds
(5.1%). Median peak RSS fell from 17,236 to 17,088 KiB. Replacing 20
fixed-depth comment checks with five regions and five immediate
closer matches supports longer comments. The extra checks for hidden
openers cost time, especially in the two new workloads. With both
suites running, a separate nine-pair comparison took 2.95 versus
3.24 seconds (9.8% longer for the updated rules).

We also tried searching backward for the keyword before parsing the
prefix. With the suites idle, this took 2.68 seconds versus 2.46 for
the simpler marker checks across seven alternating pairs. We kept
the marker checks. Compare times within each trial because machine
load varied. Wall times include editor startup.

## Split domain references against 0ecf2b8

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Names and quoted segments | 1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Recover the next segment after a hidden qualifier, dot or comment. Protect punctuation inside a quoted segment that closes on the next line. |
| PatternExec | 1999 §16.1 p. 81 and 2023 §§16.2–16.3 pp. 88–89 | Keep Category, Selector, Timing and PatternBurst operands as names. |
| PatternBurst and PatList | 1999 §§17.1–17.2 pp. 82–83 and 2023 §§17.2–17.3 pp. 89–91 | Recover SignalGroups, MacroDefs, Procedures and ScanStructures references at burst and entry level. |
| Named blocks | 1999 §§16.1, 23.1 pp. 81, 108 and 2023 §§16.2, 23.2 pp. 88, 117 | Preserve quoted PatternExec and Pattern headers when the opening quote is hidden. |
| SignalGroups | 1999 §15.1 p. 77 and 2023 §15.2 p. 85 | A brace after a split domain name opens a group definition. Keep the assignment and expression inside the block. |
| Spec and Selector | 1999 §19 pp. 94–96 and 2023 §§19.2–19.3 pp. 103–104 | Preserve the definition after a hidden keyword. In `ScanEnable Typ;` the first word is the variable and the second is the selection. |
| Procedures and MacroDefs | 1999 §§24.1–24.3 pp. 110–111 and 2023 §§24.2–24.4 pp. 119–120 | Recover a definition and distinguish a routine name from a subsequent standalone statement after a hidden closing brace. |
| Tessent collisions | [Tool forms](#tool-forms) and Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE and STIL_ANNOTATION_INTERVAL | Use IddqTestPoint as a name, quoted content and standalone measurement. Check ANN and TESSENT_PRAGMA before references. These combined layouts are editor tests. |

The new assertions run in both editions with column limits 0, 48 and
3,000. A separate comparison sampled token starts at limit 48 against
unlimited replay. Each row counts layouts with at least one difference
per edition and editor. A lost quote can affect subsequent lines.

| Layouts | Cases | Baseline differences | Updated |
|---|---:|---:|---:|
| Eight reference keywords in three contexts | 132 | 83 | 0 |
| Comments, qualifiers and annotations | 192 | 162 | 0 |
| Leading punctuation and comments | 132 | 103 | 0 |
| Definitions and following statements | 120 | 52 | 0 |
| Opening brace in column one | 60 | 6 | 0 |
| Protected text and completed references | 96 | 0 | 0 |
| Quoted text containing a semicolon | 60 | 60 | 0 |
| Qualifier after a closing quote | 60 | 60 | 0 |
| Closing quote in column one | 60 | 60 | 0 |
| Definitions after a hidden opening quote | 40 | 40 | 0 |

The last row covers an independent review finding. When the keyword
is hidden too, the closing quote needs to restore the block type.
When Vim has seen the keyword, its header already handles the body.

Stress tests used 50,000 spaces, 10,000 adjacent comments, 10,000
qualified segments or 10,000 preceding references at a 256 KiB
pattern memory limit. Recovery uses local evidence. A quote hidden
more than one line before its closer, a comment spanning more than
two following lines or a jump beyond the synchronization window can
still lose context. Syntax groups do not resolve domain names.

Vim 9.2 medians in milliseconds used nine alternating pairs on CPU 4.
Other checks ran concurrently. Each split reference used 56 spaces
before the keyword and a dotted prefix at a 48-column limit. The long
case used 3,010 spaces at 3,000 columns. The dense case used 250
Category statements before each split Selector. Each checked the
target role on its revision and the data in a following vector.

| Workload | 0ecf2b8 | Updated |
|---|---:|---:|
| 400 split Selector references | 119.71 | 144.57 |
| 400 split Category references | 125.99 | 142.86 |
| 400 split Procedures references | 129.60 | 149.40 |
| 400 split SignalGroups references | 133.31 | 160.09 |
| 400 split MacroDefs references in entries | 208.58 | 229.76 |
| 40 long Selector references | 269.89 | 275.94 |
| 20 dense reference lines | 113.08 | 113.45 |
| 1,500 short PatternExec blocks | 237.64 | 234.30 |
| 1,500 Procedures blocks | 233.46 | 226.33 |
| 40 scan calls | 48.08 | 51.60 |
| 20,000 vectors | 214.04 | 217.57 |
| 20,000 wrapped vectors | 346.90 | 362.51 |
| 3,000 waveform rows | 39.56 | 39.07 |
| 100 vector jumps | 35.78 | 37.26 |
| 100 typed cell jumps | 51.10 | 51.54 |
| 100 quoted pin jumps | 64.68 | 71.16 |
| 100 indexed cell jumps | 87.26 | 94.41 |

The extra recovery increased median wall time from 2.83 to 3.09
seconds. Median peak RSS rose from 16,680 to 16,868 KiB. Most split
references took longer. A separate three-pair trial during development
compared two versions of the fix under a different load. Matching
simple names directly and skipping definition checks for those
references reduced median wall time from 2.22 to 1.94 seconds.
A trial with redundant string registration nearly doubled wrapped
vector replay time and was discarded.

## Split Tessent pragmas against 966ba93

| Rule | Evidence | Result |
|---|---|---|
| Annotation boundaries | IEEE 1450-1999 §13, printed p. 74 and IEEE 1450-2023 §13, printed p. 81 | Attached and separated markers keep their surrounding annotation. The first `*}` ends it. Check Stop and vector data immediately afterward. |
| Include and IfNeed | 1999 §10 pp. 71–72 and 2023 §10 pp. 78–79 | Checked the filename, conditional block name and following vector in the same surrounding contexts as Ann. |
| Marker and kind | [Tessent examples](#tool-forms) and [IJTAG variable annotations](#nested-includes-and-consecutive-annotations) | Restore a kind after a marker on a separate line with intervening blank lines. Keep a marker in ordinary text or a quoted value inside that text. |
| Wrapped values | Plugin compatibility fixtures for the 12 documented pragma kinds | If the marker, kind or option overlaps `synmaxcol`, count subsequent pairs of quotes greedily. An unmatched opening quote protects option names on the next line until the value ends. |
| Consecutive records | 2023 §13.1 p. 81 and synthetic Ann and ANN sequences | Replay up to 32 simple records of two to four lines together. Longer records and embedded asterisks use ordinary syntax rules. Check records on both sides of the batch boundary. |

The layout tests exercise editor behavior. The IEEE clauses describe
the surrounding statements. The vendor manuals supply examples, without
establishing acceptance of every synthetic line break or combination.

Vim and terminal gVim each found 56 incorrect roles on the baseline
with the new assertions. Both passed with the revised rules at column
limits 0, 48 and 3,000 in both editions. In a separate comparison,
each layout below counts once if any sampled visible token start at
limit 48 disagrees with unlimited replay. Counts are per edition and editor.

| Layout | Cases | Baseline mismatches | Updated |
|---|---:|---:|---:|
| Blank lines and hidden fields | 112 | 44 | 0 |
| Indentation through each field, including option names | 396 | 117 | 0 |
| Split or attached markers and repeated marker text | 396 | 69 | 0 |
| Opener and quote positions on one line | 396 | 0 | 0 |

Additional checks varied all 12 kinds in 432 layouts per edition.
Independent review identified three collisions in the first revision.
The final checks protect a multiline value before batching options,
handle the last byte inside a UTF-8 character, and retain the color
of an option at that byte even when the kind is absent. A further
960 layouts per edition varied multibyte text, combining characters,
repeated markers and omitted kinds. These are editor stress tests.
With `maxmempattern=256` KiB, stress cases included 50,000 spaces,
16,000 quote pairs and a sequence of 132 mixed records. The existing
1,024-line synchronization limit still applies on a cold jump.

Vim 9.2 replay medians in milliseconds used nine alternating pairs
on CPU 4 with in-memory buffers. Other checks ran concurrently.
The pragma workloads used a 48-column limit and either 44 spaces
for an overlapping field or 56 for a hidden one. The long case
used 3,010 spaces at a limit of 3,000. Each replay checked the final
record and a following vector.

| Workload | 966ba93 | Updated |
|---|---:|---:|
| 500 hidden markers after a blank line | 143.95 | 78.53 |
| 500 hidden kinds on a separate line | 117.48 | 86.71 |
| 500 kinds crossing the limit | 115.52 | 92.12 |
| 500 option names crossing the limit | 175.62 | 99.60 |
| 40 long hidden kinds | 39.37 | 60.90 |
| 3,000 two-line pragmas | 474.78 | 512.03 |
| 3,000 single-line pragmas | 49.73 | 49.68 |
| 3,000 three-line pragmas | 905.10 | 502.91 |
| 40 scan calls | 75.34 | 77.96 |
| 20,000 vectors | 325.68 | 323.20 |
| 20,000 wrapped vectors | 526.18 | 523.73 |
| 3,000 waveform rows | 60.87 | 57.16 |
| 100 vector jumps | 54.14 | 50.46 |
| 100 typed cell jumps | 76.24 | 74.72 |
| 100 quoted pin jumps | 97.62 | 93.26 |
| 100 indexed cell jumps | 138.37 | 132.12 |

Median wall time across the combined workloads fell from 3.89 to
3.47 seconds. Median peak RSS rose from 16,864 to 17,072 KiB.
Batching helped repeated three-line records. Two-line pragmas took
longer. The UTF-8 boundary check adds work on long indented lines,
particularly at a limit of 3,000. Small differences on unrelated
workloads may reflect system load.

## Split statement targets against 1d8a3e6

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments and name segments | 1999 §§6.5–6.8 pp. 58–59 and 2023 §§6.6–6.9 pp. 65–66 | Keep the next segment in the name when the qualifier or its final dot falls beyond `synmaxcol`. Check a quoted segment and comments on either side of a dot. |
| Start and Stop | 1999 §§17.1–17.2 pp. 82–83 and 2023 §§17.2–17.3 pp. 89–91 | Restore the pattern label reference. A complete Stop statement with a semicolon leaves the next statement alone. |
| Labels, W, WaveformTable and Goto | 1999 §§22, 22.2, 22.8 pp. 103–104, 107 and 2023 pp. 111–112, 115 | Skip a preceding label and earlier complete statements. Preserve the target name across a line break. |
| Call and Macro | 1999 §§22.4–22.5 p. 105 and 2023 p. 113 | Restore a named target or the argument block after a hidden name. Confirm vector data and the statement after the call. |
| ScanChain | 1999 §22.12 p. 108 and 2023 p. 116 | Restore a wrapped chain name. Check both a semicolon reference and a braced definition. |
| Clock start and stop | 2023 §§22.13–22.14 pp. 116–117 | Restore split clock references in 2023 mode only. |
| Tessent | [Tool forms](#tool-forms) and Tessent Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE and STIL_ANNOTATION_INTERVAL | Keep IddqTestPoint as a target name and highlight it as a standalone measurement statement. Check ANN and TESSENT_PRAGMA alongside references, including a path or quoted value before the closing marker. |

The syntax tests cover limits of 0, 48 and 3,000. Additional checks
compared sampled token starts in the two lines after a header with
unlimited replay. They covered 2,082 layouts in 1999 mode and 2,339
in 2023 mode, including isolated fragments and repeated controls.
Another 35 cases per edition varied intervening comments and blank
lines. Stress checks with `maxmempattern=256` used 50,000 spaces, a
60,000-space comment, 10,000 dotted segments, 10,000 statements or
10,000 comments.

Recovery checks the previous line. A block comment that begins beyond
the limit can close on either of the next two lines. Longer hidden
comments or a name split across several invisible lines can still lose
the target context. Names and labels are highlighted without resolving
their definitions.

In each editor the new assertions found 256 name and 16 argument
color errors on the baseline. The revised rules passed these checks.
The table gives Vim 9.2 medians in milliseconds from nine alternating
pairs on CPU 4 using `vim -Nu NONE -i NONE -n -es -S /dev/stdin`
with in-memory buffers. Other checks ran concurrently on separate
cores. Each hidden reference used 56 spaces at a 48-column limit
except for the 3,000-column test with 3,010 spaces.

| Workload | 1d8a3e6 | Updated |
|---|---:|---:|
| 500 hidden ScanChain statements | 75.42 | 103.18 |
| 500 hidden Goto statements with a qualifier | 73.64 | 110.25 |
| 500 hidden Macro statements with arguments | 96.11 | 152.47 |
| 500 calls with a hidden target before the argument block | 75.08 | 132.43 |
| 40 hidden WaveformTable statements at 3,000 columns | 188.96 | 231.80 |
| 3,000 ordinary W references | 74.71 | 83.92 |
| 3,000 labeled Goto statements | 203.03 | 180.80 |
| 3,000 standalone IddqTestPoint statements | 122.54 | 109.98 |
| 20,000 vectors | 152.22 | 157.80 |
| 20,000 wrapped vectors | 241.64 | 239.07 |
| 3,000 waveform rows | 26.54 | 30.39 |
| 100 jumps in 20,000 vectors | 27.49 | 26.86 |

The combined run, including 40 scans and jumps in scan and pin lists,
took 1.85 and 2.03 seconds with median peak memory of 17,252 and
16,936 KiB. Recovering hidden names and arguments costs extra work.
In a separate nine-pair comparison with the corrected matcher, checking
the previous line break before scanning the header reduced the median
for standalone IddqTestPoint from 154.35 to 126.51 ms and for labeled
Goto from 260.14 to 211.93 ms. The combined median changed from 2.36
to 2.31 seconds. The measurements show no clear overall speedup.

## Termination overrides against 1d9b3b4

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments, names and annotations | 1999 §§6.5–6.8, 13 pp. 58–59, 74 and 2023 §§6.6–6.9, 13 pp. 65–66, 81 | Keep lookalike headers in quoted titles, block and line comments, Ann and ANN. Accept annotations before an override. |
| Signal targets | 1999 §6.14 p. 63 and 2023 §6.15 p. 70 | Preserve qualified names, indices and quoted signal expressions in the recovered list. |
| Signal and group attributes | 1999 §§14.1, 15.1 pp. 75, 77–78 and 2023 §§14.2, 15.2 pp. 82, 85–86 | A single termination value without an opening brace leaves the next attribute in scope. |
| PatternBurst | 1999 §17.1 p. 82 and 2023 §17.2 pp. 89–90 | Recover a hidden opening brace after Termination. A signal named ScanEnable no longer takes over the following value. Check all four termination constants. |
| PatList | Same clauses | Restore each missing level separately. The first brace closes Termination, the second closes the entry and the next name belongs to PatList. |
| Tessent | [Tool forms](#tool-forms) and Tessent Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE and STIL_ANNOTATION_INTERVAL | Check ANN, TESSENT_PRAGMA and IddqTestPoint inside and after the lists. |

In each edition, 90 basic layouts and 100 layouts with qualified entry
names or earlier overrides, comments and annotations matched unlimited
replay at the sampled token starts within 48 columns. These checks include
isolated fragments. Direct jumps to the last of 1,200 override rows
matched replay for ten layouts with inline exits and ten with split
exits. Stress checks used a 256 KiB regex budget with 50,000 spaces,
10,000 comments, a 60,000-space comment or 10,000 hidden entries.

Review checks also covered earlier entries, comments before a brace
or just after it, and a hidden second closing brace. Vector controls
at file offsets 0 and 1,200 check a procedure ending in IddqTestPoint
and a field named PatList followed by numeric data.

The jump heuristic needs two to eight complete rows and a recognizable
exit beyond line 1,024. Mid-list jumps and entries at EOF can still lose
context. A procedure or vector with the same tokens and following block
as a burst can remain ambiguous. Hidden headers use a flat statement scan
with one optional domain on the pattern entry. The highlighter cannot
validate name resolution or termination legality.

Vim 9.2 medians in milliseconds over nine alternating pairs on CPU 4
using `vim -Nu NONE -i NONE -n -es -S /dev/stdin` and in-memory buffers.
Other checks ran on separate cores. Hidden openers used 56 spaces at
a limit of 48, or 3,010 spaces at a limit of 3,000. The baseline missed
the affected override roles.

| Workload | 1d9b3b4 | Updated |
|---|---:|---:|
| 500 burst overrides with a hidden brace | 105.31 | 76.62 |
| 500 entry overrides with a hidden brace | 138.00 | 90.02 |
| 500 fully hidden nested headers | 117.43 | 198.28 |
| 500 nested headers with the brace on the next line | 135.97 | 142.22 |
| 40 nested headers with 3,010 spaces | 154.95 | 116.90 |
| 10,000 ordinary override rows | 98.24 | 103.12 |
| 10,000 quoted target rows | 126.32 | 130.65 |
| 10 jumps to the last of 1,200 rows per burst | 637.15 | 5.51 |
| 10 jumps to the last of 1,200 rows per entry | 631.18 | 4.94 |
| 20,000 vectors | 102.56 | 107.41 |
| 20,000 wrapped vectors | 161.07 | 170.25 |
| 3,000 waveform rows | 18.15 | 17.74 |
| 100 jumps in 20,000 vectors | 16.57 | 18.37 |

The combined run, including 40 scans and jumps in pin and cell lists,
took 2.80 and 1.56 seconds with median peak memory of 17,964 and
17,668 KiB. The main saving came from finding a nearby restart on
jumps. Fully hidden nested headers cost more because Vim restores
three contexts. In nine separate pairs, checking for the keyword
or nearby exit before the detailed scan reduced the fully hidden
header workload from 236.11 to 221.44 ms. The combined median changed
from 1.69 to 1.71 seconds, so those early checks alone showed no
overall speedup.

## Split list headers against 0d586ad

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments and whitespace | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | Keep the pending header across blank lines, line comments and block comments. An apparent brace in a comment cannot open the list. |
| Signals | 1999 §14.1 p. 75 and 2023 §14.2 p. 82 | Restore the declaration list when the opening brace is on a later line beyond the column limit. Distinguish it from a pin attribute block with its own hidden opener. |
| SignalGroups | 1999 §15.1 pp. 77–78 and 2023 §15.2 pp. 85–86 | Preserve the assignment, bus bounds and names after a split domain. Keep domain references and complete definitions from swallowing the next statement. |
| PatList | 1999 §17.1 p. 82 and 2023 §17.2 pp. 89–90 | Keep entry names local. A closing override brace in column one can precede another entry. |
| Clock names and fields | 1999 §§6.3, 6.8 pp. 55–56, 59 and 2023 §§6.4, 6.9, 14.2 pp. 62–63, 65–66, 82 | ScanClock appears as a 2023 attribute and is absent from Table 19. Check it as a pattern name and as an attribute. Check a split FreeRunning name separately from a clock block. |
| Annotation position | 1999 §13 p. 74 and 2023 §13 p. 81 | Check annotations at statement positions inside the list or attribute block. An Ann between a keyword and its opening brace has no such position. |
| Extension names | [Tool forms](#tool-forms) and Tessent Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE and STIL_ANNOTATION_INTERVAL | Check ANN, TESSENT_PRAGMA and IddqTestPoint. Test FreeRunning as a name separately from its use as an extension property. |

The initial probes included 32 layouts with an annotation between a
header and its brace. Excluding those left 64 layouts with ordinary
whitespace and comments. In each edition, the new rules matched
unlimited replay on those 64 and on two sets of 480 layouts varying
entry names and leading comments or annotations. Another 42 cases
checked real attributes and overrides. Another 480 moved opening braces
and comments across the column limit. Some cases use isolated fragments.
The stress checks used a 256 KiB regex budget with 50,000 spaces,
a 60,000-space comment, 10,000 comments or 10,000 hidden entries.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4
using `vim -Nu NONE -i NONE -n -es -S /dev/stdin` and in-memory buffers.
Checks ran concurrently on other cores. For hidden openers the gap
contained 56 spaces at a limit of 48, or 3,010 at a limit of 3,000.
The baseline missed the affected list roles.

| Workload | 0d586ad | Updated |
|---|---:|---:|
| 500 Signals lists with hidden braces | 35.92 | 34.01 |
| 500 SignalGroups lists with hidden braces | 48.40 | 68.04 |
| 500 PatList blocks with hidden braces | 62.99 | 68.80 |
| 500 qualified domains before hidden braces | 36.73 | 58.54 |
| 50 Signals lists with 3,010 spaces | 77.55 | 63.67 |
| 50 Signals lists with 2,048 spaces | 19.57 | 22.26 |
| 10 Signals lists with 600 intervening comments | 162.88 | 193.03 |
| 10,000 ordinary pin rows | 101.98 | 100.99 |
| 10,000 ordinary group rows | 44.98 | 47.69 |
| 20,000 vectors | 106.18 | 109.64 |
| 20,000 wrapped vectors | 182.48 | 174.33 |
| 3,000 waveform rows | 21.24 | 19.22 |
| 100 jumps in 20,000 vectors | 19.23 | 17.70 |

The combined workload took 1.26 and 1.33 seconds with median peak
memory of 16,816 and 16,424 KiB. Restoring group context costs extra
work. In nine separate pairs against the corrected matcher without
the two anchors, checking column one or the first comment closer
reduced the 2,048-space workload from 431.41 to 23.84 ms and the
600-comment workload from 454.52 to 220.46 ms. The combined time in
that comparison fell from 2.12 to 1.51 seconds.

## Signal and pattern lists against bdb06bb

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Signals | 1999 §14.1 p. 75 and 2023 §14.2 p. 82 | Recover the list after a hidden opening brace. Checked In, Out, InOut, Supply and Pseudo on direct jumps near the end of a long list. |
| SignalGroups | 1999 §15.1 p. 77 and 2023 §15.2 p. 85 | Restore group names, assignment operators and attributes after unnamed and qualified headers. Leave domain references alone. |
| Signal expressions | 1999 §6.14 p. 63 and 2023 §6.15 p. 70 | Checked single names, indexed ranges and quoted sums with DefaultState and DataBitCount. |
| PatList | 1999 §17.1 p. 82 and 2023 §17.2 pp. 89–90 | Resume after an inline PatternBurst header, a domain reference, a preceding list or a complete entry with overrides. |
| Protected text | 1999 §§6.5–8 pp. 58–59 and §13 p. 74, 2023 §§6.6–9 pp. 65–66 and §13 p. 81 | Keep samples with multiline annotations inside comments and strings. Preserve multi-bit data before Ann, ANN or Include. |
| Extension names | [Tessent forms](#tool-forms) and Tessent Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE | Keep IddqTestPoint as a name in lists and a statement after them. Check ANN and TESSENT_PRAGMA after a jump. |

For each edition, compared visible token starts at a column limit of
48 with unlimited replay. Two sets of 612 layouts covered 12,990
positions each, including entries with flat attributes. Another 144
layouts covered 2,448 positions after earlier statements and blocks.
Some cases isolate a syntax fragment. The stress checks used a 256 KiB
regex budget with 50,000 spaces or 10,000 comments, annotations,
statements or entries. See the [implementation notes](syntax/stil.vim.md)
for limits on hidden nesting and ambiguous jumps.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
Other checks ran concurrently, so small timing differences may be noise.
Hidden braces follow 56 spaces with a column limit of 48. The baseline
missed the affected list context and the closing brace after jumps.

| Workload | bdb06bb | Updated |
|---|---:|---:|
| 10 jumps to the last pin in 1,200-row lists | 438.43 | 7.12 |
| 10,000 ordinary signal rows | 131.01 | 138.40 |
| 10,000 ordinary group assignments | 61.81 | 63.67 |
| 1,000 hidden Signals braces | 83.56 | 130.58 |
| 1,000 hidden PatList braces in PatternBurst | 188.70 | 241.12 |
| 1,000 hidden SignalGroups braces | 161.00 | 240.02 |
| 1,000 hidden braces after qualified domains | 232.80 | 271.99 |
| 100 SignalGroups braces after 3,000 spaces | 220.24 | 358.43 |
| 20,000 vectors | 161.14 | 144.58 |
| 20,000 wrapped vectors | 247.50 | 247.14 |
| 3,000 waveform rows | 29.93 | 30.69 |
| 100 jumps in 20,000 vectors | 27.43 | 28.44 |

The combined benchmark took 2.64 and 2.59 seconds with median peak
memory of 17,560 and 17,556 KiB. Recognizing hidden braces costs extra
work. In nine separate pairs, checking for a possible brace before
scanning statements reduced the time for 1,000 fully hidden group
headers from 283.41 to 240.49 ms. The combined workload took 2.96
seconds without that check and 2.72 seconds with it. The main speedup
against the baseline comes from restarting near the end of a signal list.

## User declarations against c880ed9

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| UserKeywords | 1999 §§11.1–2 p. 73 and 2023 §§11.2–3 p. 80 | Recover a list starting beyond the column limit. The syntax and examples spell the keyword UserKeywords. |
| UserFunctions | 1999 §§12.1–2 p. 74 and 2023 §§12.2–3 pp. 80–81 | Keep declarations separate from calls in timing expressions. Checked repeated declarations and quoted segments. |
| Comment and string boundaries | 1999 §§6.5–8 pp. 58–59 and 2023 §§6.6–9 pp. 65–66 | Preserve comments and strings at column one. Restore the next statement after a hidden closing quote and semicolon. A comment marker inside a quoted name can itself follow a semicolon. |
| Extension names and statements | [Tessent forms](#tool-forms) and Tessent Shell Reference Manual v2023.4, STIL_IDDQ_UPPERCASE | Keep IddqTestPoint as a name within a declaration and a statement after it. Checked ANN, TESSENT_PRAGMA and shared scan clock lists. These combinations test highlighting only. |

Vim and terminal gVim compared token starts at a column limit of 48
with unlimited replay. For each edition, 504 layouts covered 14,532
positions and 480 more moved the declaration across the limit at
20 offsets. Stress cases included 10,000 quoted names, comments,
annotations or preceding declarations with a 256 KiB regex budget.
The [implementation notes](syntax/stil.vim.md) describe ambiguous
quotes and comments. No symbol table tracks declared names or
evaluates functions.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The hidden declarations start after 56 spaces with a column limit of
48. The second row ends with IddqTestPoint, which c880ed9 incorrectly
colored as a statement.

| Workload | c880ed9 | Updated |
|---|---:|---:|
| 2,000 complete declarations | 12.18 | 12.44 |
| 2,000 visible two-line declarations | 76.25 | 87.93 |
| 2,000 hidden two-line declarations | 154.05 | 221.39 |
| 100 hidden lists with 256 quoted names each | 68.83 | 134.15 |
| 100 hidden lists with 256 comments each | 155.74 | 217.09 |
| 20,000 vectors | 99.03 | 100.90 |
| 20,000 wrapped vectors | 158.94 | 157.99 |
| 3,000 waveform rows | 17.25 | 17.88 |
| 100 jumps in 20,000 vectors | 15.89 | 16.37 |

Median wall time for the combined benchmark rose from 1.04 to
1.25 seconds. Median peak memory was 16,744 and 16,732 KiB.
In nine separate pairs, skipping unnecessary statement and quote
searches reduced the corrected comment workload from 253.95 to
206.97 ms and the quoted lists from 144.57 to 129.37 ms.
Additional checks covered a line comment containing a quote and
semicolon after a quoted name, plus a three-line block comment when
whitespace before the declaration spans the column limit.

## Include continuations against a7e2383

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Include at statement positions and optional IfNeed | 1999 §§7, 10 pp. 69–72, Tables 7–8 and 2023 §§7, 10 pp. 75–79, Tables 26–27 | Restored all 17 block types after a hidden Include. Checked the following statement, including Selector choices and UserKeywords declarations. |
| Filenames and comments | 1999 §§6.5–7 pp. 58–59 and 2023 §§6.6–8 pp. 65–66 | Recovered quoted segments, dots, split quotes, line comments and block comments across the column limit. |
| Annotations, assignments and scan records | 1999 §§13, 20–21 pp. 74, 98–101 and 2023 §§13, 20–21 pp. 81, 106–109 and [Tessent forms](#tool-forms) | Preserved literal waveform data and ignored examples inside comments and ANN. Checked braced ScanCells and ScanCellType as vendor fixtures. |

In each editor, the comparison with unlimited replay checked 15,147
visible token starts per edition at a column limit of 48. It covered
nine contexts, five splits and 17 block types. A second comparison
moved Include across the limit one byte at a time. Stress cases used
10,000 preceding assignments, comments, closed includes or filename
segments. These checks compare syntax groups without opening any
included file.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The Include workloads replayed two-line statements in Signals at
`synmaxcol=48`. A hidden keyword followed 56 spaces. The baseline
missed IfNeed in both hidden workloads.

| Workload | a7e2383 | Updated |
|---|---:|---:|
| 2,000 visible Include statements | 103.36 | 109.75 |
| 2,000 hidden Include statements | 80.68 | 205.87 |
| 200 hidden Includes with 257 filename segments | 42.40 | 146.78 |
| 40 wrapped scan calls | 23.01 | 22.75 |
| 20,000 vectors | 93.47 | 96.26 |
| 20,000 wrapped vectors | 154.04 | 159.42 |
| 3,000 waveform rows | 17.36 | 16.88 |
| 100 jumps in 20,000 vectors | 16.68 | 16.05 |
| Two rows of 65 assignments with 32-byte comments | 6.06 | 10.32 |

The extra context check costs time on hidden statements. Median peak
memory for the combined benchmark was 16,704 KiB on the baseline and
16,720 KiB after the change. The final row was timed separately at a
column limit of 3,000. Each assignment used `x=LH;` and a block comment
containing 32 letters.

Separate nine-pair comparisons measured the shortcuts. Skipping the
statement scan on plain filename rows reduced the long-path median
from 262.63 to 196.00 ms. Checking the token after a comment and
requiring the first close on the row reduced the two-row median
from 34.38 ms at `b28f370` to 15.14 ms. Additional regression checks
cover a split comment after IfNeed, a second Include after a wrapped
comment, annotation or filename, and a user statement after a
commented example.

## Timing tables on direct jumps against 93c062b

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Signal references and character lists | 1999 §§6.14–15, 18.1 pp. 63–64, 84–86 and 2023 §§6.15–16, 18.2 pp. 70–71, 92–95 | Restored numeric and alphabetic waveform characters in long tables. Checked quoted signal expressions, dotted pins, signed indices, optional waveform names and multiple character blocks. |
| Duration and event definitions | 1999 §§18.1–2 pp. 84–88 and 2023 §§18.2–3 pp. 92–97 | Recovered the table around complete definitions. Checked labels, long and short event names, slashes and the closing braces. |
| Subwaveform references | 1999 §18.1 p. 86 and 2023 §18.2 p. 95 | Fixed repeat flags and `[#]` substitutions. Checked the plugin's distinction between `S[0]` before another character block and the same spelling before another Duration definition. |
| Termination overrides and cyclized assignments | 1999 §§17.1, 21.1 pp. 82, 100 and 2023 §§17.2, 21.2 pp. 90, 108 | Kept Termination, V and C in their statement contexts when the target is a quoted signal expression. |
| Comments, names and annotations | 1999 §§6, 9, 13, 20 pp. 58–59, 71, 74, 98–99 and 2023 §§6, 9, 13, 20 pp. 65–66, 77–78, 81, 106–107 and [Tessent forms](#tool-forms) | Checked embedded samples in quoted signals, block comments, Ann and Tessent ANN. A following TESSENT_PRAGMA and the next vector keep their own colors. |

Vim and terminal gVim compared direct jumps to the last of 1,200
rows with `:syntax sync fromstart`. The comparison covered visible
token starts through the following statement. Each editor ran 34
layouts per edition at each of `synmaxcol` 0, 48 and 3000 with a
256 KiB regex budget. All 204 layouts differed at 93c062b and
all matched after the fix. Stress checks included 10,000 block
comments or event separators and a 20,000-space gap. Both editors
also passed the 115 and 125 reserved-word checks, the 38 Siemens
examples per edition and the 12 documented Tessent pragma kinds.
A further 144 checks in each editor covered quoted Header and
ScanCells text, a comment between a closing quote and a direction,
and a stray quote before the end of an annotation or comment.

The [synchronization rules](syntax/stil.vim.md) need two complete
rows of the same kind. Ordinary timed events can occur in either
table. For those, the next definition must identify the table within
two to eight rows. Sparse tables, mixed forms and split quotes
can still require `:syntax sync fromstart` if the opening block is
outside the 1,024-line window. These synthetic cases test token
roles, including deliberate name collisions. They do not establish
semantic acceptance by a tester.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The first eight workloads visit ten blocks of 1,200 rows each with
a column limit of 48. The first five check the last row, where the
baseline missed the target syntax group. Distant jumps visit the
row 160 lines above the end. The final three workloads visit
100 positions in 20,000 rows.

| Workload | 93c062b | Updated |
|---|---:|---:|
| Pin mappings | 892.02 | 5.98 |
| Indexed pin with waveform name | 1441.84 | 9.59 |
| Duration definitions | 1205.74 | 8.62 |
| Character blocks | 767.73 | 4.25 |
| Repeated subwaveforms | 1170.62 | 7.23 |
| Last scan row before a pin | 4.30 | 2.01 |
| Distant event row | 716.09 | 775.00 |
| Distant scan row | 150.07 | 167.78 |
| 40 wrapped scan calls | 28.58 | 30.25 |
| 20,000 vectors | 116.15 | 118.74 |
| 20,000 wrapped vectors | 194.97 | 191.71 |
| 3,000 waveform rows | 20.49 | 19.75 |
| 100 vector jumps | 22.27 | 18.34 |
| CT records | 29.79 | 33.24 |
| Quoted pins | 37.64 | 40.50 |
| Indexed cells | 54.27 | 57.75 |

Median wall time fell from 7.06 to 1.68 seconds. Median peak RSS rose
from 16,424 to 16,840 KiB. The largest gains came from jumps into
complete timing rows. Distant event and scan jumps took an extra
5.89 ms and 1.77 ms per jump respectively. These checks still have
to look back for an opener when the next definition is out of reach.

## Wrapped scan values and cell records against 8096b9a

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| ScanCells lists and inversion | 1999 §§20.1–2 pp. 98–99 and 2023 §§20.2–3 pp. 106–107 | Preserved names in unbraced lists, including names that resemble waveform events. |
| Braced records | [Tessent STIL_2005_SCAN and STARC examples](#scan-clock-lists-and-split-cell-names) | Fixed the type after inverted quoted cells and near a following scan field. Checked a type spelled like a statement as a collision test. |
| Cyclized and multiple-bit data | 1999 §§21.1–2 pp. 100–101 and 2023 §§21.2–3 pp. 108–110 | Recovered wrapped values before a following pin. A brace before that pin closes an inner data block. |
| Non-cyclized events | 1999 §21.3 p. 102 and 2023 §21.4 p. 110 | Kept LH and DU as events after a timed assignment. Checked offsets following wrapped data. |
| Serial data, Call and Macro | 1999 §§21.4, 22.4–5 pp. 102, 105 and 2023 §§21.5, 22.4–5 pp. 110–111, 113 | Fixed jumps near the end of long arguments, including repeat flags and local base mappings. |
| Comments, quoted names and annotations | 1999 §§6, 13 pp. 58–59, 74 and 2023 §§6, 13 pp. 65–66, 81 and [Tessent forms](#tool-forms) | Kept embedded examples inside their enclosing text. The previous check could lose Ann, ANN or a block comment after 16 quoted records. |

Vim and terminal gVim each compared jumps into the last of 1,200
rows with replay from the start of the buffer. Each edition at each
of `synmaxcol` 0, 48 and 3000 covered six scan layouts and eight
continuations. All 48 differed at 8096b9a and all 48 matched after
the fix. Another 36 wrapped multi-bit layouts per setting matched.
The checks used a 256 KiB regex budget. Both editors also exercised
115 and 125 reserved words, 38 Siemens examples per edition, all 12
documented pragma kinds and stress rows with 10,000 repeat flags.
Review cases checked that another vector or scan chain before a
closing marker leaves the example inside its enclosing text. Stress
cases included 10,000 inline vectors or annotations on one line.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The first six workloads visit ten blocks of 1,200 rows at a column
limit of 48. The baseline missed the expected role on the first four.
The final three workloads each visit 100 positions in 20,000 rows.

| Workload | 8096b9a | Updated |
|---|---:|---:|
| Last scan row before a pin | 95.90 | 4.83 |
| Repeat flag before a timed pin | 134.46 | 5.60 |
| Last scan row with 256 digits | 959.08 | 24.00 |
| Last inverted typed cell | 336.88 | 4.25 |
| Scan row 160 lines above the terminator | 99.38 | 129.99 |
| Last multi-bit row with two values | 2.11 | 5.65 |
| 40 wrapped scan calls | 22.21 | 21.28 |
| 20,000 vectors | 91.73 | 99.28 |
| 20,000 wrapped vectors | 151.42 | 148.17 |
| 3,000 waveform rows | 16.87 | 17.63 |
| 100 vector jumps | 15.88 | 16.04 |
| CT records | 10.49 | 25.11 |
| Quoted pins | 14.93 | 31.57 |
| Indexed cells | 14.06 | 45.80 |

Median wall time fell from 2.12 to 0.72 seconds and median peak RSS
rose from 19,620 to 20,076 KiB. Checking for enclosing text across
more quoted rows costs up to 0.32 ms extra per jump in these lists.
Distant scan jumps also took longer. Both versions colored the
uncorroborated digits 160 lines above the terminator as numbers.

The [bounded checks](syntax/stil.vim.md) look for a semicolon two
to eight lines ahead. Alphabetic rows, long comment gaps or two
closing braces alone can leave the context ambiguous. Use
`:syntax sync fromstart` when the opener is outside the 1,024-line
window and the surrounding lines cannot establish the context.

## Comments in multi-bit vectors against bbd8586

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments at whitespace | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | Recovered data with inline block comments before, between or after values. Checked line breaks, line comments and multiline block comments around the inner brace and the next assignment. |
| Annotation statements | 1999 §13 p. 74, 2023 §13 p. 81 and [Tessent forms](#tool-forms) | Preserved the next pin after Ann and Tessent ANN, including a wrapped TESSENT_PRAGMA. Checked closing markers in examples inside quoted signals, annotations and block comments. |
| Multi-bit data | 1999 §21.2 p. 101 and 2023 §21.3 pp. 109–110 | Kept the two semicolon-separated values in the inner block. The next pin or offset still belongs to the vector. |
| Raw events | [Design 2005 extension](#design-2005-extensions) | Fixed a hidden `\e` followed by comments in column one. A long comment sequence could exhaust Vim's regex budget even on ordinary data rows. The new check rules out an unrelated line before reading the comments. |

Vim and terminal gVim each compared direct jumps against full replay
on five kinds of data row and 15 continuations after 1,200 rows.
At each of `synmaxcol` 0, 48 and 3000 in both editions, 70 of the
75 layouts differed at bbd8586 and all 75 matched after the change.
The previous 192 jump comparisons per setting also passed. Stress
checks at 256 KiB included 10,000 block comments and 50,000-character
comment and annotation bodies. Both editors passed the reserved-word
checks, 38 Siemens examples per edition and the 12 documented pragma
kinds. Review checks covered 96 closing-marker cases in each editor,
including markers inside apparent line comments. A trailing block
comment before a quoted, qualified or indexed pin or numeric offset
also preserves the data role. Each editor passed another 336 token
checks for raw events across comments at limits 48 and 3000.
These tests exercise highlighting only.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The multi-bit workloads jump into ten 1,200-row blocks with a column
limit of 80. Both versions looked up the same token positions. The
baseline showed names in place of data on the first three workloads.

| Workload | bbd8586 | Updated |
|---|---:|---:|
| Line comment after inner brace | 157.46 | 2.59 |
| Block comment between values | 262.57 | 3.36 |
| Tessent annotation before next pin | 161.23 | 3.13 |
| Ordinary last row | 2.13 | 2.33 |
| Last row before timed pin | 2.38 | 2.62 |
| Last row with base and repeat flags | 2.36 | 2.54 |
| Jump 160 lines above continuation | 157.24 | 156.33 |
| Similar pattern list | 159.33 | 160.57 |
| 40 wrapped scan calls | 21.85 | 20.99 |
| 20,000 vectors | 90.53 | 92.51 |
| 20,000 wrapped vectors | 144.27 | 151.16 |
| 3,000 waveform rows | 15.91 | 16.38 |
| 100 vector jumps | 15.31 | 15.89 |

Median wall time went from 1.35 to 0.76 seconds and median peak RSS
from 16,640 to 16,152 KiB. Ordinary last-row jumps and wrapped vectors took longer.
The [bounded search](syntax/stil.vim.md) can miss long gaps or an
ambiguous closing marker such as `// *}`. That marker could end an
enclosing annotation. A complete comment or annotation in an
embedded example can also look like a real vector continuation.
When the opener is outside the 1,024-line
window, use `:syntax sync fromstart` for full context.

## Multi-bit data on direct jumps against ccf6825

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Multi-bit data | 1999 §21.2 p. 101 and 2023 §21.3 pp. 109–110 | Fixed direct jumps near the last value when a following pin or offset identifies the surrounding vector. Inner semicolons separate values. The first closing brace ends the multi-bit block. |
| Vector fields and statements | 1999 §§21.1, 21.3 and 22 pp. 100–108 and 2023 §§21.2, 21.4 and 22 pp. 108–117 | Recovered assignments and timed events in V, Vector, C, Condition, Call and Macro. Checked the following Stop even when the inner brace or a subsequent equals sign fell beyond the column limit. |
| Signal groups and pattern names | 1999 §15.1 p. 77 and §17 pp. 81–83, 2023 §15.2 p. 85 and §17 pp. 89–91 | Kept ScanIn and ScanOut as properties before a group expression and LH and HL as names in PatList. |
| Embedded examples | 1999 §§6, 13 pp. 55–59, 74 and 2023 §§6, 13 pp. 62–66, 81 and [Tessent forms](#tool-forms) | Kept the enclosing comment, quoted signal, Ann or Tessent ANN around timed blocks, quoted pins, paths and multiline assignments. |

Vim and terminal gVim each matched full replay for 192 jumps per
edition at each of `synmaxcol` 0, 48 and 3000 with a 256 KiB regex
budget. The comparison used six statement heads, eight continuations
and four entry points around the last three rows of 1,200 and the
following brace. Both editors also recognized the last of 10,000
`LH; HL;` rows before `} pin=X; } Stop;`. Checks of 115 and 125
reserved words, 38 Siemens examples per edition and all 12 documented
Tessent pragma kinds passed. Both editors handled rows containing
10,000 repeated fragments of data, dotted name segments or comments
with the same regex budget.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
Each jump workload visits ten blocks of 1,200 rows at a limit of 48.
The baseline missed the data role on the three final-row workloads.

| Workload | ccf6825 | Updated |
|---|---:|---:|
| Last row before a pin | 145.65 | 2.13 |
| Last row before a timed pin | 144.19 | 2.47 |
| Last row with five values including base and repeat flags | 364.48 | 2.86 |
| Jump 160 lines above the continuation | 152.97 | 169.18 |
| Pattern list with similar rows | 149.62 | 169.63 |
| 40 wrapped scan calls | 23.76 | 22.76 |
| 20,000 vectors | 99.40 | 100.06 |
| 20,000 wrapped vectors | 156.64 | 157.83 |
| 3,000 waveform rows | 16.75 | 17.97 |
| 100 vector jumps | 14.82 | 15.70 |

Median peak RSS for the combined run rose from 15,992 to 16,328 KiB.
The extra check costs time when no continuation matches. Plain rows
deep inside a block can still resemble pattern names when the opener
is outside the 1,024-line window. Two closing braces alone cannot
identify a vector. A comment ending at the end of a continuation line
or a literal closing marker in a line comment can also prevent a
restart. Use `:syntax sync fromstart` for full replay.

## Pattern data and statement continuations against ca52f95

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Cyclized and multi-bit data | 1999 §§21.1–2 pp. 100–101 and 2023 §§21.2–3 pp. 108–109 | Restored values after a hidden opening brace. Kept repeat counts and local mappings distinct from data. A semicolon in a multi-bit block separates values. |
| Timed data | 1999 §21.3 p. 102 and 2023 §21.4 p. 110 | Restored a timed first line in a second vector. Checked transitions between data and a timed block. |
| Scan data and labels | 1999 §§21.4–5 pp. 102–103 and 2023 §§21.5–6 pp. 110–111 | Checked serial data and qualified Goto targets. Preserved data after quoted or qualified labels and a hidden semicolon. |
| Pattern statements | 1999 §22 pp. 103–108 and 2023 §22 pp. 111–117 | Recovered V, Vector, C, Condition, Call and Macro after column breaks. Preserved qualified names after W, WaveformTable and ScanChain. Checked loops, breakpoints, IDDQ, Stop and 2023 gated clock controls. |
| Pattern and routines | 1999 §§23–24 pp. 108–115 and 2023 §§23–24 pp. 117–126 | Checked TimeUnit, W, substitutions, Shift and 2023 ShiftMultiple. |
| Annotations | 1999 §13 p. 74, 2023 §13 p. 81 and [Tessent forms](#tool-forms) | Preserved Ann and ANN at column one and after wrapped data. Checked all 12 supported pragma kinds. |
| Readbacks and raw events | [Design 2005 §§15.1–3](#design-2005-extensions) | Preserved one name including its selector or one packed event list after a hidden flag. Returned to data for the next token. |

Vim and terminal gVim each compared 8,968 pattern layouts per edition
against unlimited highlighting at ca52f95. The baseline with a column
limit of 48 differed on 5,878 layouts. The updated rules matched the
reference at 48 and unlimited for all compared token starts in the
first 48 bytes of each ASCII line. The comparisons check consistency.
They cannot establish that the reference handles all inputs correctly.

At each of 0, 48 and 3000, both editors passed 48 example token checks
for 1999 and 51 for 2023, plus 84 checks per edition with a 256 KiB
regex budget and up to 10,000 values or rows. Separate checks with
the same budget covered 10,000 dotted segments in references, call
targets and readbacks. The reserved word and Siemens STILVerify
example checks passed in both editors.

At ccf6825 both editors recognized multi-bit data on a cold jump 500 rows into
a block. In 10,000 identical rows of `LH; HL;`, a jump to the last
row exceeded the 1,024-line synchronization window. Both editors
showed names there until replay from the start restored the data role.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The multi-bit cases use 3,000 lines and a lookup of the following Stop.
The dense rows contain five values with local base and repeat flags.
The hidden case places 60 spaces before each inner brace at a limit
of 48. The other multi-bit cases use 3000.

| Workload | ca52f95 | Updated |
|---|---:|---:|
| Dense multi-bit rows | 40.94 | 26.19 |
| One value per line | 23.22 | 18.66 |
| 1,000 hidden multi-bit blocks | 160.14 | 209.94 |
| 3,000 qualified calls | 37.66 | 38.11 |
| 1,500 labeled W and V pairs | 156.58 | 153.12 |
| 3,000 payload rows | 22.93 | 23.07 |
| 40 scan calls | 37.87 | 42.27 |
| 20,000 vectors | 168.62 | 176.86 |
| 20,000 wrapped vectors | 280.02 | 278.23 |
| 3,000 waveform rows | 33.90 | 32.35 |
| 100 vector jumps | 29.47 | 29.22 |

Greedy batches reduced dense multi-bit replay time by 36%. The median
for all workloads went from 1.20 to 1.24 seconds. Median peak RSS went
from 16,696 to 16,708 KiB. No additional files are read during editing.
Recovery checks the previous line within the existing synchronization
window. Multiple hidden levels and incomplete names can remain ambiguous.
These tests do not evaluate data width, label uniqueness or pattern state.

## Scan field continuations against 4ae69a1

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Cell names and inversion | 1999 §§20.1–2 pp. 98–99 and 2023 §§20.2–3 pp. 106–107 | Restored cells after a hidden ScanCells. Checked inversion marks before, between and after names with the published chains. |
| Clock lists and endpoints | Same clauses, plus the [Tessent scan settings](#scan-clock-lists-and-split-cell-names) | Kept names in both clock lists and in split ScanIn and ScanOut paths. Checked collisions with ScanEnable and IddqTestPoint and the following ScanInversion. |
| Optional type after ScanOut | STARC SSTAG PDF p. 146 | Preserved Pseudo as a type after a split path, including on the next line. |
| Quotes, comments and annotations | 1999 §§6.5, 6.8, 13 pp. 58–59, 74 and 2023 §§6.6, 6.9, 13 pp. 65–66, 81 | Ignored apparent keywords in protected text. Preserved scan context across column-one comments, split names and wrapped annotations. |
| Braced scan records | Tessent Shell v2023.4 STIL_2005_SCAN and STIL_ANNOTATION_INTERVAL, STARC SSTAG PDF p. 143 | Kept multiple semicolon-terminated records in the same list. Restored context on jumps into wrapped CT-prefixed rows. Preserved ANN and the following scan field. |

Vim and terminal gVim each compared 5,919 layouts per edition with
unlimited highlighting at 4ae69a1. At a column limit of 48 the baseline
differed on 2,923 layouts. Both 48 and unlimited matched the reference
after the changes. These comparisons cover token starts in the first
48 bytes of each ASCII line.

Each editor passed 155 token checks per edition on the identical chains
in 1999 Figure 34 and 2023 Figure 15 at limits 0, 26, 48 and 3000.
At 0, 48 and 3000, each editor also passed 96 scan annotation cases
per edition and limit covering all 12 Tessent pragma kinds, plus 93
checks with a 256 KiB regex budget and runs of up to 10,000 items.
The same budget covered six split comments and annotations per
edition with 10,000 or 20,000 characters before the line break.
Seven cold jumps per edition used 1,200 repetitions of each record
layout. Another 80 cases checked sample code in annotations or comments.
The reserved-word and Siemens example checks passed in both editors.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
Scan fixtures use 3,000 lines with synchronization from the start and
a lookup of the following IddqTestPoint. Each wrapped cell puts its
quoted name and CT1 on separate lines. The hidden case puts 60 spaces
between ScanLength and a braced ScanCells at a limit of 48. The other
scan lists use 3000.

| Workload | 4ae69a1 | Updated |
|---|---:|---:|
| Two typed records per line | 12.16 | 13.45 |
| Wrapped typed records | 26.22 | 12.07 |
| Indexed records | 16.56 | 16.36 |
| Clock lists | 10.73 | 12.44 |
| IEEE cell lists | 10.85 | 15.17 |
| 500 complete chains | 95.74 | 106.78 |
| 1,000 hidden braced lists | 87.81 | 157.15 |
| 40 scan calls | 17.60 | 19.87 |
| 20,000 vectors | 80.39 | 88.61 |
| 20,000 wrapped vectors | 125.06 | 142.77 |
| 3,000 waveform rows | 14.64 | 16.14 |
| 100 vector jumps | 13.89 | 14.50 |

Wrapped records used 54% less replay time. Correctly recognizing the
hidden braced lists cost about 69 ms per 1,000 lists. Combined median
wall time rose from 0.68 to 0.79 seconds and median peak RSS went from
17,240 to 16,160 KiB. The plugin adds no file reads. Recovery uses the
preceding line and the existing 1,024-line synchronization window.
The split-comment heuristic requires whitespace at the column limit.
Arbitrary text beyond these limits can remain ambiguous. The checks
do not audit chain length, physical connectivity or tester behavior.

## Spec and Selector boundaries against 475c026

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Either Spec ordering | 1999 §19.1 pp. 94–95 and 2023 §19.2 pp. 103–104 | Recovered opening braces beyond the column limit on a Spec, a Category or Variable section and a nested limit block. Preserved a following section and its assignments. |
| Selector definition | 1999 §§19.1–2 pp. 94–96 and 2023 §§19.2–3 pp. 103–105 | Kept Fixed and ScanEnable as names and Min, Typ, Max and Meas as properties. Checked a split choice, a long quoted name and a selection on the header line. |
| PatternExec reference | 1999 §16.1 p. 81 and 2023 §16.2 p. 88 | Kept the semicolon form separate from a definition. Checked the next Category and Timing. |
| Comments, names and annotations | 1999 §§6.5, 6.8, 13 pp. 58–59, 74 and 2023 §§6.6, 6.9, 13 pp. 65–66, 81 | Protected quoted braces and split comments. Checked Ann and the [Tessent ANN extension](#tool-forms) around block boundaries. |
| Following declarations | 1999 §§11–12 pp. 73–74 and 2023 §§11–12 pp. 79–81 | Restored UserKeywords and UserFunctions after hidden closing braces. Also checked the extension examples IddqTestPoint and Environment as surrounding editor context. |

Each editor compared 5,152 cases per edition with unlimited highlighting
at 475c026. At a column limit of 48 the baseline differed on 2,057
cases. The revised rules matched the reference at 48 and unlimited.
The cases varied padding, quoted segments, comments, annotations,
sibling blocks and the next statement. The comparison covers visible
token starts in the first 48 bytes of the ASCII fixtures.

Independent review prompted 1,400 of these cases. They cover up to
three opening braces on one line, successive Selector choices and a
comment or annotation before the next declaration. Both editors also
passed the 115 and 125 reserved-word checks and 38 checks per edition
on the [Siemens examples](#examples-from-the-local-guides).

At limits 0, 48 and 3000 both editors passed 96 combinations of Ann
and ANN with all 12 Tessent pragma kinds per edition and limit.
Another 71 checks per setting covered batches through 129 blocks.
With a 256 KiB regex budget, tests included 10,000 dotted segments,
10,000 comments, a 20,000-character name and a 20,000-space gap.
These are editor checks. They cannot verify uniqueness of values,
resolve a Selector or establish vendor acceptance.

Vim 9.2 medians in milliseconds from nine alternating pairs on CPU 4.
The Spec and Selector cases replay 3,000 lines from the start to a
following Stop. A wrapped block has one line each for the opener,
Min, Typ, Max and the closer. The hidden case uses 60 spaces before
the brace and a limit of 48. Other Spec cases use 3000.

| Workload | 475c026 | Updated |
|---|---:|---:|
| Simple assignments | 10.78 | 12.23 |
| Selector entries | 13.15 | 12.17 |
| Inline limit blocks | 31.42 | 31.83 |
| Wrapped limit blocks | 53.94 | 13.31 |
| Wrapped blocks with hidden openers | 87.23 | 20.35 |
| 40 scan calls | 18.08 | 17.42 |
| 20,000 vectors | 80.07 | 84.54 |
| 20,000 wrapped vectors | 132.39 | 136.71 |
| 3,000 waveform rows | 15.25 | 15.95 |
| 100 jumps | 13.20 | 13.49 |

Median wall time for the combined run went from 0.60 to 0.58 seconds
and peak RSS from 16,920 to 16,940 KiB. Simple assignments took about
14% longer and vectors took about 6% longer. The main savings were on
wrapped limits. The matcher adds no file reads and leaves the 1,024-line
synchronization window unchanged. It uses local evidence to recover
omitted context. Arbitrary user statements and headers split across
several hidden lines remain ambiguous.

## Waveform inheritance and wrapped clauses against 3673424

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Pin and character inheritance | 1999 §§18.1, 18.3 pp. 84–85, 89–90 and 2023 §§18.2, 18.4 pp. 92–94, 98–99 | At pin level, the final segment of InheritWaveform names a waveform. Inside a character definition it selects one or more waveform characters. Match each complete reference through its semicolon. |
| Opening a character definition | 1999 §§6.15, 18.1 pp. 64–65, 84–86 and 2023 §§6.16, 18.2 pp. 71, 92–95 | A brace beyond the column limit still opens an event list. Keep the character color for a list spelled InheritWaveform before a brace. |
| Protected text | 1999 §§6.5, 6.8 pp. 58–59 and 2023 §§6.6, 6.9 pp. 65–66 | Quoted semicolons, split names and comments leave the reference intact. The next label or time keeps its own role. |
| Annotations | 1999 §13 p. 74 and 2023 §13 p. 81, plus [Tessent forms](#tool-forms) | Preserve Ann and ANN between references, including a marker crossing the column limit. A suffix spelled Ann can still be a character list. |
| Wrapped event lists and repeats | 1999 §18.1 pp. 84–86 and 2023 §18.2 pp. 92–95 | Batch simple pairs of lines ending the first line at a slash or repeat count. Preserve numeric event indices, repeated names and the substitution marker. |

Vim and terminal gVim each compared 5,736 layouts per edition against
unlimited highlighting at 3673424. The cases varied the lengths of
gaps, position of comments, quoting, successive statements and the
following event or block. At a limit of 48 the baseline differed on
2,401 layouts per edition. The updated plugin matched the reference
at both 48 and unlimited. These comparisons test visible token roles.

Independent review prompted 2,578 more checks per edition. They
covered consecutive split quoted segments, comments before hidden
braces, a hidden list after a visible closer, and comments or multiple
annotations between references. Both editors matched the unlimited
reference throughout. Five combined examples also passed at 3000
with padding beyond that limit.

At limits 0, 48 and 3000 each editor checked 96 combinations of
timing clauses with all 12 Tessent pragma kinds per edition. These
are plugin fixtures. Vendor acceptance is unverified. Another 61
checks per setting covered batch boundaries and the following Stop.
Stress cases with a 256 KiB regex budget included a 10,000-segment
path, 10,000 comments, a 20,000-space gap and 129 inheritance rows.

Vim 9.2 medians in milliseconds from nine alternating pairs pinned to
CPU 4. The inheritance and character cases use 1,000 entries and
query the final entry and the following Stop with synchronization
from the start. Hidden markers use a limit of 48 and other new cases
use 3000. The remaining cases repeat the [timing continuation
benchmarks](#timing-event-continuations-against-c8a72a4).

| Workload | 3673424 | Updated |
|---|---:|---:|
| Pin inheritance | 15.60 | 17.22 |
| Character inheritance | 56.33 | 19.79 |
| Hidden inheritance semicolon | 120.23 | 160.90 |
| Hidden character opener | 93.74 | 127.23 |
| Complete character blocks | 3.86 | 3.95 |
| Split after a visible slash | 166.57 | 36.13 |
| Hidden repeat | 389.97 | 50.21 |
| Hidden separator | 521.91 | 53.48 |
| Two time clauses | 28.20 | 28.71 |
| Two time clauses in SubWaveforms | 23.97 | 25.67 |
| Trailing comment in Waveforms | 30.79 | 35.31 |
| Trailing comment in SubWaveforms | 28.18 | 28.51 |
| Dense rows with trailing comments | 13.67 | 16.76 |
| 40 wrapped scan calls | 19.97 | 19.25 |
| 20,000 vectors | 80.34 | 80.11 |
| 20,000 wrapped vectors | 131.89 | 135.36 |
| 3,000 waveform rows with repeats | 14.52 | 15.89 |
| 100 vector jumps | 14.16 | 13.62 |

Median process wall time was 1.9 s before and 1.02 s after. Median
peak RSS was 16,132 and 15,912 KiB respectively. Hidden inheritance
semicolons and character openers cost more because the previous
version skipped required context. The new matches add no file reads
or persistent per-line state. The 1,024-line synchronization window
is unchanged.

## Timing event continuations against c8a72a4

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Event lists and indices | 1999 §18.1 pp. 84–86 and 2023 §18.2 pp. 92–95 | Keep the slash and the event after it when the preceding code is past the column limit. In Waveforms, a hidden slash selects an event even for an indexed extension spelling such as `s[0]`. |
| Repeated subwaveforms | Same clauses, plus 1999 §6.3 pp. 55–56 and 2023 §6.4 pp. 62–63 | A hidden `\r2` selects a name. Keep the edition distinction for D and CompareOff. Bare ambiguous spellings still favor events. |
| Comments and expressions | 1999 §§6.5, 6.13 pp. 58, 61–63 and 2023 §§6.6, 6.14 pp. 65, 68–70 | Keep division inside a time expression. Carry the operand across a split comment. Ignore comment openers in quoted names during replay. |
| Tessent annotations | [Tool forms](#tool-forms) and the plugin fixtures | Check Ann and ANN after the timing block with all 12 pragma kinds and a following vector. These combinations test the editor only. |

In Vim and terminal-mode gVim, each edition had 4,180 layout checks
at a column limit of 48. These compare visible token roles with the
unlimited baseline, including the following statement. The first
3,060 varied padding from 1 to 60 columns. Another 1,120 varied the
positions of split comments, labels and additional events. The old
plugin differed on 892 checks in 1999 mode and 832 in 2023 mode.
Both limits now match the baseline throughout. The cases include
lexical fragments and deliberate collisions.

Independent review identified another boundary after a split time,
a label or an earlier clause. A further 682 checks per edition covered
these cases and adjacent tokens, with 304 discrepancies per edition
before the fix and none after it.

Each editor also checked 96 Tessent combinations per edition at
limits 0, 48 and 3000. At each setting 60 jumps into 768 lines of
timing data checked events, names and trailing comments. With a
256 KiB regex budget, stress cases
included 10,000 event separators, 10,000 block comments and a
20,000-space gap.

Vim 9.2 medians in milliseconds over nine alternating pairs on CPU 4.
The timing workloads use 3,000 entries with `:syntax sync fromstart`,
querying the following Stop and the final entry. The dense case uses
200 rows of 32 clauses. The column limit was 3000 except for the two
hidden markers and the scan case at 48. The remaining workloads
follow the [timed offset checks](#timed-offsets-against-b462594).

| Workload | c8a72a4 | Updated |
|---|---:|---:|
| Two time clauses | 43.09 | 45.12 |
| Same with a trailing line comment | 527.08 | 52.49 |
| Two clauses in SubWaveforms | 41.86 | 41.11 |
| Same with a trailing line comment | 649.62 | 45.88 |
| Dense rows with trailing comments | 437.47 | 19.59 |
| Split after a visible slash | 232.21 | 279.09 |
| Hidden repeat | 324.00 | 588.11 |
| Hidden separator | 610.69 | 812.05 |
| 40 wrapped scan calls | 31.07 | 33.13 |
| 20,000 vectors | 122.63 | 123.44 |
| 20,000 wrapped vectors | 225.79 | 212.50 |
| 3,000 waveform rows with repeats | 22.26 | 24.77 |
| 100 vector jumps | 23.77 | 21.29 |

Batching now accepts a line comment after the final semicolon.
Wrapped clauses cost more to resolve, particularly the two cases
where the baseline gave the wrong role. Median process peak RSS
was 15,832 and 15,808 KiB respectively. The change adds no file
reads or persistent per-line storage. The 1,024-line synchronization
window and the configured column limit still apply.

## Base mappings and following attributes against 2fd6fb2

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Signal and group attributes | 1999 §§14.1, 15.1 pp. 75, 77 and 2023 §§14.2, 15.2 pp. 82, 85 | Recognize Base Hex and Base Dec even when the end of Base or the radix falls past the column limit. Restore Alignment, MSB, LSB and scan attributes after the semicolon. |
| Waveform character lists | 1999 §6.15 pp. 64–65 and 2023 §6.16 p. 71 | Keep characters on subsequent lines, including digits and letter sequences such as Ann, Hex and Dec. |
| Comments | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | Skip apparent terminators inside line and block comments. Preserve split comments before and after the mapping. |
| Annotations | 1999 §13 p. 74 and 2023 §13 p. 81, plus [Tessent examples](#tool-forms) | Keep Ann and ANN after the semicolon separate from the mapping. Check a TESSENT_PRAGMA variable annotation. Vendor acceptance of the combined layouts is unverified. |
| Vector overrides | 1999 §21.1 pp. 100–101 and 2023 §21.2 pp. 108–109 | Characters attached to `\h` and `\d` still define a local mapping. The following separate token retains its data color. |

For each edition, Vim and terminal-mode gVim compared 24 layouts in
each of Signals and SignalGroups at 60 padding lengths. With a column
limit of 48, 1,148 of 2,880 layouts differed from unlimited highlighting
at 2fd6fb2. Both 48 and unlimited now agree with that reference on all
2,880 layouts. A separate 846 cases per edition covered adjacent and
split comments, annotations and blocks ending after Alignment.

Independent review found a missed Base after a split comment,
annotation or hidden semicolon on the previous line. Both editors
passed another 1,320 layouts per edition after that fix, plus 240
SignalVariable cases. For each edition and each limit of 0, 48 and
3000, 192 annotation cases checked all 12 documented Tessent pragma
kinds after mappings, with both Ann and ANN. A line comment containing
a fake mapping must leave the next attribute alone.

Each editor also checked 1,200 jumps within 768-line blocks at limits
0, 48 and 3000. With a 256 KiB regex budget, separate stress cases used
10,000 adjacent comments, 10,000 character pairs, a single overlong
token and 33 lines with 32 declarations per line. These probes check
editor behavior, including incomplete or artificial input.

Vim 9.2 medians in milliseconds over nine alternating pairs pinned to
CPU 4. Mapping cases replay 1,000 declarations with
`:syntax sync fromstart` and query the following Stop and the final
Alignment. The limit was 3000 except for the hidden radix, hidden
semicolon and wrapped scan cases at 48 and the unlimited comment case.
The vector, waveform and jump inputs follow the
[timed offset checks](#timed-offsets-against-b462594).

| Workload | 2fd6fb2 | Updated |
|---|---:|---:|
| Base Hex, single-line signal | 8.53 | 8.56 |
| Same with an inline block comment | 93.39 | 9.09 |
| Base Hex, wrapped character list | 76.90 | 68.96 |
| Base Dec, inline comment and Alignment on next line | 100.53 | 86.19 |
| Base Dec, single-line group | 8.29 | 8.62 |
| Hidden radix, characters on next line | 99.41 | 82.67 |
| Hidden semicolon before a split comment | 103.62 | 129.76 |
| 20,000 ordinary signals | 61.31 | 62.70 |
| 20,000 ordinary groups | 58.78 | 58.67 |
| One mapping with 1,000 adjacent comments, unlimited | 2.51 | 2.57 |
| 40 wrapped scan calls | 16.28 | 16.51 |
| 20,000 vectors | 68.50 | 70.93 |
| 20,000 wrapped vectors | 113.53 | 114.32 |
| 3,000 waveform rows | 11.47 | 11.86 |
| 100 vector jumps | 11.49 | 11.88 |

Greedy batches of up to 32 complete declaration lines now accept
inline block comments. Median combined wall time fell from 0.95 s
to 0.85 s and median peak RSS from 18,888 to 17,108 KiB. The largest
gain was on single-line signals with comments. Recovery before a split
comment took about 25% longer. Ordinary signals and some other
cases also took longer in this run.

## Clock fields and following declarations against 8d79d2b

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Clock fields in Signals | 2023 §14.2 p. 82 and 1999 §14.1 p. 75 | Recover a hidden opening or closing brace. Period and edges keep their expressions, OffState selects an event and Gated is a property in 2023. Keep FreeRunningClock as a name in 1999. |
| Signal groups | 1999 §15.1 pp. 77–78 and 2023 §15.2 p. 85, plus [tool forms](#tool-forms) | After a Synopsys FreeRunning block, restore DefaultState and ScanIn. Preserve FreeRunning as a group name. This extension applies in both modes. |
| Clock list in Timing | 2023 §18.2 pp. 92–93 | End the individual clock before the next signal reference. Gated and LeadingEdge can name signals here. Restore WaveformTable after the list. |
| Protected text | 1999 §§6.5, 13 pp. 58, 74 and 2023 §§6.6, 13 pp. 65, 81 | Skip braces inside comments and annotations. Check trailing multiline text and the Tessent ANN spelling, including a variable pragma after repeated clocks. Vendor acceptance of combined cases is unverified. |

Each editor compared token roles at column limit 48 with unlimited
highlighting at 8d79d2b. Each context used 24 layouts at 60 padding
lengths. These include collision and malformed comment stress cases.
Counts are layouts with a difference.

| Edition and contexts | Layouts | Before | Updated |
|---|---:|---:|---:|
| 1999, vendor group clock | 1,440 | 869 | 0 |
| 2023, group, signal and Timing clocks | 4,320 | 2,607 | 0 |

Unlimited highlighting also agreed for those layouts. A separate check
compared visible characters in 228 lines in 1999 mode and 1,596 lines
in 2023 mode at limits 48 and 3000, including runs of 31, 32 and 33
records. Each editor passed 1,200 jumps through 768-row blocks at
limits 0, 48 and 3000. These jumps stay inside the synchronization window.

Independent review found two combinations missing from the matrix.
Complete Ann and ANN records can precede Period after a hidden opener.
Comments inside the fields can also prevent a simple row match before
a hidden brace and a multiline comment or annotation. Both editor
suites now check these cases. Separate checks passed 60 combined
Timing layouts and, at a 256 KiB regex budget, an annotation containing
10,000 characters, 10,000 consecutive annotations and 10,000 comments.

Vim 9.2 medians in milliseconds over nine alternating pairs on CPU 4.
Clock cases replay 1,000 definitions with `:syntax sync fromstart` and
check the final visible field and a following Stop. The column limit
was 3000 except for long five-field rows and wrapped scan calls at 48.
The vector, waveform and jump cases follow the
[timed offset checks](#timed-offsets-against-b462594).

| Workload | 8d79d2b | Updated |
|---|---:|---:|
| Timing, Period and OffState | 161.37 | 15.39 |
| Timing, five fields on a long row | 217.31 | 17.34 |
| Timing, five fields on three lines | 374.16 | 76.94 |
| SignalGroups, FreeRunning | 137.22 | 13.99 |
| Signals, FreeRunningClock | 277.74 | 13.59 |
| 20,000 ordinary signals | 75.52 | 77.09 |
| 20,000 ordinary groups | 74.57 | 82.21 |
| 40 wrapped scan calls | 22.35 | 19.57 |
| 20,000 vectors | 89.52 | 84.10 |
| 20,000 wrapped vectors | 140.87 | 146.71 |
| 3,000 waveform rows | 17.79 | 13.90 |
| 100 vector jumps | 15.54 | 14.95 |

Greedy matching batches up to 32 complete rows and defers field
highlighting until display. Combined wall time fell from 1.71 s to
0.67 s and median peak RSS from 19,528 to 19,012 KiB. This workload
is clock-heavy. Ordinary signals, groups and wrapped vectors took
longer in this run.

## Version and extension declarations against f0f5657

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments as whitespace | 1999 §6.5 p. 58 and 2023 §6.6 p. 65 | Ignore braces in block and line comments before the version, before the opening brace and within the list. |
| Version | 1999 §8.1 p. 70 and 2023 §8.2 p. 77 | Preserve the block and number roles in `STIL 1.0;` and `STIL 2.0;`. The configured edition still selects the vocabulary. |
| Header | 1999 §9.1 p. 71 and 2023 §9.2 pp. 77–78 | Restore Header, Title and quoted text after a hidden closing brace, including through a trailing multiline comment. |
| Extension scope | [Tool forms](#tool-forms) and [Design 2005](#design-2005-extensions) | Preserve Design and revision roles when the version or opening brace is hidden. A pin named Design remains a name. The braced list is an extension. |
| Annotations | 1999 §13 p. 74 and 2023 §13 p. 81, plus the local Tessent ANN fixture | Check braces in Ann and a TESSENT_PRAGMA before Design. Combining these forms inside the extension list tests highlighting only. Vendor acceptance is unverified. |

In Vim and terminal-mode gVim, each edition ran 22 layouts at 62
padding lengths, covering 8,060 lines. At `synmaxcol=48`, 497 of 1,364
layouts differed from the baseline's unlimited highlighting. After the
fix, both 48 and unlimited matched that reference in all 1,364 layouts.
Separate checks passed with 10,000 adjacent comments at limits 0, 48
and 3000 under `maxmempattern=256` KiB.

Review cases cover a split leading comment, a missing final brace
while editing and hidden quotes before Header, Signals and Pattern.
Each editor also passed 1,527 quoted layouts in 2023 mode and 864
checks at each of three column settings per edition for the 12 documented
Tessent pragma kinds inside and after the list. The quoted fragments
test recovery, without asserting tool support for those field values.

Vim 9.2 medians in milliseconds over nine alternating pairs on CPU 4.
The header probes time replay through a following Stop with
`:syntax sync fromstart` at limit 48 except for the last header probe.
Repeated declarations are synthetic loads. A STIL file normally has
one version declaration. Vector, waveform and jump inputs follow the
[timed offset checks](#timed-offsets-against-b462594).

| Workload | f0f5657 | Updated |
|---|---:|---:|
| 2,000 ordinary declarations with Header | 67.69 | 73.57 |
| 2,000 Design and TRC declarations | 66.90 | 103.09 |
| 200 lists with 128 comments after the opening brace | 19.11 | 34.48 |
| One declaration with 10,000 comments before the version, unlimited | 199.32 | 55.03 |
| 20,000 vectors | 74.67 | 74.77 |
| 20,000 wrapped vectors | 120.61 | 123.26 |
| 3,000 waveform rows | 12.28 | 11.76 |
| 100 vector jumps | 12.47 | 12.40 |
| 10,000 pattern annotations | 82.54 | 85.60 |

The combined workloads took 1.09 s before and 1.03 s after. Median peak
RSS rose from 16,396 to 17,240 KiB. Greedy comment batches helped the
dense version prefix. Repeated short declarations and wrapped vectors
took longer in this run.

## Annotations and Tessent pragmas against 5dcd870

| Rule | Evidence | Result |
|---|---|---|
| Annotation text and boundaries | IEEE 1450-1999 §13, printed p. 74 and 1450-2023 §13, printed p. 81 | Preserve ordinary text and TODO. Stop at the first `*}`, including after embedded asterisks. Keep the following vector separate. |
| Consecutive records | 2023 §13.1, printed p. 81 | The replay batches of 64 single-line or 32 simple two-line records impose no record count limit. Checked positions on both sides of the boundaries. |
| Marker, kind and options | [Tessent forms](#tool-forms) and [IJTAG variable examples](#nested-includes-and-consecutive-annotations) | Recover a hidden opener and marker after comments, pins or other annotations. Check Ann and uppercase ANN with all 12 documented kinds. |
| Wrapped quoted values | Local Tessent compatibility fixtures | A quote at the column limit and later quote pairs determine whether the next option is text. A closing annotation delimiter still ends an unfinished value. |
| Marker text inside a value | Regression from independent review | Only the opening marker starts quote recovery. Check a repeated `TESSENT_PRAGMA` in the first line and on indented continuation lines before a real option. |

Vim and terminal-mode gVim gave the same results per edition. The
comparison checks visible syntax roles at column limit 48 against
unlimited highlighting. Mismatch counts are affected lines. Each
layout includes the following statement.

| Layouts | Cases | Before | Updated |
|---|---:|---:|---:|
| Offset of the opener, marker and arguments | 640 | 255 | 0 |
| Quotes on continuation lines | 960 | 306 | 0 |
| Pragma kinds after different prefixes | 1,620 | 1,409 | 0 |

A separate comparison against 5dcd870 found identical visible roles on
6,184 lines of complete records per edition at both 48 and unlimited
columns. At `maxmempattern=256` KiB the checks included 16,000 quote
pairs, 8,000 consecutive block comments and 4,000 earlier annotations
on one line. Each editor also passed 800 jumps across the two editions
at column limits 48 and 3000. A jump beyond Vim's
synchronization window can still lose the surrounding annotation.

Vim 9.2 medians in milliseconds over nine alternating pairs on CPU 4.
At limit 48, repeat each annotation row or pair, then check the last
pragma kind or option and the following Stop with `:syntax sync fromstart`.
The quoted example uses `variable "data * bus" -pin "dut.so"`. The
two-line example splits `variable x` and `-pin "data" -type read`. The option rows repeat
`-type read -pin "dut.so" -var_bits {0:4}` inside one annotation.
Other workloads follow the [timed offset checks](#timed-offsets-against-b462594).

| Workload | 5dcd870 | Updated |
|---|---:|---:|
| 10,000 pattern annotations | 80.67 | 91.53 |
| 10,000 variable pragmas | 61.72 | 44.10 |
| 10,000 annotations with asterisks | 104.39 | 84.72 |
| 10,000 quoted pragmas with asterisks | 239.48 | 41.70 |
| 3,000 two-line pragmas | 155.66 | 101.94 |
| 5,000 option rows | 34.51 | 18.94 |
| 20,000 vectors | 72.49 | 74.45 |
| 20,000 wrapped vectors | 116.20 | 119.50 |
| 3,000 waveform rows | 11.84 | 12.25 |
| 100 vector jumps | 11.60 | 12.48 |

Median wall time for the combined workloads fell from 1.38 to 1.05
seconds and median peak RSS from 17,524 to 16,348 KiB. The quoted
pragma workload was 5.7× faster. Plain pattern annotations took about
11 ms longer and wrapped vectors took about 3 ms longer.

## Timed offsets against b462594

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Signal references and comments | 1999 §§6.5, 6.8, 6.14, pp. 58–59, 63 and 2023 §§6.6, 6.9, 6.15, pp. 65–66, 70 | Skip punctuation in quoted pins and comments when looking for an offset or pair boundary. |
| Ordinary data | 1999 §21.1, pp. 100–101 and 2023 §21.2, pp. 108–109 | A completed timed pair releases the next ordinary pin even if the offset alone was visible. The next equals sign can wrap or precede a comment containing braces. |
| Single timed pair | 1999 §21.3, p. 102 and 2023 §21.4, p. 110 | Recover a hidden @ before the time, pin or equals sign. An equals sign at column one still introduces events. |
| Timed block | Same clauses | Keep the offset through multiple pairs. Release the inner block before the next offset or ordinary assignment. |
| Annotations | 1999 §13, p. 74 and 2023 §13, p. 81, plus [Tessent examples](#tool-forms) | An intervening ANN can contain an apparent offset inside a pragma option. Only the offset outside the annotation starts events. |

At `synmaxcol=48`, 64 of 150 split layouts differed from unlimited
highlighting in each edition before the fix. All 150 now agree in Vim
and terminal-mode gVim. Additional sweeps per editor and edition compared
the continuation and following statement in 2,754 offset placements,
1,296 semicolon placements, 600 layouts starting on the vector header
and 108 layouts with intervening Tessent annotations. No mismatches.
Each editor also passed 100 jumps through 100 split vectors at column
limits 48 and 3000 in both editions. The same vector opener and offset
inside an annotation, block comment or quoted signal kept its text role.
For complete timed vectors, visible groups matched b462594 on 2,560
lines per edition at both 48 and unlimited columns. With
`maxmempattern=256` KiB, checks included 3,000 repeated pairs, blocks,
comments, annotations or name segments and a 32,768-character payload.

Vim 9.2 median replay times in milliseconds for nine alternating runs
per revision on CPU 4. The [scan workloads](#scan-and-event-continuations-against-266fb3d)
and [timed workloads](#timed-data-and-pattern-boundaries-against-36e2065)
use the same sizes and role assertions. The timed call ends with a
complete braced offset containing 80 events at a column limit of 48.

| Workload | b462594 | Updated |
|---|---:|---:|
| 1,000 timed calls | 147.94 | 58.26 |
| 3,000 offset rows | 8.68 | 9.09 |
| 20,000 vectors | 71.08 | 69.37 |
| 20,000 wrapped vectors | 115.07 | 112.28 |
| Hidden operator, 512 characters per row | 107.56 | 93.41 |
| 3,000 waveform rows | 11.52 | 11.99 |
| 100 vector jumps | 12.18 | 11.78 |

Median wall time for the combined workloads fell from 0.70 to 0.60
seconds and median peak RSS from 16,604 to 16,496 KiB. The complete
timed call workload was 2.5× faster. Offset and waveform rows took
about 0.4–0.5 ms longer. Split or complex offsets still use the individual
syntax regions. The editor's column and synchronization limits still
apply.

## Scan and event continuations against 266fb3d

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Signal references | 1999 §§6.5, 6.8, 6.14, pp. 58–59, 63 and 2023 §§6.6, 6.9, 6.15, pp. 65–66, 70 | Ignore equals signs, semicolons and offsets inside quoted pins and comments, including expressions with three quoted pins. |
| Cyclized data | 1999 §21.1, pp. 100–101 and 2023 §21.2, pp. 108–109 | A hidden equals sign now establishes the data role beyond the 16 separators used for short vectors. Checked repeat, length and base flags. |
| Non-cyclized data | 1999 §21.3, p. 102 and 2023 §21.4, p. 110 | An offset selects events for a single pair or a block. Recover when the brace, the equals sign or both fall beyond the column limit. |
| Procedure and macro data | 1999 §§22.4–5, 24.5, pp. 105, 112–113 and 2023 §§22.4–5, 24.6, pp. 113, 121–122 | Preserve # and % substitutions even at column one. The next pin takes ordinary data. |
| Annotations | 1999 §13, p. 74 and 2023 §13, p. 81, plus [Tessent examples](#tool-forms) | Check ANN before and after a split assignment and keep annotation punctuation out of the assignment check. |
| Parenthesized flag operands | [Design 2005 extensions](#design-2005-extensions), §15.4 | Restore the operand after a hidden repeat, length or decimal flag. Return to data after its closing parenthesis. |

Vim and terminal-mode gVim gave the following results per edition.
The comparisons check the visible continuation and following statement
against the same text with `synmaxcol=0`.

| Cases | Comparisons | Mismatches before | Mismatches after |
|---|---:|---:|---:|
| 24 data rows, four statement types, four pin layouts, seven payloads, limits 48 and 3000 | 224 | 224 | 0 |
| Single and braced event lists with one or twenty rows, limit 48 | 16 | 16 | 0 |
| Split offsets, additional pairs and event separators, limit 48 | 12 | 12 | 0 |

Additional checks placed the operator around column limits 24, 48,
80 and 3000. Each editor also passed 240 direct jumps into streams of
17 to 900 rows and 72 cases with parenthesized operands before long data.
Unlimited highlighting matched the previous revision
on 1,332 scan lines and 1,052 timed lines in each edition. With
`maxmempattern=256` KiB, both editors handled 3,000 adjacent comments
or assignments and 33 rows of 32,768 characters each. Recovery uses
the preceding line. A jump beyond the synchronization window or a
delimiter hidden inside a token spanning several lines can still lose
context.

Vim 9.2 median milliseconds over nine alternating pairs on CPU 4. Each
scan workload uses 40 calls with 96 data rows per call, followed by
another pin and Stop. At column limit 48 the hidden case pads the
space before the equals sign by 60 columns. The timed and vector
workloads follow the [earlier benchmark](#timed-data-and-pattern-boundaries-against-36e2065).

| Workload | 266fb3d | Updated |
|---|---:|---:|
| Hidden operator, eight characters per row | 36.82 | 17.08 |
| Hidden operator, 512 characters per row | 343.04 | 99.64 |
| Hidden operator, repeat flag and substitutions | 46.67 | 19.47 |
| Visible operator, eight characters per row | 23.95 | 16.14 |
| 20,000 vectors | 75.06 | 77.45 |
| 20,000 wrapped vectors | 124.84 | 127.08 |
| 3,000 waveform rows | 12.81 | 12.21 |
| 3,000 single-line definitions | 20.14 | 20.08 |
| 3,000 timed subwaveform rows | 11.42 | 12.96 |
| 1,000 timed calls | 152.31 | 170.55 |
| 3,000 offset rows | 9.25 | 9.07 |
| 100 vector jumps | 12.72 | 12.67 |
| 100 signal jumps | 11.24 | 11.80 |
| 100 typed cell jumps | 10.85 | 9.81 |
| 100 indexed cell jumps | 13.71 | 14.31 |

Median wall time fell from 1.03 to 0.76 seconds and median peak RSS
from 16,632 to 16,112 KiB. The longest scan workload was 3.4× faster.
Ordinary and wrapped vectors took about 2 ms longer. Timed calls took
about 18 ms longer.

## Timing expressions against 081c8fa

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments and quoted names | 1999 §§6.5, 6.8, pp. 58–59 and 2023 §§6.6, 6.9, pp. 65–66 | Ignore apostrophes inside names and block comments. A line comment can interrupt a time expression. |
| Timing expressions and waveform events | 1999 §§6.13, 18.1, pp. 61–63, 84–86 and 2023 §§6.14, 18.2, pp. 68–70, 92–95 | Distinguish division from comment openers. A hidden closing apostrophe can end a Period or event time on the same line or a continuation. |
| Spec and Selector | 1999 §19.1, pp. 94–95 and 2023 §19.2, pp. 103–104 | Preserve the next limit, assignment, category or selector in either Spec ordering. |
| Annotations | 1999 §13, p. 74 and 2023 §13, p. 81, plus [Tessent examples](#tool-forms) | Recognize ANN and TESSENT_PRAGMA after a long expression. Rechecked all 12 documented pragma kinds. |

Vim and terminal-mode gVim gave the same counts **per edition**.
Each comparison checks visible syntax groups against unlimited width.
The first two sets use ten expression forms in fifteen contexts at
`synmaxcol` 24, 48, 64, 80, 96 and 3000. The last set checks the next
assignment or continuation and the next pattern statement at limit 48.

| Cases | Comparisons | Mismatches before | Mismatches after |
|---|---:|---:|---:|
| One-line expressions | 900 | 386 | 0 |
| Expressions split after an operator | 900 | 590 | 0 |
| Split quoted names and block comments | 48 | 34 | 0 |

Both editors handled runs of 10,000 divisions, comments, quoted operands
and mixed divisions and comments at `maxmempattern=256` KiB. A literal
`//` inside a name or block comment leaves the continuation open. Recovery
uses one preceding line. Multiple unfinished statements past the column
limit or a fragment that could also be the end of a comment can remain
ambiguous. The [suite](../tests/syntax/test_stil.vim) checks token roles
independently of the width comparisons.

Vim 9.2 median replay milliseconds across nine alternating pairs on CPU 4.
The Spec cases repeat `delay = '…';` 3,000 times in one category.
The remaining cases use the [vector and timing workloads](#timed-data-and-pattern-boundaries-against-36e2065).

| Workload | 081c8fa | Updated |
|---|---:|---:|
| Spec with `2ns` | 12.59 | 12.35 |
| Spec with `clk/2 + 1ns` | 14.06 | 12.79 |
| Spec with `min("clk'fast", "period") /* scale */ / 2 + 1ns` | 370.75 | 19.46 |
| 20,000 vectors | 79.93 | 76.37 |
| 20,000 wrapped vectors | 133.47 | 135.78 |
| 3,000 waveform rows | 12.46 | 13.47 |
| 3,000 single-line definitions | 19.82 | 22.32 |
| 3,000 timed subwaveform rows | 13.43 | 12.53 |
| 1,000 timed calls | 172.81 | 169.38 |
| 3,000 offset rows | 9.49 | 9.02 |
| 100 vector jumps | 13.49 | 12.28 |
| 100 signal jumps | 12.13 | 12.17 |
| 100 typed cell jumps | 9.98 | 10.74 |
| 100 indexed cell jumps | 14.28 | 13.71 |

Median wall time fell from 1.01 to 0.65 seconds. Median peak RSS was
16,600 and 16,592 KiB respectively. The mixed Spec case was 19× faster.
Wrapped vectors and single-line definitions took about 2–3 ms longer.

## Timed data and pattern boundaries against 36e2065

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Multi-bit and timed data | 1999 §§21.2–3, pp. 101–102 and 2023 §§21.3–4, pp. 109–110 | End inner data at a hidden brace. Keep a following pin or wrapped value inside the vector. Recognize the next offset or pin after a hidden timed semicolon. |
| Labels and pin names | 1999 §§6.8, 21.5, pp. 59, 103 and 2023 §§6.9, 21.6, pp. 65–66, 111 | Check the punctuation after the complete name. A dot alone had kept labels inside the previous vector. |
| Comments, Include and Ann | 1999 §§6.5, 10, 13, pp. 58, 71–72, 74 and 2023 §§6.6, 10, 13, pp. 65, 78–79, 81 | Skip quoted names and consecutive comments when finding statement endings beyond the column limit. Include and Ann can follow the vector on that line. |
| Pattern statements | 1999 §22, pp. 103–108 and 2023 §22, pp. 111–117 | Test Call, Macro, V, MatchLoop and BreakPoint after a long row. Also check the legacy spaced IDDQ form and 2023 clock controls with commented indices. |
| Tessent annotations | [Shell and IJTAG examples](#tool-forms) | Test ANN after a timed block, ANN as a pin, and a pragma before the next pattern statement. These synthetic layouts check editor recovery. |

Both editors passed the following probes at `synmaxcol=48`. A case fails
if any checked role is wrong. Each edition also matched the previous
syntax groups at every byte of a 1,052-line fixture at unlimited width.
The fixture combined four statement forms, offsets, pin names, event
lists, split pairs and annotations.

Additional regressions cover a second timed or multi-bit block past
the column limit, arithmetic in a following call, trailing `// TODO`,
and a procedure containing a quoted or commented brace. A pin lookup
with 3,000 adjacent comments runs at `maxmempattern=256` KiB. Recovery
uses the previous line and the following token. Several unfinished
blocks hidden on one line can still be ambiguous.

| Probe | Cases in 1999 / 2023 mode | Failures before | Failures after |
|---|---:|---:|---:|
| Statements after three kinds of data | 48 / 51 | 33 / 36 | 0 / 0 |
| Pins after a nested block | 240 / 240 | 81 / 81 | 0 / 0 |
| Labels after a hidden brace | 90 / 90 | 45 / 45 | 0 / 0 |
| Wrapped assignments | 16 / 16 | 16 / 16 | 0 / 0 |
| Timed semicolons | 60 / 60 | 30 / 30 | 0 / 0 |
| Annotations in scan lists, signals and patterns | 100 / 100 | 0 / 0 | 0 / 0 |

Vim 9.2 median milliseconds across nine alternating pairs. Alongside the
[previous workloads](#multiline-subwaveforms-against-99b123b), replay
1,500 pairs of `@10 io=DU;` and `@20 { pin=H; io=LU; }` in one vector.
The timed call workload uses 1,000 four-line examples at column limit 48.
Each starts with `Call load {`, then `clk=P;`, a timed block with 40 DU
pairs followed by `} } W slow; Ann {* note *}`, then `IddqTestPoint;`.

| Workload | 36e2065 | Updated |
|---|---:|---:|
| 3,000 offset rows | 107.93 | 8.55 |
| 1,000 timed calls | 150.20 | 156.16 |
| 20,000 vectors | 73.01 | 75.02 |
| 20,000 wrapped vectors | 117.04 | 124.99 |
| 3,000 waveform rows | 12.80 | 12.31 |
| 3,000 single-line definitions | 19.71 | 19.58 |
| 3,000 timed subwaveform rows | 11.71 | 11.70 |
| 100 vector jumps | 12.17 | 12.30 |
| 100 signal jumps | 11.23 | 11.25 |
| 100 typed cell jumps | 9.21 | 9.34 |
| 100 indexed cell jumps | 12.94 | 13.71 |

Median wall time fell from 0.64 to 0.55 seconds. Median peak RSS was
16,416 and 16,168 KiB respectively. The large speedup (12.6×) was
specific to complete, simple offset rows. Wrapped vectors took about
8 ms longer and timed calls about 6 ms longer in this run.

## Multiline subwaveforms against 99b123b

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Duration and event scope | 1999 §18.1, pp. 84–86 and 2023 §18.2, pp. 92–95 | When the opening brace is past `synmaxcol`, recover the event list on the next line. Test splits before the colon, within a comment or time expression and before the brace. Use the next labeled Duration or Waveforms header to recover after a hidden closer. Keep event scope when another definition opens on the same hidden part of a line. |
| Timed event lists | Same clauses and 1999 Tables 9–12, pp. 87–89 and 2023 Tables 28–31, pp. 96–98 | Batch complete timed event rows. Check the label, slash, event, index and transition back to Waveforms. Subwaveform references remain specific to Waveforms. |
| Protected text | 1999 §§6.5, 13, pp. 58, 74 and 2023 §§6.6, 13, pp. 65, 81. Tessent ANN and pragma examples in [tool forms](#tool-forms) | Braces in comments, Ann and ANN payloads leave the event list open. The Tessent cases test highlighting inside a synthetic example. |

In both editors and editions, 60 of 70 layouts disagreed with unlimited
highlighting before this change and zero disagreed afterwards. The probe
compared columns 1–47 at `synmaxcol=48` with `synmaxcol=0` for ten headers
and seven event tails. At unlimited width, all byte positions in two
additional fixtures (437 lines of event cases and 311 lines of definitions)
agreed with the baseline. Both editors also passed the 115 and 125
reserved-word checks and all 12 documented Tessent pragma kinds.

Vim 9.2 medians in milliseconds across nine alternating pairs. The
[eight workloads below](#timing-labels-and-vocabulary-against-acd5c65)
ran alongside a multiline definition with 3,000 copies of
` edge: '0ns' D/U[0]; '1ns' V;`. The replay from the start checked
the label, U and index on the last row.

| Workload | 99b123b | Updated |
|---|---:|---:|
| 3,000 timed event rows | 222.85 | 10.95 |
| 3,000 single-line definitions | 18.27 | 17.95 |
| 20,000 vectors | 69.90 | 68.81 |
| 20,000 wrapped vectors | 116.65 | 113.72 |
| 3,000 waveform rows | 12.57 | 10.99 |
| 100 vector jumps | 11.49 | 11.34 |
| 100 signal jumps | 11.69 | 10.78 |
| 100 typed cell jumps | 8.98 | 8.52 |
| 100 indexed cell jumps | 12.13 | 11.77 |

Median wall time fell from 0.58 to 0.33 seconds and median peak RSS from
16,336 to 16,308 KiB. The large gain applies to long runs of simple timed
events. The smaller differences varied across runs.

## Timing labels and vocabulary against acd5c65

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Reserved words and events | 1999 Tables 1, 9–12, pp. 56, 87–89 and 2023 Tables 19, 28–31, pp. 63, 96–98 | Both editors matched the expected roles at all 115 and 125 table entries respectively. Event tests also cover the spellings in the timing clauses. |
| Units | 1999 Tables 3–4, pp. 62–63 and 2023 Tables 21–22, p. 69 | Check each of ten unit spellings with twelve prefixes and without a prefix in both editions. These checks exercise token recognition only. |
| Labels and timing | 1999 §§6.3, 6.8, 18.1, 21.5, pp. 55–56, 59, 84–85, 103 and 2023 §§6.4, 6.9, 18.2, 21.6, pp. 62–63, 65–66, 92, 94, 111 | Both grammars use Duration but omit it from the reserved tables. In `Duration: Duration '1ns'` the colon selects a label and the second word remains a property. Also check a qualified label and a colon after a comment and newline. |
| Subwaveform boundaries | Same timing clauses and 1999 §6.5, p. 58 and 2023 §6.6, p. 65 | Group up to 32 complete single-line definitions during replay. Handle inline block comments before the label, in the header and after the brace. A closing brace beyond column 48 no longer hides the next definition's property or brace in these cases. An open comment stays in the multiline rules. |
| Signal attributes | 2023 §§14.2, 18.2, pp. 82, 92 | Check ScanClock followed by a comment and a semicolon on the next line after a hidden FreeRunningClock closer. |

Separate probes passed 360 contextual checks in 1999 mode and 324 in
2023 mode, including labels, references and Tessent name collisions.
Both editors also passed all 12 Tessent pragma kind checks. With
`synmaxcol=0`, displayed syntax groups agreed with batching disabled
for every byte of a 311-line subwaveform fixture in each edition. It
included divisions, quoted names, comments and Ann and ANN payloads.

Vim 9.2 median milliseconds over nine alternating pairs, using the seven
workloads below plus a SubWaveforms block with 3,000 copies of
`pulse: Duration '1ns' { '0ns' D; }`. The latter replayed from the
start and checked the property and event on the last definition.

| Workload | acd5c65 | Updated |
|---|---:|---:|
| 3,000 subwaveform definitions | 180.51 | 17.55 |
| 20,000 vectors | 64.91 | 66.74 |
| 20,000 wrapped vectors | 107.40 | 106.26 |
| 3,000 waveform rows | 11.05 | 11.00 |
| 100 vector jumps | 10.48 | 10.61 |
| 100 signal jumps | 10.19 | 9.96 |
| 100 typed cell jumps | 8.56 | 8.75 |
| 100 indexed cell jumps | 11.67 | 11.51 |

Median wall time for all eight workloads fell from 0.47 to 0.30 seconds.
Median peak RSS fell from 16,392 to 16,068 KiB. The large gain applies
to repeated complete definitions. Other timings varied in both directions.

## Quoted records and clock references against 7c25fe7

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Comments and annotations | 1999 §§6.5, 13, pp. 58, 74 and 2023 §§6.6, 13, pp. 65, 81 | On a jump, check for the end of protected text before treating quoted examples as declarations or scan data. Check a comment that closes immediately after the last record. |
| Signal declarations and scan lists | 1999 §§14, 20, pp. 74–75, 97–99 and 2023 §§14, 20, pp. 81–82, 105–107 | Retain declaration and scan contexts in real lists longer than the synchronization window. Braced records with CT types and escaped indexed names come from extension fixtures. |
| Clock references | 2023 §§6.4, 14.2, 15.2, 18.2, pp. 62–63, 82, 85, 92 | Require a semicolon to recover at the ScanClock attribute. An indexed or plain clock named ScanClock keeps the following clock inside the Timing list. This disambiguates a keyword omitted from Table 19. |
| Subwaveform repeat | 1999 §§6.3, 18.1, pp. 55–56, 84–88 | Added a separate assertion for `\r2 CompareOff;` without an index. The repeat alone selects a name. |
| Tessent annotations | Shell Reference Manual v2023.4, STIL_ANNOTATION_INTERVAL and the IJTAG variable fixture documented below | Check ANN and wrapped pragma options with braced values and quoted paths. Embedded code samples exercise editor recovery only. |

Both editors passed the earlier 80 jump cases. In a second matrix, each
edition went from 30 mismatches to zero in 45 comparisons with
`:syntax sync fromstart`. The second matrix combined Ann, ANN and block
comments with a quoted signal row, two CT rows or an indexed record and
1, 3, 10, 32 or 128 intervening lines. The vocabulary and 12 pragma kind
checks passed again. Clause 7 ordering and cross-reference resolution
remain outside the editor checks.

Vim 9.2 medians in milliseconds over nine alternating pairs using the
[handoff workloads](codex-handoff.md#benchmark-reference). Each process
also made 100 jumps per list at rows `2 + (n * 7919) % 19999` for
`n = 0..99` after an opener and 20,000 copies of the corresponding
record row. Each lookup checked the enclosing syntax group at column 3.

| Workload | 7c25fe7 | Updated |
|---|---:|---:|
| 20,000 vectors | 64.85 | 64.90 |
| 20,000 wrapped vectors | 103.76 | 108.36 |
| 3,000 waveform rows | 10.63 | 10.87 |
| 100 vector jumps | 9.81 | 9.76 |
| 100 signal jumps | 9.07 | 9.68 |
| 100 typed cell jumps | 7.67 | 8.06 |
| 100 indexed cell jumps | 10.71 | 11.18 |

Median wall time was 0.27 seconds for both runs and peak RSS changed from
16,532 to 16,248 KiB. The extra jump checks cost under 1 ms per 100 jumps
in these samples. Wrapped vectors took about 4.6 ms longer. The guard
looks ahead at most 15 more quoted rows to limit work in real scan lists.
Longer examples or text containing nested code can still confuse recovery.

## Context checks against 3c26ac3

| Rule | Evidence (printed pages) | Result |
|---|---|---|
| Labels and conditions | 1999 §§6.3, 21.5, 22.3, pp. 55–56, 103–105. 2023 §§6.4, 21.6, pp. 62–63, 111 | In 1999 mode a colon selects a label for C, CompareOff and CompareOffWindow. A condition still starts a vector. In 2023 mode the same label rule applies to clock fields and start and stop controls omitted from Table 19. These are highlighting choices where the vocabulary table and statement syntax differ. |
| Waveform references | 1999 §18, pp. 84–88 | A repeat, dotted suffix or [#] selects a subwaveform named CompareOff or CompareOffWindow. Bare and slash-separated comparisons keep their event color. |
| Clock names | 2023 §§14.2, 18.2, 22.13–14, pp. 82, 92, 116–117 | In a Timing clock list, Gated before a brace and LeadingEdge before an index identify signals. OffState still selects an event across comments and newlines. |
| Protected text | 1999 §§6.5, 6.8, 13, pp. 58–59, 74. 2023 §§6.6, 6.9, 13, pp. 65–66, 81. Tessent ANN and variable pragma fixtures | Check the preceding line before restarting at a vector, group declaration or scan length. A closing delimiter after plain text can veto the restart. Nested code examples can still resemble real statements. |

In each editor and edition, 44 of 80 cold lookups disagreed with
`:syntax sync fromstart` before the change and zero disagreed afterwards.
The matrix combined four openers (Ann, Tessent ANN, block comment and
quoted signal), four sample lines (vector, SignalGroups and ScanLength
with and without a trailing comment), and 1, 3, 10, 32 or 128 body lines.
The next Pattern also matched in every case. Both editors passed the
115 and 125 vocabulary checks and all 12 Tessent pragma kinds.
Additional cases cover a direction on the line after a closing quote,
inline and trailing comments, and isolated slashes and asterisks. With
`maxmempattern=256` and `synmaxcol=0`, the suite checks a 12,000-character
line followed by 940 lines of punctuated annotation text.

Vim 9.2 medians in milliseconds over nine alternating pairs, using the
[handoff workloads](codex-handoff.md#benchmark-reference) in fresh
`vim -Nu NONE -i NONE -n -es` processes with group assertions.

| Workload | 3c26ac3 | Updated |
|---|---:|---:|
| 20,000 vectors | 71.73 | 71.53 |
| 20,000 wrapped vectors | 111.92 | 113.20 |
| 3,000 waveform rows | 11.37 | 11.89 |
| 100 vector jumps | 11.25 | 12.16 |

Median wall time for all four workloads went from 0.24 to 0.25 seconds
and median peak RSS from 15,648 to 15,812 KiB. Plain vector times were
similar, and 100 jumps took about 0.9 ms longer. An earlier approach using
`containedin` for each clock field took about 150 ms on the same rows.
The clock list now selects those matches locally. Recheck costs if adding
more globally visible matches or expanding the synchronization window.

## IEEE 1450

Printed pages refer to the IEEE 1450-1999 (R2011) and IEEE 1450-2023
PDFs indexed by the local `1450-stil` skill. The two additional local
sources are the STARC usage guide and the Siemens STILVerify manual.
The Design 2005 and tool sections below preserve previous compatibility
checks. They do not establish requirements for either base edition.
The vocabulary check found a specialized group for all 115 entries in
1999 Table 1 and 125 in 2023 Table 19. Several roles share a spelling.

| Clause | 1999 pages | 2023 pages | Rule and check | Result |
|---|---|---|---|---|
| 6 | 55–67 | 62–73 | Case, comments, quoted and dotted names, ranges, units, comparisons, `min()`, `max()`, waveform characters | Kept |
| 7 | 67–70 | 73–76 | Ordering, dependencies and compression | Outside highlighting |
| 8–9 | 70–71 | 76–78 | Version, Header, Title, Date, Source, History | Kept |
| 10 | 71–72 | 78–79 | Include, IfNeed and nested filenames | Kept |
| 11–12 | 73–74 | 79–81 | UserKeywords and UserFunctions lists, calls in expressions | Kept. Arbitrary custom statement names remain identifiers |
| 13 | 74 | 81 | Ann in declarations, lists and vectors | Kept |
| 10, 13 | 71–72, 74 | 78–79, 81 | Include, IfNeed and Ann inside ScanChainGroups, Variables, ClockingProcedure and WFCMap | Fixed nested statements. Mapping data keeps its character color |
| 14–15 | 74–80 | 81–88 | Directions, Termination, DefaultState, Base, Alignment, scan attributes, DataBitCount and group expressions | Kept |
| 14–15, 18 | — | 81–88, 91–102 | ScanClock, FreeRunningClock, edges, OffState and Gated | Kept in 2023 |
| 14, 18 | — | 82, 92 | FreeRunningClock on a signal and in Timing with clocks named `Fixed`, `Variables` or `ClockStructures` | Fixed. Clock names retain their identifier color and the fields inside stay visible |
| 16–17 | 80–83 | 88–91 | PatternExec, PatternBurst, domain names, PatList, Start, Stop | Kept |
| 17.1 / 17.2 | 82 | 90 | Termination overrides at burst and PatList entry level | Fixed. A signal named `ScanEnable` or `Equivalent` no longer hides the termination value |
| 18 | 83–93 | 91–102 | Definitions, inheritance, event lists, Duration, subwaveform repeats and indexes | Kept |
| 6, 18 | 59, 84–86 | 66, 92–95 | Repeated, dotted or indexed subwaveform references | Fixed. `Waveforms` can reference a label such as `lib.S`. Events in `SubWaveforms` definitions and slash-separated lists retain event colors. Vector repeats take data |
| 19 | 94–97 | 102–105 | Spec, Category, Variable, Selector, Min, Typ, Max and Meas | Kept |
| 19 | 94–97 | 102–105 | Extension names in either Spec ordering and in Selector, e.g. `Fixed` and `ScanEnable` | Fixed. Names no longer start vendor statements or hide timing fields |
| 20 | 97–99 | 105–107 | ScanChain declaration, lengths, cells, inversion, clocks and endpoints | Kept |
| 6, 20 | 55–67, 97–99 | 62–73, 105–107 | Signed indices in scan cell lists, including braced lists from Tessent | Fixed the sign operator |
| 21 | 100–103 | 108–111 | Cyclized, multi-bit, timed and scan data, labels and base, repeat and length flags | Kept |
| 21–22 | 100–108 | 108–117 | Long vectors, procedure and macro arguments with a closing brace beyond Vim’s syntax column limit | Fixed the following statement for flat vectors on one or two lines |
| 10, 13, 21 | 71–74, 100–103 | 78–81, 108–111 | Hidden `=` or `;` before a continuation | Fixed pin names, flags and data. A fresh assignment, Ann or Include can end a preceding payload |
| 22.2, 6 | 60, 104 | 67, 112 | `WaveformTable fast;` and `WaveformTable lib.fast;` were colored as definitions | Fixed. Semicolon references use Statement like W, definitions use Block |
| 22 | 103–108 | 111–117 | V, C, Call, Macro, Loop, MatchLoop, Goto, BreakPoint, IDDQTestPoint, Stop, ScanChain activation | [Fixed hidden argument boundaries](#pattern-statements-and-call-arguments) |
| 22.13–14 | — | 116–117 | FreeRunningClockStart and FreeRunningClockStop | Kept in 2023 |
| 23–24 | 108–115 | 117–126 | Pattern, TimeUnit, Procedures, MacroDefs, Shift, # and % | [Fixed routine boundaries](#pattern-and-scan-routines). ShiftMultiple remains specific to 2023 |

The legacy setting retains the spaced IDDQ example and CompareZ forms.
Both settings recognize CompareOff and CompareOffWindow.

### Context checks against 0cccfee

The 2026-12-26 audit checked syntax groups at 115 reserved words in 1999
Table 1 (p. 56) and 125 in 2023 Table 19 (p. 63). All matched their
expected roles. The Siemens example on pp. 14–15 matched at 168 token
positions per edition, including names, comments and vector data. The
12 pragma kinds listed in the syntax file also passed checks for marker,
kind, option, quoted value, annotation introducer and following statement
in each mode. These counts come from local probes, separate from the
committed regression suite.

| Source | Rule | Result |
|---|---|---|
| 1999 §§6.3, 6.8, 18.1, pp. 55–56, 59, 84–86. 2023 §§6.4, 6.9, 18.2, pp. 62–63, 65–66, 92–95 | A repeat or dotted reference selects a subwaveform name | Fixed 1999 references beginning with D, h, l, t, v or x. Table 19 reserves those spellings in 2023. Bare and numerically indexed codes still favor events when the role is ambiguous. |
| 1999 §§21–22, pp. 100–108. 2023 §§21–22, pp. 108–117 | Vector boundaries after long assignments | Fixed later lines, including timed events, multi-bit data and macro or procedure arguments. Tested at column limits 48 and 0. |
| Tessent compatibility fixtures and 1999 §13, p. 74, 2023 §13, p. 81 | Leading annotations in ScanCellType | Fixed recognition of CellIn and CellOut after a mixture of Ann and vendor ANN. The combination is a plugin regression case. Vendor acceptance is unverified. |

### Replay measurements

Vim 9.2, patches 1–1514, using the [handoff workloads](codex-handoff.md#benchmark-reference)
in rotating order. Each cell gives median syntax time in milliseconds,
process wall time in seconds and peak RSS in KiB. Plain vectors and jumps
used seven runs each, other rows five. The 9da19c3 syntax file matches
0cccfee. The capture test replaces V with Cap and checks column 12.

| Workload | d2e5610 | 9da19c3 | Audited version |
|---|---:|---:|---:|
| 20,000 vectors | 78.49 / 0.09 / 13648 | 89.50 / 0.10 / 13724 | 53.66 / 0.06 / 13612 |
| 20,000 wrapped vectors | 107.96 / 0.12 / 15328 | 120.14 / 0.13 / 15316 | 83.37 / 0.09 / 15356 |
| 3,000 waveform rows | 101.14 / 0.11 / 12368 | 114.85 / 0.12 / 12380 | 34.56 / 0.04 / 12360 |
| 100 jumps | 6.65 / 0.02 / 13724 | 7.79 / 0.02 / 13676 | 8.08 / 0.02 / 13628 |
| 20,000 captures | unsupported | 185.17 / 0.19 / 13848 | 181.53 / 0.19 / 13916 |

Batching improves sequential replay but adds lookahead on jumps. These
measurements cover syntax replay on synthetic buffers. Actual redraw time
also depends on visible text, editor settings and machine load.

### Follow-up checks against 2a33d88

| Rule | Evidence | Result |
|---|---|---|
| Optional waveform name after a signal expression | 1999 §18.1, pp. 84–85 and 2023 §18.2, pp. 92–94 | Fixed. In `'bus[0..3]' DATA { ... }` the name DATA was colored as packed events. Signal expressions now return to the waveform header. Timed vector assignments still accept packed events. |
| Short and long waveform events | 1999 §18.2, Tables 9–12, pp. 87–89 and 2023 §18.3, Tables 28–31, pp. 96–98 | Both modes check 23 code and name pairs on both sides of a slash. The two CompareUnknown codes are X and x. |
| Include before CellIn or CellOut | 1999 §§6.7 and 10, pp. 58, 71–72 and 2023 §§6.8 and 10, pp. 65, 78–79, combined with the Tessent scan fixtures | Fixed. The cell check skips complete Include statements, segmented quoted filenames, optional IfNeed and mixed Ann and ANN prefixes. This combination tests plugin behavior. Neither base edition defines ScanCellType. |

The greedy replay rule now includes quoted pins on subsequent vector
rows. It handles runs of up to 16 simple STARC Cap statements separately
(SSTAG 6.20, PDF p. 118). Comments and nested data still use the full
rules. Replay remains linear in the input examined with a fixed lookahead
of 16 statements and no additional file access.

The same Vim build, run counts and units as above apply. Alternate each
workload between 2a33d88 and the new rules. For quoted rows, enclose each
pin name in double quotes and check the data at column 12 for V and 14 for
Cap. For the comment case repeat `V { a=1; /* note */ b=H; }` and check
column 7. The small differences on plain rows varied between runs.

| Workload | 2a33d88 | Follow-up |
|---|---:|---:|
| 20,000 vectors | 56.39 / 0.07 / 13660 | 58.27 / 0.07 / 13756 |
| 20,000 wrapped vectors | 94.78 / 0.11 / 15376 | 91.24 / 0.10 / 15372 |
| 3,000 waveform rows | 35.82 / 0.04 / 12316 | 34.67 / 0.04 / 12436 |
| 100 jumps | 8.82 / 0.02 / 13732 | 8.59 / 0.02 / 13708 |
| 20,000 captures | 191.84 / 0.20 / 13836 | 56.68 / 0.07 / 13760 |
| 20,000 quoted vectors | 116.76 / 0.13 / 13884 | 76.92 / 0.09 / 13772 |
| 20,000 quoted captures | 573.64 / 0.58 / 14316 | 79.25 / 0.09 / 14468 |
| 10,000 vectors with comments | 272.08 / 0.28 / 12612 | 261.80 / 0.27 / 12692 |

### Statement boundaries against f4a8da0

| Rule | Evidence | Result in both modes |
|---|---|---|
| Single-quoted expressions | 1999 §§6.13–14, pp. 61–63 and 2023 §§6.14–15, pp. 68–70 | Fixed a hidden closing quote in a simple single-line expression. The next Waveforms block or timed event retains its role. Expressions containing strings or comments keep the general multiline rules. |
| Pattern statements following a vector | 1999 §§22.1–2, 22.10–11, pp. 103–104, 107–108 and 2023 pp. 111–112, 115–116 | Fixed the next visible line after a hidden brace followed by W, WaveformTable, Stop or IDDQTestPoint. Tested Tessent's IddqTestPoint spelling separately as a compatibility case. |
| Comments as whitespace | 1999 §§6.5, 21, pp. 58, 100–103 and 2023 §§6.6, 21, pp. 65, 108–111 | A trailing // protects embedded /* past the column limit on flat and wrapped vectors. After a hidden semicolon and a multiline comment the next pin is a name. Without a new assignment, waveform characters remain data. The Design 2005 integer assignment operator := also resumes the correct role. |

The greedy replay rule accepts up to 16 complete block comments per
single-line vector and a trailing line comment. Each comment stops at
its first closing delimiter. Multiline comments use the general rules.
The existing limit of 16 statements per batch keeps lookahead bounded.
There is no new file access or persistent buffer cache.

A separate comparison checked 150,554 visible character positions in
mixed vectors, captures and waveform rows across both editions at column
limits 0, 26, 32 and 48. All matched the unlimited-column baseline.

Using the workloads and units above, pin both runs to CPU 4 with
`taskset -c 4`. Alternate 21 pairs for plain vectors and jumps, 15
pairs otherwise. For trailing comments use `V { a=1; b=H; } // note`
and check column 7. Extra checks cost up to 7.7% on these uncommented
cases. Replay time fell 89% with block comments and 74% with line comments.

| Workload | f4a8da0 | Boundary fixes |
|---|---:|---:|
| 20,000 vectors | 65.04 / 0.08 / 13700 | 65.51 / 0.08 / 13632 |
| 20,000 wrapped vectors | 102.26 / 0.12 / 15372 | 104.41 / 0.12 / 15348 |
| 3,000 waveform rows | 40.62 / 0.05 / 12388 | 40.62 / 0.05 / 12532 |
| 100 jumps | 9.97 / 0.02 / 13700 | 9.94 / 0.02 / 13768 |
| 20,000 captures | 60.93 / 0.07 / 13788 | 62.09 / 0.07 / 13852 |
| 20,000 quoted vectors | 82.15 / 0.10 / 13828 | 88.46 / 0.10 / 13820 |
| 20,000 quoted captures | 85.21 / 0.10 / 14324 | 85.98 / 0.10 / 14300 |
| 10,000 vectors with block comments | 293.95 / 0.30 / 12620 | 32.83 / 0.04 / 12620 |
| 10,000 vectors with trailing comments | 115.83 / 0.13 / 12512 | 29.58 / 0.04 / 12708 |

### Scan lists against 8f59796

| Rule | Evidence | Result in both editions |
|---|---|---|
| Terminate ScanCells, ScanMasterClock and ScanSlaveClock at a semicolon | 1999 §§20.1–2, pp. 98–99 and 2023 §§20.2–3, pp. 106–107 | Fixed the following property when the semicolon is past the column limit. Quoted semicolons, inversion marks and comments retain their roles. |
| End a braced list at its closing brace | Tessent compatibility fixtures and STARC SSTAG PDF p. 143 | Fixed the property after a long record line. Braces inside quoted names, comments, Ann and ANN do not end the tested lists. STARC illustrates the Design 2005 extension. Neither base edition requires a braced list. |
| Recover a cell type on a cold jump | Tessent CT-prefixed fixtures, with comment forms from 1999 §6.5, p. 58 and 2023 §6.6, p. 65 | Fixed jumps into 1,200-row lists with inversions, multiple records or trailing comments. Plain quoted pairs alone remain ambiguous beyond the synchronization window. |

Greedy replay groups up to 32 complete scan lines. A semicolon ends
an IEEE list. In a braced list the shortcut accepts up to 32 quoted
records per line. Visible text still uses the existing token groups.
Incomplete records, annotations and block comments use the full rules.
The CT restart requires two consecutive typed rows. A single apparent
record could be two names at the end of an IEEE list. Repeated lookalikes
in distant comments can still mislead Vim until it reaches the comment
end or the next vector block.
The recovery check inspects the preceding line and adds no file access.
A comparison of 206,452 visible character positions across both modes
and column limits 0, 26, 48 and 3000 matched unlimited replay at 8f59796.

Use the same pinned Vim setup as above, with 21 pairs for plain vectors
and both jump cases and 15 otherwise. For each scan workload, repeat
20,000 rows between `ScanCells {` and `} ScanOut so;` and check column 3
of the last line for a property. Use `"a" CTSIQ;`, `"a" CT1; "b" CT2; "c" CT3;`,
`"a" "FD1"; "b" "FD2";` and `"a" CT1; // note`, respectively. For IEEE
lists use `ScanCells` and `; ScanOut so;` around `"a" "b" ! "c"` or
`foo bar ! baz`. For scan jumps use the commented records and check CT1
at column 5 of row `2 + (n * 7919) % 19999` for n from 0 to 99 with
default synchronization. Cells show median syntax ms / wall s / peak KiB.

| Workload | 8f59796 | Scan fixes |
|---|---:|---:|
| 20,000 vectors | 58.80 / 0.07 / 13692 | 59.46 / 0.07 / 13616 |
| 20,000 wrapped vectors | 88.96 / 0.10 / 15340 | 90.47 / 0.10 / 15360 |
| 3,000 waveform rows | 35.74 / 0.05 / 12612 | 36.17 / 0.04 / 12476 |
| 100 vector jumps | 8.78 / 0.02 / 13744 | 8.64 / 0.02 / 13652 |
| 20,000 captures | 55.92 / 0.07 / 13756 | 56.15 / 0.07 / 13852 |
| 20,000 quoted vectors | 77.88 / 0.09 / 13880 | 77.36 / 0.09 / 13860 |
| 20,000 quoted captures | 74.38 / 0.09 / 14352 | 75.09 / 0.09 / 14436 |
| 10,000 vectors with block comments | 30.03 / 0.04 / 12604 | 30.43 / 0.04 / 12600 |
| 10,000 vectors with trailing comments | 26.93 / 0.04 / 12616 | 27.03 / 0.04 / 12676 |
| Typed cells | 99.99 / 0.11 / 13352 | 44.44 / 0.06 / 13424 |
| Three records | 218.98 / 0.23 / 14044 | 63.19 / 0.07 / 14068 |
| Quoted pairs | 276.89 / 0.29 / 13388 | 55.77 / 0.07 / 13312 |
| Commented records | 143.10 / 0.16 / 13452 | 48.51 / 0.06 / 13452 |
| Quoted IEEE cells | 189.29 / 0.20 / 13344 | 53.65 / 0.06 / 13392 |
| Bare IEEE cells | 45.02 / 0.06 / 13508 | 44.41 / 0.06 / 13428 |
| 100 scan jumps | 305.40 / 0.32 / 13348 | 7.26 / 0.02 / 13400 |

Quoted scan rows took 56–80% less replay time and the scan jumps took
98% less. The small differences for bare cells and ordinary vectors
varied across runs. Wrapped vectors took 1.7% longer in this run.

### Declaration checks against 425265e

| Rule | Evidence | Result |
|---|---|---|
| End a Signals or SignalGroups block and recognize the following header | 1999 §§7.1, 14.1, 15, pp. 68–69, 75, 77–78 and 2023 §§7.1, 14.2, 15, pp. 74–76, 82, 85–86 | Fixed the next block after a closing brace beyond the column limit. A fresh assignment or signal direction can also end an attribute list. |
| Keep PatList entries and their references distinct | 1999 §17, pp. 81–82 and 2023 §17, pp. 89–90 | Fixed recovery at the next header. A named semicolon reference can release a list when a hidden brace is on the preceding line. Quoted names and Tessent ANN comments retain their roles. |
| Exit FreeRunningClock at the next signal attribute or WaveformTable | 2023 §§14.2, 18.2, pp. 82, 92 | Fixed recovery in nested clocks. The 1999 mode keeps its existing vocabulary. |
| Finish a quoted name on its opening line | 1999 §6.8, p. 59 and 2023 §6.9, pp. 65–66 | Fixed a string leaking into the next block when even the PatList opener was outside the visible columns. Multiline names still use a region. |

The semicolon examples exercise lexical recovery, including extension
references such as Variables. They do not establish that each example is
valid at every position. The declaration comparison checked 129,840
visible character positions against unlimited replay at 425265e across
both modes and column limits 0, 26, 48 and 3000.

Vim greedily groups up to 32 lines with up to 32 simple entries each.
Visible rows still use the ordinary token groups. This adds bounded
lookahead without a persistent cache or additional file access.
The pinned setup above used nine alternating pairs for plain vectors
and jumps, seven otherwise. The cells give median syntax ms / wall s /
peak KiB. Repeat each declaration line 20,000 times inside Signals or
PatList and check the final brace. For signal jumps, use `"a" In; "b" Out;`
and check column 5 at the same row numbers as the scan jumps.

| Workload | 425265e | Declaration fixes |
|---|---:|---:|
| Plain vectors | 60.08 / 0.07 / 13700 | 60.12 / 0.07 / 13720 |
| Wrapped vectors | 89.58 / 0.10 / 15260 | 92.69 / 0.11 / 15440 |
| Waveform rows | 37.79 / 0.05 / 12496 | 38.01 / 0.05 / 12564 |
| 100 vector jumps | 8.81 / 0.02 / 13724 | 8.63 / 0.02 / 13676 |
| Captures | 56.37 / 0.07 / 13696 | 57.90 / 0.07 / 13780 |
| `pin In;` | 87.62 / 0.10 / 13316 | 43.58 / 0.06 / 13384 |
| `"test" InOut;` | 148.33 / 0.16 / 13288 | 47.79 / 0.06 / 13400 |
| `pin In; "abc" Out; bus[7..0] InOut;` | 245.28 / 0.26 / 14028 | 71.50 / 0.08 / 14012 |
| `"abc" Out; // note` | 196.14 / 0.21 / 13372 | 49.01 / 0.06 / 13452 |
| `pin In { DefaultState U; }` | 601.23 / 0.61 / 13996 | 652.03 / 0.66 / 13984 |
| PatList `"abc";` | 103.64 / 0.12 / 13344 | 40.53 / 0.05 / 13424 |
| 100 signal jumps | 8.94 / 0.02 / 13508 | 8.15 / 0.02 / 13448 |

Simple signal rows took 50–75% less replay time and the pattern list
took 61% less. Checking for boundaries added work to nested attribute
rows, which took 8.4% longer. Wrapped vectors took 3.5% longer in this run.

### Signal attributes and cell definitions against 7e03d7d

| Rule | Evidence | Result in both editions |
|---|---|---|
| End a Base Hex or Dec mapping at its semicolon | 1999 §§14.1, 15.1, pp. 75, 77 and 2023 §§14.2, 15.2, pp. 82, 85 | Fixed the next attribute, pin or group when the semicolon is past the column limit. A semicolon inside a comment leaves the mapping open. |
| End a signal's attributes before the next pin | 1999 §14.1, p. 75 and 2023 §14.2, p. 82 | Fixed a split declaration starting with a name such as ScanEnable after a complete flat row with a hidden closing brace. |
| End a ScanCellType definition before the next cell or chain | Tessent scan fixtures and STARC SSTAG 6.20, PDF p. 143 | Fixed a hidden closing brace. Braces in quoted pins and comments leave CellOut visible. This is an extension check. |
| Recognize a complete annotation after a hidden delimiter | 1999 §13, p. 74 and 2023 §13, p. 81 for Ann, Tessent fixtures for ANN | Fixed the next Alignment property or ScanChain block after an annotation on the same line as the hidden delimiter. |

In Vim and gVim 9.2, local probes checked all 115 and 125 reserved-word
entries in the respective editions, 168 token positions per mode in the
Siemens STILVerify v2023.4 example (pp. 14–15) and 72 positions per mode
across 12 Tessent pragma kinds. The example starts with `STIL 1.0;`.
The tool itself was not run. In Vim, 165,364 visible character positions
in mixed declarations and scan definitions matched unlimited replay at
7e03d7d across both modes and column limits 0, 26, 48 and 3000.

Greedy replay accepts up to 32 lines of 32 complete entries each. After
a signal direction, a flat attribute block may contain letters, digits,
underscores, spaces, tabs and semicolons. Vim applies the ordinary
attributes to visible text and ends each row independently. This keeps
lookahead bounded by row count and adds no cache or file access.

Use the [handoff workloads](codex-handoff.md#benchmark-reference) on CPU 4
with Vim 9.2 patches 1–1514. For declarations, repeat the listed row 20,000
times in Signals and query the first character of a following `Stop;` on
its own line. For cell definitions use ScanStructures instead. The first
three rows used seven alternating pairs, plain vectors and jumps 23,
and the remaining workloads 21.
Cells show median replay ms / process wall s / peak KiB.

| Workload | 7e03d7d | Updated |
|---|---:|---:|
| `pin In { DefaultState U; }` | 726.11 / 0.74 / 14192 | 62.50 / 0.08 / 14080 |
| `pin In { Base Hex 01; Alignment LSB; }` | 994.48 / 1.01 / 14072 | 122.89 / 0.14 / 14024 |
| `ScanCellType ff { CellIn SI; CellOut ! Q; }` | 924.27 / 0.94 / 14536 | 932.65 / 0.95 / 14628 |
| `pin In;` | 45.96 / 0.06 / 13388 | 46.47 / 0.06 / 13360 |
| 20,000 plain vectors | 60.47 / 0.07 / 13576 | 60.28 / 0.07 / 13656 |
| 20,000 wrapped vectors | 93.89 / 0.11 / 15212 | 94.21 / 0.11 / 15288 |
| 3,000 waveform rows | 36.75 / 0.05 / 12560 | 36.45 / 0.05 / 12632 |
| 100 vector jumps | 9.02 / 0.02 / 13568 | 9.20 / 0.02 / 13640 |

The two attribute workloads took 91% and 88% less replay time. The other
listed workloads changed by at most 2% in this run. Short timings varied
between runs, especially for wrapped vectors.

### Complete rows against 4558506

| Rule | Evidence | Result in both editions |
|---|---|---|
| A qualified name can start the next declaration | 1999 §§6.8, 14.1, pp. 59, 75 and 2023 §§6.9, 14.2, pp. 66, 82 | Fixed a pin ending in ScanEnable after a hidden attribute brace. Quoted segments and ranges retain their roles. |
| Each pin in Waveforms introduces its own character mappings | 1999 §18.1, pp. 84–86 and 2023 §18.2, pp. 92–95 | Fixed the next pin and character list after hidden closing braces. A comment inside a split event list cannot supply the missing braces. |
| End a procedure or macro before the following Pattern | 1999 §§23–24, pp. 108–111 and 2023 §§23–24, pp. 117–120 | Fixed the following header after a single-line routine containing simple vectors or conditions. Checked Tessent ANN and IddqTestPoint in the following pattern. |

The greedy matcher takes up to 32 complete lines at once. A mapping can
include up to 32 character blocks with up to 32 simple time clauses each.
A routine can include up to 32 flat V or C statements or their long forms.
Each line ends independently to bound backtracking. Tests cover 32 lines
of 32 qualified pins, which otherwise exhausted Vim's regex memory during
development. Multiline names and complex bodies use the general rules.

In both modes, 72,328 visible positions in Vim matched unlimited replay at
4558506 across column limits 0, 26, 48 and 3000. Local probes in both
editors also rechecked the 115 and 125 vocabulary entries, 168 Siemens
example positions and 72 pragma positions per mode described above.

Vim 9.2 patches 1–1514 on CPU 4, using the [handoff setup](codex-handoff.md#benchmark-reference).
Repeat each listed declaration 20,000 times in Signals. For the mapping
repeat `pin { 01 { '0ns' D/U; '40ns' Z/Z; '60ns' D/U; } }` in Waveforms.
For the routine repeat `Fixed { V { si=#; } }` in Procedures. Both have
one leading space. Query a separate `Stop;` after the closing brace.
For the split pin, put 4,000 letters on one line, followed by
` { HL { '0ns' H/L; } }` and check HL. For commented mappings, use a
128-letter pin followed by ` { 01 { '0ns' D/U; /*desc*/ '5ns' U/D; } }`.
The matcher consumes each identifier once so a failed row cannot retry
every split between the pin and an optional waveform name.
Cells show median replay ms / process wall s / peak KiB over 15 alternating
pairs, or 17 for plain vectors and jumps.

| Workload | 4558506 | Updated |
|---|---:|---:|
| 4,000-character split pin | 0.29 / 0.01 / 12228 | 0.30 / 0.01 / 12240 |
| 200 commented mappings | 18.10 / 0.03 / 12380 | 19.17 / 0.03 / 12456 |
| `pin In;` | 42.01 / 0.05 / 13572 | 45.34 / 0.06 / 13428 |
| `chip.data[7..0] In;` | 115.50 / 0.13 / 13444 | 57.20 / 0.07 / 13324 |
| `pin In { DefaultState U; }` | 54.74 / 0.07 / 13968 | 58.80 / 0.07 / 14092 |
| 3,000 complete mappings | 312.99 / 0.32 / 12528 | 12.59 / 0.02 / 12336 |
| 3,000 short routines | 57.59 / 0.07 / 12428 | 8.15 / 0.02 / 12420 |
| 20,000 plain vectors | 58.40 / 0.07 / 13516 | 58.47 / 0.07 / 13676 |
| 20,000 wrapped vectors | 88.21 / 0.10 / 15256 | 89.32 / 0.10 / 15324 |
| 3,000 event rows | 35.53 / 0.04 / 12568 | 9.65 / 0.02 / 12616 |
| 100 vector jumps | 8.51 / 0.02 / 13564 | 8.34 / 0.02 / 13584 |

Complete mappings took 96% less replay time, short routines 86% less,
event rows 73% less and dotted pins 50% less. Plain pins and DefaultState
rows took 7–8% more time and commented mappings took 6% more. Both
vector workloads and jumps stayed within 2% of the baseline.

### Spec and Selector replay

| Rule | Printed pages | Result |
|---|---|---|
| Define values by Category or by Variable | 1999 §19.1 pp. 94–95 and 2023 §19.2 pp. 103–104 | Fixed a hidden closing brace after Min, Typ and Max. A following UserKeywords list retains its include color after a complete row. |
| Select Min, Typ, Max or Meas | 1999 §§19.1–19.2 pp. 94–96 and 2023 §§19.2–19.3 pp. 103–105 | Checked the field colors and identifiers such as Fixed and ScanEnable across a 32-line boundary. |
| Reference a Selector in PatternExec | 1999 §16.1 p. 81 and 2023 §16.2 p. 88 | Fixed recovery after a long Selector definition or a reference with a hidden semicolon. The following Selector and Timing retain block colors. A subsequent Pattern keeps Tessent ANN, IddqTestPoint and vector data distinct. |

In each editor, 66,900 visible positions across both modes and column
limits 0, 26, 48 and 3000 matched unlimited replay at `b9b856a`. Cases
included multiline names, comments, annotations and split expressions.
Across those limits each editor also passed 451 token checks per edition
on the published examples (1999 pp. 96–97 and 2023 pp. 104–105), with
normalized quotes and a PatternExec reference based on the figures.
The vocabulary, Siemens example and pragma checks above passed again.

The [benchmark setup](codex-handoff.md#benchmark-reference) used Vim 9.2
patches 1–1514 on CPU 4. Repeat each entry with two leading spaces 3,000
times inside `Spec s { Category slow {` or `Selector fast {`, close the
blocks and query `Stop;` on the next line. Cells show median replay ms /
process wall s / peak KiB for 13 alternating pairs, 15 for vectors and jumps.

| Workload | b9b856a | Updated |
|---|---:|---:|
| `delay = '2ns';` | 44.95 / 0.05 / 12508 | 10.28 / 0.02 / 12564 |
| `delay { Min '1ns'; Typ '2ns'; Max '3ns'; }` | 172.92 / 0.18 / 12740 | 30.90 / 0.04 / 12668 |
| `delay Max; clk Typ; pin Meas;` | 39.43 / 0.05 / 12476 | 22.98 / 0.03 / 12496 |
| `delay = 'clk / 2'; /* note */` | 91.40 / 0.10 / 12700 | 11.42 / 0.02 / 12640 |
| `delay = 'clk /* note */ / 2';` | 103.71 / 0.11 / 12620 | 10.60 / 0.02 / 12668 |
| `delay = 'clk / 2 /* note */';` | 94.14 / 0.10 / 12660 | 11.14 / 0.02 / 12624 |
| `delay = 'clk / 2 / 3 /* note */';` | 107.20 / 0.12 / 12732 | 118.60 / 0.13 / 12744 |
| 20,000 vectors | 65.57 / 0.08 / 13588 | 62.79 / 0.07 / 13628 |
| 20,000 wrapped vectors | 95.65 / 0.11 / 15212 | 99.01 / 0.11 / 15364 |
| 3,000 event rows | 9.90 / 0.02 / 12688 | 10.62 / 0.02 / 12656 |
| 100 vector jumps | 10.45 / 0.02 / 13556 | 9.68 / 0.02 / 13772 |

Batched entries took 42–90% less replay time. A comment after two divisions
required contextual matching and took 11% longer. Event rows took 7% longer,
jumps took 7% less time and vectors stayed within 5%. Peak RSS changed
by at most 216 KiB. The matcher reads no additional files.

### PatternBurst and scan lists

| Rule | Evidence | Result in both modes |
|---|---|---|
| Resolve a domain reference at burst or PatList entry level | 1999 §17.1 p. 82 and 2023 §17.2 pp. 89–90 | Fixed ScanStructures after a hidden semicolon on SignalGroups, MacroDefs or Procedures. A semicolon in a quoted name leaves the reference open. |
| Override termination for a signal or expression | 1999 §17.1 p. 82 and 2023 §17.2 p. 90 | Fixed PatList after a hidden brace and termination values after a long quoted operand. Checked all four constants, signed indices, comments and a split expression. |
| End the IEEE cell list at a semicolon | 1999 §§20.1–2 pp. 98–99 and 2023 §§20.2–3 pp. 106–107 | Kept inversion marks and the next scan property. Included dotted and indexed names in fast replay. |
| End a braced cell list at its closing brace | Tessent fixtures and STARC SSTAG 6.20 PDF p. 143 | Fixed the second cell type when the opening brace is hidden. Tests combine Ann and ANN before the brace. This combination is a plugin check and vendor acceptance remains unverified. |

Vim and gVim each passed 230 token checks per edition across column limits
0, 26, 48 and 3000 on the published PatternExec, PatternBurst and scan
examples (1999 pp. 81, 83, 99 and 2023 pp. 89, 91, 107). In each editor
58,144 visible positions matched unlimited replay at `d645241` across
both modes. Another 294 checks per editor covered delimiters near and
beyond the column limit. The vocabulary, Siemens example and pragma
probes also passed. With `maxmempattern=256`, 33 lines of 32 inverted
typed cells previously triggered E363. Committing each line independently
keeps that workload within the same budget. Additional regressions cover
domain references split inside names and comments, 33 termination entries
on one line, and expressions in column one with a closing brace on either
line. A domain with 10,000 dotted segments previously exhausted the regex
budget during label matching. The revised check skips suffixes immediately
after a dot and retains the label color for `chip.first:`.

Vim 9.2 patches 1–1514 on CPU 4, using the [handoff setup](codex-handoff.md#benchmark-reference)
and the [scan workloads](#scan-lists-against-8f59796). Use 20,000 scan
rows except for the block comment case. For the overrides and Procedures
use 3,000 rows inside PatternBurst, nesting the overrides in Termination.
Add one leading space except for the column-one case. Close the blocks
with a PatList and query a separate `Stop;`. Cells show median replay ms /
process wall s / peak KiB over 15 alternating pairs, 17 for plain vectors
and jumps.

| Workload | d645241 | Updated |
|---|---:|---:|
| `chip.ff[-1] ! chip.q[7..0]` | 168.28 / 0.18 / 14076 | 77.12 / 0.09 / 13980 |
| `foo bar ! baz` | 62.95 / 0.08 / 13328 | 62.41 / 0.08 / 13480 |
| `"a" "b" ! "c"` | 70.24 / 0.09 / 13388 | 70.33 / 0.09 / 13380 |
| `"a" CT1; // note` | 63.91 / 0.08 / 13416 | 66.06 / 0.08 / 13400 |
| `! "a" CT1; "b" CT2; "c" CT3;` | 82.44 / 0.10 / 14048 | 78.70 / 0.09 / 14020 |
| 3,000 rows of `"a" CT1; /* note */` | 42.02 / 0.05 / 12428 | 41.22 / 0.05 / 12556 |
| `pin TerminateHigh; chip.ctl TerminateOff;` | 25.73 / 0.04 / 12420 | 16.23 / 0.03 / 12572 |
| `'pin[0..3] + ctrl' TerminateOff;` | 95.18 / 0.11 / 12592 | 23.83 / 0.04 / 12548 |
| Same expression in column one | 98.20 / 0.11 / 12540 | 21.50 / 0.03 / 12520 |
| `pin /* note */ TerminateHigh;` | 31.61 / 0.04 / 12316 | 12.75 / 0.02 / 12588 |
| `Procedures lib.base;` | 56.08 / 0.07 / 12460 | 61.98 / 0.07 / 12380 |
| 20,000 vectors | 75.82 / 0.09 / 13532 | 75.15 / 0.09 / 13660 |
| 20,000 wrapped vectors | 117.05 / 0.13 / 15196 | 111.10 / 0.13 / 15356 |
| 3,000 event rows | 11.91 / 0.02 / 12748 | 12.22 / 0.02 / 12604 |
| 100 vector jumps | 11.25 / 0.02 / 13468 | 12.06 / 0.03 / 13756 |
| 100 scan jumps | 9.67 / 0.03 / 13388 | 10.49 / 0.03 / 13416 |

Indexed cells took 54% less replay time and overrides took 37–78% less.
Procedure references took 11% longer, scan jumps 8% longer and vector
jumps 7% longer. Peak RSS increased by at most 288 KiB. No additional
files are read during highlighting.

### Pattern statements and call arguments

| Rule | Printed pages in 1999 / 2023 | Highlighting result |
|---|---|---|
| §§21.1–2 / §§21.2–3 Cyclized and multi-bit data | 100–101 / 108–109 | A signal expression, split assignment or pin after comments keeps the vector open after a multi-bit value and annotation. Checked the pin, operator and payload separately. |
| §§22.1–3 Vector, WaveformTable, Condition | 103–104 / 111–112 | Kept data, timed events, short forms and dotted table selections. |
| §22.4 Call | 105 / 113 | Fixed argument colors when a visible target precedes an opening brace beyond `synmaxcol`. Checked standalone, substituted and scan arguments. |
| §22.5 Macro | 105 / 113 | Applied the same fix to macros. Checked quoted targets, comments around dots, split names, repeat flags and timed assignments. |
| §§22.6–7 Loop and MatchLoop | 106–107 / 113–114 | Kept labels, counts, nested vectors and BreakPoint blocks. |
| §§22.8–9 Goto and BreakPoint | 107 / 115 | Restored the next line after a hidden closing brace followed by a jump or a standalone breakpoint. |
| §§22.10–12 IDDQTestPoint, Stop, ScanChain | 107–108 / 115–116 | Added recovery for a chain activation and the 1999 spaced test point. Retained both the IEEE keyword and Tessent's `IddqTestPoint`. |
| §§22.13–14 FreeRunningClockStart and FreeRunningClockStop | absent / 116–117 | Extended recovery in 2023 mode to simple, indexed and quoted clock operands. |
| §13 Ann and the Tessent ANN spelling | 74 / 81 and local fixtures | Restored the next statement after one complete annotation beyond a closing brace. Tested a continued pin separately. |

In each editor, 189 visible token checks per edition passed on examples
adapted from clause 22 and controls for edition-specific spellings. The
vocabulary, STILVerify and pragma probes passed again. Across both modes
at column limits 0, 26, 48 and 3000, Vim and gVim each matched unlimited
replay at `3f5c3c8` at 68,032 positions in calls and control statements
and 197,372 positions in the earlier regression workloads. Tests include
a hidden call with 10,000 dotted segments that previously exhausted Vim's
regex memory. A bounded lookbehind avoids repeatedly checking each suffix
of a dotted name. Only a full 64-byte window of whitespace triggers a
longer search for a dot. Very long comments between a dot and a segment
can still incur repeated searches. Another 336 checks per
editor covered delimiters around the column limit. With a 256 KiB regex
budget, both editors reached the final statement after 33 calls with
60,000-character targets at column limits 0, 48 and 3000.

Vim 9.2 patches 1–1514 on CPU 4 with the [handoff setup](codex-handoff.md#benchmark-reference).
Repeat each call workload 3,000 times inside a Pattern, close it and query
a separate `Stop;`. A slash between code spans indicates a newline. Cells
show median replay ms / process wall s / peak KiB for 11 alternating
pairs, 13 for plain vectors and jumps.

| Workload | 3f5c3c8 | Updated |
|---|---:|---:|
| `Call setup;` | 26.53 / 0.03 / 12344 | 7.76 / 0.02 / 12364 |
| `Macro lib.load { si=01HX; clk=P; }` | 43.38 / 0.05 / 12356 | 15.45 / 0.02 / 12488 |
| `Call "lib"."load" { si=01HX; }` | 56.93 / 0.07 / 12476 | 14.74 / 0.02 / 12428 |
| `Call load { si=1; }` / `Macro reset;` | 68.36 / 0.08 / 12508 | 18.41 / 0.03 / 12424 |
| 500 calls with 40 copies of `a.` before `load` in `Call lib.load;` | 9.19 / 0.02 / 12292 | 6.79 / 0.02 / 12328 |
| `Call lib /* target */ .load { si=1; }` | 56.88 / 0.07 / 12428 | 14.71 / 0.02 / 12352 |
| `Call lib` / ` .load { si=LH; }` | 49.40 / 0.06 / 12396 | 15.15 / 0.03 / 12400 |
| `Call lib.load { si=1; /* note */ clk=P; }` | 44.81 / 0.05 / 12364 | 17.75 / 0.03 / 12504 |
| `Macro lib.reset { @10 pin=DU; }` | 100.86 / 0.11 / 12484 | 13.75 / 0.02 / 12420 |
| 100 calls with 400 copies of `a . ` before `load` in `Call load` / ` { si=1; }` | 16.74 / 0.03 / 12372 | 13.25 / 0.02 / 12636 |
| 20,000 vectors | 61.56 / 0.07 / 13532 | 60.17 / 0.07 / 13780 |
| 20,000 wrapped vectors | 93.25 / 0.11 / 15300 | 91.34 / 0.11 / 15340 |
| 3,000 event rows | 12.96 / 0.02 / 12656 | 10.51 / 0.02 / 12620 |
| 100 vector jumps | 9.37 / 0.02 / 13572 | 10.32 / 0.02 / 13708 |

Greedy batches of up to 16 calls reduced replay time by 21–86% across
these cases. Plain vectors took 2% less time and jumps took 10% longer.
Median peak RSS increased by at most 264 KiB with no new file reads.

### Pattern and scan routines

| Rule | 1999 clause and pages | 2023 clause and pages | Highlighting result |
|---|---|---|---|
| Pattern and TimeUnit | §§23.1–3 pp. 108–109 | §§23.1–4 pp. 117–118 | Restored the next Pattern header after a hidden routine or list end. Checked the pattern name, time unit and following vector. |
| Procedures and domain names | §§24.1–2 pp. 110–111 | §§24.2–3 pp. 119–120 | Recovered the list after a long domain and the first statement after a long procedure name. Tested dotted names and comments. |
| MacroDefs | §24.3 p. 111 | §24.4 p. 120 | Applied the same rules to macros. Tested routine names shared with Fixed and LoopData. |
| Shift and nested loops | §24.4 pp. 111–112 and §22.6 p. 106 | §24.5 pp. 120–121 and §22.6 pp. 113–114 | Distinguished hidden closing braces after a scan from two nested loops followed by a vector or extension block. |
| Substitution | §24.5 pp. 112–115 | §24.6 pp. 121–124 | Kept `#`, `###` and `%` distinct from neighboring data. Checked a labeled vector inside a shift. |
| ShiftMultiple | Absent | §§24.7–8 pp. 125–126 | Kept the statement role and scan shortcut in 2023 only. Checked both vectors of the load/unload example. |
| Tessent procedure annotations | Local fixtures | Local fixtures | Checked `ANN`, `TESSENT_PRAGMA procedure`, the option and a following substitution. This combination is a highlighting test. Vendor acceptance is unverified. |

Vim and gVim each passed 145 visible token checks per edition on adapted
examples and edition controls at column limits 0, 26, 48 and 3000. Each
editor matched unlimited replay at `1dc62b7` at 42,380 visible positions
in these workloads and 265,404 positions in earlier workloads. The
vocabulary, Siemens and pragma checks passed. With a 256 KiB regex
budget, matching 32 shifts of 32 vectors on one line initially triggered
E363. Committing each complete shift bounds the regex stack. Another
192 checks per edition and editor covered dense and over-limit rows and
jumps within 2,500 routines at column limits 0, 48 and 3000.

Vim 9.2 patches 1–1514 on CPU 4 using the [handoff setup](codex-handoff.md#benchmark-reference).
Repeat each routine 3,000 times in `Procedures lib`, close the block and
query a separate `Stop;`. Add one space at the beginning of each line.
A slash between code spans marks a line break. Cells show median replay
ms / process wall s / peak KiB for seven alternating pairs, nine for
plain vectors and jumps.

| Workload | 1dc62b7 | Updated |
|---|---:|---:|
| `load { V { si=#; en=%; } }` | 10.29 / 0.02 / 12472 | 10.43 / 0.02 / 12628 |
| `load { W tp1; V { si=#; en=%; } }` | 148.32 / 0.16 / 12508 | 11.38 / 0.02 / 12816 |
| `"load" { WaveformTable lib."tp"; V { si=H; } }` | 208.39 / 0.22 / 12616 | 15.99 / 0.03 / 12796 |
| `load { W tp1; C { en=1; } Shift { v1: V { si=#; so=###; } V { clk=P; } } V { en=%; } }` | 455.08 / 0.46 / 12744 | 21.59 / 0.03 / 12784 |
| `load { Shift { V { si=#; clk=P; } } }` | 151.95 / 0.17 / 12576 | 12.89 / 0.02 / 12544 |
| `load { ShiftMultiple { V { si=#; so=#; } V { si=#; so=X; } } }` | 203.37 / 0.21 / 12604 | 14.38 / 0.02 / 12764 |
| `load { W tp1; /* setup */ V { si=1; } }` | 162.96 / 0.17 / 12492 | 184.60 / 0.19 / 12700 |
| `load {` / `W tp1;` / `Shift { V { si=#; } }` / `}` | 181.91 / 0.19 / 12888 | 105.50 / 0.12 / 12852 |
| `load { Call setup; V { p=L; } }` | 247.72 / 0.26 / 12508 | 258.44 / 0.27 / 12660 |
| 20,000 vectors | 63.28 / 0.07 / 13628 | 64.56 / 0.08 / 13680 |
| 20,000 wrapped vectors | 94.47 / 0.11 / 15160 | 100.44 / 0.12 / 15448 |
| 3,000 event rows | 11.37 / 0.02 / 12600 | 11.03 / 0.03 / 12860 |
| 100 vector jumps | 9.83 / 0.02 / 13492 | 11.14 / 0.02 / 13776 |

Complete routine rows with table selections or shifts took 91–95% less
replay time. The four-line case took 42% less. The block comment and jump
cases took 13% longer. Median peak RSS rose by at most 308 KiB. The
matcher reads no extra files. The [next audit](#multiline-and-annotated-routines)
addresses the commented case and the reliance on an adjacent opener.

### Multiline and annotated routines

| Rule | 1999 clause and pages | 2023 clause and pages | Highlighting result |
|---|---|---|---|
| Comments between statements | §6.5 p. 58 | §6.6 p. 65 | Fixed the next routine after a comment containing a brace. Checked comments after the header, selection and vector. A split block comment still uses the nested regions. |
| Quoted names | §6.8 p. 59 | §6.9 p. 66 | Reused the vector rule in scan steps. A brace inside a quoted pin such as `"so}"` no longer interferes with finding the end of the routine. |
| Ann and Tessent ANN | §13 p. 74 | §13 p. 81 | Preserved an IEEE annotation and the local Tessent `TESSENT_PRAGMA procedure` fixture before W. Tested the option and the following substitution. The vendor spelling is an extension. |
| Table selection in a routine | §§22.2, 24.2–3 pp. 104, 111 | §§22.2, 24.3–4 pp. 112, 120 | Fixed a sibling named LoopData after W or WaveformTable separated the opener from the last vector. A LoopData block inside a routine retains its extension role. |
| Standalone Call and Macro | §§22.4–5 p. 105 | §§22.4–5 p. 113 | Preserved the following routine name after a semicolon call with a qualified target. Calls with arguments keep their separate rules. |
| Shift, labels and scan data | §§24.4–5 pp. 111–115 | §§24.5–8 pp. 120–126 | Matched a complete shift with an intervening labeled vector when the closing braces are hidden. ShiftMultiple uses this rule only in 2023. |

The greedy match covers a multiline body of up to 16 items and up to
32 steps in a multiline shift. For a complete shift or routine on one
line, Vim consumes groups of up to 128 steps repeatedly. This removes
the old 32-vector cutoff. Incomplete bodies and nested loops use the
contextual rules. Hidden braces can still be ambiguous outside the
matched forms, especially if a jump skips the opener.

Vim and gVim each matched unlimited replay at `d3cd21c` at 99,026 visible
positions in routine cases and 265,404 in earlier workloads across both
editions at column limits 0, 26, 48 and 3000. Each editor passed 432
checks around the two multiline limits, 108 dense-row checks through
8,192 vectors at a 256 KiB regex budget and 420 jumps in 400 annotated
routines. The clause examples, vocabulary, Siemens examples and 12
Tessent pragma kinds also passed.

Vim 9.2 patches 1–1514 on CPU 4 with the [same workload setup](#pattern-and-scan-routines)
and nine alternating pairs, eleven for plain vectors and jumps. Each
routine is repeated 3,000 times. A slash between code spans marks a line
break. Cells show median replay ms / process wall s / peak KiB.

| Workload | d3cd21c | Updated |
|---|---:|---:|
| `load { V { si=#; en=%; } }` | 9.89 / 0.02 / 12692 | 11.41 / 0.02 / 12676 |
| `load { W tp1; V { si=#; en=%; } }` | 10.84 / 0.02 / 12744 | 13.68 / 0.02 / 12732 |
| `"load" { WaveformTable lib."tp"; V { si=H; } }` | 12.39 / 0.02 / 12748 | 14.75 / 0.03 / 12684 |
| `load { W tp1; C { en=1; } Shift { v1: V { si=#; so=###; } V { clk=P; } } V { en=%; } }` | 20.10 / 0.03 / 12804 | 23.01 / 0.03 / 12800 |
| `load { Shift { V { si=#; clk=P; } } }` | 13.19 / 0.02 / 12688 | 15.28 / 0.03 / 12592 |
| `load { ShiftMultiple { V { si=#; so=#; } V { si=#; so=X; } } }` | 15.77 / 0.03 / 12832 | 18.09 / 0.03 / 12700 |
| `load { W tp1; /* setup */ V { si=1; } }` | 182.61 / 0.20 / 12780 | 14.75 / 0.03 / 12732 |
| `load {` / `W tp1;` / `Shift { V { si=#; } }` / `}` | 116.18 / 0.13 / 12844 | 65.43 / 0.08 / 12876 |
| `load { Call setup; V { p=L; } }` | 275.20 / 0.29 / 12676 | 13.96 / 0.02 / 12660 |
| `load {` / `Shift {` / `V { clk=P; }` / `V { si=#; } } }` | 204.19 / 0.21 / 13008 | 63.74 / 0.08 / 12828 |
| `load {` / `ANN {* TESSENT_PRAGMA procedure -type "foo" *}` / `W tp1;` / `V { x=1; }` / `}` | 412.46 / 0.43 / 13348 | 51.38 / 0.06 / 12912 |
| `load { // setup` / `W tp1; // table` / `Shift {` / `V { si=#; } // data` / `}` / `}` | 375.45 / 0.39 / 13224 | 86.96 / 0.10 / 13172 |
| 20,000 vectors | 71.47 / 0.08 / 13552 | 68.56 / 0.08 / 13732 |
| 20,000 wrapped vectors | 110.12 / 0.12 / 15184 | 115.72 / 0.14 / 15300 |
| 3,000 event rows | 12.79 / 0.02 / 12844 | 12.42 / 0.02 / 12856 |
| 100 vector jumps | 12.10 / 0.03 / 13628 | 11.69 / 0.02 / 13700 |

The table shows the second of two runs. Across both runs, commented
and annotated cases took 77–92% less replay time and standalone calls
took 95–96% less. Multiline shifts took 44–69% less. Already batched
single-line routines took 6–31% longer, up to 4.8 ms more per 3,000
routines. Plain vectors took 4–6% less time and wrapped vectors took
5–10% more. Event and jump results varied in direction. Median peak
RSS increased by at most 196 KiB. The matcher reads no extra files.

### Wrapped vector data and adjacent calls

| Rule | IEEE 1450-1999 | IEEE 1450-2023 | Result |
|---|---|---|---|
| Comments and annotations | §6.5 p. 58, §13 p. 74 | §6.6 p. 65, §13 p. 81 | Preserved data across line comments, inline block comments and blank lines. Checked IEEE Ann and the Tessent ANN spelling on the same line as a hidden brace and a second statement. |
| Timing events and subwaveforms | §18.1 pp. 84–86 | §18.2 pp. 92–95 | Kept dotted, indexed and repeated references and slash-separated events. Bare e and E retain the event interpretation from STARC PDF 79. A user-defined name with the same spelling remains ambiguous. |
| Cyclized data, repeats and substitutions | §§21.1–2 pp. 100–101, §24.5 pp. 112–113 | §§21.2–3 pp. 108–109, §24.6 pp. 121–122 | Fixed middle lines after a hidden equal sign. Checked waveform characters, repeat flags, # and % and the next pin. |
| Vector, Condition and timed data | §21.3 p. 102, §§22.1–3 pp. 103–104 | §21.4 p. 110, §§22.1–3 pp. 111–112 | Kept semicolons and split pin names separate from data. A timed argument still uses event colors when several statements follow its hidden closing braces. |
| Call and Macro | §§22.4–5 p. 105 | §§22.4–5 p. 113 | Fixed wrapped arguments and stopped scanning at a complete call. Tested adjacent calls, quoted semicolons, labels and annotations. |
| Trailing pattern statements | §§22.2, 22.8–12 pp. 104, 107–108 | §§22.2, 22.8–14 pp. 112, 115–117 | Replaced the one-statement limit with greedy batches. Checked both IDDQ spellings, Tessent IddqTestPoint and 2023 clock controls. |

The vector and payload checks accept up to 16 separators, each a line
break or an inline block comment. A semicolon starting a line with
optional indentation uses the general assignment rule. Longer payloads
can still lose their color if Vim skipped the operator. The trailing
statement check consumes up to 128 complete items at a time on one line.
It does not try to balance arbitrary nested blocks.

Vim and gVim each matched unlimited replay at `31c8488` at 826,654
visible positions across both editions and column limits 0, 26, 48 and
3000. This includes 217,168 positions in delimiter and split-name probes.
The vocabulary, Siemens examples and 12 Tessent pragma kinds passed.
Both editors reached the next statement after 8,192 adjacent calls at a
256 KiB regex budget and identified the final quoted target with no
column limit.

Vim 9.2 patches 1–1514 on CPU 4 with [alternating runs](codex-handoff.md#benchmark-reference).
Repeat each example 3,000 times unless specified, then query a separate
`Stop;`. A slash between code spans marks a line break. Cells show
median replay ms / process wall s / peak KiB. The first 12 rows use
seven pairs. The last four use a separate run of 15 pairs, 17 for plain
vectors and jumps.

| Workload | 31c8488 | Updated |
|---|---:|---:|
| 128 copies of `Call lib."setup";` after one vector, unlimited | 173.28 / 0.18 / 12124 | 1.30 / 0.01 / 11900 |
| `V { pins=` / `0101` / `11; }` | 80.00 / 0.10 / 12524 | 24.37 / 0.04 / 12496 |
| `V { pins=` / `0101` / `1100` / `11; }` | 121.23 / 0.14 / 12576 | 40.27 / 0.05 / 12596 |
| 500 vectors with 14 intervening `0101` lines | 66.09 / 0.09 / 12668 | 31.20 / 0.05 / 12568 |
| `Condition { pins=` / `\r2 HL` / `LL; }` | 137.69 / 0.16 / 12604 | 41.23 / 0.06 / 12644 |
| `V { pins=` / `111 // note` / `11; }` | 133.60 / 0.15 / 12508 | 32.10 / 0.05 / 12552 |
| `Vector { pins=L;` / `sig=HL;` / `clk=P; }` | 158.25 / 0.17 / 12672 | 31.10 / 0.05 / 12708 |
| `V {` / `io=H;` / `clk=L;` / `}` | 133.90 / 0.15 / 12652 | 124.40 / 0.14 / 12584 |
| Three lines with a 64-byte pin, limit 48 | 160.94 / 0.18 / 12620 | 47.14 / 0.07 / 12792 |
| Timed block with 42 `DU` pairs followed by `W tp;`, limit 48 | 370.25 / 0.39 / 13000 | 359.62 / 0.38 / 13096 |
| `Call setup {` / `pins=HL;` / `clk=P; }` | 188.71 / 0.20 / 12468 | 104.12 / 0.12 / 12680 |
| 80 digits followed by `; } W tp;`, limit 48 | 205.35 / 0.23 / 12924 | 90.72 / 0.11 / 12832 |
| 20,000 vectors | 99.34 / 0.12 / 13488 | 102.36 / 0.12 / 13716 |
| 20,000 two-line vectors | 139.77 / 0.16 / 15276 | 146.55 / 0.17 / 15404 |
| 3,000 event rows | 14.43 / 0.03 / 12688 | 13.04 / 0.03 / 12740 |
| 100 vector jumps | 17.46 / 0.04 / 13660 | 17.43 / 0.04 / 13656 |

The dense call case took 99% less replay time. Three- and four-line
vectors took 67–70% less and the mixed assignments took 80% less.
Plain and two-line vectors took 3% and 5% longer. Event timings varied
from 30% slower during concurrent tests to 10% faster in the separate
run. Jump times changed by less than 1% in that run. Median peak RSS
rose by at most 228 KiB. The matcher reads no additional files.

### Rule checks against c74acd7

The audit compared the selected syntax groups with the two reserved-word
tables and the clause matrix above. Both editors recognized all 115 entries
from IEEE 1450-1999 Table 1 (p. 56) and 125 from IEEE 1450-2023 Table 19
(p. 63) in representative contexts. The checks also included both block
and statement uses of WaveformTable, the nine vectors in the Siemens
STILVerify example below and all 12 pragma kinds in the Vim reference.

| Rule | IEEE 1450-1999 | IEEE 1450-2023 | Result |
|---|---|---|---|
| Comments, strings and names | §§6.5–8 pp. 58–59 | §§6.6–9 pp. 65–66 | Checked inline comments, segmented quotes and names shared with extension fields. A quoted label can contain spaces. |
| Declaration, header and inclusion | §§8–12 pp. 70–74 | §§8–12 pp. 76–81 | Kept version selection, Header fields, Include and IfNeed, keyword lists and user function calls. |
| Annotations | §13 p. 74 | §13 p. 81 | After Ann, try the annotation directly. Leave ordinary text opaque and scan pragma options only on display. The uppercase ANN fixture also uses this path. |
| Signals, groups, execution and bursts | §§14–17 pp. 74–83 | §§14–17 pp. 81–91 | Kept signal types, base maps, termination values, PatList names and execution references. Checked the 2023 clock fields separately. |
| Subwaveform index | §18.1 pp. 84–86 | §18.2 pp. 92–95 | In 1999 mode, D, h, l, t, v and x before [#] now have name color even in a fragment missing the repeat. A numeric event index retains event color. In 2023 these names require quotes. The iteration index is meaningful with a repeat. |
| Spec, Selector and scan | §§19–20 pp. 94–99 | §§19–20 pp. 102–107 | Kept category and variable contexts, scan inversion, cell lists and endpoint references. Braced cell records remain an extension. |
| Pattern data and labels | §§21.1–5 pp. 100–103 | §§21.2–6 pp. 108–111 | After a hidden timed assignment and closing braces, a labeled W, Macro or test point no longer changes the next call's argument to event data. |
| Vector, Condition and routine boundaries | §§22–24 pp. 103–115 | §§22–24 pp. 111–126 | Fixed an indented closing brace that could hide the next vector. Greedily group complete vectors with a separate closing line. Keep the general rules for hidden separators except a newline immediately after an equals sign. |

**Tessent checks.** The Shell Reference Manual v2023.4 topics
STIL_2005_SCAN, STIL_STRUCTURAL, STIL_IDDQ_UPPERCASE,
STIL_ANNOTATION_INTERVAL and STIL_WRAP_ANNOTATION distinguish output
forms from parameter file settings. The structural example starts with
`STIL 1.0;`. STARC SSTAG PDF p. 143 illustrates Design 2005 master and
slave pin fields. CellIn and CellOut now retain name colors as cell types
and pin operands, including after inversion and a colon. The collisions
are plugin tests. Vendor acceptance of those spellings is unverified.

The Tessent IJTAG User’s Manual v2023.4 topics “Comments and Annotations
in Tessent IJTAG” and “Retargeted Symbolic Variables” (Figure 7) informed
the variable, pin and relative cycle fixtures. The audit excludes directives
specific to SVF and PDL. Neither Tessent nor STILVerify was run.

**Recovery limits.** The hidden-label check accepts repeated comments
before the colon and one inline comment immediately after a dot or colon.
A split quoted pin can recover at a hidden semicolon when its closing
line has no slash before the quote. A slash there makes a comment
ambiguous. The 1,024-line synchronization window is unchanged.

**Replay checks.** Each editor matched its unlimited-column result at
353,100 visible byte positions in mixed vectors and continuations, using
both editions and column limits 26, 48 and 3000. The permanent regression
suite includes checks at 0 and 48. It exercises both sides of the
16-vector batch boundary. A trial with 32 vectors gave no consistent
benefit, so the limit remains 16.

Vim 9.2 patches 1–1514, CPU 4, alternating baseline and updated syntax.
Use the [benchmark commands](codex-handoff.md#benchmark-reference) with
`taskset -c 4`. Cells show median replay ms / process wall s / peak KiB.
Plain and split vectors combine two runs of 9 and 15 samples per version
because of timing variation. The remaining rows use 9 samples per version.

| Workload | c74acd7 | Updated |
|---|---:|---:|
| 20,000 plain vectors | 72.13 / 0.085 / 13792 | 70.84 / 0.09 / 13840 |
| 20,000 split vectors | 112.78 / 0.13 / 15548 | 114.22 / 0.13 / 15516 |
| 3,000 four-line vectors | 98.99 / 0.11 / 12672 | 31.06 / 0.05 / 12812 |
| 3,000 three-line vectors with a 64-byte pin, limit 48 | 27.76 / 0.04 / 12860 | 28.18 / 0.04 / 12888 |
| 3,000 waveform rows | 11.49 / 0.02 / 13028 | 10.98 / 0.02 / 12932 |
| 100 jumps | 11.67 / 0.03 / 13856 | 12.19 / 0.03 / 13920 |
| 3,000 uppercase ANN and vector pairs | 118.72 / 0.13 / 13068 | 117.20 / 0.13 / 13116 |
| 3,000 pattern annotations, variable pragmas and vectors | 473.12 / 0.48 / 13748 | 107.33 / 0.12 / 13420 |
| 3,000 ScanCellType definitions | 288.93 / 0.30 / 13004 | 290.03 / 0.30 / 13388 |
| 3,000 timed blocks with W, limit 48 | 268.37 / 0.28 / 13188 | 270.05 / 0.29 / 13260 |

The four-line case puts `V {`, `io=H;`, `clk=L;` and `}` on separate
lines. The three-line and timed cases use the wrapped vector examples
above. For the annotation workloads, precede each plain vector with
a pattern, vector and tester cycle annotation. In the second workload,
use Ann and insert a variable pragma with type, bit range, length, pin
and relative cycles. Query the final vector data. For cell definitions,
use one master and one slave pin per row and query a following Stop.

Four-line replay fell by 69% and the two-annotation case by 77%.
Split vectors and jumps took 1% and 5% longer respectively. The largest
increase in median peak memory was 384 KiB for scan cell definitions.
The plugin uses no additional files, buffer caches or external processes.

### Comment boundaries and timing recovery

These checks extend the preceding audit. Both editors again matched
115 entries from the 1999 table and 125 from the 2023 table. The
additional probes combined 45 token boundaries with 42 whitespace and
comment sequences. Each checked a token and the following Pattern
in both editions at `synmaxcol` 0 and 48, skipping hidden positions.
Failures fell from 322 to zero across 14,476 checks per editor.

| Rule | 1999 | 2023 | Result |
|---|---|---|---|
| Comments at whitespace boundaries | §6.5 p. 58 | §6.6 p. 65 | Close each block at the first terminator. Keep the expected token after a hidden line comment, including a line comment containing a block opener. |
| Annotations | §13 p. 74 | §13 p. 81 | Exclude `{*` when looking for the next character list. Checked Ann, the uppercase ANN fixture and the Tessent variable pragma. |
| SubWaveforms and WaveformTable | §18.1 pp. 84–86 | §18.2 pp. 92–95 | Recover at Waveforms after a hidden subwaveform end and at a new named table after hidden mapping braces. |
| Inheritance and sibling mappings | §18.1 pp. 84–86 | §18.2 pp. 92–95 | A new character list can end an inheritance or event clause. Two hidden braces can release the next pin. A bare Spec can still be a character list. |
| Timed assignments | §21.3 p. 102 | §21.4 p. 110 | Reuse the vector closing brace check when comments push the opener after a time offset beyond the limit. The next Pattern and Stop retain their roles. |

The timing recovery checks an unnamed declaration only after two to
five closing braces together beyond the limit on the preceding line.
Split delimiters can remain ambiguous. The probes use a following
Pattern block. A bare Stop outside a pattern does not establish a
declaration boundary. The synchronization window remains 1,024 lines.

The plugin has one load-time `try` with a `finally` clause to restore
`'cpoptions'`. An invalid edition type still raises Vim error E691.
The test checks the original error, the option value, the absence of
the success marker and a subsequent clean reload. No per-token exception
handling or silent error suppression was added.

**Comment replay.** Vim 9.2 patches 1–1514, CPU 4, 2023 mode.
The baseline includes the preceding audit's vector and annotation
changes. Use the [benchmark commands](codex-handoff.md#benchmark-reference)
with `taskset -c 4`. For the stress cases, insert adjacent `/**/` blocks
after `ScanEnable a ` before a newline and ` & b; ScanLength 2;`, or
between `V { pins=` and `1; } // TODO`. Query the first comment and
a following IddqTestPoint for vectors. For ScanEnable check the operator,
ScanLength and a label in the next waveform. The table gives median
replay ms / wall s / peak KiB from seven alternating pairs per stress
case and 21 per ordinary workload. The ordinary column limit was 3000.

| Workload | Before | Updated |
|---|---:|---:|
| ScanEnable, 3,000 comments, unlimited | 445.53 / 0.45 / 12728 | 5.84 / 0.01 / 12876 |
| Vector, 3,000 comments, unlimited | 463.04 / 0.47 / 12296 | 2.74 / 0.01 / 12396 |
| ScanEnable, 30,000 comments, limit 3000 | 305.49 / 0.32 / 13132 | 130.62 / 0.14 / 13324 |
| Vector, 30,000 comments, limit 3000 | 433.32 / 0.44 / 12744 | 205.76 / 0.22 / 12988 |
| 20,000 plain vectors | 80.60 / 0.10 / 13840 | 81.48 / 0.10 / 13852 |
| 20,000 vectors with trailing line comments | 83.95 / 0.10 / 14224 | 87.98 / 0.10 / 14216 |
| 5,000 vectors with a line comment after V | 107.34 / 0.12 / 13124 | 105.17 / 0.12 / 13148 |
| 5,000 vectors with preceding comment lines | 155.53 / 0.17 / 13180 | 167.47 / 0.18 / 13312 |
| 3,000 waveform rows | 12.70 / 0.03 / 13020 | 13.69 / 0.03 / 13140 |
| 3,000 pairs of annotations followed by vectors | 107.87 / 0.12 / 13436 | 115.14 / 0.13 / 13568 |
| 100 jumps | 13.26 / 0.03 / 13804 | 13.37 / 0.03 / 13840 |

Greedily matching up to 128 adjacent complete block comments avoids
repeated searches for a line comment at each boundary. The two limited
stress cases took 53–57% less time. The largest ordinary replay increase
was 7.8% on waveform rows. Peak memory medians grew by at most 244 KiB.
No extra file reads or caches are involved. A trial using only regions
for line comments incorrectly consumed part of the next vector, so
visible line comments retain a stateless match.

### Nested includes and consecutive annotations

| Rule | IEEE 1450-1999 | IEEE 1450-2023 | Result |
|---|---|---|---|
| Numbers, engineering units and expressions | §§6.12–14 pp. 60–63 | §§6.13–15 pp. 67–70 | Kept exponents, adjacent units, arithmetic, comparisons, conditional expressions and indexed signal ranges. |
| Comments and segmented strings | §§6.5–8 pp. 58–59 | §§6.6–9 pp. 65–66 | Preserved quotes and semicolons within comments and comment markers inside quoted paths. |
| Include and IfNeed | §10 pp. 71–72, Tables 7–8 | §10 pp. 78–79, Tables 26–27 | Fixed hidden semicolons in nested statements. The next pin, scan field, waveform character or vector value regains its own color. Checked all 17 block types. |
| Ann | §13 p. 74 | §13 p. 81 | Checked consecutive statements, multiline payloads, internal asterisks and a vector immediately after the closing delimiter. |
| Base and repeat flags | §§6.15, 21.1 pp. 64, 100–101 | §§6.16, 21.2 pp. 71, 108–109 | Kept local base maps distinct from data with repeated hex, decimal and direct waveform characters. |

Vim and gVim each passed 14,674 checks across 23 contexts in both
editions at column limits 0 and 48. The starting tree failed 672 of those
checks. A separate stress check used 10,000 quoted segments or 10,000
adjacent block comments. A trial that matched the entire Include with
Vim's backtracking engine exhausted the regex memory budget. The chosen
rule checks the previous line and reuses the existing bounded batches.
A split filename whose continuation starts like a comment can still
be ambiguous when the closing semicolon is hidden.

The Tessent IJTAG User’s Manual v2023.4 topic “Retargeted Symbolic
Variables” supplied 80 single-line Ann examples. After normalizing
typographic spaces and hyphens, 361 checks per edition covered the
introducers, markers, pragma kinds and options. The upper-case ANN
tests use the separate Shell example. Each editor matched the previous
annotation colors at 284,698 visible byte positions across both editions
and both limits. These checks use the plugin without invoking Tessent.

**Replay measurements.** The baseline includes the preceding comment
and timing fixes. The [benchmark procedure](codex-handoff.md#benchmark-reference)
used Vim 9.2 patches 1–1514, 2023 mode, limit 3000 and CPU 4. Each cell
shows median replay ms / wall s / peak KiB over nine alternating pairs.
For each annotated vector, precede a plain vector with a pattern record
and the indicated number of identical variable pragmas from the earlier
benchmark. The include workloads use Signals with either consecutive
includes or an input pin after each include.

| Workload | Before | Updated |
|---|---:|---:|
| 3,000 vectors with one pattern record | 44.73 / 0.06 / 13644 | 46.45 / 0.06 / 13660 |
| 3,000 vectors with a pattern and one variable | 96.75 / 0.11 / 14820 | 82.16 / 0.10 / 14728 |
| 3,000 vectors with a pattern and six variables | 366.14 / 0.38 / 19748 | 179.10 / 0.20 / 19756 |
| 3,000 vectors with one uppercase ANN | 120.82 / 0.13 / 13868 | 118.26 / 0.13 / 13744 |
| 3,000 includes paired with input pins | 136.72 / 0.15 / 13500 | 131.60 / 0.14 / 13460 |
| 6,000 consecutive includes | 212.34 / 0.23 / 13488 | 217.36 / 0.23 / 13548 |
| 3,000 includes with 256-byte stems and input pins | 239.81 / 0.25 / 15028 | 235.96 / 0.25 / 15064 |
| 3,000 scan cell definitions | 197.34 / 0.21 / 13456 | 193.87 / 0.20 / 13460 |
| 20,000 plain vectors | 67.74 / 0.08 / 15536 | 65.15 / 0.08 / 15468 |
| 3,000 waveform rows | 10.85 / 0.02 / 13372 | 10.96 / 0.02 / 13260 |
| 100 jumps | 10.42 / 0.02 / 15564 | 11.10 / 0.02 / 15636 |

Greedily grouping 2–16 complete annotations reduced replay by 15% for
pairs and 51% for seven records. Single pattern records took 3.8%
longer. Jumps varied by less than 0.7 ms per 100 in this run. The
largest increase in median peak memory was 72 KiB.

### Timing expressions and inherited character lists

| Source | Rule and check | Result |
|---|---|---|
| 1999 §§6.15, 18.1, 18.3, pp. 64, 84–86, 89–90. 2023 §§6.16, 18.2, 18.4, pp. 71, 92–95, 98–99 | Both editions show `ab { InheritWaveform wft1.bbus_aliases.lh; }` | Fixed `lh` and numeric lists such as `01`. At pin level the last name still denotes a waveform. |
| Same timing clauses | A mapping can include a signal expression, a waveform name, a label such as `TMARK`, relative times such as `'@+tic5'` and slash-separated events | Fixed the next pin and its characters when Vim sees the event terminator but misses the outer brace. Also checked character blocks on separate lines. |
| Tessent Shell v2023.4, `STIL_IDDQ_UPPERCASE` and `STIL_ANNOTATION_INTERVAL` | Use `IddqTestPoint` as a label, pin and statement. Place an uppercase `ANN` pattern record inside a long timing row. | Preserved all three roles. Fixed the following pin after the annotation. |
| Tessent IJTAG User’s Manual v2023.4, “Retargeted Symbolic Variables”, Figure 7 | Place a variable pragma in a timing row | Preserved kind and option colors. Fixed the following pin. The placement tests editor recovery. |

Inside a character block the final unquoted alphanumeric component
gets character coloring. A name alone can be ambiguous when the
character list is omitted. Vim does not resolve the referenced waveform
or check list lengths.

Compared with the preceding revision, mismatches against unlimited
highlighting fell from 344 to zero in each editor. The 2,688 cases
combined 14 timing forms, 12 layouts, both editions and column limits
26, 36, 48, 56, 64, 80, 96 and 3000. Each editor checked 330,748
visible positions. Another 186 cases per edition covered quotes,
comments, annotations and incomplete rows. At limit 48, mismatches
fell from 12 to zero per edition. Unlimited colors in that set stayed
the same. A row of 32 blocks with 32 clauses each passed with
`maxmempattern=256` at limits 48 and 0.

**Replay measurements.** The [benchmark procedure](codex-handoff.md#benchmark-reference)
used Vim 9.2 patches 1–1514, CPU 4, 2023 mode and limit 3000. Cells
show median replay ms / wall s / peak KiB over nine alternating pairs.
The baseline includes the preceding annotation and include changes.
The labeled rows use `TMARK: 't_anchor' Z; '@+tic2' D/U; '@1+tic9+50ns' U;`
at each of the three nesting depths.

| Workload | Before | Updated |
|---|---:|---:|
| 3,000 labeled pin mappings | 558.81 / 0.57 / 13740 | 17.67 / 0.03 / 13708 |
| 3,000 labeled character blocks | 492.38 / 0.51 / 13692 | 16.25 / 0.03 / 13744 |
| 3,000 labeled event lines | 444.68 / 0.46 / 13528 | 15.21 / 0.03 / 13596 |
| 3,000 pin mappings with an inline block comment | 389.37 / 0.40 / 13576 | 22.47 / 0.03 / 13540 |
| 3,000 inherited character lists | 197.93 / 0.21 / 13548 | 16.51 / 0.03 / 13700 |
| 3,000 simple pin mappings | 16.29 / 0.03 / 13548 | 16.92 / 0.03 / 13596 |
| 3,000 simple event lines | 13.22 / 0.03 / 13508 | 13.84 / 0.03 / 13552 |
| 3,000 pin mappings with two simple blocks | 15.90 / 0.03 / 13524 | 18.24 / 0.03 / 13604 |
| 20,000 plain vectors | 74.95 / 0.09 / 15552 | 73.23 / 0.09 / 15408 |
| 3,000 vectors with a pattern and one variable | 86.23 / 0.10 / 14724 | 85.45 / 0.10 / 14600 |
| 100 jumps | 11.45 / 0.03 / 15672 | 11.09 / 0.02 / 15684 |

Greedy grouping reduced replay by 92–97% on the five complex timing
workloads. Simple rows cost an extra 0.62–2.34 ms per 3,000 rows.
The largest increase in median peak memory was 152 KiB.

### Signal groups, quoted bus bits and clock attributes

| Rule | IEEE 1450-1999 | IEEE 1450-2023 | Result |
|---|---|---|---|
| Reserved vocabulary | Table 1, p. 56 | Table 19, p. 63 | Both editors matched all 115 entries for 1999 and 125 for 2023 in token probes, including single-letter events. |
| Quoted base names, indexes and signal expressions | §§6.10, 6.14, pp. 60, 63–64 | §§6.11, 6.15, pp. 67, 70–71 | Kept range operators and indexes distinct from characters inside quoted strings. Fixed the next declaration when a list of quoted references hides its final apostrophe. |
| Signal attributes | §14.1, p. 75 | §14.2, p. 82 | Recovered DefaultState, Base and other fields when the opening brace follows a long pin declaration. Checked comments before the brace and simple fields after it. |
| Group attributes | §§15.1–2, pp. 77–78 | §§15.2–3, pp. 85–86 | Fixed ScanIn, ScanOut, Alignment and DataBitCount when the header wraps or its opening brace is hidden. Checked the subtraction and scan examples from both editions. |
| Nested clocks | §14.1, p. 75, as a collision check | §§14.2, 18.2, pp. 82, 92–93 | A complete clock block with a hidden closing brace no longer consumes the signal's closing brace. FreeRunningClock and OffState remain names in 1999. |

The Tessent Shell Reference Manual v2023.4 topic `STIL_MIN_QUOTE`
shows 27 declarations in each of two forms. At column limits 48 and 0,
each editor passed 752 checks across both editions for names, quotes,
indexes and directions. The examples are fragments with no STIL header.
`STIL_QUOTE_ALL` and `STIL_VERG_ESC` also informed the tests. In
`"io_west"[3]` the 3 is an index. In `"io_west[3]"` it belongs to
the scalar name. The parameter names are writer settings.

Two local comparisons each covered 240 layouts in both editions at
column limits 26, 36, 48, 56, 64, 80, 96 and 3000. Differences from
unlimited highlighting fell from 588 to zero for group expressions
and from 908 to zero for mixed declarations, comments, partial lines
and nested fields. Each editor checked 1,036,210 visible positions.
Unlimited colors were unchanged. With `maxmempattern=256`, both editors
handled 10,000 quoted references, 10,000 inline comments and a batch of
32 lines with 32 groups per line. Incomplete multiline tokens can still
obscure a boundary. For the later Synopsys `FreeRunning` fix, see
[clock fields and following declarations](#clock-fields-and-following-declarations-against-8d79d2b).

**Replay measurements.** The [benchmark procedure](codex-handoff.md#benchmark-reference)
used Vim 9.2 patches 1–1514 in 2023 mode on CPU 4 with limit 3000. The
baseline includes the preceding timing changes. Cells show median
replay ms / wall s / peak KiB over nine alternating pairs. Group tests
repeat the indicated assignment inside SignalGroups and check a token
in the final row and the following Pattern and IddqTestPoint. The quoted
case adds individually quoted io_west bits from 7 down to 0.

| Workload | Before | Updated |
|---|---:|---:|
| 3,000 aliases of a single pin | 41.04 / 0.06 / 13360 | 14.78 / 0.03 / 13292 |
| 3,000 aliases of bus[7..0] | 45.40 / 0.06 / 13332 | 17.26 / 0.04 / 13332 |
| 3,000 groups subtracting four bits | 169.97 / 0.19 / 13628 | 22.72 / 0.04 / 13732 |
| 3,000 groups with ScanOut, Base and Alignment | 638.08 / 0.66 / 13788 | 44.91 / 0.07 / 13944 |
| 3,000 groups of eight quoted bits | 561.15 / 0.58 / 14192 | 41.29 / 0.06 / 14296 |
| Same groups with ScanOut and Base on the next line | 964.41 / 0.98 / 14612 | 576.14 / 0.60 / 14676 |
| 3,000 lines of 17 aliases | 400.39 / 0.42 / 14264 | 72.78 / 0.09 / 14332 |
| 3,000 indexed InOut pins | 16.84 / 0.04 / 13228 | 17.09 / 0.04 / 13184 |
| 3,000 waveform rows | 19.02 / 0.04 / 13588 | 20.06 / 0.04 / 13648 |
| 20,000 plain vectors | 124.35 / 0.15 / 15492 | 118.06 / 0.14 / 15508 |
| 20,000 wrapped vectors | 179.98 / 0.21 / 17272 | 181.76 / 0.21 / 17104 |
| 100 jumps | 20.06 / 0.04 / 15536 | 19.66 / 0.04 / 15600 |

Greedily grouping complete assignments reduced replay by 40–93% on
the group workloads. The largest increase in median peak memory was
156 KiB. Wrapped vectors took about 1% longer and waveform rows about
5% longer. Machine load varied between runs. Compare paired results
within this table.

### Scan clock lists and split cell names

| Rule | Source | Result |
|---|---|---|
| Quoted names, whitespace and comments | 1999 §§6.5–8, pp. 58–59. 2023 §§6.6–9, pp. 65–66 | A quote or comment can start before the line with the list terminator. Fixed the following scan field. Checked punctuation and apparent field names inside quotes and comments. |
| ScanCells and clock lists | 1999 §§20.1–2, pp. 98–99. 2023 §§20.2–3, pp. 106–107 | Kept cell inversion marks before, between and after names. ScanMasterClock and ScanSlaveClock now share the complete-line matcher. A reserved scan field can end a stale list after a hidden delimiter. |
| Ann and Include | 1999 §§10, 13, pp. 71–72, 74. 2023 §§10, 13, pp. 78–79, 81 | Restored the next statement after a hidden semicolon. Preserved nested statements inside braced records. |
| Omitted, artificial or shortened cell lists | Tessent Shell Reference Manual v2023.4, STIL_CHAIN_CELLS, STIL_CHANNEL_CELLS, STIL_FULL_CHAIN and STIL_SCAN_IN_OUT_USE_PSEUDO_PORT_NAME | Checked a chain without a cell list, artificial cell names and endpoint references. Highlighting does not compare the number of names with ScanLength. |
| Braced records and uppercase ANN | Tessent Shell v2023.4, STIL_2005_SCAN and STIL_ANNOTATION_INTERVAL. STARC SSTAG PDF p. 143 | Kept the braced form separate from the base editions. Checked inline comments, quoted types and indexed cell fixtures. After a hidden list terminator, ANN can precede a comment or line break before the annotation opener. A bare ANN stays a name. |

The two IEEE examples in 1999 Figure 34 and 2023 Figure 15 use the same
chains. Each editor passed 398 visible token checks on those examples
and the STIL_CHAIN_CELLS example at limits 0, 26, 48 and 3000. These are
fragments without a STIL version header. The parameter names above are
Tessent settings. The compatibility fixtures test highlighting only.

At limits 26, 48, 64 and 3000, each editor compared 1,868,678 visible
positions with unlimited highlighting across the two editions. Mismatches
fell from 912 to zero in 8,256 list cases and from 1,152 to zero in
2,304 following-statement cases. All 4,224 checks with apparent
delimiters in strings and comments also passed. The unlimited colors
matched the baseline. Another 108 assertions per editor exercised dense
clock and cell lists with `maxmempattern=256`.

Recovery relies on a recognizable following statement. It can still
miss an arbitrary user statement after a hidden terminator. A braced
list may legally contain Ann or Include, so neither alone establishes
that the braced list ended.

**Replay measurements.** The [benchmark procedure](codex-handoff.md#benchmark-reference)
used Vim 9.2 patches 1–1514 on CPU 4, 2023 mode and column limit 3000.
The baseline includes the preceding signal group fixes. Cells show
median replay ms / wall s / peak KiB over nine alternating pairs.
The scan tests use 10,000 rows between the list header and a terminator
followed by ScanOut and ScanInversion. Check a token in the last row
and both properties. For scan jumps, use the [typed record test](#scan-lists-against-8f59796)
with row numbers modulo 9,999. Verification and timing ran separately.

| Workload | Before | Updated |
|---|---:|---:|
| Four quoted master clocks per row | 201.41 / 0.22 / 14172 | 37.91 / 0.05 / 14372 |
| Four bare slave clocks | 48.62 / 0.06 / 13888 | 29.56 / 0.04 / 14084 |
| `clk[-3..0] /* edge */ "ref"` | 133.06 / 0.14 / 14204 | 36.91 / 0.05 / 14328 |
| `"a" "b" ! "c"` | 32.10 / 0.04 / 13908 | 34.12 / 0.05 / 14000 |
| `a b ! c` | 24.04 / 0.04 / 13892 | 25.75 / 0.04 / 13912 |
| `"a" /* a; } */ ! "b"` | 179.22 / 0.19 / 14020 | 34.01 / 0.05 / 13948 |
| Two quoted cells with bare types | 30.71 / 0.04 / 14076 | 33.57 / 0.04 / 14004 |
| `! ff[1] CT1; chip.q[7] CT2;` | 67.02 / 0.08 / 14220 | 42.04 / 0.05 / 14328 |
| Two typed records with one inline block comment | 218.99 / 0.23 / 14264 | 50.38 / 0.06 / 14412 |
| Two quoted cells with quoted types | 33.82 / 0.05 / 14236 | 36.02 / 0.05 / 14056 |
| 100 scan jumps | 9.57 / 0.02 / 14020 | 9.91 / 0.02 / 14072 |
| 20,000 vectors | 74.48 / 0.09 / 15504 | 73.38 / 0.09 / 15528 |
| 100 vector jumps | 11.69 / 0.02 / 15580 | 12.26 / 0.03 / 15628 |
| 3,000 waveform rows | 12.69 / 0.02 / 13260 | 12.57 / 0.02 / 13316 |

Clock lists used 39–81% less replay time. Indexed and commented cell
workloads used 37–81% less. Simple cells and typed pairs took about
6–9% longer, up to 2.86 ms more per 10,000 rows. Median peak memory
increased by at most 200 KiB.

### Pattern execution and per-entry overrides

| Rule | Printed pages | Result in both editions |
|---|---|---|
| End a Selector binding in PatternExec | 1999 §§16.1–16.2 p. 81 and 2023 §§16.2–16.3 pp. 88–89 | Fixed the next Category, Selector, Timing or PatternBurst when a multiline name or comment hides the semicolon. |
| Select SignalGroups, MacroDefs or Procedures | 1999 §17.1 p. 82 and 2023 §17.2 pp. 89–90 | Fixed recovery before a burst statement after a comment. Quoted keywords and comment text retain their own colors. |
| End a pattern entry separately from PatList | 1999 §§17.1–17.2 pp. 82–83 and 2023 §§17.2–17.3 pp. 89–91 | Fixed hidden braces after domain overrides, Start, Stop and nested Termination. The first entry can share the opening line with PatList. |
| Distinguish names from annotations and test points | IEEE 1999 §13 p. 74 and 2023 §13 p. 81 for Ann. See the Tessent examples below for ANN and IddqTestPoint. | A pattern named ANN or ANN.name keeps its identifier color. An uppercase ANN with an annotation opener retains annotation highlighting. IddqTestPoint can name a pattern in the list and act as a statement later. |

The temporary comparison used 1,356 fragments in both editions. Each
fragment ran with `synmaxcol` set to 26, 48, 64 and 3000 against the
same editor with the limit disabled. The five groups covered domain
references and entry layouts, comment placement, quoted keywords and
continuations, collisions with ANN, and annotations before Termination.
The preceding working tree had 2,762 mismatches in 10,848 comparisons.
Vim and terminal-mode gVim each passed all 10,848 after the changes,
covering 1,325,014 byte positions per editor. Unlimited highlighting
also matched the baseline in both editions. Representative examples
remain in the [syntax suite](../tests/syntax/test_stil.vim). The unlimited
trace checks consistency across column limits. The explicit assertions
check the intended roles independently.

Greedy replay groups complete entries in batches of up to 32 lines.
The entry scan can skip up to 32 quoted names, comments, annotations
or nested blocks between runs of plain text. Split entries use the
multiline rules. Hidden-brace recovery inspects one preceding line,
so more deeply nested or incomplete constructs may still need
`synmaxcol=0`.

**Replay measurements.** Vim 9.2 patches 1–1514, CPU 4, 2023 mode and
column limit 3000. The baseline includes the preceding scan changes.
Cells show median replay ms / wall s / peak KiB over seven alternating
pairs. The list tests use 3,000 entries and check a field in the final
entry and the following Pattern and IddqTestPoint. The two-line test
puts the opening brace on the first line. The vector and waveform
controls use the [benchmark procedure](codex-handoff.md#benchmark-reference).

| Workload | Before | Updated |
|---|---:|---:|
| Start and Stop | 174.42 / 0.19 / 13560 | 12.65 / 0.02 / 13440 |
| Dotted labels | 196.70 / 0.21 / 13440 | 13.59 / 0.02 / 13660 |
| Four domains, Start and Stop | 465.39 / 0.48 / 13972 | 21.72 / 0.03 / 14264 |
| Quoted labels | 197.93 / 0.21 / 13448 | 14.34 / 0.02 / 13404 |
| Start and Stop on the line after the entry opens | 163.72 / 0.18 / 13816 | 184.11 / 0.19 / 13776 |
| Nested Termination | 148.13 / 0.16 / 13232 | 15.52 / 0.03 / 13496 |
| Inline annotation and Start | 173.82 / 0.18 / 13484 | 27.12 / 0.04 / 13600 |
| Plain pattern name | 7.33 / 0.02 / 13180 | 8.02 / 0.02 / 13120 |
| Signal with DefaultState | 11.04 / 0.02 / 13472 | 12.06 / 0.02 / 13636 |
| Selector reference | 48.48 / 0.06 / 13276 | 51.40 / 0.06 / 13292 |
| 20,000 ordinary vectors | 67.00 / 0.08 / 15496 | 65.95 / 0.08 / 15596 |
| 100 jumps among 20,000 vectors | 10.83 / 0.02 / 15664 | 10.80 / 0.02 / 15564 |
| 3,000 waveform rows | 11.88 / 0.02 / 13376 | 11.64 / 0.02 / 13468 |

Single-line entries with overrides used 84–95% less replay time.
Split entries took 12.5% longer, about 20 ms more per 3,000 entries.
Plain names, signal attributes and Selector references took 0.7–2.9 ms
longer per 3,000 rows. The largest increase in median peak memory was
292 KiB. Ordinary vector, jump and waveform times stayed within 2%.

### User declarations, function calls and labels

| Rule | Printed pages or manual topics | Result in both editions |
|---|---|---|
| Quote reserved names and distinguish case | 1999 §§6.8, 11 pp. 59, 73 and 2023 §§6.9, 11 pp. 65–66, 79–80 | Kept quoted names as strings. The 2023 syntax and example spell the declaration UserKeywords. UserKeyWords can still be a name. |
| End a UserKeywords declaration | 1999 §§7, 11 pp. 69–70, 73 and 2023 §§7, 11 pp. 75–76, 79–80 | Fixed the next declaration or block after a multiline name or comment hides the semicolon. Checked repeated declarations and the tchn and diepad example. |
| End UserFunctions and recognize calls | 1999 §12 pp. 73–74 and 2023 §12 pp. 80–81 | Fixed the same list boundary. Checked abs_min and abs_max as names, a call in Period and quoted or dotted calls crossing the column limit. |
| Contain quoted pattern labels | 1999 §21.5 p. 103 and 2023 §21.6 p. 111 | Fixed a quoted segment that could extend the label into the next Pattern. A colon followed by an equals sign remains an assignment in the supported extensions. |
| End Period before the next field | 1999 §18.1 pp. 84–85 and 2023 §18.2 pp. 92–93 | Fixed InheritWaveformTable, SubWaveforms and Waveforms after a hidden quote, including after a continued block comment. A single complete mapping can close the event, pin and Waveforms on the same long line. |
| Distinguish statements from names and event data | Tessent Shell Reference Manual v2023.4, STIL_QUOTE_ALL, STIL_ANNOTATION_INTERVAL and STIL_IDDQ_UPPERCASE | Checked ANN and IddqTestPoint in declarations and in statement positions. An annotation opener distinguishes ANN from packed event characters. |

The comparison used 1,972 in-memory fragments, both IEEE settings and
column limits 26, 48, 64 and 3000. It covered declaration boundaries,
adjacent statements, scan lists, labels, functions, quoted keywords and
timing rows. The working tree after the PatternBurst changes had 2,700
mismatches in 15,776 comparisons with unlimited highlighting. Vim and
terminal-mode gVim each finished with zero mismatches across 2,762,792
byte positions. Unlimited traces matched the baseline. The [permanent
tests](../tests/syntax/test_stil.vim) also assert specific token roles.
These checks use fragments without a required version declaration.
They do not register user-defined syntax or evaluate a function.

**Stress checks.** With the column limit disabled, a 17-line workload
with 10,000 quoted names per line exceeded a 25-second timeout during
development. Vim's `:syntime` traced most of the cost to the label
lookbehind. Only one byte can match the preceding dot. After limiting
the search, each editor passed 48 stress cases with 127, 128, 129 and
10,000 repeated items per line. Separate tests cover a function after
1,000 spaces and a dotted name with 10,000 segments. The matcher
commits the leading whitespace once and consumes dotted segments in
bounded groups to avoid Vim error E363.

**Replay measurements.** Vim 9.2 patches 1–1514, CPU 4, 2023 mode
and column limit 3000. The [benchmark procedure](codex-handoff.md#benchmark-reference)
used seven alternating pairs. Cells show median replay ms / wall s /
peak KiB. Unless specified, repeat each input 3,000 times, check a
token on the last row, then check Pattern and IddqTestPoint after it.
The baseline includes the preceding PatternBurst changes.

| Workload | Before | Updated |
|---|---:|---:|
| Period calling abs_min | 91.37 / 0.10 / 13388 | 97.16 / 0.11 / 13312 |
| One time expression and D/U | 101.61 / 0.11 / 13352 | 107.05 / 0.12 / 13408 |
| One complete Waveforms mapping | 238.75 / 0.25 / 13508 | 20.49 / 0.03 / 13392 |
| Dotted label and vector | 100.53 / 0.11 / 13220 | 91.42 / 0.10 / 13432 |
| UserKeywords with two names | 60.32 / 0.07 / 13148 | 11.74 / 0.02 / 13244 |
| UserFunctions with two names | 67.38 / 0.08 / 13248 | 12.70 / 0.03 / 13244 |
| Four names and a line comment | 137.76 / 0.15 / 13380 | 18.91 / 0.03 / 13384 |
| Dotted function with comment and quoted suffix | 136.04 / 0.15 / 13320 | 16.71 / 0.03 / 13260 |
| 32 quoted function names | 2579.68 / 2.59 / 14752 | 79.84 / 0.09 / 14752 |
| 32 bare keyword names | 519.77 / 0.53 / 13812 | 35.07 / 0.05 / 14004 |
| Two-line UserKeywords | 64.02 / 0.07 / 13568 | 66.86 / 0.08 / 13464 |
| Four quoted names inside UserFunctions | 10.55 / 0.02 / 13316 | 10.94 / 0.02 / 13184 |
| Three quoted scan cells | 9.51 / 0.02 / 13376 | 9.95 / 0.02 / 13372 |
| Four bare scan clocks | 8.73 / 0.02 / 13272 | 9.46 / 0.02 / 13296 |
| Pattern entry with Start and Stop | 12.63 / 0.02 / 13456 | 12.84 / 0.02 / 13504 |
| 20,000 vectors | 65.59 / 0.08 / 15680 | 66.15 / 0.08 / 15640 |
| 100 vector jumps | 11.47 / 0.02 / 15724 | 10.95 / 0.02 / 15668 |
| 3,000 waveform rows | 12.37 / 0.02 / 13512 | 11.34 / 0.02 / 13316 |

Complete single-line declarations used 81–97% less replay time.
One-line Waveforms blocks with one mapping used 91% less. Individual
Period calls and event expressions took 5–6% longer, up to 5.8 ms
more per 3,000 statements. Split declarations took 2.8 ms more. The
largest increase in median peak memory was 212 KiB.

### Examples from the local guides

The Siemens STILVerify v2023.4 manual shows `stest.stil` starting with
`STIL 1.0;` on page 14 and a `pat1.stil` fragment without a visible
declaration on page 15. The example exercises groups, timing, events,
PatList, Include, WaveformTable selection and vectors. Both modes passed
the highlighting checks after normalizing typographic quotes. The manual
describes tool support on pages 9–12. Its command switches are shell
arguments and have no STIL syntax group.

STARC SSTAG revision 6.20 distinguishes usage advice from proposed
extensions to IEEE 1450-1999. These are PDF viewer pages. A declaration
in `UserKeywords` does not install new highlighting rules at runtime.

| PDF pages | Example | Current highlighting |
|---|---|---|
| 29–74, 85–95, 147–169 | Names, Include, groups, timing, vectors, scan substitutions, comments | Covered by the corresponding base rules above. No tester or translator validation |
| 75–79 | Custom drive event | Both the declared `e` and the example's `E` get event colors. Explicit subwaveform repeats and indexed references keep their names |
| 80–84 | TestType and infinite loops | Recognizes PatternExec test types, Purpose metadata and both `InfiniteLoop` and the example spelling `InfinitieLoop` |
| 96–102, 109–113 | ADCUnits, DACUnits, VrefLevels and DoutCapUnits | Highlights inheritance, ranges, voltages, converter and capture settings. Pin names inside mappings and supply names remain identifiers |
| 103–105, 114–116 | DCSets, PatternExec and unit selection | Distinguishes named definitions, semicolon references and parallel or serial lists. Handles AMD P7 in the header |
| 106–107, 117–118 | StartAnalogVoltage, StopAnalogVoltage, ADCMeasLoop, DACMeasPattern and Cap | Recognizes control statements and gives capture data the same colors as V data |
| 119–122 | PeriodCounter, TestMode, MeasureSignals, ComparatorLevels, Limit and PeriodCounterLoop | Highlights counter fields, selection and loop body |
| 123–129 | MemoryBist, MacroName and Instance | Highlights interfaces, flag and data pins, bit lengths, output lists, steps and burst references |
| 130–133 | BistStart, BiraStart, BistPatternOut and RepairPatternOut | Pattern markers contain labels, even when the same spelling introduces a statement elsewhere |
| 134–137 | Environment, CTLMode, PatternInformation and Purpose | Recognizes test type, launch method, load and unload options in Pattern or PatternBurst metadata |
| 138–140 | Internal, ClockRelations, IsConnected, TestAccess, LaunchClock, CaptureClock and Relation | Keeps clock names after an offset. A reference list can start on the next line and ends at the first semicolon or line break after the first name. ParallelPatList and SyncStart retain their colors |
| 141–146 | ScanCellType, ScanCells and ScanBranch | Reuses the Design 2005 cell rules. Identifies branch names and positions, and protects the pin name in `ScanOut pin Pseudo;` |

These proposals are highlighted in both modes without looking up a
`UserKeywords` declaration. A bare `e` or `E` in a timing event position
can therefore look like an event even if the author intended a subwaveform
name. The rules preserve spellings printed in the guide, including
`Pararel`, `FullScaleLevelResio`, `ParallelMesure`, `Priod`,
`VectorCountToCaptue` and `TraillingEdge`. A color does not establish
tester support or validate the allowed fields for a particular converter.

## Design 2005 extensions

These checks compare both base modes with `bffa629`. Clause numbers refer
to [IEEE 1450.1-2005, also published as IEC 62526:2007](https://www.scribd.com/document/1064467525/62526).
The tests exercise the following lexical roles independently of the tool
that produced the file.

| Clause | Rule | Before | Now |
|---|---|---|---|
| 9.1 | `Variables lib.ctl { ... }` | Only anonymous blocks | Named and anonymous blocks |
| 9.1 | `IntegerConstant SIZE := 0xFF;` | Missing type and hexadecimal value | Type, operator and number |
| 9.1 | Integer fields | Bare declarations only | Usage, Test and InitialValue with expression operators |
| 9.1 | SignalVariable | Ordinary identifier | Type, range, Base, Alignment and vector data after InitialValue |
| 9.1 | `WFCConstant RESET = HL;` | Ordinary identifiers | Type and waveform characters |
| 12.1, 13.1 | `Variables ctl;` | Ordinary identifier | Domain reference in PatternBurst, list entries and Timing |
| 12.1 | PatSet | Ordinary identifier | Block with pattern names and entry attributes |
| 12.1 | If and While followed by parentheses | Ordinary identifiers | Statements inside entry attributes. Entry names retain their color |
| 13.2 | CompareSubstitute, CompareSubstituteWindow, S and s | Missing events | Event roles after a time or event separator, distinct from mapping characters and vector data |
| 14.1 | InheritScanStructures | Ordinary identifier | Property followed by a domain name |
| 5.8, 14.1 | ScanEnable | At most two operands | Grouping, negation, chained AND, OR, XOR and both equivalence spellings |
| 14.1, Annex L | Conditional ScanCellType | Required CellIn or CellOut first | Also recognizes an initial If condition and the lowercase `if` shown in Annex L |

The following checks extend the comparison from `55d9d47` in both modes.

| Clause | Rule | Before | Now |
|---|---|---|---|
| 5.7, 16.4 | Decimal and hexadecimal counts | Some integers had no color | Single-quoted integers and grouped digits such as `48_000` and `0x7F_FF` |
| 15.1 | Readback flags \C, \D, \E, \S, \U and \W | Letters treated as data or statements | One adjacent or separated reference, including quoted names, indices and ranges |
| 15.2 | Mapping and joining | Existing \m and \j | Kept, including \m followed by a readback |
| 15.3 | Raw event override \e | Ordinary data | First event list gets event colors. Later waveform data retains its own role |
| 15.4 | Counts and decimal expressions after \l, \r and \d | Only literal counts | Parenthesized operands, nested arithmetic and local base mappings |
| 16.1, 16.5 | If, Else, While and MergedScan() | Only list and cell conditions | Pattern statements, functions, units, waveform literals and readbacks in conditions |
| 16.1 | AllowInterleave | Identifier | Statement with a signal or quoted signal expression |
| 16.1 | X cross-reference | Identifier | Statement before a name or integer. Standalone X in vector data is unchanged |
| 16.3 | LoopData with a vector first | Confused with a routine name | Block inside a known procedure or macro |
| 16.4 | Loop and MatchLoop expressions | Basic counts | Grouped expressions and counts separated by comments |
| 17.1–17.4 | Procedure and macro arguments | Basic substitutions | Integer assignments distinguish standalone % from modulus. Waveform arguments accept readbacks |
| 18.1 | Environment, NameMaps and inheritance | Identifiers, sometimes labels | Scoped blocks and properties with qualified references |
| 18.1–18.4 | Mapping tables and FileReference | Mapping keys could take declaration colors | Keys stay names, map strings stay quoted, file fields get property colors |
| 19.1 | Pragma with an optional application name | Identifier or misread vector | Block with an opaque annotation body |
| 20.1 | PatternFailReport | Unrecognized metadata | Device and pattern fields, log bounds and FailData records |

The highlighter does not resolve variables, evaluate conditions or verify
which extensions a tool enables. It recognizes parenthesized conditions
and uses the surrounding declaration or list to distinguish names. It
leaves application-defined metadata, pragma payloads and quoted failure
states uninterpreted. After a jump that hides the surrounding routine,
LoopData before a vector can still look like a routine name.

## Tool forms

The source labels below indicate where the syntax was checked. Shared
constructs can come from IEEE extensions. The table covers the listed
forms only, including the outer keywords of blocks whose internal grammar
was unavailable.

| Source | Rule or example | Result |
|---|---|---|
| Tessent | Design 2005, ScanCellType, CellIn, CellOut, braced ScanCells, IddqTestPoint and TESSENT_PRAGMA | Kept |
| Tessent | `ANN {* Pattern:0 *}` | Fixed the introducer before annotation text |
| Synopsys | STIL procedure files with .spf suffix | Fixed detection for leading declarations within 64 lines and 8192 bytes |
| Synopsys | Extension Design P2011, TRC 2006 | Fixed header fields and revision |
| Semi-ATE | DCLevels 2002 | Fixed declaration only |
| Synopsys | `WFCMap 0X->0;`, alternatives such as `P[0\|1]` in a table | Fixed character and operator roles |
| Synopsys, Semi-ATE, gonsp | `WFCMap { 0X->0; }`, `\j` | Fixed braced mapping and join flag |
| Synopsys, Semi-ATE | `\m`, Fixed and F | Fixed flags and vector data, including jumps |
| Synopsys | Equivalent and E with a mapping modifier | Fixed statement and flag roles |
| Synopsys | FreeRunning group property and clock fields | Fixed in both editions |
| Synopsys | ParallelPatList, SyncStart, Independent, LockStep and Extend | Fixed list, mode and entry roles |
| Synopsys | Variables, Integer, LoopData and `:=` | Fixed block, type and assignment. The colon no longer creates a label |
| Synopsys, Semi-ATE | ScanChainGroups and ActiveScanChains | Fixed group block and activation statement |
| Semi-ATE | ScanEnable with `&`, `~`, `\|` and `^` | Fixed property and operators. The next property remains visible without a semicolon |
| Semi-ATE | Named Loop and MatchLoop counts | Kept |
| Synopsys | ScanChainPartition and ObserveValue | Fixed block introducer and observation data |
| Synopsys | BistStructures, SeqCompressorStructures and SerializerStructures | Fixed conditional UserKeywords in block position only. Internal grammar unverified |
| Synopsys | DontSimulate ATPGDRC | Fixed statement and option |
| Synopsys, Tessent reader | ClockStructures and Latency | Fixed block and field |
| Synopsys | ClockController, PLLStructures, cycles, sources and clock types | Fixed local vocabulary |
| Synopsys | ClockTiming, SynchronizedClocks, Clock, Waveform and MultiCyclePath | Fixed blocks and timing properties |
| Synopsys | InstructionRegister, ClockConstraints and ClockingProcedure | Fixed block names and assigned data |
| Plugin compatibility | Signed pin indices and ranges in ScanEnable and ClockingProcedure | Fixed the sign, range and logical operators. Vendor acceptance of these forms is unverified |

### References and limits

- Siemens Tessent Shell Reference Manual v2023.4, STIL_2005_SCAN,
  STIL_IDDQ_UPPERCASE and STIL_ANNOTATION_INTERVAL. The uppercase ANN
  spelling is an example in the latter topic. The Shell User’s Manual
  topic “The STIL ClockStructures Block” describes reading Synopsys SPF.
- [TestMAX ATPG and TestMAX Diagnosis User Guide P-2019.03-SP4](https://pdfcoffee.com/tmax-manual-pdf-free.html),
  chapter 9 and appendices E–F. For conditional structure keywords the
  highlighter looks for a brace after an optional name. The local Y-2026.03-SP1 diagnostic pages
  do not define a complete grammar for that release.
- [Semi-ATE STIL 0.3.2](https://pypi.org/project/Semi-ATE-STIL/0.3.2/),
  Lark grammars for declarations, signals, groups, scan and pattern statements.
  [gonsp STIL.g](https://github.com/gonsp/STIL_Interpreter/blob/master/grammar/STIL.g)
  provides a second example for mapping and joining.

When replaying syntax off screen, Vim groups up to 32 complete simple
vectors and skips individual assignments. A hidden closing brace ends
the batch. Complete waveform mappings, character blocks and event lines
also defer token searches until display. The flat vector check accepts quoted and indexed pins,
flags and substitutions. For wrapped vectors, the first line can exceed
128 characters. A continuation such as `LH;` supplies data, while `clk=P;`
starts another assignment. Complete unquoted rows can include arithmetic
and raw events. Wrapped readbacks and raw events use the full assignment
rules to preserve operand boundaries. These checks leave `synmaxcol` unchanged.
Reload with `:setlocal syntax=stil` after changing that limit so the
recovery rule uses the new column. For longer continuations Vim checks
the preceding line for a hidden closing brace, optionally followed by a
second brace and a sequence of comments, annotations or simple statements.
A following assignment can keep the outer vector open. A nested block or
a split trailing statement can still hide delimiters from Vim.

The plugin uses local context. A jump beyond the synchronization window may
lose a containing block. Use `:syntax sync fromstart` when needed. No
standalone dot standard or vendor release has been exhaustively verified.
