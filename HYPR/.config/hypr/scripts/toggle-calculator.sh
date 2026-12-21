#!/usr/bin/env bash

if ! pgrep -x "qalculate-gtk" > /dev/null; then
    nohup qalculate-gtk >/dev/null 2>&1 &
    # If the special workspace isn't currently open, toggle it open
    IS_OPEN=$(hyprctl monitors -j | grep -o '"name": *"special:calculator"' || true)
    if [ -z "$IS_OPEN" ]; then
        hyprctl dispatch 'hl.dsp.workspace.toggle_special("calculator")'
    fi
else
    hyprctl dispatch 'hl.dsp.workspace.toggle_special("calculator")'
fi
