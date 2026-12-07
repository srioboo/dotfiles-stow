---
name: audit-scripts
description: Audit shell scripts in this dotfiles repo (scripts/<context>/, scripts/core/ libraries, shared/bin/.local/bin/) for convention compliance with BASH_BEST_PRACTICES.md and docs::parse usage, dead code with no callers, and ShellCheck findings. Use when the user asks to audit, review, clean up, or do maintenance on the repo's scripts, or wants a health check of scripts/ or shared/bin/.
---

# Audit Scripts

Reproduces, as a repeatable procedure, the manual audit sessions already
recorded in `TODO.md` (see the 2026-12-06 session: dead `dot.sh`/`dotly.sh`,
broken `script::depends_on`, broken `short_pwd` shebang, orphaned
`recipes/_registry.sh`, missing license attribution in `table.sh`). Use this
skill to repeat that same class of check instead of re-deriving it from
scratch each time.

## Scope

Three script populations, each with different conventions — do not apply
one template's checks to the other:

1. **`scripts/<context>/*`** (executables) — must `source
   "$DOTFILES/scripts/core/_main.sh"`, use `docs::parse "$@"` for
   `--help`/`--version`, and follow the `##?` doc-comment format (see
   `scripts/core/documentation.sh`).
2. **`scripts/core/*.sh`** (sourced libraries) — no `docs::parse`, no
   shebang execution expected, but still namespaced (`namespace::func`) and
   still must not be dead code (every file must be sourced from
   `_main.sh` or have a real caller).
3. **`shared/bin/.local/bin/*`** (personal `$PATH` scripts, stowed to
   `~/.local/bin/`) — standalone, may source `lib/_colors.sh`,
   `lib/_validation.sh`, `lib/_fs.sh`, `lib/_utils.sh` from the sibling
   `lib/` directory, per `shared/bin/.local/bin/lib/README.md`.

## Checks to run, per file

### 1. Shebang matches actual syntax

`#!/usr/bin/env bash` files must not contain zsh-only syntax
(`${(j:x:)...}`, `${(M)...}`, `${(s:x:)...}`, `${(D)...}`, etc.) — this is
exactly the bug that broke `scripts/filesystem/short_pwd`. Conversely, a
`#!/usr/bin/env zsh` script that uses `docs::parse` must reference
`${ZSH_ARGZERO:-$0}` rather than bare `$0` inside functions (zsh resets `$0`
to the function name there; bash doesn't). Grep for zsh-only parameter
expansion patterns in files shebanged `bash`, and vice versa.

### 2. Strict mode

Executables (population 1 and 3) should have `set -euo pipefail` right
after the shebang/header comment, per `BASH_BEST_PRACTICES.md`. Sourced
libraries (population 2) should NOT set it themselves (it would leak into
every caller) — flag `set -e`/`set -euo pipefail` found inside
`scripts/core/*.sh` as a bug, not a missing-convention gap.

### 3. `--help` / `docs::parse` safety

For every `scripts/<context>/` executable, confirm it either calls
`docs::parse "$@"` or implements its own safe `-h|--help` handling. This
matters beyond style: `scripts/utils/inventory` auto-executes `<script>
--help` for every entry just to render its fzf preview, with no
confirmation. A script that doesn't special-case `--help` and instead runs
its real logic would fire destructively the moment someone arrows past it
in `inventory`. Flag any executable where `--help`/`-h` is not provably a
no-op.

### 4. Dead code / orphaned files

For every file and every public (non-`_private`) function in it, `grep -rn`
the whole repo (excluding the file's own definition) for callers. Flag:
- Files with zero callers anywhere (the `dot.sh`/`dotly.sh`/
  `recipes/_registry.sh` pattern — vestiges of the old "dotly" framework or
  of a refactor that removed the last caller).
- Functions defined but never invoked outside their own file.
Entry-point scripts invoked directly by the user (e.g. `package/add`,
`package/export`) are exempt from the "no caller" check even with zero
internal callers — they're meant to be run directly, not sourced.

### 5. Third-party / vendored code attribution

Grep for comments referencing external repos or `curl`/`wget`-fetched
snippets. If a file contains code adapted from elsewhere (like
`scripts/core/table.sh` from `gdbtek/linux-cookbooks`), confirm the header
names the source, the license, and that the referenced URL/branch still
resolves (a `master` branch that redirected to `main` was the actual bug
found last time — check with `gh api` or a HEAD request, don't assume the
comment is still accurate).

### 6. ShellCheck

Run ShellCheck over every bash-shebanged script. It works without a file
extension because it detects the interpreter from the shebang line:

```bash
platform::command_exists shellcheck || {
  echo "shellcheck not installed — brew install shellcheck (macOS) / apt-get install shellcheck (Linux)" >&2
  exit 1
}

find "$DOTFILES/scripts" -maxdepth 2 -mindepth 2 -type f -perm -u+x \
  ! -path "$DOTFILES/scripts/core/*" -print0 |
  xargs -0 -I{} shellcheck -x "{}"

shellcheck -x "$DOTFILES"/scripts/core/*.sh
shellcheck -x "$DOTFILES"/shared/bin/.local/bin/*
shellcheck -x "$DOTFILES"/shared/bin/.local/bin/lib/*.sh
```

**Known limitation**: ShellCheck only understands `sh`/`bash`/`dash`/`ksh`
syntax — it does not parse zsh. Any `#!/usr/bin/env zsh` script (currently
just `scripts/filesystem/short_pwd`) will produce false positives or be
silently mis-parsed; skip it from the ShellCheck pass and note that it was
skipped rather than reporting its warnings.

Don't blanket-disable noisy ShellCheck rules repo-wide. If a specific
warning is a deliberate false positive, silence it inline
(`# shellcheck disable=SCxxxx -- reason`) at the exact line, so the
reasoning travels with the code.

## Output

Report findings grouped by the six checks above, each with file path, line
number where relevant, and a one-line fix suggestion — same shape as the
numbered entries already in `TODO.md`. Do not edit `TODO.md` or any script
automatically; this is a read-only audit. Ask the user whether to:
- append the findings to `TODO.md` in the existing style (Spanish,
  numbered, with "Dónde"/"Resuelto" sections once fixed), or
- apply the straightforward fixes directly (shebang corrections, adding
  `set -euo pipefail`, adding the ShellCheck disable comments) and leave
  only the judgment calls (delete-or-keep dead code, attribution rewording)
  for the user to decide.
