#!/bin/bash

JSON=$(vnstat --json d 1 2>/dev/null)

if [[ -z "$JSON" ]] || ! echo "$JSON" | jq -e '.interfaces | length > 0' >/dev/null 2>&1; then
    echo '{"text":"󰾆 --","tooltip":"vnStat unavailable"}'
    exit 0
fi

printf -v DATE '%(%Y-%m-%d)T' -1
IFS=- read -r YEAR MONTH DAY <<< "$DATE"

# Sum today's rx/tx bytes across all Wi-Fi (wl*) and Ethernet (en*, eth*) interfaces
read -r WIFI_RX_B WIFI_TX_B ETH_RX_B ETH_TX_B < <(
    echo "$JSON" | jq -r --argjson y "$YEAR" --argjson m "$((10#$MONTH))" --argjson d "$((10#$DAY))" '
        def sum_group(re):
            [.interfaces[] | select(.name | test(re)) | .traffic.day[]?
             | select(.date.year == $y and .date.month == $m and .date.day == $d)]
            | [(map(.rx) | add // 0), (map(.tx) | add // 0)];
        (sum_group("^wl") + sum_group("^(en|eth)")) | @tsv
    '
)

TOTAL_RX_B=$((WIFI_RX_B + ETH_RX_B))
TOTAL_TX_B=$((WIFI_TX_B + ETH_TX_B))
TOTAL_B=$((TOTAL_RX_B + TOTAL_TX_B))
WIFI_TOTAL_B=$((WIFI_RX_B + WIFI_TX_B))
ETH_TOTAL_B=$((ETH_RX_B + ETH_TX_B))

format_bytes() {
    awk -v b="$1" '
    BEGIN {
        mib = b / 1048576
        if (mib >= 1024)
            printf "%.2f GiB", mib / 1024
        else
            printf "%.2f MiB", mib
    }'
}

TOTAL=$(format_bytes "$TOTAL_B")
TOTAL_RX=$(format_bytes "$TOTAL_RX_B")
TOTAL_TX=$(format_bytes "$TOTAL_TX_B")
WIFI_TOTAL=$(format_bytes "$WIFI_TOTAL_B")
ETH_TOTAL=$(format_bytes "$ETH_TOTAL_B")

# Warn in tooltip if an active Wi-Fi/Ethernet interface is not yet tracked by vnStat
TRACKED=$(echo "$JSON" | jq -r '.interfaces[].name')
UNTRACKED=()
for path in /sys/class/net/*; do
    iface=${path##*/}
    if [[ "$iface" =~ ^(wl|en|eth) ]] && [[ "$(<"$path/operstate")" == "up" ]]; then
        if ! grep -qxF "$iface" <<< "$TRACKED"; then
            UNTRACKED+=("$iface")
        fi
    fi
done

TOOLTIP="Today ($DATE)

󰍛 Total:    $TOTAL
󰁅 Download: $TOTAL_RX
󰁆 Upload:   $TOTAL_TX

󰤨 Wi-Fi:    $WIFI_TOTAL
󰈀 Ethernet: $ETH_TOTAL"
if (( ${#UNTRACKED[@]} > 0 )); then
    TOOLTIP+="

⚠ Untracked: ${UNTRACKED[*]}"
fi

jq -nc --arg text "󰾆 $TOTAL" --arg tooltip "$TOOLTIP" '{text: $text, tooltip: $tooltip}'
