#!/bin/zsh
# functions
# update everything: Homebrew packages, uv tools and python, sqlriver, nvim plugins
function upd() {
    # keep colours even though output goes through a pipe
    local -x HOMEBREW_COLOR=1 UV_COLOR=always npm_config_color=always
    _upd_step "Homebrew"    zsh -fc 'brew update && brew upgrade' || return
    _upd_step "uv Tools"    uv tool upgrade --all
    _upd_step "uv Python"   uv python upgrade
    _upd_step "Node Packages"    make -s -C "$DOTFILES" sqlriver
    _upd_step "nvim" _upd_lazy
}

# print a title, then run the step with its output indented.
function _upd_step() {
    setopt localoptions pipefail
    local title=$1; shift
    print -nP "\r%B%F{141}++ $title ++%f%b\n"
    # decide before the pipeline: inside it stdout is the pipe, not the tty
    local pty=0
    (( ! $+functions[$1] )) && [[ -t 1 ]] && pty=1
    if (( pty )); then
        script -q /dev/null zsh -fc \
            'stty cols $(( $(tput cols) - 2 )) 2>/dev/null; "$@"' upd "$@"
    else
        { "$@" } 2>&1
    fi | _upd_indent
}

# Indent output by two columns, unbuffered, keeping progress redraws intact:
function _upd_indent() {
    perl -e '
        $| = 1; my ($buf, $col0, $dirty, $cr) = ("", 1, 0, 0);
        while (sysread STDIN, my $c, 4096) {
            $buf .= $c; my $out = "";
            while (length $buf) {
                if ($buf =~ s/^(\e\[([0-9;?]*)[ -\/]*([@-~]))//) {
                    my ($seq, $p, $f) = ($1, $2, $3);
                    if ($f eq "G" && $p =~ /^\d*$/) {
                        $out .= "\e[" . (($p || 1) + 2) . "G"; $col0 = 0;
                    } elsif (($f eq "H" || $f eq "f") && $p =~ /^\d*(;\d*)?$/) {
                        my ($r, $cl) = split /;/, $p;
                        $out .= "\e[" . ($r || 1) . ";" . (($cl || 1) + 2) . $f; $col0 = 0;
                    } else {
                        $out .= $seq;
                        $col0 = 1 if $f eq "E" || $f eq "F";
                        $dirty = 0 if $f eq "K" && $cr;
                    }
                } elsif ($buf =~ s/^(\e\][^\a\e]*(?:\a|\e\\))//) {
                    $out .= $1;
                } elsif ($buf =~ /^\e(\[[0-9;?]*[ -\/]*|\][^\a]*)?$/) {
                    last;    # escape sequence split across reads
                } elsif ($buf =~ s/^(\e.)//s) {
                    $out .= $1;
                } elsif ($buf =~ s/^([\r\n])//) {
                    $out .= $1; $col0 = 1;
                    if ($1 eq "\n") { $dirty = 0; $cr = 0 } else { $cr = 1 }
                } elsif ($buf =~ s/^([^\e\r\n]+)//) {
                    $out .= ($col0 ? "  " : "") . $1;
                    ($col0, $dirty, $cr) = (0, 1, 0);
                }
            }
            print $out;
        }
        print $buf, ($dirty ? "\r\n" : "");'
}

