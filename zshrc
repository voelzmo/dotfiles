# Initialize homebrew: sets HOMEBREW_PREFIX, PATH, MANPATH and adds the homebrew zsh completions to FPATH.
# This needs to be above compinit below.
# $HOMEBREW_PREFIX is used instead of calling 'brew --prefix' repeatedly, as each call spawns a ruby process.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# --- shell options (formerly provided by oh-my-zsh) ---

# history
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_verify share_history
# show timestamps in yyyy-mm-dd format
alias history='fc -li 1'

# directories
setopt auto_cd auto_pushd pushd_ignore_dups pushdminus
alias -g ...='../..'
alias -g ....='../../..'
alias -- -='cd -'
alias md='mkdir -p'

# vi key bindings: start in insert mode, <Esc> switches to command mode (starship shows the mode in the prompt).
# This needs to stay above the other bindkey lines, as plain 'bindkey' binds into the active keymap.
bindkey -v
# only wait 10ms after <Esc> instead of the default 400ms
KEYTIMEOUT=1

# up/down arrows search history by the prefix typed so far, ctrl+arrows move by word
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for keymap in viins vicmd; do
  bindkey -M $keymap '^[[A' up-line-or-beginning-search
  bindkey -M $keymap '^[[B' down-line-or-beginning-search
  bindkey -M $keymap '^[[1;5C' forward-word
  bindkey -M $keymap '^[[1;5D' backward-word
  # forward delete (fn+backspace) sends <Esc>[3~, which would otherwise be read as <Esc> and leave insert mode
  bindkey -M $keymap '^[[3~' delete-char
done
# backspace: the vi variant refuses to delete before the point where insert mode was entered
# option+backspace (<Esc><DEL>) deletes a word, instead of being split into <Esc> and backspace
bindkey -M viins '^?' backward-delete-char
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^[^?' backward-kill-word

# 'v' in command mode edits the current command line in $EDITOR
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd 'v' edit-command-line

alias ls='ls --color=auto'

# --- completion ---

# completion menu, case- and hyphen-insensitive matching
setopt auto_menu complete_in_word always_to_end
unsetopt menu_complete flowcontrol
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]-_}={[:upper:][:lower:]_-}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "$HOME/.cache/zsh"

# the omz kubectl plugin (see zsh_plugins.txt) writes its completion file into $ZSH_CACHE_DIR/completions
export ZSH_CACHE_DIR="$HOME/.cache/zsh"
mkdir -p "$ZSH_CACHE_DIR/completions"
fpath=("$ZSH_CACHE_DIR/completions" $fpath)

# compinit needs to run before antidote loads the plugins, as some of them call 'compdef'
autoload -Uz compinit
compinit

# User configuration

#export PATH="/usr/local/kubebuilder/bin:$PATH"

# k9s' default skin has a hardcoded dark background. The skin file is linked into k9s' skins dir by install.conf.yaml.
export K9S_SKIN="modus-operandi-tinted"

# fzf: fuzzy finder with ctrl+r (history), ctrl+t (files), alt+c (cd) and ** tab completion.
# This needs to be after compinit and the vi bindings above, as it binds into both vi keymaps and replaces ctrl+r.
# '--color=light' is the base scheme for light terminal themes, the rest overrides it with the Modus Operandi
# Tinted palette: the selected line uses Modus' completion background, matches are bold blue. Every text color is
# >= 5:1 against the background it is drawn on. fg/bg -1 keep the terminal's own colors.
# '--style=full' draws separate rounded borders around input, list and preview, so no outer '--border' is needed.
export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --style=full \
--color=light,fg:-1,bg:-1,fg+:#000000,bg+:#f0c1cf,hl:#0031a9:bold,hl+:#0031a9:bold \
--color=info:#595959,prompt:#721045,pointer:#a60000,marker:#006300,spinner:#3546c2,header:#00598b \
--color=border:#9f9690,gutter:-1"

# fd is a faster 'find' that respects .gitignore. Use it for ctrl+t, alt+c and ** completion.
# FZF_CTRL_T_COMMAND/FZF_ALT_C_COMMAND are only set if fd exists, an empty value would disable the key binding.
if (( $+commands[fd] )); then
  export FZF_CTRL_T_COMMAND="fd --type f --type d --hidden --follow --exclude .git"
  export FZF_ALT_C_COMMAND="fd --type d --hidden --follow --exclude .git"
  _fzf_compgen_path() { fd --hidden --follow --exclude .git . "$1" }
  _fzf_compgen_dir() { fd --type d --hidden --follow --exclude .git . "$1" }
