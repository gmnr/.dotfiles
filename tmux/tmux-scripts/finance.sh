#!/bin/zsh
# finance tmux session: monthly reports and the journal

# tmux run-shell starts with a minimal environment
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

SESSION="finance"
ROOT=$HOME/.finance

if ! tmux has-session -t "=$SESSION" 2>/dev/null; then
    # start at the client's size, so the reports are not wrapped at 80 columns
    if [[ -n $TMUX ]]; then
        size=($(tmux display-message -p '#{client_width} #{client_height}'))
    else
        size=($(tput cols) $(tput lines))
    fi

    # reports: this month's income statement | latest balance sheet (hledger/hledger-shell.sh)
    tmux new-session -d -s $SESSION -n "overview" -c $ROOT -x ${size[1]:-200} -y ${size[2]:-50} "zsh -ic is; zsh"
    tmux split-window -h -d -t "=$SESSION:overview" -c $ROOT "zsh -ic bs; zsh"

    # most recent yearly journal, at the last line (the session opens on this window)
    journals=($ROOT/periods/<->.journal(Nn))
    tmux new-window -t "=$SESSION:" -n "journal" -c $ROOT "nvim '+\$' ${(q)journals[-1]}; zsh"

    # spare shell for other reports
    tmux new-window -d -t "=$SESSION:" -n "reporting" -c $ROOT
else
    # already open: run the reports again (a pane busy with another program is left alone)
    tmux list-panes -s -t "=$SESSION" -F '#{pane_id} #{pane_current_command} #{pane_start_command}' |
        while read -r pane cmd start; do
            [[ $cmd == zsh && $start == *"zsh -ic "(is|bs)";"* ]] && tmux respawn-pane -k -t $pane -c $ROOT
        done

    # launched from inside the session ($TMUX ends with its id): switch between the two windows
    read -r id window <<< "$(tmux display-message -p -t "=$SESSION:" '#{session_id} #{window_name}')"
    if [[ $TMUX == *,${id#?} ]]; then
        [[ $window == journal ]] && next=overview || next=journal
        tmux select-window -t "=$SESSION:$next"
    fi
fi

# attach session
if [[ -n $TMUX ]]; then
    tmux switch-client -t "=$SESSION"
else
    tmux attach-session -t "=$SESSION"
fi
