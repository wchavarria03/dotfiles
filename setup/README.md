# Machine Setup

Reference for the `setup/` scripts (macOS or the NixOS homeserver). Idempotent: safe to run multiple times. The step-by-step guide, including the manual parts, is the [main README](../README.md).

---

## macOS

Prerequisites (Xcode, an SSH key for GitHub) and the manual steps before and after the script are in the [main README](../README.md#prerequisites) (Phases 1-3 and 5-6).

### Usage

```bash
cd setup/
bash install.sh
```

### What it does

| Stage | Description |
|-------|-------------|
| 1 | Makes all scripts executable |
| 2 | Creates folders, installs Homebrew, packages, fonts, and asdf tool versions |
| 3 | Clones dotfiles, secrets, notes, and API collections repos; symlinks dotfiles via `stow` |
| 4 | Applies macOS system defaults (keyboard, dock, Finder, trackpad, etc.) |

### Scripts

| File | Purpose |
|------|---------|
| `install.sh` | Entry point |
| `helpers.sh` | Device type prompt, Homebrew install helpers |
| `create_folders.sh` | Creates standard directory structure |
| `install_and_update_homebrew.sh` | Installs or updates Homebrew |
| `install_brew_packages.sh` | Installs Homebrew formulae and casks |
| `install_brew_fonts.sh` | Installs fonts via Homebrew |
| `setup_asdf.sh` | Installs asdf plugins and tool versions |
| `setup_dotfiles.sh` | Clones the dotfiles repo |
| `setup_secrets.sh` | Clones the secrets repo |
| `setup_notes.sh` | Clones the notes repo |
| `setup_api_collections.sh` | Clones the API collections repo |
| `setup_stow.sh` | Symlinks dotfiles into `$HOME` via stow |
| `setup_mac_config.sh` | Applies macOS `defaults write` settings |
| `clean_up.sh` | Removes symlinks and cleans up |

---

## How the scripts work

The `setup/` directory follows a consistent pattern across all scripts. Each script exposes three functions and a public entry point:

```bash
general_*()   # always runs — shared across all devices
work_*()      # runs when DEVICE_TYPE=work
personal_*()  # runs when DEVICE_TYPE=personal

public_fn() {
    source helpers.sh && ensure_device_type
    run_for_device general_* work_* personal_*
}
```

`helpers.sh` provides `ensure_device_type` (prompts once if `DEVICE_TYPE` is unset) and `run_for_device` (the dispatcher). Scripts that need brew helpers (`brew_install_formulae`, `brew_install_casks`) also pull those from `helpers.sh`.

**Scripts that follow this pattern:**

| Script                     | Customizable via                          |
| -------------------------- | ----------------------------------------- |
| `install_brew_packages.sh` | `general/work/personal_packages()`        |
| `install_brew_fonts.sh`    | `general/work/personal_fonts()`           |
| `setup_mac_config.sh`      | `general/work/personal_mac_config()`      |
| `setup_asdf.sh`            | `general/work/personal_asdf()`            |
| `create_folders.sh`        | `general/work/personal_folders()`         |
| `setup_api_collections.sh` | `general/work/personal_api_collections()` |

To add a device-specific package, font, folder, or config — open the relevant script and edit the `work_*` or `personal_*` function. No other files need to change.

**Current device extras:**

- `work`: `claude-code`
- `personal`: `opencode`

---

## Homeserver (NixOS)

Pick **2) homeserver** at the OS prompt. Packages on the homeserver come from the nix config, so this path installs nothing: no Homebrew, asdf, fonts, or macOS defaults.

### Prerequisites

- `git`, `stow` and `ssh` provided by the nix config
- SSH key configured for GitHub

### What it does

| Stage | Description |
|-------|-------------|
| 1 | Makes all scripts executable |
| 2 | Creates the standard folders |
| 3 | Fast-forwards the checkout the script runs from, symlinks it via `stow`, links the Claude instructions into `~/.claude`; enables the repo's git hooks |

