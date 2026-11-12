#!/usr/bin/env bash

# Find connected bluetooth audio card
BT_CARD=$(pactl list cards short | awk '/bluez_card/ {print $2; exit}')

if [ -n "$BT_CARD" ]; then
    CURRENT_PROFILE=$(pactl list cards | awk -v card="$BT_CARD" '
        $0 ~ card {in_card=1; next}
        in_card && /^Card / {exit}
        in_card && /Active Profile:/ {print $3; exit}
    ')

    if [[ "$CURRENT_PROFILE" =~ headset ]]; then
        # Switch BT headset to High-Fidelity A2DP & use Laptop Internal Mic
        pactl set-card-profile "$BT_CARD" a2dp-sink 2>/dev/null || \
        pactl set-card-profile "$BT_CARD" a2dp-sink-aac 2>/dev/null || \
        pactl set-card-profile "$BT_CARD" a2dp-sink-sbc 2>/dev/null

        ALSA_SOURCE=$(pactl list sources short | awk '/alsa_input/ {print $2; exit}')
        if [ -n "$ALSA_SOURCE" ]; then
            pactl set-default-source "$ALSA_SOURCE"
        fi
        notify-send -u low -t 2500 -i audio-headphones "Audio Mode: High-Fi Music" "Headphones: A2DP Stereo\nMic: Laptop Built-in"
    else
        # Switch BT headset to Headset Mode & use Q20i Mic
        pactl set-card-profile "$BT_CARD" headset-head-unit 2>/dev/null || \
        pactl set-card-profile "$BT_CARD" headset-head-unit-msbc 2>/dev/null

        sleep 0.4
        BT_SOURCE=$(pactl list sources short | awk '/bluez_input/ {print $2; exit}')
        if [ -n "$BT_SOURCE" ]; then
            pactl set-default-source "$BT_SOURCE"
        fi
        notify-send -u low -t 2500 -i audio-headset "Audio Mode: Headset Call" "Headphones: Mono Call Mode\nMic: Soundcore Q20i"
    fi
else
    # Fallback when wired or no BT headset: cycle available physical sources
    mapfile -t SOURCES < <(
        wpctl status | awk '
            /Sources:/ { in_sources=1; next }
            /Filters:/ { if (in_sources) exit }
            in_sources && /^[[:space:]]*│?[[:space:]]*\*?[[:space:]]*[0-9]+\./ {
                line=$0
                sub(/^[^0-9]*/, "", line)
                match(line, /^[0-9]+/)
                print substr(line, RSTART, RLENGTH)
            }
        '
    )
    if [ "${#SOURCES[@]}" -ge 2 ]; then
        CURRENT=$(wpctl status | awk '
            /Sources:/ { in_sources=1; next }
            /Filters:/ { if (in_sources) exit }
            in_sources && /\*/ {
                line=$0
                sub(/^[^0-9]*/, "", line)
                match(line, /^[0-9]+/)
                print substr(line, RSTART, RLENGTH)
                exit
            }
        ')
        CURRENT_INDEX=0
        for i in "${!SOURCES[@]}"; do
            if [ "${SOURCES[$i]}" = "$CURRENT" ]; then
                CURRENT_INDEX=$i
                break
            fi
        done
        NEXT_INDEX=$(( (CURRENT_INDEX + 1) % ${#SOURCES[@]} ))
        wpctl set-default "${SOURCES[$NEXT_INDEX]}"
        DESC=$(wpctl inspect "${SOURCES[$NEXT_INDEX]}" 2>/dev/null | awk -F '"' '/node.description/ {print $2; exit}')
        notify-send -u low -t 2500 -i audio-input-microphone "Microphone Switched" "${DESC:-Source ${SOURCES[$NEXT_INDEX]}}"
    else
        notify-send -u low -t 2500 -i audio-input-microphone "Microphone" "Laptop Internal Mic Active"
    fi
fi

# Refresh Waybar microphone module
pkill -RTMIN+8 waybar 2>/dev/null || true
