# Xbox 2001 Terminal Theme — interactive Bash integration.
# This file is sourced by the managed block added to ~/.bashrc.

[[ $- == *i* ]] || return 0
if [[ -n ${__XBOX_2001_PROMPT_LOADED:-} ]]; then
  return 0
fi
__XBOX_2001_PROMPT_LOADED=1

__XBOX_2001_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/xbox-2001-terminal"
__XBOX_2001_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/xbox-2001-terminal"
__XBOX_2001_SOUND_MODE_FILE="$__XBOX_2001_CONFIG_DIR/sound-mode"

__xbox_2001_sound_mode() {
  local mode="subtle"
  if [[ -r "$__XBOX_2001_SOUND_MODE_FILE" ]]; then
    IFS= read -r mode < "$__XBOX_2001_SOUND_MODE_FILE" || true
  fi
  case "$mode" in
    off|errors|subtle|full) printf '%s' "$mode" ;;
    *) printf 'subtle' ;;
  esac
}

__xbox_2001_play_sound() {
  local cue="$1"
  local announce="${2:-quiet}"
  local file="$__XBOX_2001_DATA_DIR/sounds/$cue.wav"
  local player_found=0
  [[ -r "$file" ]] || {
    if [[ "$announce" == report ]]; then
      printf '[XENOS AUDIO] Missing sound file: %s\n' "$file" >&2
    fi
    return 1
  }

  # Try each installed player until one successfully hands the cue to audio.
  # A present-but-broken paplay must not prevent trying PipeWire or ALSA.
  if command -v paplay >/dev/null 2>&1; then
    player_found=1
    if paplay "$file" >/dev/null 2>&1; then
      [[ "$announce" != report ]] || printf '[XENOS AUDIO] Played %s cue via paplay.\n' "$cue"
      return 0
    fi
  fi
  if command -v pw-play >/dev/null 2>&1; then
    player_found=1
    if pw-play "$file" >/dev/null 2>&1; then
      [[ "$announce" != report ]] || printf '[XENOS AUDIO] Played %s cue via pw-play.\n' "$cue"
      return 0
    fi
  fi
  if command -v aplay >/dev/null 2>&1; then
    player_found=1
    if aplay -q "$file" >/dev/null 2>&1; then
      [[ "$announce" != report ]] || printf '[XENOS AUDIO] Played %s cue via aplay.\n' "$cue"
      return 0
    fi
  fi
  if command -v canberra-gtk-play >/dev/null 2>&1; then
    player_found=1
    if canberra-gtk-play --file="$file" --description="Xbox 2001 $cue sound" >/dev/null 2>&1; then
      [[ "$announce" != report ]] || printf '[XENOS AUDIO] Played %s cue via canberra-gtk-play.\n' "$cue"
      return 0
    fi
  fi

  if [[ "$announce" == report ]]; then
    if (( player_found )); then
      printf '[XENOS AUDIO] A sound player was found, but playback failed. Check the desktop audio session and try: xbox-sound test %s\n' "$cue" >&2
    else
      printf '[XENOS AUDIO] No supported WAV player found. Install paplay, pw-play, or aplay, then retry.\n' >&2
    fi
  elif [[ -z ${__XBOX_2001_AUDIO_HINT_SHOWN:-} ]]; then
    if (( player_found )); then
      printf '\n\033[38;5;180m[XENOS AUDIO] Audio playback failed. Check your desktop audio session.\033[0m\n' >&2
    else
      printf '\n\033[38;5;180m[XENOS AUDIO] No WAV player found. Install paplay, pw-play, or aplay to enable sound cues.\033[0m\n' >&2
    fi
    __XBOX_2001_AUDIO_HINT_SHOWN=1
  fi
  return 1
}

xbox-sound() {
  local action="${1:-status}"
  case "$action" in
    mode)
      local mode="${2:-}"
      case "$mode" in
        off|errors|subtle|full) ;;
        *)
          printf 'Usage: xbox-sound mode {off|errors|subtle|full}\n' >&2
          return 2
          ;;
      esac
      mkdir -p -- "$__XBOX_2001_CONFIG_DIR" || return 1
      printf '%s\n' "$mode" > "$__XBOX_2001_SOUND_MODE_FILE" || return 1
      printf '\033[38;5;82m[XENOS AUDIO] Mode set to %s.\033[0m\n' "$mode"
      ;;
    test)
      local cue="${2:-all}"
      case "$cue" in
        success|error|startup)
          __xbox_2001_play_sound "$cue" report
          ;;
        all)
          printf '[XENOS AUDIO] Testing success, then error.\n'
          __xbox_2001_play_sound success report || return $?
          sleep 0.30
          __xbox_2001_play_sound error report
          ;;
        *)
          printf 'Usage: xbox-sound test [success|error|startup|all]\n' >&2
          return 2
          ;;
      esac
      ;;
    status)
      printf 'Xbox 2001 sound mode: %s\n' "$(__xbox_2001_sound_mode)"
      printf 'Change it with: xbox-sound mode {off|errors|subtle|full}\n'
      ;;
    help|-h|--help)
      printf '%s\n' \
        'xbox-sound status              Show the current sound mode' \
        'xbox-sound test                Play success then error (default)' \
        'xbox-sound test success       Play the positive confirmation cue' \
        'xbox-sound test error         Play the separate warning cue' \
        'xbox-sound test startup       Play the startup cue' \
        'xbox-sound mode subtle         Startup + failed-command cues (default)' \
        'xbox-sound mode errors         Only play a cue when a command fails' \
        'xbox-sound mode full           Play success or error after each command' \
        'xbox-sound mode off            Mute all theme sounds'
      ;;
    *)
      printf 'Unknown action: %s\n' "$action" >&2
      printf 'Run: xbox-sound help\n' >&2
      return 2
      ;;
  esac
}

__xbox_2001_prompt_hook() {
  local command_status=$?
  local mode
  mode="$(__xbox_2001_sound_mode)"
  case "$mode" in
    subtle|errors)
      if (( command_status != 0 )); then
        __xbox_2001_play_sound error quiet
      fi
      ;;
    full)
      if (( command_status == 0 )); then
        __xbox_2001_play_sound success quiet
      else
        __xbox_2001_play_sound error quiet
      fi
      ;;
  esac
  return 0
}

# A compact two-line, alien-console-style prompt. Bash's \[ and \] wrappers
# keep readline cursor positioning correct around ANSI color sequences.
PS1='\[\e[38;5;82m\]╭─⟦ XENOS://\u@\h ⟧\[\e[0m\] \[\e[38;5;70m\]\w\[\e[0m\]\n\[\e[38;5;82m\]╰─⟡\[\e[0m\] '

# Preserve any existing PROMPT_COMMAND (including array form).
__xbox_2001_prompt_decl=$(declare -p PROMPT_COMMAND 2>/dev/null || true)
case "$__xbox_2001_prompt_decl" in
  declare\ -a*|declare\ -ax*)
    PROMPT_COMMAND=("__xbox_2001_prompt_hook" "${PROMPT_COMMAND[@]}")
    ;;
  *)
    PROMPT_COMMAND="__xbox_2001_prompt_hook${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
    ;;
esac
unset __xbox_2001_prompt_decl

# Short boot banner, shown only in interactive Bash sessions.
printf '\n\033[38;5;82m⟦ XENOS INTERFACE // NODE-01 ⟧\033[0m\n\033[38;5;70mLINK: ESTABLISHED  •  SHELL: BASH\033[0m\n\n'

case "$(__xbox_2001_sound_mode)" in
  subtle|full) __xbox_2001_play_sound startup quiet ;;
esac
