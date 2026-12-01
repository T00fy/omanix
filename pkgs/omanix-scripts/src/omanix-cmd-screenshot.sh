#!/usr/bin/env bash

# Arguments: Mode [smart|region|windows|fullscreen] | Dest [file|clipboard]

if [[ -f ~/.config/user-dirs.dirs ]]; then
  source ~/.config/user-dirs.dirs
  OUTPUT_DIR="${OMARCHY_SCREENSHOT_DIR:-${XDG_PICTURES_DIR:-$HOME/Pictures}}"
else
  OUTPUT_DIR="$HOME/Pictures"
fi

if [[ ! -d "$OUTPUT_DIR" ]]; then
  notify-send "Screenshot directory does not exist: $OUTPUT_DIR" -u critical -t 3000
  mkdir -p "$OUTPUT_DIR"
fi

# Pressing the bind again while picking cancels.
pkill -x slurp && exit 0

MODE="${1:-smart}"
DEST="${2:-file}"

FREEZE_PID=""
SHOT=""
cleanup() {
  [[ -n $FREEZE_PID ]] && kill "$FREEZE_PID" 2>/dev/null
  [[ -n $SHOT ]] && rm -f "$SHOT"
}
trap cleanup EXIT

# grim must run while the freeze is still up: ephemeral surfaces (tooltips,
# popups, hover states) vanish as soon as slurp grabs the pointer, so only the
# frozen frame still shows them.
{
  read -r FREEZE_PID
  read -r SELECTION
} < <(omanix-capture-region "$MODE" --keep-freeze)

[[ -n $SELECTION ]] || exit 0

SHOT=$(mktemp --tmpdir="${XDG_RUNTIME_DIR:-/tmp}" omanix-screenshot-XXXXXX.png)
grim -g "$SELECTION" "$SHOT" || exit 1

[[ -n $FREEZE_PID ]] && kill "$FREEZE_PID" 2>/dev/null
FREEZE_PID=""

# Open Satty on the monitor under the cursor.
hyprctl dispatch 'hl.dsp.focus({monitor = "+0"})' >/dev/null 2>&1

if [[ "$DEST" == "file" ]]; then
  # Satty's config handles early-exit, actions-on-enter, save-after-copy,
  # copy-command and output-filename.
  satty --filename "$SHOT"
else
  wl-copy --type image/png <"$SHOT"
  notify-send "Screenshot copied to clipboard"
fi
