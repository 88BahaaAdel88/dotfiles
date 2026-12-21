#!/bin/bash

# Variables
USERNAME="b4haa7"
API_URL="https://codeforces.com/api/user.status?handle=$USERNAME"

# Count accepted submissions since local midnight.
set -o pipefail
if streak=$(curl -fs --max-time 10 "$API_URL" |
    jq -er --argjson start "$(date -d 00:00 +%s)" '
        select(.status == "OK") | [.result[] |
        select(.verdict == "OK" and .creationTimeSeconds >= $start)] | length'); then
    echo "$streak 󰈸"
else
    echo "*** 󰈸"
fi
