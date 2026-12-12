# Game Audio Skill

Audio architecture and implementation guidelines for **HussHussHuss**.

## Directory Layout

- `assets/audio/music/` — Looping background tracks (`calm.ogg`, `unsettling.ogg`, `chase.ogg`)
- `assets/audio/sfx/ui/` — UI feedback (`interact.wav`, `success.wav`, `fail.wav`)
- `assets/audio/sfx/world/` — Environmental SFX (`glass_shatter.wav`, `door_open.wav`, `knock.wav`)
- `assets/audio/sfx/story/` — Scripted story cues (`clang.wav`, `rumble.wav`, `evil_laugh.wav`)
- `assets/audio/sfx/footsteps/` — Movement loops/one-shots (`player_run.wav`, `counterpart_walk.wav`)
- `assets/audio/voice/` — Character voice lines (`darling_hide.wav`, `know_youre_in_there.wav`)

## Design Rules (Aligned with `plan.md`)

- **Gradual escalation:** Start warm and inviting (`calm.ogg`), transition to `unsettling.ogg` as anomalies build, and trigger `chase.ogg` during high-tension sequences.
- **Non-intrusive ambient cues:** Periodic environmental events (such as the ~3-minute light flicker) must never interrupt movement, interactions, dialogue, or task panels.
- **Attribution:** Every audio file added to `assets/audio/` must be logged in `CREDITS.md` with its source and license.
