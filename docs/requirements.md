# Project requirements

The plugin helps developers read IEEE 1450 STIL files in Vim 9.2 and
gVim 9.2. It provides file detection, buffer-local comment settings and
syntax highlighting. It runs as Vim script without a build, an external
parser, a vendor tool or network access.

## Backward compatibility

**This repository does not maintain backward compatibility with previous
plugin releases.** Developers may change or remove options, syntax groups,
file paths and behaviors when the current design calls for it. Avoid
aliases and fallback paths whose only purpose is preserving an obsolete
interface. For a breaking change, update the affected tests and user
documentation together and explain what users should change.

IEEE 1450-1999 and IEEE 1450-2023 are both supported input languages.
Their support is an explicit product requirement, independent of the
plugin release policy.

## Expected behavior

| Area | Acceptance criteria |
|---|---|
| Detection | Recognize `.stil` and `.stil.pat` in any letter case on read or creation. Leave other `.pat` files alone. On reading `.spf`, require a leading STIL 1.0 or 2.0 declaration within the [bounded header check](ftdetect/stil.vim.md). Respect a filetype already assigned by the user or another detector. |
| Editor settings | Set STIL comment options locally and undo them on a filetype change. Leave indentation, word motions and unrelated buffers alone. |
| Edition | Default to 2023. Honor `g:stil_version = 1999` even when a file header suggests another edition. Reloading syntax must apply the selected vocabulary to the current buffer. |
| Highlighting | Distinguish declarations, references, labels, expressions, waveform events, vector payloads, comments, strings and annotations by context. Preserve case distinctions and user highlight overrides. |
| Extensions | Cover the documented Tessent, Synopsys, open-source, Design 2005 and STARC examples in the [rule matrix](coverage.md). Keep contextual keywords usable as identifiers elsewhere. Distinguish proposals and vendor forms from base IEEE rules. |
| Large files | Bound the work done during detection and syntax recovery. Respect `synmaxcol` and the current 1,024-line synchronization window. Avoid whole-file scans and external processes during editing. |

## Scope and verification

Highlighting cannot establish conformance, evaluate expressions, resolve
includes, or predict tester behavior. Document ambiguous forms and
unverified coverage. A reserved-word count alone cannot establish
complete syntax coverage.

- Reproduce a defect with a failing test. Check the intended role and
  a plausible collision, including both editions where relevant.
- Run the [Vim and gVim suites](tests/syntax/test_stil.vim.md). For
  performance-sensitive changes, measure representative vectors,
  waveforms and jumps against the same baseline and report tradeoffs.
- Record evidence for new language rules in [coverage.md](coverage.md).
  Use the local `1450-stil` references for the current audit and cite the
  relevant edition, clause and page or the guide's example page.
  The reference library is only needed for the audit.
