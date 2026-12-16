#!/bin/zsh -f
# Centered replacements for command-prompt / confirm-before.
# Run inside `display-popup -E`; commands go through tmux's own parser.
#
#   popup.sh prompt  "label" "template with %%"   # %% = typed text
#   popup.sh confirm "question" "tmux command"
#   popup.sh command                               # free-form tmux command

autoload -U colors && colors
local blue=$'%F{#7aa2f7}' red=$'%F{#f7768e}' dim=$'%F{#565f89}' rst=$'%f'

run() {
  local out
  out=$(print -r -- "$1" | tmux source-file - 2>&1)
  [[ -n $out ]] && print -r -- $out | less -R
}

quote() {   # wrap in single quotes for tmux's parser
  local sq="'" esc="'\\''"
  print -r -- "'${1//$sq/$esc}'"
}

# labels may use tmux formats (#S, #W, ...)
[[ -n $2 ]] && 2=$(tmux display-message -p -- "$2")

case $1 in
  prompt)
    print -P "  ${blue}$2${rst}"
    local input
    vared -p "  ${blue}❯${rst} " input || exit 0
    [[ -z ${input// } ]] && exit 0
    run "${3//\%\%/$(quote $input)}"
    ;;

  confirm)
    print -nP "  ${red}$2${rst}  ${dim}[y/N]${rst}"
    read -sk1 key
    [[ $key == [yY] ]] && run "$3"
    ;;

  command)
    HISTFILE=~/.cache/tmux-prompt-history HISTSIZE=500 SAVEHIST=500
    mkdir -p ${HISTFILE:h}; fc -R $HISTFILE 2>/dev/null
    local cmd
    vared -h -p "  ${blue}:${rst} " cmd || exit 0
    [[ -z ${cmd// } ]] && exit 0
    print -s -- $cmd; fc -W $HISTFILE
    run "$cmd"
    ;;
esac