# Lazy! sync quietly, then list only the plugins whose commit changed
function _upd_lazy() {
    local lock=$DOTFILES/nvim/lazy-lock.json
    local root=${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy
    local -A before after
    local name commit out changed=0 max=10

    _upd_lazy_read() { sed -nE 's/^ *"([^"]+)": \{.*"commit": "([0-9a-f]+)".*/\1 \2/p' $lock }
    for name commit in $(_upd_lazy_read); do before[$name]=$commit; done

    out=$(nvim --headless "+Lazy! sync" +qa 2>&1) || { print -r -- $out; return 1 }
    # surface errors that headless nvim doesn't turn into an exit code
    print -r -- $out | grep -i 'error' && changed=1

    for name commit in $(_upd_lazy_read); do after[$name]=$commit; done

    for name in ${(ko)after}; do
        local old=${before[$name]} new=${after[$name]}
        [[ $old == $new ]] && continue
        changed=1
        if [[ -z $old ]]; then
            print -P "%F{green}+ $name%f ${new:0:7} (installed)"
            continue
        fi
        print -P "%B$name%b %F{8}${old:0:7}..${new:0:7}%f"
        local n=$(git -C $root/$name rev-list --count $old..$new 2>/dev/null)
        git -C $root/$name log --color=always -n $max \
            --format='  %C(yellow)%h%C(reset) %s' $old..$new 2>/dev/null
        (( n > max )) && print -P "  %F{8}… and $((n - max)) more%f"
    done
    for name in ${(ko)before}; do
        [[ -n ${after[$name]} ]] && continue
        changed=1
        print -P "%F{red}- $name%f (removed)"
    done
    (( changed )) || print "all plugins up to date"
}

# open p7m: decrypt <file>, or no argument to pick from Downloads (tab marks several)
function decrypt() {
    local f
    local -a files=( "$@" ) rows
    if (( ! $# )); then
        for f in $DOWNLOADS/**/*(#i).p7m(N.om); do
            rows+=( "$f"$'\t'"$(strftime '%Y-%m-%d %H:%M' $(zstat +mtime $f))  ${f#$DOWNLOADS/}" )
        done
        (( $#rows )) || { print "no .p7m files in $DOWNLOADS"; return 1 }
        files=( ${${(f)"$(print -rl -- $rows | fzf --multi --delimiter=$'\t' --with-nth=2 --no-sort \
            --border-label=' decrypt p7m ' --header='enter: decrypt  ·  tab: mark several')"}%%$'\t'*} )
        (( $#files )) || return
    fi
    for f in $files; do
        openssl cms -decrypt -in "$f" -inform DER -verify -noverify -out "${f%(#i).p7m*}" \
            && print -P "%F{green}✓%f ${${f%(#i).p7m*}/#$HOME/~}"
    done
}

# create dir and move into it
function mkcd () {
    \mkdir -p "$1"
    cd "$1"
}

# create temp dir
function tmpdir () {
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
    # copy the buffer to the clipboard on every save (this buffer only)
    nvim -c 'lua vim.api.nvim_create_autocmd("BufWritePost", { buffer = 0, callback = function()
        vim.fn.setreg("+", table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"))
        vim.notify("prompt copied to clipboard")
    end })' +startinsert "$f"
}

# pick a saved prompt (newest first): enter copies it, ctrl-e opens it in nvim, ctrl-x moves it to the Trash
prompts() {
    local dir="$ICLOUD/.prompts" f first out key sel
    local -a rows lines
    while true; do
        rows=()
        for f in "$dir"/*.md(N.om); do
            first=${${(f)"$(<$f)"}[1]}
            rows+=( "$f"$'\t'"$(strftime '%Y-%m-%d %H:%M' $(zstat +mtime $f))  ${first[1,90]}" )
        done
        (( $#rows )) || { print "no prompts in $dir"; return 1 }
        out=$(print -rl -- $rows | fzf --delimiter=$'\t' --with-nth=2 --no-sort --expect=ctrl-e,ctrl-x \
                --border-label=' prompts ' --header='enter: copy  ·  ctrl-e: edit  ·  ctrl-x: delete' \
                --preview='bat --color=always --style=plain --language=markdown {1}' \
            --preview-window='down,60%,wrap,border-top') || return
        lines=( "${(@f)out}" ); key=$lines[1]; f=${lines[2]%%$'\t'*}
        case $key in
            ctrl-x) trash "$f" && print "moved ${f:t} to the Trash" ;;   # back to the list
            ctrl-e) nvim "$f"; return ;;
            *)      pbcopy < "$f" && print "copied ${f:t}"; return ;;
        esac
    done
}

# show the remote host in the tmux status bar while ssh is running
ssh() {
    [[ -n $TMUX_PANE && -t 1 ]] || { command ssh "$@"; return }
    local host=$(command ssh -G "$@" 2>/dev/null \
        | awk '$1 == "host" { h = $2 } $1 == "hostname" { n = $2 } END { print (h ? h : n) }')
    [[ -n $host ]] && tmux set -p -t $TMUX_PANE @ssh_host "$host"
    {
        command ssh "$@"
        } always {
        [[ -n $host ]] && tmux set -pu -t $TMUX_PANE @ssh_host
    }
}

# help function
help() {
    "$@" --help 2>&1 | bathelp
}
