#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
bash -n "$ROOT/install.sh"
bash -n "$ROOT/uninstall.sh"
bash -n "$ROOT/xbox-prompt.bash"
bash -n "$ROOT/tests/test-prompt.sh"
bash -n "$ROOT/tests/test-install-uninstall.sh"
python3 - "$ROOT" <<'PY'
import sys, wave
from pathlib import Path
root = Path(sys.argv[1])
for name in ("startup.wav", "success.wav", "error.wav"):
    path = root / "sounds" / name
    with wave.open(str(path), "rb") as wav:
        assert wav.getnchannels() == 1, (name, wav.getnchannels())
        assert wav.getsampwidth() == 2, (name, wav.getsampwidth())
        assert wav.getframerate() == 44100, (name, wav.getframerate())
        assert wav.getnframes() > 1000, (name, wav.getnframes())
print("WAV asset checks passed.")
PY
"$ROOT/tests/test-prompt.sh"
"$ROOT/tests/test-install-uninstall.sh"
printf 'Shell syntax and package checks passed.\n'
