#!/usr/bin/env zsh

# [railgun]
# title = "Add bookmark ;ab"
# packageName = "Obsidian Bookmarks"
# icon = "🔖"
# description = "Save the web page as a bookmark in Obsidian"
# author = "KIMURA Masayuki"

CURRENT_DIR=$(
  cd "$(dirname "$0")" || exit
  pwd
)
source "$CURRENT_DIR/utils/_fetch_url_and_page_title"

: ${BOOKMARKS_DIR:=$SCRAPBOOK_DIR/bookmarks}
FILENAME=$(rg -l "^# \[.*\]\(${url:q}\)" $BOOKMARKS_DIR)
if [ "$?" -eq 0 ]; then
  echo "ブックマーク済みです"
else
  DATE=$(date +%Y-%m-%d)
  TIME=$(date +%H%M%S)
  FILENAME="${BOOKMARKS_DIR}/${DATE//-}${TIME}.md"

  echo "# [$title]($url) #bookmark" > $FILENAME
fi

open "obsidian://open?vault=${SCRAPBOOK_DIR:t}&file=${FILENAME:t:r}"
