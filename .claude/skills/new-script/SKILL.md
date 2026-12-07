---
name: new-script
description: Scaffold a new shell script in this dotfiles repo following its exact conventions — either a scripts/<context>/ utility (docs::parse, ##? doc comments, $DOTFILES/scripts/core/_main.sh) or a shared/bin/.local/bin/ personal $PATH script (lib/_colors.sh etc). Use when the user asks to create, add, or scaffold a new script/utility/command in this repo.
---

# New Script

This repo has two distinct script conventions living side by side. Before
writing anything, determine which one applies — don't mix them.

## Step 1 — ask what's needed (if not already clear from context)

- **Name** of the script (lowercase, `snake_case` or hyphenless, matching
  existing siblings in the target directory — look at `ls` of that
  directory first).
- **One-line description** and, if non-trivial, a longer description for
  the `--help` output.
- **Which population**:
  - A development/maintenance utility invoked by context
    (`scripts/git/`, `scripts/docker/`, `scripts/utils/`, etc.) →
    **Template A**.
  - A personal command meant to be on `$PATH` after stowing
    (`shared/bin/.local/bin/`) → **Template B**.
  - If genuinely unsure, check `TODO.md` and existing dirs under
    `scripts/` for a context that already matches the intent before
    inventing a new one.
- **Dependencies** (external binaries it shells out to) — needed for
  `script::depends_on` (Template A) or an equivalent check (Template B).

## Template A — `scripts/<context>/<name>`

```bash
#!/usr/bin/env bash

set -euo pipefail

source "$DOTFILES/scripts/core/_main.sh"

##? <one-line description>
#?? 1.0.0
##?
##? Usage:
##?    <name> [<args>]
##?
##? <longer description, if needed>

docs::parse "$@"

script::depends_on <dep1> <dep2>   # omit this line if there are no external deps

# ============================================================================
# Script body
# ============================================================================
```

Notes specific to this repo's `docs::parse` implementation
(`scripts/core/documentation.sh`):
- `##?` lines become `--help` output verbatim (prefix stripped). `#??` is
  the single line printed for `--version`.
- `docs::parse "$@"` **must** come after the doc-comment block and before
  any real logic — it reads the file via `$0`/`BASH_SOURCE` to find those
  comments, so it has to be a top-level call in the script that owns the
  comments, not inside a sourced library.
- Default to `#!/usr/bin/env bash`. Only use `#!/usr/bin/env zsh` if the
  script genuinely needs zsh-only syntax, and if so, this file's `main`
  logic must use `${ZSH_ARGZERO:-$0}` instead of bare `$0` wherever it
  needs its own path — zsh resets `$0` to the function name inside
  functions, which previously broke `scripts/filesystem/short_pwd`'s
  `--help`.
- `script::depends_on` (from `scripts/core/script.sh`) dies with a clear
  message if a command is missing — use it for any non-core binary the
  script shells out to (see `scripts/utils/inventory`'s
  `script::depends_on fzf` for a real example).

After writing the file:
```bash
chmod +x "$DOTFILES/scripts/<context>/<name>"
"$DOTFILES/scripts/<context>/<name>" --help    # verify docs::parse output
```

## Template B — `shared/bin/.local/bin/<name>`

Only reach for the shared libraries in `shared/bin/.local/bin/lib/` if the
script actually needs them (colored output, validation, fs helpers) — a
trivial wrapper script (see `shared/bin/.local/bin/hunk` for the simplest
possible case) doesn't need any of this ceremony.

```bash
#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/lib"

source "${LIB_DIR}/_colors.sh" || exit 1
# source "${LIB_DIR}/_validation.sh" || exit 1
# source "${LIB_DIR}/_fs.sh" || exit 1

# ============================================================================
# Script body
# ============================================================================
```

After writing the file:
```bash
chmod +x "$DOTFILES/shared/bin/.local/bin/<name>"
```
This directory is already a stowed package (`shared/bin` → `~/.local/bin`
via `stow --no-folding`). A brand-new file needs the package restowed so
its individual symlink gets created:
```bash
stow -R -d "$DOTFILES/shared" -t "$HOME" bin
```
Then verify it's actually on `$PATH` and runnable: `which <name>` and
`<name> --help` (or whatever its usage flag is — Template B scripts don't
get `docs::parse` for free, so only promise `--help` if you implement it).

## Either template

- Follow `BASH_BEST_PRACTICES.md` for everything else (quoting, `[[ ]]`,
  `local` in functions, errors to stderr, no `set -e`-unsafe patterns).
- Match the variable-naming convention: `UPPER_CASE` at script level,
  `lower_case` for function locals, `namespace::lower_case` only inside
  sourced libraries.
- Don't add a new `scripts/core/` library file for a single caller — that
  pattern (one-off "framework" files with no real caller) is exactly what
  got cleaned up as dead code in prior audits (see `[[audit-scripts]]`).
- Run `/code-review` or the `[[audit-scripts]]` skill's per-file checks on
  the new file once it's placed, before considering it done.
