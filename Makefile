# Dotfiles installer
-include hledger/.secret
-include sql/.secret

# the .secret files use shell quoting (VAR='a\ b'), but make keeps quotes and
# backslashes as literal characters: strip them
unquote  = $(subst \,,$(subst ',,$(subst ",,$(1))))
FIN_REPO := $(call unquote,$(FIN_REPO))
FIN_PATH := $(call unquote,$(FIN_PATH))
DB_REPO  := $(call unquote,$(DB_REPO))
DB_PATH  := $(call unquote,$(DB_PATH))

DOTFILES := $(HOME)/.dotfiles
CONFIG   := $(HOME)/.config
FIN_GIT  := $(CONFIG)/finance.git

# homebrew may not be on PATH yet on a fresh machine
export PATH := /opt/homebrew/bin:$(PATH)

# targets rely on running in the order install lists them (brew first, link before nvim)
.NOTPARALLEL:

# $(call link,SRC,DEST): move a real file/dir at DEST to DEST.bak (or a timestamped
# DEST.bak.* if that exists already), then symlink
define link
@if [ -e "$(2)" ] && [ ! -L "$(2)" ]; then b="$(2).bak"; [ ! -e "$$b" ] || b="$$b.$$(date +%Y%m%d%H%M%S)"; \
  mv "$(2)" "$$b" && echo "backed up $(2) -> $$b"; fi
@ln -sfn "$(1)" "$(2)" && echo "linked $(2)"
endef

all: install

install: brew link macos bat python uv sqlriver nvim  ## everything that needs no secrets (brew may ask for a password)
	@echo "done: open a new kitty window to start tmux + zsh with the new config"

setup: install

secrets: sql ledger  ## after the .secret files are in place: work SQL repo + finance setup

help:  ## list the targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## /{ printf "  %-10s %s\n", $$1, $$2 }' Makefile

brew:  ## install the packages in Brewfile
	@command -v brew >/dev/null || { echo "Homebrew is missing: install it from https://brew.sh, then run make again"; exit 1; }
	brew bundle --file=Brewfile

link:  ## symlink every config into place (real files are backed up to .bak)
	@if [ ! -e "$(DOTFILES)" ]; then ln -s "$(CURDIR)" "$(DOTFILES)" && echo "linked $(DOTFILES) -> $(CURDIR)"; \
	elif [ "$$(cd "$(DOTFILES)" && pwd -P)" != "$$(pwd -P)" ]; then echo "$(DOTFILES) exists and is a different folder"; exit 1; fi
	@mkdir -p "$(CONFIG)/zsh"
	$(call link,$(DOTFILES)/zsh/.zshenv,$(HOME)/.zshenv)
	$(call link,$(DOTFILES)/zsh/.zshenv,$(CONFIG)/zsh/.zshenv)
	$(call link,$(DOTFILES)/zsh/.zshrc,$(CONFIG)/zsh/.zshrc)
	$(call link,$(DOTFILES)/tmux/.tmux.conf,$(HOME)/.tmux.conf)
	$(call link,$(DOTFILES)/git/.gitconfig,$(HOME)/.gitconfig)
	$(call link,$(DOTFILES)/nvim,$(CONFIG)/nvim)
	$(call link,$(DOTFILES)/kitty,$(CONFIG)/kitty)
	@mkdir -p "$(HOME)/.claude"
	$(call link,$(DOTFILES)/claude/settings.json,$(HOME)/.claude/settings.json)
	$(call link,$(DOTFILES)/themes/claude,$(HOME)/.claude/themes)

macos:  ## macOS preferences
	defaults write .GlobalPreferences AppleLocale en_IT

bat: link  ## build bat's cache (tokyonight theme, ledger syntax)
	BAT_CONFIG_DIR="$(DOTFILES)/bat" bat cache --build

python:  ## uv-managed python as default python3, hledger script env
	uv python install 3.15 --default
	uv sync --project hledger

uv: python  ## install the global tools listed in uv/tools.txt
	@sed -e 's/#.*//' -e '/^[[:space:]]*$$/d' uv/tools.txt | while read -r spec; do \
	  uv tool install --managed-python --python 3.15 $$spec </dev/null || exit 1; done

sqlriver:  ## install/update sqlriver, the SQL formatter behind sql/sql-formatter.py
	npm install --prefix "$(HOME)/.local/share/sqlriver" sqlriver@latest

nvim: link  ## install/update nvim plugins (lazy.nvim bootstraps itself)
	nvim --headless "+Lazy! sync" +qa

ledger: link  ## finance journal, hledger config, crontab
	@[ -n "$(FIN_REPO)" ] && [ -n "$(FIN_PATH)" ] || { echo "hledger/.secret must define FIN_REPO and FIN_PATH"; exit 1; }
	@[ -d "$(HOME)/$(FIN_PATH)" ] || { echo "$(HOME)/$(FIN_PATH) is missing: wait for iCloud to sync it, then run make ledger again"; exit 1; }
	$(call link,$(DOTFILES)/hledger/.hledger.conf,$(HOME)/.hledger.conf)
	$(call link,$(HOME)/$(FIN_PATH),$(HOME)/.finance)
	@[ -d "$(FIN_GIT)/.git" ] || { \
	  git clone --no-checkout --separate-git-dir="$(FIN_GIT)/.git" "$(FIN_REPO)" "$(FIN_GIT)/clone" && \
	  rm "$(FIN_GIT)/clone/.git" && rmdir "$(FIN_GIT)/clone"; }
	@if [ -e "$(HOME)/.finance/.git" ]; then echo "finance repo already set up"; else \
	  echo "gitdir: $(FIN_GIT)/.git" > "$(HOME)/.finance/.git" && \
	  git -C "$(HOME)/.finance" reset -q && echo "finance repo set up"; fi
	@mkdir -p "$(HOME)/.finance/.logs"
	@# back up the crontab only once, so a re-run never overwrites the original
	@[ -e "$(HOME)/.crontab.bak" ] || { crontab -l > "$(HOME)/.crontab.bak" 2>/dev/null \
	  && echo "backed up crontab -> $(HOME)/.crontab.bak" || rm -f "$(HOME)/.crontab.bak"; }
	sed 's|/Users/gmnr|$(HOME)|g' zsh/.installed-cron | crontab -

sql:  ## work SQL repo at ~/.work_sql
	@[ -n "$(DB_REPO)" ] && [ -n "$(DB_PATH)" ] || { echo "sql/.secret must define DB_REPO and DB_PATH"; exit 1; }
	@[ -d "$(HOME)/$(DB_PATH)" ] || git clone "$(DB_REPO)" "$(HOME)/$(DB_PATH)"
	$(call link,$(HOME)/$(DB_PATH),$(HOME)/.work_sql)

.PHONY: all install setup secrets help brew link macos bat python uv sqlriver nvim ledger sql
