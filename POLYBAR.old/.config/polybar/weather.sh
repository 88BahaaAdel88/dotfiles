#!/bin/bash
set -o pipefail

# Keep the key outside the stowed config and curl's argument list.
key_file="${XDG_CONFIG_HOME:-$HOME/.config}/openweathermap/api-key"
if [[ -r "$key_file" ]] && temp=$(
    tr -d '\r\n' < "$key_file" | curl -fs --max-time 5 --get --data-urlencode 'appid@-' \
        "https://api.openweathermap.org/data/2.5/weather?id=361058&units=metric" |
        jq -er '.main.temp | numbers'
); then
    printf '%.0f°C\n' "$temp"
else
    echo "***"
    exit 1
fi
