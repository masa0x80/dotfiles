# timeoutなどのWARNはプロンプトを汚すので抑制
export STARSHIP_LOG=error

# コマンド実行ごとにプロンプトの顔を「ミ」「彡」で切り替える
# 顔は starship.toml の env_var.STARSHIP_FACE_OK / env_var.STARSHIP_FACE_NG で表示する
_starship_face=ミ
_toggle_starship_face() {
  [[ $_starship_face == ミ ]] && _starship_face=彡 || _starship_face=ミ
}
add-zsh-hook preexec _toggle_starship_face

# 色を character と揃えるため、成功・失敗で別の変数に入れる
# STARSHIP_CMD_STATUS は先に登録された starship の precmd が保存した直前のステータス
_export_starship_face() {
  unset STARSHIP_FACE_OK STARSHIP_FACE_NG
  if (( ${STARSHIP_CMD_STATUS:-0} == 0 )); then
    export STARSHIP_FACE_OK=$_starship_face
  else
    export STARSHIP_FACE_NG=$_starship_face
  fi
}
add-zsh-hook precmd _export_starship_face

_herdr_ws_tool="${XDG_CONFIG_HOME:-$HOME/.config}/herdr/plugins/workspace-tools/ws.zsh"

# pane_id は移動で変わるので、起動時に不変の terminal_id を覚えておく
_herdr_my_terminal_id() {
  if [[ -z $_herdr_terminal_id && -n $HERDR_PANE_ID ]]; then
    _herdr_terminal_id="$("$_herdr_ws_tool" terminal-id "$HERDR_PANE_ID" 2>/dev/null)"
  fi
  [[ -n $_herdr_terminal_id ]]
}

_set_window_name() {
  [[ -n $HERDR_ENV && -x $_herdr_ws_tool ]] || return
  # CWDが変わったときだけ herdr を叩く
  [[ $PWD == "$_herdr_last_pwd" ]] && return
  _herdr_my_terminal_id || return
  _herdr_last_pwd="$PWD"

  # cd では pane.focused が飛ばないので名称変更をここで行う
  ("$_herdr_ws_tool" rename-tab-name "$_herdr_terminal_id" &) >/dev/null 2>&1
  ("$_herdr_ws_tool" rename-space-names &) >/dev/null 2>&1
}
add-zsh-hook precmd _set_window_name

# Rex のタブ名を「プログラム名 + $(current_dir)」にする
# OSC のタイトルを使うとツールバーやペインヘッダーの表示まで変わるので、タブ（Rex の window）のラベルだけを書き換える
if [[ $TERM_PROGRAM == rex && -n $REX_BLOCK ]] && (( ${+commands[rex]} )); then
  # current_dir は git を叩くので CWD が変わったときだけ計算し直す
  _rex_tab_dir() {
    if [[ $PWD != "$_rex_tab_last_pwd" ]]; then
      _rex_tab_last_pwd=$PWD
      _rex_tab_cwd=$(current_dir 2>/dev/null)
    fi
  }
  _rex_tab_rename() {
    local label="${1//[[:cntrl:]]/} $_rex_tab_cwd"
    [[ $label == "$_rex_tab_label" ]] && return
    _rex_tab_label=$label
    (rex window rename "$label" &) >/dev/null 2>&1
  }
  _rex_tab_precmd() {
    _rex_tab_dir
    _rex_tab_rename zsh
  }
  _rex_tab_preexec() {
    _rex_tab_dir
    # 先頭の環境変数代入や sudo などは飛ばしてコマンド名を取る
    local -a words=(${(z)1})
    local w
    for w in $words; do
      [[ $w == *=* || $w == (sudo|env|command|builtin|exec|nohup|time) ]] && continue
      _rex_tab_rename ${w:t}
      return
    done
  }
  add-zsh-hook precmd _rex_tab_precmd
  add-zsh-hook preexec _rex_tab_preexec

  # タブ名の先頭に左から何番目かを付ける常駐プロセスを起動する（動いていれば何もしない）
  (( ${+commands[rex-tab-numbers]} )) && (rex-tab-numbers &!) >/dev/null 2>&1
  # 直前のペインに戻る prefix+ctrl+s のために、選択したペインの履歴を記録する常駐プロセスも起動する
  (( ${+commands[rex-tab-history]} )) && (rex-tab-history &!) >/dev/null 2>&1
fi
