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

# print a title, then run the step.
# External commands run in a pseudo-terminal (script) so brew/curl/uv draw
# their progress bars; that output is passed through untouched, since
# re-indenting cursor-movement redraws makes them drift. Shell functions
# (and everything when not on a terminal) get their output indented.
function _upd_step() {
    setopt localoptions pipefail
    local title=$1; shift
    print -nP "\r%B%F{215}++ $title ++%f%b\n"
    if (( ! $+functions[$1] )) && [[ -t 1 ]]; then
        script -q /dev/null "$@" | _upd_filter
    else
        { "$@" } 2>&1 | _upd_filter indent
    fi
}

# stream output unbuffered; with "indent", prefix each line with two spaces.
# Always finish on a fresh line (\r\n: while script runs the tty is raw).
function _upd_filter() {
    perl -e '$| = 1; my $ind = shift // ""; my ($bol, $nl) = (1, 1);
        while (sysread STDIN, my $b, 4096) {
            if ($ind) {
                $b =~ s/([\r\n])(?=[^\r\n])/$1  /g;
                $b = "  $b" if $bol && $b =~ /^[^\r\n]/;
                $bol = $b =~ /[\r\n]$/;
            }
            $nl = $b =~ /\n$/;
            print $b;
        }
        print "\r\n" unless $nl;' $1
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
    # copy the buffer to the clipboard on every save (this buffer only)
    nvim -c 'lua vim.api.nvim_create_autocmd("BufWritePost", { buffer = 0, callback = function()
        vim.fn.setreg("+", table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"))
        vim.notify("prompt copied to clipboard")
    end })' +startinsert "$f"
}

# pick a saved prompt (newest first): enter copies it, ctrl-e opens it in nvim,
# ctrl-x moves it to the Trash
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

# help function
help() {
    "$@" --help 2>&1 | bathelp
}
