# Buffer settings

[Source](../../ftplugin/stil.vim) · [Developer guide](../README.md) · [Tests](../tests/syntax/test_stil.vim.md)

Edit this file when STIL buffers need different editor options. Vim loads
it after filetype selection when `filetype plugin on` is active.
`b:did_ftplugin` guards against running the setup twice in one buffer.

| Setting | Effect |
|---|---|
| `comments` | Recognizes `/*`, `*`, `*/` and `//` as comment leaders for editing commands. |
| `commentstring` | Supplies `// %s` as the template for inserting a comment. |
| `b:undo_ftplugin` | Lets the filetype loader restore both options from their global values when the filetype changes. |

Change the editing options here. Change the appearance of comments in
[syntax/stil.vim](../syntax/stil.vim.md). Keep indentation and word
motions under user control.

## Add or change an option

1. In [the suite](../../tests/syntax/test_stil.vim), set a distinctive
   initial value and check the result after opening `example.STIL`.
2. Use `setlocal` in the plugin. Add the corresponding reset to
   `b:undo_ftplugin`. For the current string options, the trailing
   `<` in `setlocal comments< commentstring<` copies the global values.
3. After switching to `filetype=unknown`, assert the cleanup result.
   Also check an unrelated buffer if the change could affect other files.

In a scratch STIL buffer, inspect `:verbose setlocal comments? commentstring?`
and `:echo b:undo_ftplugin`. A missing variable is a reason to check
`:filetype` and `:scriptnames` before debugging the option values.
