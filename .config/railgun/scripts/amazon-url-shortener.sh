#!/usr/bin/env zsh

# [railgun]
# title = "Amazon URL shortener [==]"
# packageName = "Amazon"
# icon = "✂️"
# description = "Amazon URL shortener"
# author = "KIMURA Masayuki"

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

url="$(echo "$url" | sed 's|.*/\(dp/[^/?#]*\).*|https://www.amazon.co.jp/\1|')"
osascript -e "tell application \"$TARGET_BROWSER\" to set URL of active tab of front window to \"$url\""
osascript -e "tell application \"$TARGET_BROWSER\" to activate"
