#!/usr/bin/env zsh

# [railgun]
# title = "Reopen Current Page URL ;re"
# packageName = "Browser"
# icon = "🔄"
# description = "This script reopen URL of currently opened page."
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "Safari", optional = true, choices = [
#     { title = "Brave", value = "Brave Browser" },
#     { title = "Chrome", value = "Google Chrome" },
#     { title = "Edge", value = "Microsoft Edge" },
#     "Safari",
#     "Vivaldi",
#   ] },
# ]

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"
open -a "${1:-Microsoft Edge}" "$url"
