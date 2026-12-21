#!/usr/bin/env bash

CACHE_FILE="${XDG_RUNTIME_DIR:-/run/user/$UID}/hyprlock_weather.cache"
CACHE_TTL=900 # 15 minutes cache

# Check if cache is fresh
if [ -f "$CACHE_FILE" ]; then
    cache_age=$(( $(date +%s) - $(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0) ))
    if [ "$cache_age" -lt "$CACHE_TTL" ]; then
        cat "$CACHE_FILE"
        exit 0
    fi
fi

# Fetch weather with strict 3 second timeout
raw=$(curl -fs --max-time 3 --max-filesize 4096 "https://wttr.in/Alexandria?format=%C%7C%t%7C%l")

# Fallback to cache if request failed or returned error page
IFS='|' read -r condition temp location <<< "$raw"
temp=${temp//[[:space:]+]/}
location=${location%%,*}
if [[ ! $temp =~ ^-?[0-9]+°[CF]$ || ! $location =~ ^[[:alpha:][:space:].-]+$ ]]; then
    [[ ! -f "$CACHE_FILE" ]] || cat "$CACHE_FILE"
    exit 0
fi

# Detect day/night for sun/moon icons
hour=$(date +%H)
is_night=0
if [ "$hour" -lt 6 ] || [ "$hour" -ge 19 ]; then
    is_night=1
fi

case "${condition,,}" in
    *clear*|*sunny*)
        if [ "$is_night" -eq 1 ]; then icon="󰖔"; else icon="󰖙"; fi ;;
    *partly*|*few*)
        if [ "$is_night" -eq 1 ]; then icon="󰼱"; else icon="󰖕"; fi ;;
    *cloud*|*overcast*) icon="󰖐" ;;
    *rain*|*drizzle*|*shower*) icon="󰖖" ;;
    *thunder*) icon="󰖓" ;;
    *snow*|*blizzard*|*sleet*) icon="󰖘" ;;
    *fog*|*mist*|*haze*) icon="󰖑" ;;
    *wind*) icon="󰖝" ;;
    *) icon="󰖐" ;;
esac

output="<span font_size=\"18pt\" foreground=\"#cba6f7\">$icon</span>  <b>$temp</b>\n<span font_size=\"11pt\" foreground=\"#a6adc8\">$location</span>"

echo -e "$output" > "$CACHE_FILE"
cat "$CACHE_FILE"
