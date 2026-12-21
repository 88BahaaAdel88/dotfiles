#!/usr/bin/env bash

# Terminate already running bar instances
# If all your bars have ipc enabled, you can use 
polybar-msg cmd quit
# Otherwise you can use the nuclear option:
# killall -q polybar

# Launch bar1
log="${XDG_RUNTIME_DIR:-/run/user/$UID}/polybar1.log"
echo "---" | tee -a "$log"
polybar main 2>&1 | tee -a "$log" & disown
echo "Bars launched..."
sleep 0.2
xdo lower -N "Polybar"
