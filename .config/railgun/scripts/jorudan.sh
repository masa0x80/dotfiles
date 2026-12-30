#!/usr/bin/env zsh

# [railgun]
# title = "Transfer norikae"
# packageName = "Jorudan"
# icon = "🚂"
# description = "Open transfer guide"
# author = "KIMURA Masayuki"
# arguments = [
#   { placeholder = "駅1", optional = true },
#   { placeholder = "駅2", optional = true },
# ]

open "https://www.jorudan.co.jp/norikae/cgi/nori.cgi?eki1=$1&eki2=$2"
