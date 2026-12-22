#!/bin/zsh -f
# Centered popups replacing command-prompt / confirm-before / choose-tree.
# Bind through run-shell so formats expand in the pressing client's context:
#
#   popup.sh open <kind> '#{client_tty}' '#{pane_id}' [args]
#     prompt  "label" "template with %%" ["initial text"]   # %% = typed text
#     confirm "question" "tmux command"
#     command                              # free-form tmux command
#     sessions                             # session chooser with preview
#     prices                               # market prices, any key closes
#
# `open` starts the popup on that client; the popup re-runs this script with
# POPUP_CLIENT / POPUP_PANE set, and commands run against that pane.

if [[ $1 == open ]]; then
  local kind=$2 client=$3 pane=$4; shift 4
  # labels arrive as formats (#S, #P:#W): expand them here, against the
  # pane, so names with quotes never go through shell quoting
  [[ $kind == (prompt|confirm) ]] && 1=$(tmux display-message -p -t $pane -- "$1")
  [[ $kind == prompt && -n $3 ]] && 3=$(tmux display-message -p -t $pane -- "$3")
  local -a size=(-w 50 -h 4)
  local title=tmux
  case $kind in
    confirm)  size=(-w 50 -h 3) ;;
    command)  size=(-w 60 -h 3) ;;
    sessions) size=(-w 80% -h 75%) ;;
    prices)   size=(-w 50 -h 9); title=prices ;;
  esac
  tmux display-popup -c $client -t $pane -E $size \
    -T "#[fg=#7aa2f7,bold] $title " -e POPUP_CLIENT=$client -e POPUP_PANE=$pane \
    ${0:A} $kind "$@"
  # the popup's status is never worth an error: e.g. after "Disconnect? y"
  # the detach hangs the popup up (129), which run-shell would report
  exit 0
fi

autoload -U colors && colors
local blue=$'%F{#7aa2f7}' red=$'%F{#f7768e}' dim=$'%F{#565f89}' rst=$'%f'

# line editing in the prompts: ^U clears before the cursor, ^W drops a word
zmodload zsh/zle
for m in viins emacs; do
  bindkey -M $m '^U' backward-kill-line
  bindkey -M $m '^W' backward-kill-word
done

