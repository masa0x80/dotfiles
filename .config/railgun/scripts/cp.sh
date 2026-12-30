#!/usr/bin/env zsh

# [railgun]
# title = "Copy Current Page URL (PlantUML) ;cp"
# packageName = "Clipboard"
# icon = "📋"
# description = "This script copies URL of currently opened page into clipboard."
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "trimmedTitle", optional = true, choices = [{ title = "trimmedTitle", value = "trim" }, { title = "rawTitle", value = "raw" }] },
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
TARGET_BROWSER="${2:-$TARGET_BROWSER}"
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

if [ "$1" = "raw" ]; then
  echo "[[$url $title]]" | pbcopy
else
  echo "[[$url $trimmedTitle]]" | pbcopy
fi
echo "Copy Current Page URL (PlantUML)"
