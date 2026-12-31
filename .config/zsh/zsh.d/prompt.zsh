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

# Rex のタブ名を、$(current_dir) が A/B のときに「B ‹ A」とする
# OSC のタイトルを使うとツールバーやペインヘッダーの表示まで変わるので、タブ（Rex の window）のラベルだけを書き換える
if [[ $TERM_PROGRAM == rex && -n $REX_BLOCK ]] && (( ${+commands[rex]} )); then
  _rex_tab_precmd() {
    # current_dir は git を叩くので CWD が変わったときだけ計算し直す
    [[ $PWD == "$_rex_tab_last_pwd" ]] && return
    _rex_tab_last_pwd=$PWD
    local dir=$(current_dir 2>/dev/null)
    local label=${dir#*/} parent=${dir%%/*}
    [[ -n $label && -n $parent ]] && label+=" ‹ $parent"
    label=${${label:-$dir}//[[:cntrl:]]/}
    [[ -n $label && $label != "$_rex_tab_label" ]] || return
    _rex_tab_label=$label
    (rex window rename "$label" &) >/dev/null 2>&1
  }
  add-zsh-hook precmd _rex_tab_precmd

  # タブ名の先頭に左から何番目かを付ける常駐プロセスを起動する（動いていれば何もしない）
  (( ${+commands[rex-tab-numbers]} )) && (rex-tab-numbers &!) >/dev/null 2>&1
  # 直前のペインに戻る prefix+ctrl+s のために、選択したペインの履歴を記録する常駐プロセスも起動する
  (( ${+commands[rex-tab-history]} )) && (rex-tab-history &!) >/dev/null 2>&1
fi
