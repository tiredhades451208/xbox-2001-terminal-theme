# Xbox 2001 Terminal Theme

An original Xbox-era-inspired terminal profile for **GNOME Terminal on Linux Mint Cinnamon**, now with an alien-style Bash prompt and optional locally generated sound effects.

This is a theme for existing software, not a new terminal emulator. It uses GNOME Terminal's profile settings and an optional Bash prompt hook.

## What's new in 0.2.2

- Redesigned success cue: a bright, rising three-note confirmation.
- Redesigned error cue: a lower, descending two-pulse warning, deliberately different from success.
- `xbox-sound test` plays success and error one after the other so the difference is easy to hear.
- Test individual sounds with `xbox-sound test success`, `xbox-sound test error`, or `xbox-sound test startup`.
- Audio playback tries other installed players if the first available player cannot play the file, and test mode reports playback problems.

## What's new in 0.2.1

- Fixed installer schema detection so it doesn't incorrectly report missing GNOME Terminal profile settings on Cinnamon systems.

## What's new in 0.2.0

- Two-line `XENOS://user@host` prompt with phosphor-green HUD styling.
- Small `XENOS INTERFACE // NODE-01` startup banner.
- Three original synthesized WAV cues: startup, success, and error.
- Non-intrusive default sound mode: startup cue plus a cue when a command fails.
- `xbox-sound` command to test, inspect, change, or mute sound effects.
- Reversible installer and uninstaller. The installer adds one clearly marked block to `~/.bashrc`; the uninstaller removes only that block.

## Preview

```text
⟦ XENOS INTERFACE // NODE-01 ⟧
LINK: ESTABLISHED  •  SHELL: BASH

╭─⟦ XENOS://operator@mint-node ⟧ ~/projects
╰─⟡ 
```

The actual username, hostname, and current directory are shown dynamically.

## Requirements

- Linux Mint Cinnamon or another desktop using GNOME Terminal
- `gnome-terminal`, `gsettings`, `dconf`, Python 3, and Bash
- For sound playback, at least one of `paplay`, `pw-play`, `aplay`, or `canberra-gtk-play`

Linux Mint MATE and Xfce editions use different terminal applications. This package currently targets GNOME Terminal only.

## Install

1. Extract the archive.
2. Open a terminal in the extracted folder.
3. Run:

   ```bash
   chmod +x install.sh uninstall.sh
   ./install.sh
   ```

4. Open a new terminal window. The installer creates a separate **Xbox 2001** GNOME Terminal profile and sets it as the default.

The installer does not use `sudo`, install packages, access the network, or change system files. Version 0.2.1 also uses a pipe-safe schema check to avoid a false missing-profile-settings error. It adds a clearly marked, reversible hook to `~/.bashrc` so interactive Bash shells can use the themed prompt and sound controls. Your existing prompt configuration is not copied into or replaced by a new shell configuration file; the theme changes `PS1` after your normal `.bashrc` has run.

## Sound controls

The default mode is `subtle`: play one short startup cue when a new interactive shell opens, and play an error cue when a command returns a non-zero exit status.

```bash
xbox-sound test                 # play success, then error
xbox-sound test success         # test only the success sound
xbox-sound test error           # test only the error sound
xbox-sound test startup         # test only the startup sound
xbox-sound status
xbox-sound mode off
xbox-sound mode errors
xbox-sound mode subtle
xbox-sound mode full
```

- `off`: mute all theme sounds.
- `errors`: sound only when a command fails.
- `subtle`: startup cue plus failed-command cue (default).
- `full`: play a distinct success cue after successful commands and a separate error cue after failed commands. This can become noisy.

The success cue is a bright, rising three-note sequence; the error cue is a lower, descending two-pulse warning. The test command ignores the selected mode so you can audition both sounds even while muted or in errors-only mode. Test mode reports which playback program accepted the sound. If playback fails, it explains whether no supported player was found or an installed player could not use the audio session.

A combined audio sample is included at `previews/success-error-preview.wav`.

The WAV files are generated specifically for this theme and stored locally under `~/.local/share/xbox-2001-terminal/sounds/`. Nothing is streamed or downloaded. If no supported WAV player is installed, the theme prints a one-time hint when a cue is requested; install one of the supported players to enable audio.

## Uninstall / rollback

From the extracted project folder, run:

```bash
./uninstall.sh
```

The uninstaller removes only the GNOME Terminal profile created by this package, the theme's managed block in `~/.bashrc`, its local prompt/sound assets, and its sound-mode setting. Other terminal profiles and unrelated `.bashrc` lines are retained.

## Palette

| Role | Hex |
|---|---|
| Background | `#050A06` |
| Foreground | `#D9F4D1` |
| Xbox lime | `#7CFC00` |
| Cursor | `#9BF00B` |
| Selection background | `#29451C` |
| Bright green | `#B2FF55` |
| Deep green-black | `#081108` |
| Muted steel green | `#344A32` |

## Safety and privacy

- No administrator privileges are requested.
- No packages are installed.
- No network requests are made.
- Sound effects are local WAV files; the theme does not record audio.
- Sound playback is configurable and can be disabled at any time.
- Existing GNOME Terminal profiles and unrelated shell configuration are preserved.

## License

MIT. This is an unofficial community-made visual theme inspired by the design language of the original Xbox. It is not affiliated with or endorsed by Microsoft or Xbox. All included sound effects are original synthesized tones created for this project.
