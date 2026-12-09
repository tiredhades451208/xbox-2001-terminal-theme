#!/usr/bin/env bash
set -euo pipefail

THEME_NAME="Xbox 2001"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/xbox-2001-terminal"
STATE_FILE="$STATE_DIR/profile-id"
PREVIOUS_FILE="$STATE_DIR/previous-default"
CREATED_BASHRC_FILE="$STATE_DIR/created-bashrc"
PROFILE_HOOK_BEGIN="# >>> Xbox 2001 Terminal Theme (managed) >>>"
PROFILE_HOOK_END="# <<< Xbox 2001 Terminal Theme (managed) <<<"
PROFILE_BLOCK=$(cat <<'HOOK'
# >>> Xbox 2001 Terminal Theme (managed) >>>
if [[ $- == *i* && -f "${XDG_DATA_HOME:-$HOME/.local/share}/xbox-2001-terminal/xbox-prompt.bash" ]]; then
  source "${XDG_DATA_HOME:-$HOME/.local/share}/xbox-2001-terminal/xbox-prompt.bash"
fi
# <<< Xbox 2001 Terminal Theme (managed) <<<
HOOK
)
BASHRC="$HOME/.bashrc"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/xbox-2001-terminal"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/xbox-2001-terminal"
PROFILES_SCHEMA="org.gnome.Terminal.ProfilesList"
PROFILE_SCHEMA="org.gnome.Terminal.Legacy.Profile"

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

command -v gsettings >/dev/null 2>&1 || fail "gsettings is missing. This installer targets GNOME Terminal on Linux Mint Cinnamon."
command -v gnome-terminal >/dev/null 2>&1 || fail "GNOME Terminal was not found. This release targets GNOME Terminal (normally Mint Cinnamon)."
command -v dconf >/dev/null 2>&1 || fail "dconf is missing. Install the dconf-cli package and retry."
command -v python3 >/dev/null 2>&1 || fail "Python 3 is required to safely read the existing profile list."
command -v install >/dev/null 2>&1 || fail "The install utility is required."

# Do not pipe gsettings directly into grep -q while `pipefail` is enabled.
# grep may exit as soon as it finds a match, which can make gsettings receive
# SIGPIPE and cause a false 'schema not found' result. Capture the full output
# first, then search the captured text.
if ! SCHEMA_LIST=$(gsettings list-schemas 2>/dev/null); then
  fail "Could not read GNOME settings schemas. Check that your desktop settings service is available."
fi
if ! grep -Fx -- "$PROFILES_SCHEMA" <<<"$SCHEMA_LIST" >/dev/null; then
  fail "GNOME Terminal profile settings were not found (missing schema: $PROFILES_SCHEMA). Confirm that GNOME Terminal is installed and try again."
fi

[[ -d "$(dirname "$0")/sounds" ]] || fail "The sounds directory is missing. Extract the complete ZIP archive before installing."
[[ -f "$(dirname "$0")/xbox-prompt.bash" ]] || fail "The Bash prompt integration is missing from this package."

install_assets() {
  mkdir -p "$DATA_DIR" "$CONFIG_DIR"
  install -m 0644 "$(dirname "$0")/xbox-prompt.bash" "$DATA_DIR/xbox-prompt.bash"
  mkdir -p "$DATA_DIR/sounds"
  install -m 0644 "$(dirname "$0")/sounds/startup.wav" "$DATA_DIR/sounds/startup.wav"
  install -m 0644 "$(dirname "$0")/sounds/success.wav" "$DATA_DIR/sounds/success.wav"
  install -m 0644 "$(dirname "$0")/sounds/error.wav" "$DATA_DIR/sounds/error.wav"
  if [[ ! -f "$CONFIG_DIR/sound-mode" ]]; then
    printf 'subtle\n' > "$CONFIG_DIR/sound-mode"
  fi
}

install_bash_hook() {
  if [[ ! -e "$BASHRC" ]]; then
    : > "$BASHRC"
    printf 'yes\n' > "$CREATED_BASHRC_FILE"
  fi
  if ! grep -Fq "$PROFILE_HOOK_BEGIN" "$BASHRC"; then
    printf '\n%s\n' "$PROFILE_BLOCK" >> "$BASHRC"
  fi
}

# Re-running the installer refreshes assets and repairs the shell hook.
if [[ -s "$STATE_FILE" ]]; then
  EXISTING_ID=$(<"$STATE_FILE")
  if [[ "$EXISTING_ID" =~ ^[0-9a-fA-F-]{36}$ ]]; then
    EXISTING_PATH="/org/gnome/terminal/legacy/profiles:/:${EXISTING_ID}/"
    if dconf list "$EXISTING_PATH" 2>/dev/null | grep -q '^visible-name$'; then
      install_assets
      install_bash_hook
      gsettings set "$PROFILES_SCHEMA" default "'$EXISTING_ID'"
      printf 'The %s profile was refreshed and set as default.\n' "$THEME_NAME"
      printf 'Open a new terminal window to load the alien prompt and sound cues.\n'
      exit 0
    fi
  fi
