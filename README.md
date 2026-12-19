# vim-stil-highlight

Syntax highlighting for IEEE 1450 Standard Test Interface Language (STIL)
in Vim 9.2 and gVim 9.2. Open a `.stil` or `.STIL` file to activate it.

## Install with vim-plug

Add this line between the existing `plug#begin()` and `plug#end()` calls
in your vimrc, then restart Vim and run `:PlugInstall`.

```vim
Plug 'https://gitee.com/banana33/vim-stil-highlight.git', {'for': 'stil'}
```

To use an existing local checkout, use its absolute path instead. This
requires no download.

```vim
Plug '/absolute/path/to/vim-stil-highlight', {'for': 'stil'}
```

Reopen Vim and a STIL file. Run `:set filetype? syntax?` to check that
both values are `stil`. If you manage file types and syntax yourself,
enable `filetype plugin on` and `syntax enable`.

## Select the IEEE edition

The default is **2023**. To use the 1999 vocabulary, add this to your
vimrc before opening any STIL files.

```vim
let g:stil_version = 1999
```

Set it to `2023` or remove the line to restore the default. This setting
controls highlighting even when the file starts with `STIL 1.0;`.
After changing the variable in a running session, run
`:setlocal syntax=stil` in each open STIL buffer.

The 2023 mode adds `ScanClock`, `FreeRunningClock` and its attributes,
`FreeRunningClockStart`, `FreeRunningClockStop`, and `ShiftMultiple`.
The 1999 mode also recognizes the historical `CompareZ` and
`CompareZWindow` spellings.

## What gets highlighted

- Signals, groups, scan chains, patterns, procedures, macros and flow control
- Timing and signal expressions, units, ranges, waveform events and labels
- Multiline vector data, compression flags and `#` / `%` substitutions
- Quoted names, strings, comments and `Ann {* ... *}` annotations

For example, each `V` below has a different role.

```stil
'10ns' L/V;        // CompareValid in a waveform event list
V { result = V; }  // Vector statement and a user-defined WaveformChar
```

Colors follow your colorscheme. See `:help vim-stil-highlight` for
customization and limitations. The plugin keeps your indentation settings
and adds buffer-local comment settings. It performs no syntax validation.

## Tests

Run from the repository root. Both commands exit with zero on success.

```sh
vim -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
gvim -v -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
```