Not run on the homeserver: the secrets, notes and API collections clones (the homelab keeps its own notes vault), 1Password commit signing, and the direnv PAT setup. On the homeserver stow skips the paths in `HOMESERVER_STOW_IGNORES` (`setup_stow.sh`): machine-specific files (`.claude`, `.gitconfig`, `.config/gh`, `.config/git`) and Mac/GUI/1Password-only config (AeroSpace, WezTerm, Homebrew, herdr-app, carapace, asdf, rustup, the `op` shell function). Dry-run before the first real run (changes nothing): `bash -c 'source setup/helpers.sh; source setup/setup_stow.sh; homeserver_stow -n -v'`. Stow ignore patterns have no leading slash (`^\.claude$`, not `^/\.claude`).

### Checkout path

The scripts use the checkout they live in (`DOTFILES_DIR`, set in `helpers.sh`), not a fixed `~/personal/dotfiles`: `/home/walter/dotfiles` on the homelab, `~/personal/dotfiles` on the Mac. Export `DOTFILES_DIR` to override. Run `install.sh` from the main checkout, not from a feature worktree, or the symlinks will point into the worktree.

### Claude instructions (`~/.claude`)

On the homeserver stow skips `.claude/` (`^\.claude$` in the ignore list) and `link_claude_files` in `setup_stow.sh` links only what is tracked:

- `~/.claude/CLAUDE.md` -> `$DOTFILES_DIR/.claude/CLAUDE.md`
- each tracked `.claude/skills/*` and `.claude/hooks/*` entry (none today), after creating `~/.claude/skills` and `~/.claude/hooks` so they stay real directories (`skills/synced` is left alone)

It never touches `settings.json` (the homelab's has a machine-specific herdr hook) or `settings.local.json`, and it skips, with a message, any real file already at a link location. Re-running is safe. `setup_stow_clean_up` removes only the symlinks that point into this repo.

---

## GitHub auth (PAT via direnv)

Cloning during install uses SSH (the key listed under Prerequisites). Day-to-day, HTTPS remotes under `~/personal/` authenticate with a PAT from `$GITHUB_PAT`, served by `.config/git/git-credential-pat` (wired in through `includeIf` blocks in `~/.gitconfig.local`, macOS only). Repos under `~/work/` do the same with a separate PAT (`gitconfig.work`). SSH remotes (`git@github.com:...`) ignore all of this and use the SSH key. Other directories are unaffected.

### Prerequisites (macOS)

- 1Password desktop app with **Settings > Developer > Integrate with 1Password CLI** enabled.
- Your 1Password accounts added to the app (`op account list` shows them).
- `direnv`, `1password-cli` and `stow` are installed by `install_brew_packages.sh`, and the direnv hook (`eval "$(direnv hook zsh)"`) is already in the tracked `.zshrc`.

### On each machine

1. Run `stow . -t ~/` from the dotfiles repo (`install.sh` does this). `setup_stow.sh` also adds the `includeIf` blocks to `~/.gitconfig.local`, creates the two `.envrc` files if missing, and runs `direnv allow`. Nothing is overwritten.
2. The `.envrc` files (never commit them) name their own 1Password account and item; `git-credential-pat` reads the token when git asks, so no terminal start triggers a prompt:
   - `~/personal/.envrc`: `GITHUB_PAT_ACCOUNT=my.1password.com`, `GITHUB_PAT_REF="op://Private/GitHub PAT - Personal/token"`
3. Remote URLs must be plain `https://github.com/<owner>/<repo>.git` (HTTPS) or `git@github.com:<owner>/<repo>.git` (SSH), with no token embedded, and no `url.*.insteadOf` rules carrying tokens.
4. Verify: `git ls-remote origin HEAD` inside a repo under `~/personal/` and one under `~/work/`.

### Token notes

- Fine-grained PATs work over HTTPS only. They expire (1 year max), so note the expiry date in the 1Password item. They cannot access GitHub Packages or `ghcr.io`; that needs a classic token with `read:packages`.
- The work token needs the work org as resource owner, org approval/SSO authorization, and Contents access to each repo it must reach, including private Go modules. Its 1Password reference lives in the private secrets repo (`direnv/work.envrc`).
