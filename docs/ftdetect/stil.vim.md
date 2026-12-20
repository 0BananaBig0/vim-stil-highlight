# File detection

[Source](../../ftdetect/stil.vim) · [Developer guide](../README.md) · [Tests](../tests/syntax/test_stil.vim.md)

Edit this file when a filename or header should select the `stil`
filetype. The `vim_stil_highlight` autocommand group clears its own
handlers before registering them, so reloading the file does not
accumulate duplicate handlers.

| Input | Event | Decision |
|---|---|---|
| `*.stil`, `*.stil.pat` | `BufRead`, `BufNewFile` | Use `setfiletype stil` for every capitalization of the suffix. |
| `*.spf` | `BufRead` | Call `s:DetectSpf()`. Skip buffers with a filetype already set. |
| Other `*.pat` files | Neither handler matches | Leave detection to Vim or another plugin. |

## Check a shared suffix

`s:DetectSpf()` takes a prefix from at most 64 lines, with an 8,192-byte
budget including line separators. It skips leading whitespace, `//`
comments and closed `/* … */` comments. The case-sensitive declaration
must begin with `STIL`, then `1.0` or `2.0`, and end with `;` or open
an extension block with `{`. A later occurrence in arbitrary text is
insufficient. Use `:setlocal filetype=stil` for a headerless fragment.

When adding a suffix, decide whether the name uniquely identifies STIL.
For a shared suffix, check the smallest distinguishing prefix on read.
Keep scan payloads out of the detection work. Test mixed case, unrelated
files, a near miss, and a preselected filetype in the opening section of
[the suite](../../tests/syntax/test_stil.vim).

## Diagnose a miss

Run `:autocmd vim_stil_highlight` to check registration and
`:verbose setlocal filetype?` to identify the last writer. Reopen the
file to exercise `BufRead`. If the filetype already says `stil`, check
[syntax loading](../syntax/stil.vim.md) or [buffer settings](../ftplugin/stil.vim.md).
