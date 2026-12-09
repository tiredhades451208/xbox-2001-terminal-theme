#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/xbox-2001-terminal"
STATE_FILE="$STATE_DIR/profile-id"
PREVIOUS_FILE="$STATE_DIR/previous-default"
CREATED_BASHRC_FILE="$STATE_DIR/created-bashrc"
BASHRC="$HOME/.bashrc"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/xbox-2001-terminal"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/xbox-2001-terminal"
PROFILES_SCHEMA="org.gnome.Terminal.ProfilesList"
HOOK_BEGIN="# >>> Xbox 2001 Terminal Theme (managed) >>>"
HOOK_END="# <<< Xbox 2001 Terminal Theme (managed) <<<"

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
command -v gsettings >/dev/null 2>&1 || fail "gsettings is required to remove the GNOME Terminal profile."
command -v dconf >/dev/null 2>&1 || fail "dconf is required to remove the GNOME Terminal profile data."

# Remove only the exact managed block; leave the user's other shell settings intact.
if [[ -f "$BASHRC" ]]; then
  python3 - "$BASHRC" "$HOOK_BEGIN" "$HOOK_END" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
text = path.read_text(errors="replace")
start, end = sys.argv[2:]
while start in text and end in text:
    a = text.index(start)
    b = text.index(end, a) + len(end)
    text = text[:a] + text[b:]
path.write_text(text)
PY
fi

if [[ ! -s "$STATE_FILE" ]]; then
  rm -rf -- "$DATA_DIR" "$CONFIG_DIR"
  printf 'Removed the Xbox 2001 shell integration and sound assets. No installed GNOME profile state was found.\n'
  exit 0
fi

CREATED_BASHRC=0
[[ -f "$CREATED_BASHRC_FILE" ]] && CREATED_BASHRC=1
PROFILE_ID=$(<"$STATE_FILE")
[[ "$PROFILE_ID" =~ ^[0-9a-fA-F-]{36}$ ]] || fail "The saved profile identifier is invalid; refusing to change terminal settings."
CURRENT_DEFAULT=$(gsettings get "$PROFILES_SCHEMA" default | tr -d "'")
CURRENT_LIST=$(gsettings get "$PROFILES_SCHEMA" list)
PREVIOUS_DEFAULT=""
[[ -f "$PREVIOUS_FILE" ]] && PREVIOUS_DEFAULT=$(<"$PREVIOUS_FILE")

NEW_LIST=$(python3 - "$CURRENT_LIST" "$PROFILE_ID" <<'PY'
import re, sys
raw, remove_id = sys.argv[1:]
ids = re.findall(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}", raw)
ids = [item for item in ids if item != remove_id]
print("[" + ", ".join("'" + item + "'" for item in ids) + "]")
PY
)

gsettings set "$PROFILES_SCHEMA" list "$NEW_LIST"
if [[ "$CURRENT_DEFAULT" == "$PROFILE_ID" ]]; then
  RESTORE_ID=""
  if [[ "$PREVIOUS_DEFAULT" =~ ^[0-9a-fA-F-]{36}$ ]] && grep -Fq "$PREVIOUS_DEFAULT" <<<"$NEW_LIST"; then
    RESTORE_ID="$PREVIOUS_DEFAULT"
  else
    RESTORE_ID=$(python3 - "$NEW_LIST" <<'PY'
import re, sys
ids = re.findall(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}", sys.argv[1])
print(ids[0] if ids else "")
PY
)
  fi
  if [[ -n "$RESTORE_ID" ]]; then
    gsettings set "$PROFILES_SCHEMA" default "'$RESTORE_ID'"
  fi
fi

dconf reset -f "/org/gnome/terminal/legacy/profiles:/:${PROFILE_ID}/"
rm -rf -- "$DATA_DIR" "$STATE_DIR" "$CONFIG_DIR"
if (( CREATED_BASHRC == 1 )) && [[ -f "$BASHRC" ]] && ! grep -q '[^[:space:]]' "$BASHRC"; then
  rm -f -- "$BASHRC"
fi
printf 'Removed the Xbox 2001 profile, alien Bash prompt, and sound settings.\n'
printf 'Your other terminal profiles and unrelated ~/.bashrc content were left intact.\n'
