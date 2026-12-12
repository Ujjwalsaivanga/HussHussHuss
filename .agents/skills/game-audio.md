# Game Audio Skill (`game-audio`)

## Purpose
Guides audio integration for the **Butterfly Effect** prototype so that every sound cue follows the project's atmospheric progression:
- **Early game:** Warm, inviting ambient music (`calm.ogg`) and gentle UI/footstep sounds.
- **Escalation:** Subtle unsettling drone (`unsettling.ogg`) and environmental creaks/rumbles (`rumble.wav`).
- **Chase / High Tension:** Intense music (`chase.ogg`) and counterpart footsteps/voice cues.

## Asset Directory Contract
Place custom audio files in the following paths. The engine (`src/audio.js`) automatically loads real files if present and falls back to procedural Web Audio API synthesis if a file is not yet provided:

- `assets/audio/music/`
  - `calm.ogg` — Early-game warm exploration loop
  - `unsettling.ogg` — Post-miniature / post-gravity exploration loop
  - `chase.ogg` — High-tension sequence loop
- `assets/audio/sfx/ui/`
  - `interact.wav`, `success.wav`, `fail.wav`
- `assets/audio/sfx/world/`
  - `glass_shatter.wav`, `door_open.wav`, `knock.wav`, `flicker.wav`
- `assets/audio/sfx/story/`
  - `clang.wav`, `rumble.wav`, `evil_laugh.wav`
- `assets/audio/sfx/footsteps/`
  - `player_run.wav`, `counterpart_walk.wav`
- `assets/audio/voice/`
  - `darling_hide.wav`, `know_youre_in_there.wav`

## Rules
1. Never interrupt player movement, dialogue, or task panels with periodic ambient audio/light cues.
2. Log every external audio asset in `CREDITS.md` with its source and license.
