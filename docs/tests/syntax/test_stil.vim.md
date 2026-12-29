# Regression tests

[Source](../../../tests/syntax/test_stil.vim) · [Developer guide](../../README.md) · [Syntax rules](../../syntax/stil.vim.md)

The suite loads the checkout and Vim's built-in runtime. It exercises
file detection, buffer setup and undo, edition changes, syntax groups,
highlight links, long lines and jumps. Examples are created in memory.
No STIL installation, test data download or plugin manager is required.

## Run from the repository root

```sh
set -eo pipefail
vim -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
gvim -v -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
git diff --check
```

Both editors exit with status zero on success. The `gvim -v` command runs
the gVim binary in terminal mode. The suite checks syntax groups and
highlight links without inspecting a graphical display. Failed assertions
accumulate in `v:errors`, print to standard error and cause `cquit`.
For a silent load failure, rerun the failing command with `-V1`.

## Check an edition

The non-event table in the suite uses short fragments to check token
roles. The edition switch and timing examples cover the remaining terms,
including spellings with different roles in a vector and an event list.
The unit loop checks all 130 prefix and unit combinations per edition.
See the [coverage tables](../../coverage.md) for the source pages.
When a spelling can also be a name, check it in both roles on the same
line where possible, as in `Duration: Duration '1ns'`.

## Add a regression

Put filename and option tests near the top, before the token fixtures.
For a syntax rule, add a case after the definition of `s:Example` near
the related tests. This example checks a property, a colliding signal
name and the next statement.

```vim
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ADCUnits u { Slope Negative; }',
        \ 'Signals { Slope In; } Stop;'],
        \ [[0, 'Slope', 'Property'], [0, 'Negative', 'Constant'],
        \  [1, 'Slope', 'Name'], [1, 'Stop', 'Statement']])
endfor
```

- `s:Example(lines, checks)` appends lines to the shared test buffer.
  Each check gives a zero-based line offset, a literal substring and a
  group suffix. Close every block unless the example tests continuation.
- `s:Check(line, token, group)` takes an absolute one-based line number.
  It uses the first occurrence of the substring and checks the group
  at its first byte. Use a longer substring beginning at the desired
  token when a word occurs twice. Pass `Name` for `stilName`.
- For a jump test, append the full fixture, reload syntax, then query
  the distant token before inspecting earlier lines. For a column-limit
  test, save and restore `&l:synmaxcol` and reload syntax each time.

Confirm a new defect case fails for the expected role before editing
the source. Run both editors again after the fix. A passing stress case
checks correctness at scale. Use the [separate benchmarks](../../codex-handoff.md#benchmark-reference)
to support a performance claim.
