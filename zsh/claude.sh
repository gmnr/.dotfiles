#!/bin/zsh
# claude launcher: interactive sessions always open in a new tmux window
#   claude                  pick project -> session (or type a name to create it in
#                           iCloud/.CLAUDE/projects), open it in a new tmux window
#   claude [flags] [prompt] new session in a new window, in the current folder
#                           (claude -c, claude -r, claude --model opus, claude "fix …")
#   claude <subcommand>     non-interactive stuff stays in this pane:
#   claude -p/-v/-h …       mcp, doctor, update, --print, --version, --help, …
# Outside tmux everything runs in this pane.
# In both pickers ctrl-x deletes: a project in iCloud/.CLAUDE/projects goes to the Trash with its
# sessions; for other folders only the sessions are deleted; running sessions are refused.
#
# Everything lives in a hidden iCloud folder, .CLAUDE:
#   .CLAUDE/projects/<name>   the project folders (where claude runs)
#   .CLAUDE/sessions/<name>   their transcripts: Claude keeps them in ~/.claude/projects/<path>,
#                             which for each project is a link to this folder
# so every Mac running these dotfiles sees the same projects and sessions.
# Claude names that folder after the real path, so paths are always resolved (:A).

CLAUDE_HOME="$ICLOUD/.CLAUDE"
CLAUDE_PROJECTS="$CLAUDE_HOME/projects"
_CL_SESSIONS="$CLAUDE_HOME/sessions"
# from `claude --help` (Commands:); these print and exit, so they stay in the pane
_CL_SUBCOMMANDS=(agents attach auth auto-mode doctor gateway import install kill logs mcp
plugin plugins purge respawn rm setup-token stop ultrareview update upgrade)

zmodload -F zsh/stat b:zstat
zmodload zsh/datetime

function claude() {
    if (( ! $# )); then
        _cl_launch
    elif [[ -z $TMUX ]] || (( ${_CL_SUBCOMMANDS[(Ie)$1]} )) \
        || (( ${@[(Ie)-p]} + ${@[(Ie)--print]} + ${@[(Ie)-v]} + ${@[(Ie)--version]} + ${@[(Ie)-h]} + ${@[(Ie)--help]} )); then
        command claude "$@"
    else
        _cl_run "${PWD:A}" "$@"
    fi
}

# pick project, then session, then open it; esc in the session list goes back to the projects
function _cl_launch() {
    local dir pick
    command -v fzf >/dev/null || { print "claude: fzf is missing (brew install fzf)" >&2; return 1 }
    while true; do
        dir=$(_cl_pick_project) || return
        _cl_mkdir "$dir" || return
        _cl_trust_root
        # nothing to resume (e.g. a project just created): start a new session straight away
        if [[ $(_cl_session_rows "$(_cl_store "$dir")" | wc -l) -le 1 ]]; then
            _cl_run "$dir"; return
        fi
        pick=$(_cl_pick_session "$dir") && break
    done
    case $pick in
        new)     _cl_run "$dir" ;;
        tmux:*)  local p=${pick#tmux:}
            tmux switch-client -t "$p" \; select-window -t "$p" \; select-pane -t "$p" ;;
        live:*)  print "claude: that session is already running (pid ${pick#live:})" >&2; return 1 ;;
        *)       _cl_run "$dir" --resume "$pick" ;;
    esac
}