fi

CURRENT_DEFAULT=$(gsettings get "$PROFILES_SCHEMA" default | tr -d "'")
CURRENT_LIST=$(gsettings get "$PROFILES_SCHEMA" list)
PROFILE_ID=$(python3 -c 'import uuid; print(uuid.uuid4())')

NEW_LIST=$(python3 - "$CURRENT_LIST" "$PROFILE_ID" <<'PY'
import re, sys
raw, new_id = sys.argv[1:]
ids = re.findall(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}", raw)
if new_id not in ids:
    ids.append(new_id)
print("[" + ", ".join("'" + item + "'" for item in ids) + "]")
PY
)

PROFILE_PATH="/org/gnome/terminal/legacy/profiles:/:${PROFILE_ID}/"
PROFILE_SETTINGS="${PROFILE_SCHEMA}:${PROFILE_PATH}"

rollback_partial_install() {
  local status=$?
  local created_bashrc=0
  [[ -f "$CREATED_BASHRC_FILE" ]] && created_bashrc=1
  trap - ERR
  if [[ -n "${PROFILE_ID:-}" ]]; then
    gsettings set "$PROFILES_SCHEMA" list "$CURRENT_LIST" >/dev/null 2>&1 || true
    dconf reset -f "$PROFILE_PATH" >/dev/null 2>&1 || true
  fi
  if [[ -f "$BASHRC" ]]; then
    python3 - "$BASHRC" "$PROFILE_HOOK_BEGIN" "$PROFILE_HOOK_END" <<'PY' >/dev/null 2>&1 || true
from pathlib import Path
import sys
path = Path(sys.argv[1]); text = path.read_text(errors="replace")
start, end = sys.argv[2:]
while start in text and end in text:
    a = text.index(start); b = text.index(end, a) + len(end)
    text = text[:a] + text[b:]
path.write_text(text)
PY
  fi
  rm -rf -- "$DATA_DIR" "$STATE_DIR" >/dev/null 2>&1 || true
  if (( created_bashrc == 1 )) && [[ -f "$BASHRC" ]] && ! grep -q '[^[:space:]]' "$BASHRC"; then
    rm -f -- "$BASHRC" >/dev/null 2>&1 || true
  fi
  exit "$status"
}
trap rollback_partial_install ERR

mkdir -p "$STATE_DIR"
printf '%s\n' "$PROFILE_ID" > "$STATE_FILE"
printf '%s\n' "$CURRENT_DEFAULT" > "$PREVIOUS_FILE"

# Register the new profile without changing or deleting existing profiles.
gsettings set "$PROFILES_SCHEMA" list "$NEW_LIST"

set_profile() {
  local key="$1" value="$2"
  gsettings set "$PROFILE_SETTINGS" "$key" "$value"
}

set_profile visible-name "'Xbox 2001'"
set_profile use-theme-colors false
set_profile use-system-font false
set_profile font "'Monospace 11'"
set_profile background-color "'#050A06'"
set_profile foreground-color "'#D9F4D1'"
set_profile palette "['#081108', '#D96770', '#7CFC00', '#D9D86B', '#6DBBFF', '#B69AFF', '#58D6B5', '#D5E8CE', '#344A32', '#FF8990', '#B2FF55', '#F3EF91', '#9BD4FF', '#D3BFFF', '#8AFADE', '#F3FFF0']"
set_profile bold-color-same-as-fg false
set_profile bold-color "'#B2FF55'"
set_profile cursor-colors-set true
set_profile cursor-background-color "'#9BF00B'"
set_profile cursor-foreground-color "'#081108'"
set_profile cursor-shape "'block'"
set_profile cursor-blink-mode "'off'"
set_profile highlight-colors-set true
set_profile highlight-background-color "'#29451C'"
set_profile highlight-foreground-color "'#F3FFF0'"
set_profile scrollback-lines 20000
set_profile scrollback-unlimited false
set_profile audible-bell false

install_assets
install_bash_hook

gsettings set "$PROFILES_SCHEMA" default "'$PROFILE_ID'"

printf '\nInstalled: %s\n' "$THEME_NAME"
printf 'Your previous terminal profile was preserved.\n'
printf 'Your ~/.bashrc received one clearly marked, reversible theme hook.\n'
printf 'The alien prompt and subtle sound mode load in new interactive Bash sessions.\n'
printf 'Try: xbox-sound test   |   xbox-sound mode off\n'
printf 'To undo everything, run ./uninstall.sh\n'
trap - ERR
printf '\nOpening a new terminal window with the theme...\n'
gnome-terminal --profile="$THEME_NAME" >/dev/null 2>&1 &
