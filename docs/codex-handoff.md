# STIL highlighting handoff

The last syntax implementation was merged into local `master` at
`9da19c3` on 2026-12-20. Start from the current checkout. Check
`git status -sb` and `git log -1 --oneline`, then read the
[developer guide](README.md) and [requirements](requirements.md).
The commit IDs below identify benchmark baselines.

## Goal and source boundary

The user wants rule-by-rule syntax highlighting fixes and optimization
in Vim and gVim. **Use only the local `1450-stil` skill and the references
it indexes for language evidence. Do not search online.** Start with
`$CODEX_HOME/skills/1450-stil/SKILL.md`, then its `references/index.md`
and `references/sources.md`. Use the indexed PDFs for exact grammar.

- IEEE 1450-1999 (R2011) and IEEE 1450-2023 are the base editions. Cite
  the edition, clause and printed page for each rule.
- STARC SSTAG 6.20 contains interoperability proposals. Cite PDF viewer
  pages. The Siemens STILVerify v2023.4 manual provides tool examples.
- Test the Tessent, Synopsys, Design 2005 and open-source forms in scope.
  The historical links in [coverage.md](coverage.md) predate the local-only
  restriction. Leave unsupported language claims unverified.

The plugin highlights lexical roles. It does not parse the full language,
resolve includes, track arbitrary user declarations or validate tester
behavior. The project does not maintain backward compatibility with past
plugin releases. Both IEEE editions are current requirements.
`g:stil_version` defaults to 2023 even for a file beginning with `STIL 1.0;`.

## Completed work

Read the [rule matrix](coverage.md) before adding rules. Its original
comparison point is `973dc3e`. Two later milestones matter for resuming.

- `d2e5610` fixed burst and PatList termination overrides, repeated,
  qualified and indexed subwaveform references, and event roles in
  subwaveform definitions. This is the last baseline before STARC.
- `9da19c3` added STARC drive events, loops, converter settings, capture
  data, period counters, memory BIST and repair, CTL metadata, clock
  relations and scan branches. Review fixes cover a pin before `Pseudo`,
  a clock name after an offset and a comment before a relation name.

The merged suite passed in Vim and gVim 9.2. Separate local checks found
highlighting for 115/115 entries in 1999 Table 1 and 125/125 in 2023
Table 19. Checks also covered 62 tokens from the STILVerify examples and
17,226 character positions comparing `Cap` with `V`. These were temporary
checks. The vendor tool was never run. Full grammar coverage remains unproven.

## Remaining tasks in priority order

1. **Reduce the cost of ordinary vectors and waveform rows.** Profile
   [syntax/stil.vim](../syntax/stil.vim) using Vim's `:syntime`. Compare
   the current tree against both commits below. Check the cost of searching
   for STARC rules outside their parent blocks. Keep the fast path for
   consecutive simple `Cap` rows. A previous attempt to look for `Cap`
   after every flat vector slowed ordinary vectors by about 23% and was
   discarded. Keep the 1,024-line synchronization window and avoid
   whole-buffer scans or new runtime file access.
2. **Check ambiguous timing names.** Compare IEEE clause 18 (1999 pp. 84–86,
   2023 pp. 92–95) with STARC PDF 79. A bare `e` or `E` at an event position
   currently receives event color and can also be a subwaveform name.
   Test bare, dotted, repeated, indexed and slash-separated forms in both
   editions. Inspect `stilWaveTime`, `stilSubwaveRef` and `stilEvent`.
   Where the text alone cannot determine the role, document the ambiguity.
   Preserve names in `UserKeywords` and data in vector assignments.
3. **Exercise multiline and jump boundaries.** Check `ClockRelations`
   when a second name starts on another line (STARC PDF 139–140). The
   current rule ends at the first line break after the first name so an
   omitted semicolon cannot swallow the next vector. Also compare cold
   jumps with `:syntax sync fromstart` in long lists and procedures,
   especially a routine named `LoopData` versus a block before a vector.
4. **Probe long vectors beyond existing one- and two-line coverage.**
   Try three or more lines, nested data, comments and timed assignments
   with `synmaxcol=48` and `0`. Reload syntax after each change. Confirm
   the following `Stop;` or vector has the correct group. Treat these as
   investigation targets until a failing case is reproduced.

## Benchmark reference

These are historical median syntax replay times in milliseconds on the
same machine. Alternate baseline and candidate runs under the same load.
Use seven pairs for plain vectors and jumps, five for the other cases.
Report median time, wall time and peak RSS. Compare actual token groups
as well as speed.

| Workload | Before STARC `d2e5610` | With STARC `9da19c3` |
|---|---:|---:|
| 20,000 plain vectors | 80.9 | 91.1 |
| 20,000 vectors split after `bus=` | 112.4 | 130.7 |
| 3,000 waveform rows | 106.6 | 124.2 |
| 100 jumps with default synchronization | 7.19 | 8.25 |

The earlier STARC optimization compared two implementations of the new
rules. For 20,000 captures the median fell from 524.6 to 187.4 ms. For
3,000 ADC blocks it fell from 275.6 to 225.8 ms. The first implementation
was temporary. Use `9da19c3` for future comparisons.

Run this plain-vector example from each checkout root. For wrapped rows
split the string after `bus=` and query column 1 of the final line.

```sh
/usr/bin/time -f 'wall=%e peakKiB=%M' vim -Nu NONE -i NONE -n -es -S /dev/stdin <<'VIM'
set runtimepath=.,$VIMRUNTIME
syntax enable
call setline(1, repeat(['V { pins=01HX; clk=P; bus=111; }'], 20000))
setlocal syntax=stil
syntax sync fromstart
let start = reltime()
let group = synIDattr(synID(line('$'), 10, 1), 'name')
call writefile([group, reltimestr(reltime(start))], '/dev/stdout')
if group !=# 'stilData' | cquit | endif
qa!
VIM
```

The example prints seconds. For waveform replay, repeat
`'2ns' \r4 pulse[#]; '5ns' D/U;` inside `Waveforms { pin { 01 { ... } } }`
and check `pulse` as `stilName`. For the jump test omit `syntax sync fromstart`
and query column 10 at rows `1 + (n * 7919) % 19999` for `n` from 0 to 99.

## Verification and delivery

Follow the active AGENTS.md workflow. For each confirmed defect, add a
failing example in [test_stil.vim](../tests/syntax/test_stil.vim) using
`s:Example`, include a same-spelling identifier case, fix the narrowest
rule and rerun both editions. Update the rule matrix and
[Vim help](vim-stil-highlight.txt) when behavior or limits change.

```sh
set -eo pipefail
vim -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
gvim -v -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
git diff --check
```

Complete independent review and verify the merged result. Report measured
tradeoffs, missing evidence and remaining ambiguities. Keep changes local
unless the user explicitly requests a push.
