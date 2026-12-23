#Check the architecture and set the Homebrew path accordingly
if [[ "$(uname -m)" == "arm64" ]]; then
    # Apple Silicon
    eval "$(/opt/homebrew/bin/brew shellenv)"
else
    # Intel
    eval "$(/usr/local/bin/brew shellenv)"
fi
# shellenv exports HOMEBREW_PREFIX: no need to fork `brew --prefix` again

### PATH: the single place PATH is set (typeset -U drops duplicates) ###
# Order is highest priority first. cargo/carapace only prepend themselves when
# missing, so their order drifts in nested shells; pinning them here fixes it.
export GOBIN="$HOME/go/bin"
typeset -U path
path=(
    "$HOME/.cargo/bin"
    "$XDG_CONFIG_HOME/carapace/bin"
    /opt/homebrew/opt/mysql-client/bin
    "$XDG_DATA_HOME/nvim/mason/bin"
    /opt/homebrew/opt/rustup/bin
    "${ASDF_DATA_DIR:-$HOME/.asdf}/shims"
    "$HOME/bin"
    $path
    "$ANDROID_HOME/platform-tools"
    "$GOBIN"
    "$HOME/.local/bin"
)

# brew's site-functions are already on fpath (brew shellenv); keep it explicit for safety
fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)

# You may need to manually set your language environment
export LANG=en_US.UTF-8

# Set personal aliases, overriding those provided
source $DOTFILES/.config/zsh/aliases.zsh

eval "$(starship init zsh)"
eval "$(zoxide init --cmd cd zsh)"

source <(fzf --zsh)

# Use zsh history on arrow up/down
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward

# jump word to work on zsh input
bindkey '˙' backward-word # ⌥ + h  [skip word backward]
bindkey '¬' forward-word  # ⌥ + j [skip word forward]

### ASDF completions ###
fpath=(${ASDF_DATA_DIR:-$HOME/.asdf}/completions $fpath)

### Completions: compinit runs once, after every fpath change ###
# -C skips the security scan and trusts the cached dump; the dump is rebuilt (full compinit)
# when it is missing or older than a day.
autoload -Uz compinit
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
if [[ -n ${_zcompdump}(#qN.mh+24) ]]; then
    compinit -d "$_zcompdump"
else
    compinit -C -d "$_zcompdump"
fi
unset _zcompdump

### Carapace ###
export CARAPACE_BRIDGES='zsh,fish,bash,inshellisense' # optional
zstyle ':completion:*' format $'\e[2;37mCompleting %d\e[m'
source <(carapace _carapace)
compdef v=nvim # bridge 'v' alias to nvim completions so carapace doesn't error

### rust language ###
. "$HOME/.cargo/env"

### DirEnv ###
eval "$(direnv hook zsh)"

# Plugins last: zsh-syntax-highlighting must be sourced after every widget/bindkey is set.
source "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# device-local overrides, not tracked (see ~/.gitconfig.local for git)
[ -f "$HOME/.zshrc.local" ] && . "$HOME/.zshrc.local"
