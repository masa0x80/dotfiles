#!/usr/bin/env zsh

# [railgun]
# title = "B! entry page"
# packageName = "Hatena Bookmark"
# icon = "images/bookmark-logo.png"
# description = "Jump to B! entry page about current page."
# author = "KIMURA Masayuki"

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

open "https://b.hatena.ne.jp/entry/s/${url//*:\/\//}"
