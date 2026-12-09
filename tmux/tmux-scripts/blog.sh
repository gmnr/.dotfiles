#!/bin/zsh

# Set Session Name
SESSION="blog"
SESSIONEXISTS=$(tmux has-session -t "=$SESSION" 2>/dev/null && echo yes)
ROOT=$HOME/.blog

# Only create tmux session if it doesn't already exist
if [[ "$SESSIONEXISTS" = "" ]]
then
    tmux new-session -d -s $SESSION "cd $ROOT; hugo server -D -F"
    tmux split-window -t $SESSION:1 -c "#{pane_current_path}"
    tmux rename-window -t $SESSION "server"

    # setup editing window
    tmux new-window -t $SESSION -n "writing" "cd $ROOT; nvim; zsh"
fi

# attach session (also works from a shell outside tmux)
if [[ -n $TMUX ]]; then
    tmux switch-client -t "=$SESSION"
else
    tmux attach-session -t "=$SESSION"
fi
