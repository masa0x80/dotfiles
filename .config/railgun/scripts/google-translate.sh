#!/usr/bin/env zsh

# [railgun]
# title = "Translate entire page"
# packageName = "Google Translate"
# icon = "images/translate-logo.png"
# description = "Translates entire page"
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "Source (auto)", optional = true },
#   { placeholder = "Target (ja)", optional = true },
# ]

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

open "https://translate.google.com/translate?js=n&sl=${1:-auto}&tl=${2:-ja}&u=$url"
