# Audio Architecture Patterns

## 1. Bus Hierarchy
- `Master`
  - `Music` (crossfades, 4 dB ducking when task panel is open)
  - `SFX`
    - `UI` (high priority)
    - `World` (medium priority)
    - `Story` (high priority — clang, rumble, evil laugh)
    - `Footsteps` (low priority — first to be stolen if pool is full)
  - `Voice` (high priority)

## 2. Pre-Allocated Pool & Voice Stealing
- Allocate **10** audio players at startup on the main thread.
- When all 10 are busy, steal the lowest-priority active player (e.g. `Footsteps` before `World`, never steal `Voice`/`UI`/`Story`).

## 3. Music Transitions
- `calm` <-> `unsettling`: **0.8-second crossfade**.
- Any state -> `chase`: **Hard cut** (0s crossfade) or triggered after the 0.2s golden-key delay.
- `SetTaskPanelOpen(true)`: Duck `Music` bus by **-4 dB**; restore when `false`.

## 4. Sequential Knock Pattern
- Do **not** fire 3 simultaneous `PlaySFX` calls.
- Schedule/await 3 sequential plays of `knock.wav`:
  - Kitchen (Act 2): `0.9s` gap between knocks.
  - Ending (Act 3): `1.0s` gap between knocks.

## 5. Golden Key Pickup Sequence (Critical Moment)
1. Stop all music immediately.
2. `PlaySFX('story', 'clang')` at full volume.
3. `PlaySFX('story', 'rumble')` (sustained 2–3s).
4. Wait `0.2s` → `PlayMusic('chase')`.
5. Start `tick.wav` loop (audible over chase music).
