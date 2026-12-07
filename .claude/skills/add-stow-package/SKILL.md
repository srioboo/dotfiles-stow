---
name: add-stow-package
description: Add a new stow package to this dotfiles repo (shared/, macos/, or linux/) by mirroring the target $HOME layout, moving the existing config in, and verifying with stow --simulate before applying. Use when the user asks to add, migrate, or start managing a new app's config (e.g. "add kitty config", "manage ~/.config/foo with stow", "put waybar under dotfiles").
---

# Add Stow Package

Automates the "Adding a New Config" workflow from this repo's `CLAUDE.md`,
with safety checks around moving real files out of `$HOME`.

## Step 1 — figure out placement

Ask (or infer from the request) which top-level directory the package
belongs in:

- **`shared/`** — applies on every OS. Default choice unless the config is
  genuinely OS-specific.
- **`macos/`** — only for Darwin-specific paths (e.g. anything under
  `~/Library/...`, or an app that only exists on macOS like `homebrew`).
- **`linux/`** — only for Linux-specific paths (e.g. Hyprland/Wayland
  configs).

Confirm the **mirror path**: the package's internal tree must exactly
match where the files belong under `$HOME`. E.g. for `kitty`, that's
`shared/kitty/.config/kitty/...` mirroring `~/.config/kitty/...`. Figure
out the real source location first:

```bash
ls -la ~/.config/<app>        # or wherever the app actually keeps its config
```

## Step 2 — check for existing work before touching anything

```bash
git -C "$DOTFILES" status
```

If the target package directory already exists in the repo, or if
`~/.config/<app>` has uncommitted-looking state (unexpected given it's
outside the repo, but check anyway if it's already a symlink into some
other dotfiles setup), stop and ask the user rather than overwriting.

## Step 3 — create the mirrored tree and move the config in

```bash
mkdir -p "$DOTFILES/shared/<pkg>/.config/<pkg>"
```

Moving the user's real, currently-in-use config out of `$HOME` is a
one-way-feeling operation (it disappears from `~/.config/<pkg>` until
`stow` relinks it) — **confirm with the user before running `mv`**,
especially if the directory contains anything that looks hand-edited and
uncommitted elsewhere. Prefer:

```bash
mv ~/.config/<pkg> "$DOTFILES/shared/<pkg>/.config/<pkg>"
```

over copy-then-delete, since that's what leaves a clean symlink target for
stow in step 4 — but only after the user has confirmed, since this is a
real move of their live config, not a repo-local change.

## Step 4 — simulate before applying

Always dry-run first, exactly as documented in `CLAUDE.md`:

```bash
stow --simulate -d "$DOTFILES/shared" -t "$HOME" <pkg>
```

Read the simulated output for conflicts (pre-existing files at the target
path that aren't symlinks back into this repo — these would block the real
stow and must be resolved, not silently overwritten).

## Step 5 — apply and verify

```bash
stow -d "$DOTFILES/shared" -t "$HOME" <pkg>
```

(swap `shared` for `macos`/`linux` per Step 1, matching how
`scripts/stow.sh` invokes it for that OS folder).

Verify the result is a real symlink pointing back into the repo, not a
copy:

```bash
readlink -f ~/.config/<pkg>
```

Confirm the app still works with its config (open it, or at minimum check
it parses its config without error) before considering this done — a
silently broken symlink target is worse than leaving the config unmanaged.

## Step 6 — commit (only if the user asks)

Per this repo's own convention in `CLAUDE.md`:

```bash
git -C "$DOTFILES" add shared/<pkg>/
git -C "$DOTFILES" commit -m "feat: add <pkg> config"
```

Do not commit unless the user explicitly asks for it in this step — adding
the package and committing it are separate decisions.

## Edge cases

- If `~/.config/<pkg>` doesn't exist yet (brand-new config, nothing to
  migrate), skip Step 3's `mv` and just create the file(s) directly inside
  `$DOTFILES/shared/<pkg>/.config/<pkg>/...`, then continue from Step 4.
- If the app needs a package on more than one OS (e.g. `zsh` appears under
  both `macos/` and `linux/`), create separate package directories per OS
  folder rather than forcing it into `shared/` with conditionals inside the
  config file itself — that's the existing pattern in this repo.
- For scripts that should land on `$PATH` instead of being a config file,
  this isn't the right skill — use `[[new-script]]` and place them under
  `shared/bin/.local/bin/` instead, which is already its own stow package.
