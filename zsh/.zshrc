# improve performance
autoload -U zmv
setopt extended_glob
setopt ignore_eof  # ctrl-d on an empty prompt no longer closes the shell; use `exit`
typeset -U path  # no duplicate entries in nested shells
export PATH=$HOME/.local/bin:/opt/homebrew/bin:$PATH

# set autocompletion
if type brew &>/dev/null; then
    if [[ -d "/opt/homebrew/share/zsh/site-functions" ]]; then
        FPATH="/opt/homebrew/share/zsh/site-functions:${FPATH}"
    elif [[ -d "/usr/local/share/zsh/site-functions" ]]; then
        FPATH="/usr/local/share/zsh/site-functions:${FPATH}"
    else
        FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
    fi
fi

if [[ -z "$TMUX" && -n "$KITTY_WINDOW_ID" && -z "$TMUX_HANDLED" ]]; then
    export TMUX_HANDLED=1
    if command -v tmux >/dev/null 2>&1; then
        # only main (or nothing) running -> main; other sessions too -> open
        # main with the session chooser on top (Esc stays on main)
        local -a _sess=(${(f)"$(tmux list-sessions -F '#S' 2>/dev/null)"})
        if (( ${#_sess:#main} )); then
            tmux new-session -A -s main \; sessions
        else
            tmux new-session -A -s main
        fi
        unset _sess
        exit
    fi
fi

autoload -Uz compinit
if [[ -n ${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
    compinit
else
    compinit -C
fi

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# enable vi mode but in insert
function zvm_config() {
    ZVM_LINE_INIT_MODE=$ZVM_MODE_INSERT  # always start in insert mode
}

# disable execute prompt (after zsh-vi-mode has set up its keymaps)
function zvm_after_init() {
    bindkey -M viins -r '^[x'
    bindkey -M vicmd -r ':'

    # fzf ctrl-r history search (loaded here, or zsh-vi-mode would wipe the binding)
    command -v fzf >/dev/null && source <(fzf --zsh)
}

export FZF_CTRL_R_OPTS="--border-label=' history ' --preview 'print -r -- {2..}' --preview-window='down,3,wrap,border-top'"

source /opt/homebrew/opt/zsh-vi-mode/share/zsh-vi-mode/zsh-vi-mode.plugin.zsh

# history settings
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space

# show ` <branch> ` in git repos, with `*` if the work tree is dirty
# (porcelain output doesn't depend on git's language or wording)
function parse_git_branch() {
    local ref
    ref=$(git symbolic-ref --short -q HEAD 2> /dev/null || git rev-parse --short HEAD 2> /dev/null) || return
    [[ -n $(git status --porcelain 2> /dev/null) ]] && ref+="*"
    echo "<$ref> "
}


setopt PROMPT_SUBST
PROMPT='%B%F{green} %~%f %F{cyan}$(parse_git_branch)%f%F{red}>%f%b '

# don't collapse space after autocomplete
ZLE_SPACE_SUFFIX_CHARS=$'&|'

# load external config files
source $DOTFILES/zsh/aliases.sh
source $DOTFILES/zsh/shell-functions.sh
source $DOTFILES/zsh/claude.sh
source $DOTFILES/hledger/hledger-shell.sh
