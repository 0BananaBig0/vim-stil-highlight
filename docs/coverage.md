# STIL highlighting coverage

Each row describes representative lexical checks against the plugin at
`973dc3e`. “Kept” means the example already received the expected color.
“Fixed” identifies a changed role or a previously unrecognized form.
The [Vim tests](../tests/syntax/test_stil.vim) exercise both settings of
`g:stil_version`. An editor match cannot establish parser acceptance or
ATPG behavior.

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

When replaying syntax off screen, Vim groups up to 16 complete simple
vectors and skips individual assignments. A hidden closing brace ends
the batch. Complete waveform rows with up to 32 simple time clauses also
defer token searches until display. The flat vector check accepts quoted and indexed pins,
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
