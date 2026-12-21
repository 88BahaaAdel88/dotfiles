#!/usr/bin/env bash
out=$(/home/bahaa/Projects/ticktick-timer/ticktick-timer/run.sh --waybar 2>/dev/null) || exit 0
[ -z "$out" ] && exit 0

jq -r '.text // empty' <<< "$out"
