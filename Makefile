# トップレベルでのみ指定（submake で -j を付け直すと jobserver が無効化されて警告がでる）
ifeq ($(MAKELEVEL),0)
MAKEFLAGS += -j$(shell sysctl -n hw.ncpu)
endif

.PHONY: all
all: install

.PHONY: help
help:
	@echo "make all                     #=> Deploying and installing"
	@echo "make pull                    #=> Pull dotfiles changes"
	@echo "make install                 #=> Setup environment"
	@echo "make bootstrap               #=> Apply mise bootstrap (packages, dotfiles, macOS defaults)"
	@echo "make pre-bootstrap           #=> Run the pre-bootstrap target of \$$DOTFILES_LOCAL_DIR/Makefile"
	@echo "make mise-update             #=> Upgrade mise tools"
	@echo "make brew-prune              #=> Uninstall Homebrew packages no longer declared"
	@echo "make brew-check-versions     #=> Check for newer major versions of versioned formulas"
	@echo "make rust-update             #=> Update Rust crates"

.PHONY: pull
pull:
	git pull --rebase --autostash origin main

.PHONY: install
install: mise-update bat silicon sheldon claude monaca-ime railgun pitta patan shutatan arep penpoink terminfo
	@ # ログに埋もれないよう、全タスクの完了後に表示する
	@./scripts/brew_check_versions
	@$(MAKE) --no-print-directory post-install

# バージョン付きで宣言した formula のメジャーバージョンが上がっているかを確認する
.PHONY: brew-check-versions
brew-check-versions:
	@./scripts/brew_check_versions

# brew {{{

.PHONY: brew-init
brew-init:
	xcode-select --install 2>/dev/null || :
	./scripts/agree_xcode_license
	./scripts/brew_init

# }}}

# mise bootstrap {{{

# brew_init 直後でも brew/mise を参照できるようにする
# NOTE: PATHが通ってない場合に brew や mise 見つからない場合がある
export PATH := $(HOME)/.local/bin:/opt/homebrew/bin:$(PATH)
BREW := /opt/homebrew/bin/brew
MISE := $(HOME)/.local/bin/mise

GHQ_ROOT ?= $(HOME)/.ghq
DOTFILES_LOCAL_DIR ?= $(firstword $(wildcard $(GHQ_ROOT)/*/*/dotfiles.local))

ifndef GITHUB_TOKEN
GITHUB_TOKEN := $(shell gh auth token --hostname github.com 2>/dev/null)
ifneq ($(GITHUB_TOKEN),)
export GITHUB_TOKEN
endif
endif

ifndef MISE_GITHUB_TOKEN
ifneq ($(GITHUB_TOKEN),)
export MISE_GITHUB_TOKEN := $(GITHUB_TOKEN)
endif
endif

# auto_updates trueのcaskアプリは自身の更新に委ねる
export HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS := 1

.PHONY: mise-init
mise-init: brew-init
	./scripts/mise_init

# DOTFILES_LOCAL_DIR の mise.local.toml を取り込む（@DOTFILES_LOCAL_DIR@ は実際のパスに置換する）
.PHONY: mise-local-config
mise-local-config:
	@dir=$$(cd $(or $(DOTFILES_LOCAL_DIR),/nonexistent) 2>/dev/null && pwd); \
	if [ -n "$$dir" ] && [ -f "$$dir/mise.local.toml" ]; then \
		sed "s|@DOTFILES_LOCAL_DIR@|$$dir|g" "$$dir/mise.local.toml" >mise.local.toml; \
	fi

.PHONY: bootstrap
bootstrap: mise-init mise-local-config pre-bootstrap
	$(MISE) trust --quiet mise.toml
	@if [ -f mise.local.toml ]; then $(MISE) trust --quiet mise.local.toml; fi
	$(MISE) bootstrap --update --yes
	$(MISE) bootstrap packages upgrade --yes
	@ # mise は自身でインストールしていないcaskを更新しないので、brewで更新する
	$(BREW) upgrade --cask --yes

# 宣言から外したformulaを削除する（caskはmiseがインストールしたものだけが対象）
.PHONY: brew-prune
brew-prune: mise-local-config
	$(MISE) bootstrap packages prune --manager brew
	$(MISE) bootstrap packages prune --manager brew-cask

.PHONY: pre-bootstrap
pre-bootstrap: mise-init
	@dir=$$(cd $(or $(DOTFILES_LOCAL_DIR),/nonexistent) 2>/dev/null && pwd); \
	if [ -n "$$dir" ] && [ -f "$$dir/Makefile" ]; then \
		$(MAKE) -C "$$dir" pre-bootstrap DOTFILES_DIR=$(CURDIR); \
	fi

# install 後に呼ばれる
.PHONY: post-install
post-install:
	@dir=$$(cd $(or $(DOTFILES_LOCAL_DIR),/nonexistent) 2>/dev/null && pwd); \
	if [ -n "$$dir" ] && [ -f "$$dir/Makefile" ]; then \
		$(MAKE) --no-print-directory -C "$$dir" post-install DOTFILES_DIR=$(CURDIR); \
	fi

# }}}

.PHONY: mise-update
mise-update: bootstrap
	$(MISE) up

.PHONY: rust-update
rust-update: mise-update
	cargo install-update -a

.PHONY: bat
bat: bootstrap
	./scripts/bat
	cd ~/.config/bat && bat cache --build

.PHONY: silicon
silicon: bootstrap
	cd ~/.config/bat && silicon --build-cache

.PHONY: sheldon
sheldon: bootstrap
	./scripts/sheldon

# Ghostty がない環境でも TERM=xterm-ghostty を使えるようにする
# NOTE: Homebrew の ncurses で作ると macOS 標準の ncurses で読めないことがあるので、/usr/bin/tic を使う
.PHONY: terminfo
terminfo:
	rm -f ~/.terminfo/*/xterm-ghostty ~/.terminfo/*/ghostty
	/usr/bin/tic -x -o ~/.terminfo etc/terminfo/xterm-ghostty.terminfo

.PHONY: claude
claude:
	./scripts/claude

# 未インストールか、更新がある場合だけ、ビルドしてインストールする
.PHONY: monaca-ime
monaca-ime: bootstrap
	GHQ_ROOT="$(GHQ_ROOT)" ./scripts/install_from_source monaca-ime install \
		"$(HOME)/Library/Input Methods/MonacaIME.app/Contents/MacOS/MonacaIME"

# 環境変数 LOCAL_CODESIGN_IDENTITY の証明書で署名する。未設定ならアドホック署名になる
# NOTE: make install は終了させるだけなので、起動し直す make run を使う
railgun: APP_NAME := Railgun
pitta: APP_NAME := Pitta
patan: APP_NAME := Patan
shutatan: APP_NAME := Shutatan
arep: APP_NAME := Arep
penpoink: APP_NAME := Penpoink
.PHONY: railgun pitta patan shutatan arep penpoink
railgun pitta patan shutatan arep penpoink: bootstrap
	GHQ_ROOT="$(GHQ_ROOT)" $(if $(LOCAL_CODESIGN_IDENTITY),CODESIGN_IDENTITY="$(LOCAL_CODESIGN_IDENTITY)") \
		./scripts/install_from_source $@ run \
		/Applications/$(APP_NAME).app/Contents/MacOS/$(APP_NAME)
