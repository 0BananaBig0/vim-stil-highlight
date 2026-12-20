# Developer guide

This plugin uses Vim's standard runtime directories. Each guide below
mirrors the source path with `.md` appended. Start with the
[requirements](requirements.md) for supported behavior and the policy
on breaking changes.

| If you need to change | Edit | Developer notes |
|---|---|---|
| Which files Vim recognizes as STIL | [ftdetect/stil.vim](../ftdetect/stil.vim) | [Detection](ftdetect/stil.vim.md) |
| Local comment settings and cleanup | [ftplugin/stil.vim](../ftplugin/stil.vim) | [Buffer settings](ftplugin/stil.vim.md) |
| Token roles, editions, colors or performance | [syntax/stil.vim](../syntax/stil.vim) | [Highlighting](syntax/stil.vim.md) |
| Regression examples and assertions | [tests/syntax/test_stil.vim](../tests/syntax/test_stil.vim) | [Testing](tests/syntax/test_stil.vim.md) |

## Trace a file through Vim

1. On opening a file, the detector checks its name and, for `.spf`,
   the beginning of its contents. A match sets the buffer's filetype to
   `stil`. Manual selection with `:setlocal filetype=stil` bypasses detection.
2. Vim's filetype plugin loader applies buffer settings when
   `filetype plugin on` is active. Independently, `syntax enable` lets Vim
   load the STIL syntax rules for the buffer.
3. Syntax rules assign groups such as `stilEvent` and `stilData`. Highlight
   links map these roles to colorscheme groups. Inspect the role before
   changing a color.

## Run the checkout

There is no build or generation step. Run this from the repository root
to load only the checkout and Vim's standard runtime in a clean session.

```sh
vim -Nu NONE -i NONE -n --cmd 'set runtimepath=.,$VIMRUNTIME' \
  --cmd 'filetype plugin on' --cmd 'syntax enable' example.stil
```

Run `:setlocal filetype? syntax? commentstring?`. Expect `stil`, `stil`
and `// %s`. If a value is missing, inspect `:scriptnames` and follow
the corresponding guide above. Close with `:qa!` to discard the example.

## Make a change

For a miscolored token, identify its role in the [coverage matrix](coverage.md).
Write a failing example and a nearby case where the same spelling has a
different role. Change the narrowest rule that explains both, then run
the [two editor tests](tests/syntax/test_stil.vim.md). For changes to
repeated matches, compare large inputs using the
[benchmark notes](codex-handoff.md#benchmark-reference).

## Maintain the documentation

| File | Responsibility |
|---|---|
| [Root README](../README.md) | Installation, user configuration and quick test commands |
| [docs/README.md](README.md) | Repository map, runtime flow and development entry point |
| [requirements.md](requirements.md) | Current product behavior and change policy |
| [coverage.md](coverage.md) | Rule evidence, edition differences, examples and gaps |
| [vim-stil-highlight.txt](vim-stil-highlight.txt) | User reference in Vim help format. Keep tags and group descriptions aligned with the code |
| [codex-handoff.md](codex-handoff.md) | Pending investigations, historical measurements and reproduction steps |

When adding a source file, add its mirrored guide and link it here.
The guides and reference are edited directly. Only Vim's optional help
index is generated, in the user's installation.
