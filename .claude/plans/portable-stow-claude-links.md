# Plan: portable stow + Claude links (homeserver)

Context: Windows support is already gone and `homeserver` (NixOS) is already an OS option. Remaining gap: `setup/` hardcodes `~/personal/dotfiles`, so it cannot run from the homelab checkout (`/home/walter/dotfiles`), and `~/.claude` is not linked by the scripts.

- [x] `helpers.sh`: define `DOTFILES_DIR` from the script location (env override allowed)
- [x] `setup_stow.sh`: use `DOTFILES_DIR` for stow, git hooksPath and the gitconfig includes (same `~/...` string on the Mac, so no duplicate includes)
- [x] `setup_stow.sh` homeserver path: `stow --ignore='^/\.claude'`, then `link_claude_files` (idempotent `ln -sfn`)
- [x] `link_claude_files`: only `CLAUDE.md` plus tracked `skills/*` and `hooks/*`; create `~/.claude`, `~/.claude/skills`, `~/.claude/hooks` first; never touch `settings.json` or `settings.local.json`; never replace a real (non-symlink) file
- [x] `setup_dotfiles.sh` / `setup_asdf.sh`: use `DOTFILES_DIR` (pull the checkout in use instead of cloning a second copy)
- [x] `setup/README.md` and `README.md`: document the new behaviour; Mac commands unchanged
- [x] Verify: `bash -n` (shellcheck and stow are not installed here, so neither was run), sandboxed run of `link_claude_files` against a temp `HOME`
- [ ] Do NOT run the linking step on the homelab until the PR is merged and Walter confirms

No secrets, no 1Password assumption on `homeserver`. Mac behaviour unchanged.
