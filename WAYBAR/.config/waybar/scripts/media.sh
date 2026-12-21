#!/usr/bin/env bash

# Check if playerctl is installed
if ! command -v playerctl >/dev/null 2>&1; then
    echo '{"text":"󰎆 No media","tooltip":"playerctl is not installed","class":"none"}'
    exit 0
fi

STATE_FILE="${XDG_RUNTIME_DIR:-/run/user/$UID}/waybar_active_player"

# Query each player once. Prefer playing, sticky paused, dedicated paused,
# any paused, then the first available player.
last_player=""
if [[ -r "$STATE_FILE" ]]; then
    last_player=$(<"$STATE_FILE")
fi
first="" paused="" dedicated="" sticky="" playing=""
declare -A statuses
while IFS= read -r player; do
    [[ -n "$player" ]] || continue
    first=${first:-$player}
    statuses["$player"]=$(playerctl -p "$player" status 2>/dev/null)
    case "${statuses[$player]}" in
        Playing) playing=$player; break ;;
        Paused)
            paused=${paused:-$player}
            [[ "$player" == "$last_player" ]] && sticky=$player
            case "$player" in
                spotify*|mpv*|vlc*|cider*|amberol*|rhythmbox*|audacious*)
                    dedicated=${dedicated:-$player} ;;
            esac
            ;;
    esac
done < <(playerctl -l 2>/dev/null)

CHOSEN_PLAYER=${playing:-${sticky:-${dedicated:-${paused:-$first}}}}
if [[ -n "$CHOSEN_PLAYER" && "$CHOSEN_PLAYER" != "$last_player" ]]; then
    printf '%s\n' "$CHOSEN_PLAYER" > "$STATE_FILE"
fi

case "${1#--}" in
    play-pause|next|previous)
        args=()
        [[ -n "$CHOSEN_PLAYER" ]] && args=(-p "$CHOSEN_PLAYER")
        playerctl "${args[@]}" "${1#--}"
        pkill -RTMIN+9 waybar 2>/dev/null
        exit 0
        ;;
esac

STATUS=""
if [[ -n "$CHOSEN_PLAYER" ]]; then
    STATUS=${statuses[$CHOSEN_PLAYER]}
fi

if [[ -z "$STATUS" ]]; then
    echo '{"text":"󰎆 No media","tooltip":"No media playing","class":"none"}'
    exit 0
fi

PLAYER=$(playerctl -p "$CHOSEN_PLAYER" metadata --format '{{playerName}}' 2>/dev/null)
ARTIST=$(playerctl -p "$CHOSEN_PLAYER" metadata --format '{{artist}}' 2>/dev/null)
TITLE=$(playerctl -p "$CHOSEN_PLAYER" metadata --format '{{title}}' 2>/dev/null)
ALBUM=$(playerctl -p "$CHOSEN_PLAYER" metadata --format '{{album}}' 2>/dev/null)

# Clean and format track title
if [[ -n "$ARTIST" && -n "$TITLE" ]]; then
    TRACK="$ARTIST - $TITLE"
elif [[ -n "$TITLE" ]]; then
    TRACK="$TITLE"
elif [[ -n "$ARTIST" ]]; then
    TRACK="$ARTIST"
else
    TRACK=""
fi

# Clean leading/trailing hyphens or whitespace
TRACK=$(echo "$TRACK" | sed -e 's/^[[:space:]-]*//' -e 's/[[:space:]-]*$//')

# Build tooltip
TOOLTIP_LINES=()
if [[ -n "$PLAYER" ]]; then
    TOOLTIP_LINES+=("Player: $PLAYER")
fi
TOOLTIP_LINES+=("Status: $STATUS")
if [[ -n "$TITLE" ]]; then
    TOOLTIP_LINES+=("Title: $TITLE")
fi
if [[ -n "$ARTIST" ]]; then
    TOOLTIP_LINES+=("Artist: $ARTIST")
fi
if [[ -n "$ALBUM" ]]; then
    TOOLTIP_LINES+=("Album: $ALBUM")
fi

TOOLTIP=$(printf "%s\n" "${TOOLTIP_LINES[@]}")

case "$STATUS" in
    "Playing")
        CLASS="playing"
        if [[ -n "$TRACK" ]]; then
            TEXT="󰐊 $TRACK"
        else
            TEXT="󰐊 Playing"
        fi
        ;;
    "Paused")
        CLASS="paused"
        if [[ -n "$TRACK" ]]; then
            TEXT="󰏤 Paused · $TRACK"
        else
            TEXT="󰏤 Paused"
        fi
        ;;
    "Stopped")
        CLASS="stopped"
        if [[ -n "$TRACK" ]]; then
            TEXT="󰓛 Stopped · $TRACK"
        else
            TEXT="󰓛 Stopped"
        fi
        ;;
    *)
        CLASS="none"
        TEXT="󰎆 No media"
        ;;
esac

jq -nc \
    --arg text "$TEXT" \
    --arg tooltip "$TOOLTIP" \
    --arg class "$CLASS" \
    '{"text": $text, "tooltip": $tooltip, "class": $class}'
