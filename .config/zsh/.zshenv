# プロファイル用設定
# (.zshenvの一番始めに記載すること)
if [ "$ZSHRC_PROFILE" != "" ]; then
  zmodload zsh/zprof && zprof > /dev/null
fi

# NOTE: Do not load global rc files
setopt no_global_rcs

# XDG Base Directory Specification
export XDG_CONFIG_HOME=$HOME/.config
export XDG_CACHE_HOME=$HOME/.cache
export XDG_DATA_HOME=$HOME/.local/share
export XDG_STATE_HOME=$HOME/.local/state

# ghq
export GHQ_ROOT="$HOME/.ghq"

# install_apps でインストールする自作アプリの一覧
export APPS_CONF="$XDG_CONFIG_HOME/install_apps/apps.conf"

# Rex の既定の TERM（xterm-256color）は打ち消し線に対応していないので、Ghostty の terminfo を使う
# NOTE: terminfo は `make terminfo` で ~/.terminfo に入れる（Ghostty のインストールは不要）
#       Neovim の :terminal など、Rex の中で動く別の端末は対象外にする
if [[ $TERM_PROGRAM == rex && $TERM == xterm-256color && -z $NVIM && -r $HOME/.terminfo/78/xterm-ghostty ]]; then
  export TERM="xterm-ghostty"
fi

# zsh
export ZDOTDIR=$XDG_CONFIG_HOME/zsh

# Remove path separator from WORDCHARS
WORDCHARS="${WORDCHARS//[\/=]}"

# golang
export GOPATH=$HOME/go

# RIPGREP
export RIPGREP_CONFIG_PATH=$XDG_CONFIG_HOME/ripgrep/ripgreprc

# XDG Base Directoryに寄せる
export CURL_HOME=$XDG_CONFIG_HOME/curl
export EDITRC=$XDG_CONFIG_HOME/editline/editrc
export NPM_CONFIG_USERCONFIG=$XDG_CONFIG_HOME/npm/npmrc

# rails (for rails server alias)
export RAILS_SERVER_PORT=3000

export GIT_HOOK_DIR="$XDG_CONFIG_HOME/git/hooks"

export HOMEBREW_NO_ANALYTICS=1

export TARGET_BROWSER='Safari'
export JIRA_BASE_URL='https://jira.atlassian.com'

# https://github.com/nivekuil/rip
export GRAVEYARD="$XDG_DATA_HOME/trash"

export AGE_IDENTITY="$HOME/.ssh/age-pq"
export AGE_RECIPIENT="$HOME/.ssh/age-pq.pub"

export CURL_CA_BUNDLE=/opt/homebrew/etc/ca-certificates/cert.pem
export GIT_SSL_CAINFO=/opt/homebrew/etc/ca-certificates/cert.pem

for file (
  # Load .config.local
  $HOME/.config.local/zsh/zshenv(N)
  # Load .zshenv.local
  $HOME/.zshenv.local(N)
) source $file

typeset -U path PATH
path=(
  # mise の shims（非対話シェルや、.zshrc で mise activate が遅延実行されるまでの間に使う）
  $XDG_DATA_HOME/mise/shims(N-/)

  # keg-only
  /opt/homebrew/opt/curl/bin(N-/)
  /opt/homebrew/opt/sqlite/bin(N-/)

  # GNU tools
  /opt/homebrew/opt/gnu-getopt/bin(N-/)
  /opt/homebrew/opt/grep/libexec/gnubin(N-/)
  /opt/homebrew/opt/coreutils/libexec/gnubin(N-/)
  /opt/homebrew/opt/gnu-sed/libexec/gnubin(N-/)
  /opt/homebrew/opt/gnu-tar/libexec/gnubin(N-/)

  # golang
  $GOPATH/bin(N-/)

  /opt/homebrew/bin(N-/)
  /usr/local/bin(N-/)

  $path
)
fpath=(
  $ZDOTDIR/functions(N-/)
  $HOME/.local/share/zsh/site-functions(N-/)
  $fpath
)
# brew shellenv の結果をキャッシュし、Homebrew が更新されたときだけ再生成する
# NOTE: Homebrew のバージョンは git describe で決まるので、HEAD が指す ref ファイルの更新日時で判定する
if (( ${+commands[brew]} )); then
  () {
    local brew_repo=${commands[brew]:A:h:h}
    local cache=$XDG_CACHE_HOME/zsh/brew-shellenv.zsh
    local head version_file
    [[ -r $brew_repo/.git/HEAD ]] && head=$(<$brew_repo/.git/HEAD)
    if [[ $head == ref:* ]]; then
      version_file=$brew_repo/.git/${head#ref: }
      # git gc で packed-refs にまとめられた場合
      [[ -f $version_file ]] || version_file=$brew_repo/.git/packed-refs
    else
      version_file=$brew_repo/.git/HEAD
    fi
    if [[ ! -s $cache || $version_file -nt $cache ]]; then
      [[ -d ${cache:h} ]] || mkdir -p ${cache:h}
      brew shellenv zsh >| $cache
    fi
    [[ $cache.zwc -nt $cache ]] || zcompile $cache
    source $cache
  }
fi

# brew 版より ~/.local/bin の mise を優先する
# NOTE: brew shellenv が /opt/homebrew/bin を PATH の先頭に置くので、その後に追加する
path=($HOME/.local/bin(N-/) $path)

# Pager
(( ${+commands[bat]} )) && export PAGER=bat

# less
export LESS='-RFIX'
