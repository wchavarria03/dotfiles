#!/usr/bin/env bash

# Paths stow must NOT link on the headless NixOS homeserver. Stow regexes are matched
# against the path relative to the repo root with no leading slash (a leading `^/`
# silently matches nothing), anchored here with ^ and $.
#   Machine-specific on the homelab: .claude (see link_claude_files), .config/gh
#   (live login), .gitconfig, .config/git (1Password/macOS signing + PAT helpers).
#   Mac, GUI or 1Password only: window manager, terminal, Homebrew, asdf (packages
#   come from nix), rustup, herdr-app, carapace, `op` shell function.
# Anything not listed stays stowed (nvim, zsh, lazygit, starship, ... see the PR "unsure" list).
HOMESERVER_STOW_IGNORES=(
    '^\.claude$'
    '^\.config/gh$'
    '^\.gitconfig$'
    '^\.config/git$'
    '^\.config/aerospace$'
    '^\.config/wezterm$'
    '^\.config/homebrew$'
    '^\.config/herdr-app$'
    '^\.config/carapace$'
    '^\.asdf$'
    '^\.asdfrc$'
    '^\.tool-versions$'
    '^\.cargo$'
    '^\.zsh_autoload_functions$'
)

# Runs stow in $DOTFILES_DIR with the homeserver ignore list. Extra args (e.g. -D, -n -v) pass through.
homeserver_stow() {
    local ignore_args=() pattern
    for pattern in "${HOMESERVER_STOW_IGNORES[@]}"; do
        ignore_args+=("--ignore=$pattern")
    done
    (cd "$DOTFILES_DIR" && stow "$@" "${ignore_args[@]}" . -t ~/)
}

# The checkout path comes from DOTFILES_DIR (helpers.sh), not a hardcoded
# ~/personal/dotfiles, so this works from any location (e.g. /home/walter/dotfiles).
setup_stow() {
    if [ ! -d "$DOTFILES_DIR" ] || ! command -v stow > /dev/null; then
        echo "Dotfiles repo not found at $DOTFILES_DIR, or stow is not installed — skipping stow."
        return 1
    fi

    if [ "${OS_TYPE:-mac}" = "mac" ]; then
        (cd "$DOTFILES_DIR" && stow . -t ~/)
    else
        # ~/.claude is machine-specific on the homeserver (its own settings.json hook,
        # skills/synced, settings.local.json), so stow must not manage it there.
        homeserver_stow
        link_claude_files
    fi
    echo "${COLOR_GREEN}-- Dotfiles symlinked via stow.${COLOR_RESET}"

    # 1Password signing and direnv PAT helpers are macOS-only (no desktop app on the homeserver).
    if [ "${OS_TYPE:-mac}" = "mac" ]; then
        ensure_gitconfig_local_signing
        ensure_gitconfig_local_github_auth
        ensure_github_envrc
    fi
    ensure_git_hooks_path
}

