#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home" "$TMP/bin" "$TMP/state"
export HOME="$TMP/home"
export XDG_STATE_HOME="$TMP/state"
export XDG_DATA_HOME="$TMP/home/.local/share"
export XDG_CONFIG_HOME="$TMP/home/.config"
export XBOX_MOCK_STORE="$TMP/store"
mkdir -p "$XBOX_MOCK_STORE"
BASE_ID="11111111-1111-4111-8111-111111111111"
printf '%s\n' "$BASE_ID" > "$XBOX_MOCK_STORE/default"
printf "['%s']\n" "$BASE_ID" > "$XBOX_MOCK_STORE/list"
printf '# user-owned bashrc line\n' > "$HOME/.bashrc"

cat > "$TMP/bin/gsettings" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
store="$XBOX_MOCK_STORE"
case "${1:-}" in
  list-schemas)
    # Emit a longer schema list like a real desktop installation. The target
    # schema appears before many later entries so the installer must capture
    # the complete output rather than relying on a short-circuiting pipe.
    printf '%s\n' org.gnome.Terminal.ProfilesList
    for n in $(seq 1 300); do printf 'org.example.Test.Schema%03d\n' "$n"; done
    ;;
  get)
    schema="$2"; key="$3"
    case "$schema:$key" in
      org.gnome.Terminal.ProfilesList:default) printf "'%s'\n" "$(cat "$store/default")" ;;
      org.gnome.Terminal.ProfilesList:list) cat "$store/list" ;;
      *) printf "'mock-value'\n" ;;
    esac
    ;;
  set)
    schema="$2"; key="$3"; value="${4:-}"
    if [[ "$schema" == org.gnome.Terminal.ProfilesList ]]; then
      case "$key" in
        default) value="${value#\'}"; value="${value%\'}"; printf '%s\n' "$value" > "$store/default" ;;
        list) printf '%s\n' "$value" > "$store/list" ;;
      esac
    elif [[ "$schema" == org.gnome.Terminal.Legacy.Profile:* ]]; then
      uuid=$(sed -n 's#.*profiles:/:\([^/]*\)/.*#\1#p' <<< "$schema")
      [[ -n "$uuid" ]] && : > "$store/profile-$uuid"
    fi
    ;;
  *) printf 'Unexpected gsettings invocation: %s\n' "$*" >&2; exit 2 ;;
esac
MOCK

cat > "$TMP/bin/dconf" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
store="$XBOX_MOCK_STORE"
case "${1:-}" in
  list)
    uuid=$(sed -n 's#.*/profiles:/:\([^/]*\)/.*#\1#p' <<< "${2:-}")
    if [[ -f "$store/profile-$uuid" ]]; then printf 'visible-name\n'; fi
    ;;
  reset)
    path="${3:-}"
    uuid=$(sed -n 's#.*/profiles:/:\([^/]*\)/.*#\1#p' <<< "$path")
    rm -f "$store/profile-$uuid"
    ;;
  *) printf 'Unexpected dconf invocation: %s\n' "$*" >&2; exit 2 ;;
esac
MOCK

cat > "$TMP/bin/gnome-terminal" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
chmod +x "$TMP/bin/gsettings" "$TMP/bin/dconf" "$TMP/bin/gnome-terminal"
PATH="$TMP/bin:$PATH" "$ROOT/install.sh" >/dev/null
[[ -f "$XDG_DATA_HOME/xbox-2001-terminal/xbox-prompt.bash" ]]
[[ -f "$XDG_DATA_HOME/xbox-2001-terminal/sounds/startup.wav" ]]
grep -q 'Xbox 2001 Terminal Theme (managed)' "$HOME/.bashrc"
grep -q 'user-owned bashrc line' "$HOME/.bashrc"
NEW_ID=$(cat "$XDG_STATE_HOME/xbox-2001-terminal/profile-id")
[[ "$(cat "$XBOX_MOCK_STORE/default")" == "$NEW_ID" ]]
PATH="$TMP/bin:$PATH" "$ROOT/uninstall.sh" >/dev/null
[[ ! -e "$XDG_DATA_HOME/xbox-2001-terminal" ]]
[[ ! -e "$XDG_CONFIG_HOME/xbox-2001-terminal" ]]
! grep -q 'Xbox 2001 Terminal Theme (managed)' "$HOME/.bashrc"
grep -q 'user-owned bashrc line' "$HOME/.bashrc"
[[ "$(cat "$XBOX_MOCK_STORE/default")" == "$BASE_ID" ]]
[[ "$(cat "$XBOX_MOCK_STORE/list")" == "['$BASE_ID']" ]]
printf 'Mocked install/uninstall integration passed; original profile and .bashrc content were restored.\n'