run() {
  local out
  out=$(print -r -- "$1" | tmux source-file -t $POPUP_PANE - 2>&1)
  [[ -z $out ]] && return
  # output/errors: this popup is too small, so open a sized one once it closes
  local f=$(mktemp -t tmux-popup) tty=$POPUP_CLIENT
  print -r -- $out > $f
  local -a ol=("${(@f)out}")
  local h=$(( $#ol + 3 )); (( h > 30 )) && h=30      # + border and less prompt
  tmux run-shell -b "sleep 0.1; tmux display-popup -c '$tty' -E -w 80% -h $h \
    -T '#[fg=#7aa2f7,bold] output ' 'less -R -P \"q to close\" $f; rm -f $f'"
}

quote() {   # wrap in single quotes for tmux's parser
  local sq="'" esc="'\\''"
  print -r -- "'${1//$sq/$esc}'"
}

case $1 in
  prompt)
    print -P "  ${blue}${2//\%/%%}${rst}"
    local input=$4                                   # optional pre-filled text
    vared -p "  ${blue}❯${rst} " input || exit 0
    [[ -z ${input// } ]] && exit 0
    run "${3//\%\%/$(quote $input)}"
    ;;

  confirm)
    print -nP "  ${red}${2//\%/%%}${rst}  ${dim}[y/N]${rst}"
    read -sk1 key
    [[ $key == [yY] ]] && run "$3"
    exit 0                                           # "no" is not an error
    ;;

  sessions)
    # list on top, selected session's windows + live screen preview below
    local -a rows f lines
    local cur=$(tmux display-message -p -t $POPUP_PANE '#S') tty=$POPUP_CLIENT
    local sel=1 k r i H W used name acc wins att
    rows=("${(@f)$(tmux list-sessions -F '#{session_name}	#{E:@accent}	#{session_windows}	#{session_attached}')}")
    for i in {1..$#rows}; do [[ ${rows[i]%%	*} == $cur ]] && sel=$i; done

    local tty_state=$(stty -g </dev/tty)
    stty -icrnl </dev/tty                            # Enter = \r, Ctrl-j = \n
    print -n $'\e[?25l\e[?7l'                        # hide cursor, no wrap
    trap 'stty $tty_state </dev/tty; print -n $'"'"'\e[?25h\e[?7h'"'"'' EXIT

    # crop a line holding escape codes to $2 visible columns, padded with spaces
    crop() {
      local s=$1 out= n=0 e=$'\e' b=$'\a'
      # CSI (colors etc.) or OSC (hyperlinks), the latter ended by ESC\ or BEL
      local pat="(#b)(${e}\\[[0-9;:?]#[a-zA-Z]|${e}\\][^${e}${b}]#(${e}\\\\|${b}))*"
      while [[ -n $s ]] && (( n < $2 )); do
        if [[ $s == ${~pat} ]]; then
          [[ $match[1] == *m ]] && out+=$match[1]      # keep colors, drop the rest
          s=${s:${#match[1]}}
        else
          out+=${s[1]}; s=${s:1}; (( n++ ))
        fi
      done
      print -rn -- "$out"$'\e[0m'"${(l:$2-n:: :)}"
    }

    draw() {
      setopt localoptions extendedglob
      local -a wins_ids wins_lbl col
      local wa wid wi wn ncol cw P row c
      read H W < <(stty size </dev/tty)
      print -n $'\e[H'
      print -P "  ${dim}sessions  j/k move · enter switch · esc close${rst}%E"
      for i in {1..$#rows}; do
        f=("${(@ps:\t:)rows[i]}"); name=${f[1]//\%/%%} acc=$f[2] wins=$f[3] att=$f[4]
        (( att > 0 )) && att=" ${dim}·${rst} %F{#9ece6a}attached${rst}" || att=
        if (( i == sel )); then
          print -P "%K{#292e42} ${blue}❯${rst}%K{#292e42} %F{$acc}●${rst}%K{#292e42} %B${name}%b ${dim}· ${wins} win${rst}%K{#292e42}${att}%E%k"
        else
          print -P "   %F{$acc}●${rst} ${name} ${dim}· ${wins} win${rst}${att}%E"
        fi
      done
      print -P "%F{#3b4261}${(l:$W::─:)}${rst}"

      # one preview column per window, as many as fit at >= 30 columns each
      name=${rows[sel]%%	*}
      for wa wid wi wn in "${(@ps:\t:)$(tmux list-windows -t "=$name" -F '#{window_active}	#{window_id}	#I	#W' | paste -sd'\t' -)}"; do
        wins_ids+=$wid
        (( wa )) && wins_lbl+="%B${blue}${wi}:${wn//\%/%%}${rst}%b" || wins_lbl+="${dim}${wi}:${wn//\%/%%}${rst}"
      done
      ncol=$#wins_ids; (( ncol > W / 30 )) && ncol=$(( W / 30 )); (( ncol < 1 )) && ncol=1
      cw=$(( (W - (ncol - 1) * 3) / ncol ))
      P=$(( H - ${#rows} - 3 ))

      # header: window names, then each column's trimmed screen
      local lbl lw
      for c in {1..$ncol}; do
        print -v lbl -P -- "${wins_lbl[c]}"              # centered over its column
        lw=${#${lbl//$'\e'\[[0-9;:]#[a-zA-Z]/}}
        (( lw < cw )) && lbl="${(l:(cw-lw)/2:: :)}$lbl"
        crop "$lbl" $cw
        (( c < ncol )) && print -n $' \e[38;2;59;66;97m│\e[0m '
      done
      print -n $'\e[K\n'
      for c in {1..$ncol}; do
        # full size, anchored top-left: first P lines, cut at the column width
        lines=("${(@f)$(tmux capture-pane -ep -t ${wins_ids[c]})}")
        (( $#lines > P )) && lines=("${(@)lines[1,P]}")
        col[c]=${(pj:\0:)lines}
      done
      for row in {1..$P}; do
        for c in {1..$ncol}; do
          lines=("${(@ps:\0:)col[c]}")
          crop "${lines[row]}" $cw
          (( c < ncol )) && print -n $' \e[38;2;59;66;97m│\e[0m '
        done
        (( row < P )) && print -n $'\e[K\n'
      done
      print -n $'\e[J'
    }

    # read one key; escape sequences are read whole so arrows / kitty's
    # encoded Escape (\e[27u) are told apart from a plain Escape press
    key() {
      local c
      read -sk1 -t 1 k || return 1
      [[ $k == $'\e' ]] || return 0
      while read -sk1 -t 0.03 c; do k+=$c; [[ $c == [a-zA-Z~] && $#k -gt 2 ]] && break; done
      return 0
    }

    while true; do
      draw
      key || continue                               # redraw every second
      case $k in
        $'\n') (( sel < $#rows )) && (( sel++ )) ;;  # Ctrl-j
        $'\v') (( sel > 1 )) && (( sel-- )) ;;       # Ctrl-k
        j|$'\e[B'|$'\eOB') (( sel < $#rows )) && (( sel++ )) ;;
        k|$'\e[A'|$'\eOA') (( sel > 1 )) && (( sel-- )) ;;
        $'\r') tmux switch-client -c $tty -t "=${rows[sel]%%	*}"; exit 0 ;;
        [1-9]) (( k <= $#rows )) && { tmux switch-client -c $tty -t "=${rows[k]%%	*}"; exit 0 } ;;
        q|$'\e'|$'\e[27u'|$'\e[27;'*|$'\x03'|$'\e[99;5u') exit 0 ;;
      esac
    done
    ;;

  prices)
    print -n $'\e[?25l'                              # hide cursor
    ${0:A:h}/prices.sh
    read -sk1
    exit 0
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
