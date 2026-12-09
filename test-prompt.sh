#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home" "$TMP/data/xbox-2001-terminal/sounds" "$TMP/config" "$TMP/bin"
cp "$ROOT"/sounds/{startup,success,error}.wav "$TMP/data/xbox-2001-terminal/sounds/"
cat > "$TMP/bin/paplay" <<'PLAYER'
#!/usr/bin/env bash
printf 'paplay|%s\n' "$(basename "$1")" >> "$XBOX_TEST_LOG"
[[ "${XBOX_FAIL_PAPLAY:-0}" != 1 ]]
PLAYER
cat > "$TMP/bin/pw-play" <<'PLAYER'
#!/usr/bin/env bash
printf 'pw-play|%s\n' "$(basename "$1")" >> "$XBOX_TEST_LOG"
PLAYER
chmod +x "$TMP/bin/paplay" "$TMP/bin/pw-play"
export HOME="$TMP/home"
export XDG_DATA_HOME="$TMP/data"
export XDG_CONFIG_HOME="$TMP/config"
export XBOX_TEST_LOG="$TMP/audio.log"
PATH="$TMP/bin:$PATH" bash --noprofile --norc -i -c '
  PROMPT_COMMAND="existing_prompt_hook"
  source "$1/xbox-prompt.bash"
  [[ "$PS1" == *XENOS* ]]
  [[ "$PROMPT_COMMAND" == "__xbox_2001_prompt_hook; existing_prompt_hook" ]]
  [[ "$(xbox-sound status)" == *subtle* ]]

  # Test command should audition two visibly different cues, regardless of mode.
  xbox-sound test
  xbox-sound test startup

  # In full mode, a successful command and a failed command dispatch different files.
  xbox-sound mode full >/dev/null
  true
  __xbox_2001_prompt_hook
  false
  __xbox_2001_prompt_hook

  # If paplay exists but fails, fall back to PipeWire playback.
  export XBOX_FAIL_PAPLAY=1
  xbox-sound test error

  # Explicit tests work even when normal shell sounds are muted.
  xbox-sound mode off >/dev/null
  xbox-sound test success
' _ "$ROOT" >/dev/null 2>"$TMP/shell.stderr"

# startup: shell startup + explicit startup test
[[ "$(grep -c '^paplay|startup.wav$' "$XBOX_TEST_LOG")" -eq 2 ]]
# success: one direct test + one successful command + one direct test in muted mode
[[ "$(grep -c '^paplay|success.wav$' "$XBOX_TEST_LOG")" -eq 3 ]]
# error: direct test + failed command + failed paplay attempt used to exercise fallback
[[ "$(grep -c '^paplay|error.wav$' "$XBOX_TEST_LOG")" -eq 3 ]]
[[ "$(grep -c '^pw-play|error.wav$' "$XBOX_TEST_LOG")" -eq 1 ]]
printf 'Interactive prompt, distinct success/error cues, test commands, sound modes, and player fallback passed.\n'
