#!/usr/bin/env zsh

# [railgun]
# title = "GHE"
# packageName = "GHE"
# icon = "🚀"
# description = "Open GHE Org/Repository page"
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "Org" },
#   { placeholder = "Repository", optional = true },
# ]

if [ -z "$GHE_BASE_URL" ]; then
  echo "Error: GHE_BASE_URL not set."
  exit 1
fi

open "$GHE_BASE_URL/${1}/${2}"
