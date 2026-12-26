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
fi

# attach session
if [[ -n $TMUX ]]; then
    tmux switch-client -t "=$SESSION"
else
    tmux attach-session -t "=$SESSION"
fi