# Path as written into ~/.gitconfig.local: `~/...` when the checkout is under $HOME
# (same string the Mac has always used, so no duplicate include is added).
dotfiles_dir_for_gitconfig() {
    case "$DOTFILES_DIR" in
        "$HOME"/*) printf '~%s' "${DOTFILES_DIR#"$HOME"}" ;;
        *) printf '%s' "$DOTFILES_DIR" ;;
    esac
}

# Homeserver only. Links just the tracked Claude instructions into ~/.claude:
#   CLAUDE.md, plus each tracked skills/* and hooks/* entry (none tracked today).
# Never touches settings.json or settings.local.json (machine-specific), and never
# replaces a real (non-symlink) file. Parent dirs are created first so they stay real
# directories (e.g. skills/synced is left alone). Safe to run multiple times.
link_claude_files() {
    local src="$DOTFILES_DIR/.claude" dst="$HOME/.claude" kind entry

    mkdir -p "$dst"
    link_claude_entry "$src/CLAUDE.md" "$dst/CLAUDE.md"

    for kind in skills hooks; do
        [ -d "$src/$kind" ] || continue
        mkdir -p "$dst/$kind"
        for entry in "$src/$kind"/*; do
            [ -e "$entry" ] || continue
            link_claude_entry "$entry" "$dst/$kind/$(basename "$entry")"
        done
    done
}

link_claude_entry() {
    local target="$1" link="$2"

    [ -e "$target" ] || return 0
    if [ -e "$link" ] && [ ! -L "$link" ]; then
        echo "-- Skipping $link: a real file exists there (move it aside to link)."
        return 0
    fi
    ln -sfn "$target" "$link"
    echo "${COLOR_GREEN}-- Linked $link.${COLOR_RESET}"
}

# Removes only symlinks that point into this repo's .claude/. Safe to run multiple times.
unlink_claude_files() {
    local link
    for link in "$HOME/.claude/CLAUDE.md" "$HOME"/.claude/skills/* "$HOME"/.claude/hooks/*; do
        [ -L "$link" ] || continue
        case "$(readlink "$link")" in
            "$DOTFILES_DIR/.claude/"*) rm "$link" ;;
        esac
    done
}

# Repo-local (not --global) so only this repo runs the gitleaks pre-commit hook.
ensure_git_hooks_path() {
    git -C "$DOTFILES_DIR" config core.hooksPath .githooks
    echo "${COLOR_GREEN}-- Git hooks enabled (.githooks).${COLOR_RESET}"
}

# The tracked .gitconfig is OS-portable (no Mac-only paths), so commit
# signing (1Password SSH-sign) lives in a tracked-but-included file instead.
# ~/.gitconfig.local itself stays real and untracked (machine-local config,
# never tokens), so this only ensures it has an [include] pointing at the
# tracked signing config — safe to run multiple times.
ensure_gitconfig_local_signing() {
    local signing_include
    signing_include="$(dotfiles_dir_for_gitconfig)/.config/git/gitconfig.mac.signing"
    local local_config="$HOME/.gitconfig.local"

    touch "$local_config"

    if ! grep -qF "$signing_include" "$local_config"; then
        printf '[include]\n    path = %s\n' "$signing_include" >> "$local_config"
        echo "${COLOR_GREEN}-- Added commit-signing include to ~/.gitconfig.local.${COLOR_RESET}"
    fi
}

# Per-directory GitHub PAT helpers are macOS-only (they need direnv + 1Password),
# so the includeIf blocks live in ~/.gitconfig.local, not the portable .gitconfig.
# Safe to run multiple times.
ensure_gitconfig_local_github_auth() {
    local local_config="$HOME/.gitconfig.local"
    local dir name dotfiles_path

    touch "$local_config"
    dotfiles_path="$(dotfiles_dir_for_gitconfig)"

    for dir in personal work; do
        name="gitdir:~/$dir/"
        if ! grep -qF "[includeIf \"$name\"]" "$local_config"; then
            printf '[includeIf "%s"]\n    path = %s/.config/git/gitconfig.%s\n' "$name" "$dotfiles_path" "$dir" >> "$local_config"
            echo "${COLOR_GREEN}-- Added $dir GitHub credential include to ~/.gitconfig.local.${COLOR_RESET}"
        fi
    done
}

# .envrc files hold only 1Password references (no secrets), so they are safe to
# create. Existing files are never overwritten. Requires `op` signed in to both accounts.
ensure_github_envrc() {
    write_envrc "$HOME/personal/.envrc" "my.1password.com" "op://Private/GitHub PAT - Personal/token" "Personal"

    if command -v direnv > /dev/null; then
        direnv allow "$HOME/personal" "$HOME/work" 2> /dev/null || true
    fi
}

write_envrc() {
    local file="$1" account="$2" ref="$3" label="$4"

    [ -e "$file" ] && return 0
    [ -d "$(dirname "$file")" ] || return 0

    printf '# %s GitHub PAT reference for git-credential-pat (read from 1Password on use, not at shell start). Never commit.\nexport GITHUB_PAT_ACCOUNT=%s\nexport GITHUB_PAT_REF="%s"\n' "$label" "$account" "$ref" > "$file"
    echo "${COLOR_GREEN}-- Created $file.${COLOR_RESET}"
}

setup_stow_clean_up() {
    if [ "${OS_TYPE:-mac}" = "mac" ]; then
        (cd "$DOTFILES_DIR" && stow -D . -t ~/)
    else
        homeserver_stow -D
        unlink_claude_files
    fi
    echo "${COLOR_GREEN}-- Dotfiles symlinks removed.${COLOR_RESET}"
}
