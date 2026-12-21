#!/bin/bash

# Let the user manager own the inhibitor and its child together.
unit=hypr-caffeine.service
if systemctl --user is-active --quiet "$unit"; then
    systemctl --user stop "$unit" || exit 1
    notify-send "☕ Caffeine" "Sleep and lock prevention disabled"
else
    systemd-run --user --quiet --collect --unit="$unit" \
        --property=PartOf=graphical-session.target \
        systemd-inhibit --what=idle:sleep --who=Caffeine \
        --why="Caffeine mode" --mode=block sleep infinity || exit 1
    notify-send "☕ Caffeine" "Sleep and lock prevention enabled"
fi