fi

# bat is a 'cat' with syntax highlighting, used for the file preview of ctrl+t.
# The theme file is linked into ~/.config/bat/themes by install.conf.yaml, which also runs 'bat cache --build'.
if (( $+commands[bat] )); then
  export BAT_THEME="modus_operandi_tinted"
  export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :200 {}'"
fi
# alt+c previews the directory content
export FZF_ALT_C_OPTS="--preview 'ls -1A --color=always {}'"

(( $+commands[fzf] )) && source <(fzf --zsh)
export PATH="/usr/local/sbin:$PATH"

# export MANPATH="/usr/local/man:$MANPATH"
export PATH="$PATH:$HOME/go/bin"

# Use GNU binaries instead of macos builtins (e.g. sed, base64)
export PATH=$HOMEBREW_PREFIX/opt/coreutils/libexec/gnubin:$PATH
export PATH=$HOMEBREW_PREFIX/opt/grep/libexec/gnubin:$PATH
export PATH=$HOMEBREW_PREFIX/opt/gnu-sed/libexec/gnubin:$PATH
export PATH=$HOMEBREW_PREFIX/opt/gnu-tar/libexec/gnubin:$PATH

# OpenVPN needed for gardener
export PATH=$HOMEBREW_PREFIX/opt/openvpn/sbin:$PATH

# GOPATH is needed for 'make generate' in gardener
export GOPATH=$HOME/go

# Make kubectl use the gke-cloud-auth-plugin instead of default provider-specific code according to https://cloud.google.com/blog/products/containers-kubernetes/kubectl-auth-changes-in-gke
export USE_GKE_GCLOUD_AUTH_PLUGIN=True

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# git, 'kubectl edit' and 'v' in vi command mode (see above) open this
export EDITOR=nvim

# opencode replaces ~/.config/opencode/cli.json when it saves its settings, so a link into the repo doesn't last.
# Instead, opencode merges this over that file: the settings from the repo win over changes made in opencode.
[[ -f ~/workspace/dotfiles/opencode/cli.json ]] &&
  export OPENCODE_CLI_CONFIG_CONTENT="$(<~/workspace/dotfiles/opencode/cli.json)"

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

source ~/.aliases
# work-internal aliases, linked by the private dotfiles if they are installed
[[ -f ~/.aliases.private ]] && source ~/.aliases.private

# enable direnv, which auto-loads .envrc files
eval "$(direnv hook zsh)"

# mise manages tool versions (e.g. ruby, see ~/.config/mise/config.toml)
eval "$(mise activate zsh)"

# source antidote
source $HOMEBREW_PREFIX/opt/antidote/share/antidote/antidote.zsh

# zsh-autosuggestions defaults to fg=8, which is 6.56:1 in Modus Operandi Tinted and looks like typed text.
# #8a8a8a is 3.23:1 on its #fbf7f0 background: readable, but clearly a suggestion.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#8a8a8a"

# initialize plugins statically with ${ZDOTDIR:-~}/.zsh_plugins.txt
antidote load

# kubectl krew as a plugin manager
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# gcloud installation via homebrew
source "$HOMEBREW_PREFIX/share/google-cloud-sdk/path.zsh.inc"
source "$HOMEBREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc"
# check which python version the gcloud formula currently needs and adapt if necessary https://github.com/Homebrew/homebrew-cask/blob/1c59ea3b3b951c58f495dd07a99d4280ea709a12/Casks/g/google-cloud-sdk.rb#L19C2-L19C36
export CLOUDSDK_PYTHON="$HOMEBREW_PREFIX/Frameworks/Python.framework/Versions/Current/bin/python3"

# gardenctl shortcuts (g, gtv, gk, gp, ...), completion and GCTL_SESSION_ID, which gardenctl-v2 depends on.
# Must come after compinit.
(( $+commands[gardenctl] )) && source <(gardenctl rc zsh)

export PATH="$HOMEBREW_PREFIX/opt/openssl@1.1/bin:$PATH"

# put homebrew python and pip on the path
export PATH="$HOMEBREW_PREFIX/opt/python/libexec/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# Turn homebrew analytics off
export HOMEBREW_NO_ANALYTICS=1

# starship prompt, configured in ~/.config/starship.toml. Keep this last.
(( $+commands[starship] )) && eval "$(starship init zsh)"
