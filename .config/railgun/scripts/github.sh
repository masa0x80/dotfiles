#!/bin/zsh

# [railgun]
# title = "GitHub"
# packageName = "GitHub"
# icon = "🚀"
# description = "Open GitHub Org/Repository page"
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "Org" },
#   { placeholder = "Repository", optional = true },
# ]

open "https://github.com/${1}/${2}"