# link a project's session folder to iCloud (.CLAUDE/sessions/<name>); sessions
# already saved locally are moved there first
function _cl_link_store() {
    local dir=${1:A} lstore remote
    [[ ${dir:h} == "${CLAUDE_PROJECTS:A}" ]] || return 0
    lstore=$(_cl_store "$dir"); remote="$_CL_SESSIONS/${dir:t}"
    [[ -L $lstore ]] && return 0
    mkdir -p -- "$remote" "${lstore:h}" || return
    if [[ -d $lstore ]]; then
        mv -n -- "$lstore"/*(DN) "$remote"/ && rmdir -- "$lstore" || return
    fi
    ln -s -- "$remote" "$lstore"
}

# trust the projects root in ~/.claude.json: Claude Code also trusts every folder below a
# trusted one, so new projects open without the "do you trust this folder?" prompt.
# Checked on every launch because Claude Code rewrites that file.
function _cl_trust_root() {
    local cfg=$HOME/.claude.json root=${CLAUDE_PROJECTS:A} tmp
    [[ -f $cfg ]] || return 0
    jq -e --arg p "$root" '.projects[$p].hasTrustDialogAccepted == true' "$cfg" >/dev/null 2>&1 && return
    tmp=$(mktemp "$cfg.XXXXXX") || return
    jq --arg p "$root" '.projects[$p] = ((.projects[$p] // {}) + {hasTrustDialogAccepted: true})' \
        "$cfg" > "$tmp" && mv -f -- "$tmp" "$cfg" || command rm -f -- "$tmp"
}

function _cl_mkdir() {
    [[ -d $1 ]] && return
    mkdir -p -- "$1" || return
    print -P "%F{215}created%f $1"
}

# run claude in a folder: a new tmux window, or this pane when not in tmux
function _cl_run() {
    local dir=${1:A}; shift
    _cl_link_store "$dir"
    if [[ -n $TMUX ]]; then
        local name=${dir:t}; [[ $dir == "${CLAUDE_PROJECTS:A}" ]] && name=Claude
        tmux new-window -c "$dir" -n "$name" ${commands[claude]} "$@"
    else
        builtin cd -- "$dir" && command claude "$@"
    fi
}

# folder where claude keeps the transcripts of a working directory
function _cl_store() { print -r -- "$HOME/.claude/projects/${1//[^A-Za-z0-9]/-}" }

# sessions running right now: sessionId -> "pid<TAB>tmux target"
function _cl_live() {
    local f pid sid tm
    typeset -gA _cl_running=()
    for f in $HOME/.claude/sessions/*.json(N); do
        IFS=$'\t' read -r pid sid tm < <(jq -r '[.pid, .sessionId, (.tmux // "")] | @tsv' "$f" 2>/dev/null)
        [[ -n $pid ]] && kill -0 $pid 2>/dev/null && _cl_running[$sid]="$pid"$'\t'"$tm"
    done
}

# newest transcript mtime in a store (0 if none)
function _cl_last() {
    local newest=( $1/*.jsonl(N.om[1]) )
    (( $#newest )) && zstat +mtime $newest[1] || print 0
}

# ask y/n on the terminal (we run inside $(...), so stdout is captured)
function _cl_confirm() {
    print -nP "%F{215}$1%f [y/N] " >/dev/tty
    local reply; read -k1 reply </dev/tty; print >/dev/tty
    [[ $reply == [yY] ]]
}
function _cl_say() { print -P "$1" >/dev/tty; sleep 1.2 }

# rows of the project picker: group<TAB>last<TAB>path<TAB>display<TAB>session store
# group 0: the current folder; group 1: folders in the projects root;
# group 2: any other folder with sessions; group 3: sessions whose folder is gone
function _cl_project_rows() {
    local d s store last live f name mark extra group cwd
    local -a rows tr newest
    local -A seen
    _cl_live
    command rm -f -- $HOME/.claude/projects/*(N-@)   # links to projects moved or deleted elsewhere
    _cl_row() {
        store=$(_cl_store "$d")
        last=$(_cl_last "$store")
        (( last )) || last=$(zstat +mtime "$d")
        tr=( $store/*.jsonl(N.) )
        live=0
        for f in ${(k)_cl_running}; do [[ -f $store/$f.jsonl ]] && (( live++ )); done
        mark='  '; extra="$#tr sessions"
        (( live )) && { mark=$'\e[32m●\e[0m '; extra+=", $live live" }
        rows+=( "$group"$'\t'"$last"$'\t'"$d"$'\t'"$mark$(strftime '%Y-%m-%d %H:%M' $last)  "$'\e[1m'"$name"$'\e[0m  \e[38;2;86;95;137m'"$extra"$'\e[0m'$'\t'"$store" )
        seen[$d]=1; seen[$store]=1
    }
    group=0; d=${PWD:A}
    name=$'\e[38;2;255;158;100m'"${d/#$HOME/~}"$'\e[0;1m (here)'
    _cl_row
    group=1
    for d in "${CLAUDE_PROJECTS:A}"/*(N/); do
        _cl_link_store "$d"
        [[ -n ${seen[$d]} ]] && continue
        name=${d:t}
        _cl_row
    done
    group=2
    for s in $HOME/.claude/projects/*(N/); do
        [[ -n ${seen[$s]} ]] && continue
        newest=( $s/*.jsonl(N.om[1]) )
        (( $#newest )) || continue
        cwd=$(grep -m1 -o '"cwd":"[^"]*"' $newest[1]); d=${${cwd#\"cwd\":\"}%\"}
        [[ -n $d && -z ${seen[$d]} ]] || continue
        if [[ -d $d ]]; then
            group=2; name=$'\e[0;36m'"${d/#$HOME/~}"
            _cl_row
        else
            tr=( $s/*.jsonl(N.) ); last=$(_cl_last "$s")
            rows+=( "3"$'\t'"$last"$'\t'"$d"$'\t'"  $(strftime '%Y-%m-%d %H:%M' $last)  "$'\e[31m'"${d/#$HOME/~}"$'\e[0m  \e[38;2;86;95;137m'"$#tr sessions, folder gone"$'\e[0m'$'\t'"$s" )
            seen[$d]=1
        fi
    done
    unfunction _cl_row
    (( $#rows )) && print -rl -- $rows | sort -t$'\t' -k1,1n -k2,2rn
}

# delete a project: folders in iCloud/.CLAUDE/projects go to the Trash together with their
# sessions; for any other folder only its Claude sessions are deleted.
# $2 is its session store (sessions of a folder that's gone don't always match its path)
function _cl_delete_project() {
    local d=${1:A} store=${2:-$(_cl_store "${1:A}")} id
    local -a tr=( $store/*.jsonl(N.) )
    [[ $d == "${CLAUDE_PROJECTS:A}" ]] && { _cl_say "%F{red}the projects root can't be deleted%f"; return }
    _cl_live
    for id in ${(k)_cl_running}; do
        [[ -f $store/$id.jsonl ]] && { _cl_say "%F{red}${d:t} has a running session: close it first%f"; return }
    done
    if [[ ! -d $d ]]; then
        _cl_confirm "Delete the $#tr sessions of ${d/#$HOME/~}? (the folder is already gone)" || return
        command rm -rf -- "${store:A}" "$store"
    elif [[ ${d:h} == "${CLAUDE_PROJECTS:A}" ]]; then
        _cl_confirm "Move ${d:t} to the Trash and delete its $#tr sessions?" || return
        trash "$d" && command rm -rf -- "$store" "$_CL_SESSIONS/${d:t}"
    else
        _cl_confirm "Delete the $#tr sessions of ${d/#$HOME/~}? (the folder is kept)" || return
        command rm -rf -- "$store"
    fi
}

# pick a project folder; typing a name that doesn't exist creates it
function _cl_pick_project() {
    local out query key sel rc
    local -a lines cols
    while true; do
        out=$(_cl_project_rows | fzf --ansi --delimiter=$'\t' --with-nth=4 --print-query --no-sort \
                --expect=ctrl-x --border-label=' claude · projects ' \
                --header='enter: open  ·  ctrl-x: delete  ·  type a new name + enter: create a new project' \
            --height=${${CL_POPUP:+100%}:-60%} ${CL_POPUP:+--margin=1,2})
        rc=$?
        (( rc == 130 )) && return 1   # esc: leave, even with a name typed
        lines=( "${(@f)out}" )
        query=$lines[1]; key=$lines[2]; sel=$lines[3]
        cols=( "${(@ps:\t:)sel}" )
        if [[ $key == ctrl-x ]]; then
            [[ -n $sel ]] && _cl_delete_project "$cols[3]" "$cols[5]"
            continue
        fi
        if [[ -n $sel && $cols[1] == 3 ]]; then
            # folder is gone: recreate it to resume its sessions, or go back to the list
            _cl_confirm "${cols[3]/#$HOME/~} no longer exists. Recreate it to resume its sessions?" || continue
            print -r -- $cols[3]
        elif [[ -n $sel ]]; then
            print -r -- $cols[3]
        elif [[ -n $query ]]; then
            print -r -- "${CLAUDE_PROJECTS:A}/$query"
        else
            return 1
        fi
        return 0
    done
}

# rows of the session picker: info<TAB>id<TAB>display, newest first
function _cl_session_rows() {
    local store=$1 f id title last mark info pid tm
    _cl_live
    print -r -- "new"$'\t'$'\t'$'  \e[38;2;158;206;106m+ new session\e[0m'
    for f in $store/*.jsonl(N.om); do
        id=${f:t:r}
        title=$(grep -h -E '"type":"(custom-title|agent-name|ai-title)"' "$f" | tail -1 \
            | jq -r '.customTitle // .agentName // .aiTitle // empty' 2>/dev/null)
        last=$(grep -h '"type":"last-prompt"' "$f" | tail -1 | jq -r '.lastPrompt // empty' 2>/dev/null)
        [[ -z $title && -z $last ]] && continue   # empty session, nothing to resume
        mark='  '; info=$id
        if [[ -n ${_cl_running[$id]} ]]; then
            pid=${${(ps:\t:)_cl_running[$id]}[1]}; tm=${${(ps:\t:)_cl_running[$id]}[2]}
            mark=$'\e[32m●\e[0m '
            if [[ -n $tm && -n $TMUX ]]; then info="tmux:${tm##*.}"; else info="live:$pid"; fi
        fi
        print -r -- "$info"$'\t'"$id"$'\t'"$mark$(strftime '%Y-%m-%d %H:%M' $(zstat +mtime $f))  "$'\e[1m'"${title:-untitled}"$'\e[0m  \e[38;2;86;95;137m'"${last[1,70]//$'\n'/ }"$'\e[0m'
    done
}

# pick a session of a project: prints "new", a session id, "tmux:<pane>" or "live:<pid>"
function _cl_pick_session() {
    local store=$(_cl_store "$1") out key info id
    local -a lines cols
    while true; do
        out=$(_cl_session_rows "$store" \
                | fzf --ansi --delimiter=$'\t' --with-nth=3 --no-sort --expect=ctrl-x \
                --border-label=" claude · ${1:t} " \
                --header='enter: resume  ·  ctrl-x: delete  ·  ● running (jumps to its tmux pane)' \
                --preview="[ -n {2} ] && jq -r 'select(.type==\"user\" and (.message.content|type)==\"string\" and (.message.content|startswith(\"<\")|not)) | \"› \" + .message.content + \"\n\"' '$store'/{2}.jsonl | tail -n 60" \
            --preview-window='down,50%,wrap,follow,border-top' --preview-label=' prompts ' --height=${${CL_POPUP:+100%}:-80%} ${CL_POPUP:+--margin=1,2}) || return 1
        lines=( "${(@f)out}" )
        key=$lines[1]; cols=( "${(@ps:\t:)lines[2]}" ); info=$cols[1]; id=$cols[2]
        if [[ $key != ctrl-x ]]; then
            print -r -- $info
            return 0
        fi
        if [[ $info == new ]]; then
            continue
        elif [[ $info == (tmux|live):* ]]; then
            _cl_say "%F{red}that session is running: close it first%f"
        elif _cl_confirm "Delete this session? It can't be resumed afterwards."; then
            command rm -rf -- "$store/$id.jsonl" "$store/$id"
        fi
    done
}
