#!/usr/bin/env bash
set -eu

# Keep the tracker's default path, but never redirect through a shared filename.
case ${1:-} in
    0|1) ;;
    *) exit 2 ;;
esac
flag=${ZENTRACK_AFK_FLAG:-/tmp/zentrack_afk}
tmp=$(mktemp -- "$flag.XXXXXXXX")
trap 'rm -f -- "$tmp"' EXIT
printf '%s\n' "$1" > "$tmp"
mv -fT -- "$tmp" "$flag"
pkill -RTMIN+10 waybar
