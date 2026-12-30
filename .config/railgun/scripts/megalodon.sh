#!/usr/bin/env zsh

# [railgun]
# title = "Gyotaku [megalodon]"
# packageName = "魚拓"
# icon = "📜"
# author = "KIMURA Masayuki"

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

open "https://megalodon.jp/?url=$url"
