# Changelog

## 0.2.2

- Redesigned success sound as a bright, rising three-note confirmation.
- Redesigned error sound as a lower, descending two-pulse warning.
- `xbox-sound test` now auditions success and error back-to-back; individual cues can be tested separately.
- Audio playback now falls back across installed players if the first available player fails.
- Test mode reports which player accepted the cue, or gives a clear diagnostic when playback fails.
- Added explicit test coverage for success/error dispatch and audio-player fallback.


## 0.2.1

- Fixed a false schema-detection failure in the installer on systems where `grep -q` could close the `gsettings list-schemas` pipe early.
- Improved the error message when GNOME settings schemas cannot be read or the GNOME Terminal profile-list schema is genuinely missing.
- Kept installation scoped to the current user; no package installation or administrator privileges are required.

## 0.2.0

- Added an alien, two-line XENOS Bash prompt and a small terminal startup banner.
- Added three original synthesized WAV cues (startup, success, error).
- Added `xbox-sound` controls with subtle, errors-only, full, and off modes.
- Added reversible `.bashrc` integration and cleanup.
- Added tests for prompt initialization, audio dispatch, shell syntax, WAV format, and mocked install/uninstall behavior.

## 0.1.0

- Initial GNOME Terminal color profile and reversible installer.
