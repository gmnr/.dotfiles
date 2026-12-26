# set ENV variables
export EDITOR=nvim
export VISUAL="$EDITOR"
export PAGER=bat
export DOTFILES=~/.dotfiles
export ICLOUD=~/Library/Mobile\ Documents/com~apple~CloudDocs
export DOWNLOADS=~/Downloads
export WD=~/Library/Mobile\ Documents/com\~apple\~CloudDocs/Working\ Directory
export LEDGER_FILE=$HOME/.finance/all.journal
export BAT_CONFIG_DIR=$DOTFILES/bat/
export CLICOLOR=1
export LESSHISTFILE=-

# fzf: tokyonight storm, same palette as kitty/kitty.conf
export FZF_DEFAULT_OPTS="\
  --layout=reverse --info=inline-right --highlight-line \
  --border=rounded --preview-window=border-rounded \
  --prompt='❯ ' --pointer='▌' --marker='┃' --separator='─' --scrollbar='│' \
  --highlight-line \
  --info=inline-right \
  --ansi \
  --layout=reverse \
  --border=none \
  --margin=0,1 \
  --bind=ctrl-n:preview-half-page-down,ctrl-e:preview-half-page-up \
  --color=bg+:#2e3c64 \
  --color=bg:-1 \
  --color=border:#29a4bd \
  --color=fg:#c0caf5 \
  --color=gutter:-1 \
  --color=header:#ff9e64 \
  --color=hl+:#2ac3de \
  --color=hl:#2ac3de \
  --color=info:#545c7e \
  --color=marker:#ff007c \
  --color=pointer:#ff007c \
  --color=prompt:#2ac3de \
  --color=query:#c0caf5:regular \
  --color=scrollbar:#29a4bd \
  --color=separator:#ff9e64 \
  --color=spinner:#ff007c \
"

# dot folder for zsh
[ -d ~/.config/zsh ] || mkdir -p ~/.config/zsh
export ZDOTDIR=~/.config/zsh
