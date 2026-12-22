#!/bin/zsh -f
# Market prices table, shown by popup.sh (prefix A):
# current price of every ticker and its change since the last historic snapshot

zmodload zsh/datetime
current=~/.finance/prices/current_prices.journal
historic=~/.finance/prices/historic_prices.journal
dim='%F{#565f89}' rst='%f'

if [[ ! -r $current || ! -r $historic ]]; then
    print -P "  %F{#f7768e}no price files in ~/.finance/prices${rst}"
    exit 1
fi

# time since the last fetch
read -r header < $current
strftime -r -s fetched '%Y-%m-%d %H:%M:%S' "${header#*@ }"
age=$(( EPOCHSECONDS - fetched ))
printf -v timer '%02dh%02dm' $(( age / 3600 )) $(( age / 60 % 60 ))

# one "ticker price delta percent" line per ticker, after the snapshot's date
rows=(${(f)"$(
    tail -n 5 $historic | LC_ALL=C awk '
        $1 == "P" {
            gsub(",", ".", $NF)
            if (FILENAME == "-") { old[$3] = $NF; since = $2 } else cur[$3] = $NF
        }
        END {
            print since
            n = split("VWCE IUSA DOT ALNZ", t, " ")
            for (i = 1; i <= n; i++) {
                c = cur[t[i]]; o = old[t[i]]
                if (c == "") line = t[i] " - - -"
                else if (o + 0 == 0) line = sprintf("%s %.2f - -", t[i], c)
                else line = sprintf("%s %.2f %+.2f %+.2f%%", t[i], c, c - o, (c - o) / o * 100)
                gsub("[.]", ",", line)
                print line
            }
        }' - $current
)"})

typeset -A color=(VWCE '#7dcfff' IUSA '#7dcfff' DOT '#bb9af7' ALNZ '#ff9e64')

print -P "  ${dim}updated %F{#e0af68}${timer}${dim} ago · ∆ since ${rows[1]}${rst}\n"
for row in $rows[2,-1]; do
    read -r ticker price delta pct <<< $row
    case $delta in
        [+-]0,00|-) c='#565f89' ;;
        +*)         c='#9ece6a' ;;
        *)          c='#f7768e' ;;
    esac
    print -P "  %B%F{$color[$ticker]}${(r:6:)ticker}%b${rst}${(l:10:)price}  %F{$c}${(l:10:)delta}${(l:11:)${pct//\%/}}${${(M)pct%\%}:+%%}${rst}"
done
