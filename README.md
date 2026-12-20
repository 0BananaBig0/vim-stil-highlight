# vim-stil-highlight

Syntax highlighting for IEEE 1450 Standard Test Interface Language (STIL)
in Vim 9.2 and gVim 9.2. Open a `.stil` file or a Tessent `.stil.pat`
companion to activate it. Extension matching is case-insensitive.
Other `.pat` files keep their usual file type. For Synopsys `.spf` files,
the plugin checks for a leading STIL declaration on read. For fragments
or unusually long headers, run `:setlocal filetype=stil`.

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
- Signal aliases, ranges, timing units, `min()`, `max()` and conditional expressions
- Waveform characters, inherited events, subwaveform repeats and labels
- Multiline and multi-bit data, timed events, vector flags and `#` / `%` substitutions
- Quoted names, strings, comments and `Ann {* ... *}` annotations

For example, each `V` below has a different role.

```stil
Waveforms { result { LV { '10ns' L/V; } } }
V { result = V; }
```

In the first line, `LV` defines two waveform characters and `L/V` specifies
their events. The second line starts a vector and selects character `V`.

The [rule coverage table](docs/coverage.md) lists the IEEE clauses, tool
versions, examples and limits checked in both modes.

Both modes also recognize selected IEEE 1450.1 Design 2005 syntax,
including named variable domains, pattern sets, substitute events,
compound scan enables and conditional scan cell definitions. Pattern
data supports readbacks, raw events and integer expressions. The plugin
also highlights name maps, file references, pragmas and failure reports.

## STARC proposals

Both modes recognize the STARC SSTAG 6.20 examples for converter tests,
period counters, memory BIST and repair, CTL launch and capture clocks,
and scan branches. For example, `Cap { pin=LH; }` colors `LH` as vector
data. These rules use local syntax. Declaring a new `UserKeywords` name
does not automatically add a highlighting rule.

## Tessent compatibility

Both editions recognize `Design 2005` and the IEEE 1450.1 scan constructs
`ScanCellType`, `CellIn`, and `CellOut` found in Tessent output. Keep
`g:stil_version` set to the base IEEE edition. Both `IddqTestPoint` and
`IDDQTestPoint` work. In IJTAG annotations, the plugin highlights the
`TESSENT_PRAGMA` marker, common pragma names and options.

## Synopsys and open-source STIL

Both editions highlight the documented TestMAX clock structures, scan
groups, parallel pattern lists and vector extensions. For example,
`WFCMap 0X->0;` and `WFCMap { 0X->0; }` both highlight the mapping.
Inside a vector, `\m` and `\j` select mapping and joining. The braced
mapping and join forms also appear in open-source STIL grammars.

## Customization and limitations

Colors follow your colorscheme. See the [Vim reference](docs/vim-stil-highlight.txt)
for customization and limitations. The plugin keeps your indentation settings
and adds buffer-local comment settings. It performs no syntax validation.
For faster jumps in large patterns, Vim looks back up to 1,024 lines for
context. If a jump lands inside a long or ambiguous block, use
`:syntax sync fromstart` for that buffer.

The reference lives in `docs/`, outside Vim's automatic help search.
To use `:help vim-stil-highlight` on a Unix installation with `~/.vim`
on the runtime path, run these commands from the repository root.
Repeat after updating the reference.

```sh
mkdir -p "$HOME/.vim/doc"
cp docs/vim-stil-highlight.txt "$HOME/.vim/doc/"
vim -Nu NONE -i NONE -n -es -c 'helptags ~/.vim/doc' -c 'qa!'
```

## Development

Start with the [developer guide](docs/README.md) and
[project requirements](docs/requirements.md). This project does not
maintain backward compatibility with earlier plugin releases.

### Tests

Run from the repository root. Both commands exit with zero on success.

```sh
vim -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
gvim -v -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
```
