#!/bin/zsh
# functions
# update everything: Homebrew packages, uv tools and python, sqlriver, nvim plugins
function upd() {
    brew update && brew upgrade || return
    uv tool upgrade --all
    uv python upgrade
    make -s -C "$DOTFILES" sqlriver
    nvim --headless "+Lazy! sync" +qa
}

# open p7m
function decrypt() {
    openssl cms -decrypt -in "$1" -inform DER -verify -noverify -out "${1%.p7m*}"
}

# create dir and move into it
function mkcd () {
    \mkdir -p "$1"
    cd "$1"
}

# create temp dir
function tempe () {
    cd "$(mktemp -d -p /tmp)"
    chmod -R 0700 .
    if [[ $# -eq 1 ]]; then
        \mkdir -p "$1"
        cd "$1"
        chmod -R 0700 .
    fi
}

# open git
function run_git() {
    if [[ $# -gt 0 ]] then
        git "$@"
    else
        nvim +"Neogit"
    fi
}
compdef run_git=git # complete like git

# define flags for eza
ll() {
    eza --long --header --all --git --icons \
        --sort=modified --reverse \
        --group-directories-first --time-style=long-iso "$@"
}

# move to directory and call ll
cd_and_ll() { cd "${1:-$HOME}" && ll; }

# draft a prompt in a markdown scratch buffer, copied to clipboard on exit
draft() {
    local dir="$ICLOUD/.prompts"
    mkdir -p "$dir"
    local f="$dir/prompt-$(date +%Y%m%d-%H%M%S).md"
    nvim +startinsert "$f"
    [[ -s "$f" ]] && pbcopy < "$f" && echo "prompt copied to clipboard ($f)"
}

# help function
help() {
    "$@" --help 2>&1 | bathelp
}
