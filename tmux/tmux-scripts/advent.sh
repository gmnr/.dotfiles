#!/bin/zsh
# advent-of-code tmux session
# During the event (1-12 December): download today's input, create today's
# solution template and open both side by side in a "dayNN" window.
# Otherwise: open the repository.

# tmux run-shell starts with a minimal environment
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

SESSION="advent"
ROOT=$HOME/Documents/advent-of-code

YEAR=$(date +%Y)
MONTH=$(date +%m)
DAY=$(date +%d)

# report on the tmux status line when there is a client, else on the terminal
say() { [[ -n $TMUX ]] && tmux display-message "advent: $1" || echo "advent: $1"; }

if ! tmux has-session -t "=$SESSION" 2>/dev/null; then
    tmux new-session -d -s $SESSION -n "folder" -c $ROOT "git status; zsh"
    if [[ $MONTH != 12 || $DAY -gt 12 ]]; then
        tmux new-window -t "=$SESSION:" -n "coding" -c $ROOT "nvim; zsh"
    fi
fi

if [[ $MONTH == 12 && $DAY -le 12 ]]; then
    WINDOW="day$DAY"
    DIR=$ROOT/$YEAR/$DAY

    # download first, so nvim only opens once the files exist
    if ! out=$(cd $ROOT && uv run -q utils/get_input.py $YEAR $DAY 2>&1); then
        say "${out##*$'\n'}"  # last line: why the input is not there (e.g. not unlocked yet)
    fi

    # one window per day: reuse it if it is already open
    if [[ -f $DIR/day$DAY.py && -f $DIR/input.txt ]] &&
        ! tmux list-windows -t "=$SESSION" -F '#W' | grep -qx $WINDOW; then
        tmux new-window -t "=$SESSION:" -n $WINDOW -c $DIR "nvim -O day$DAY.py input.txt; zsh"
    fi
    tmux select-window -t "=$SESSION:$WINDOW" 2>/dev/null
fi

# attach session
if [[ -n $TMUX ]]; then
    tmux switch-client -t "=$SESSION"
else
    tmux attach-session -t "=$SESSION"
fi
