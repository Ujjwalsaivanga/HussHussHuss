# Audio Wiring & Verification Checklist

> Aligned with `plan.md` (single source of truth) and `.agents/skills/game-audio/SKILL.md`.

## AudioManager Contract
- Buses: `Master`, `Music`, `SFX` (`UI`, `World`, `Story`, `Footsteps`), `Voice`
- Pre-allocated pool of **10** audio sources (main thread only, priority voice stealing)
- API: `PlayMusic(state)`, `PlaySFX(category, clipName)`, `PlayVoice(clipName)`, `SetTaskPanelOpen(bool)`
- Crossfade: `0.8s` between `calm` and `unsettling`; **hard cut** to `chase`
- Ducking: `SetTaskPanelOpen(true)` ducks `Music` bus by `-4 dB`

## Story Wiring Checklist

### Act 1: Opening & Attic
- [ ] **On Game Start:** `PlayMusic('calm')`
- [ ] **On Miniature Tilt:** `PlaySFX('world', 'miniature_tilt')` -> `PlaySFX('story', 'room_rumble')`
- [ ] **On Attic Fire Lit:** `PlaySFX('world', 'fire_lit')` (+ looping `fire_crackle` if asset exists)
- [ ] **On Glowing Chit Revealed:** `PlaySFX('story', 'chit_shimmer')` -> `PlayMusic('unsettling')`
- [ ] **On Task Success:** `PlaySFX('ui', 'success')`
- [ ] **On Task Fail:** `PlaySFX('ui', 'fail')`
- [ ] **On Glass Shatter:** `PlaySFX('world', 'glass_shatter')`

### Act 2: Mystery & Hide-and-Seek
- [ ] **On "GETTING CLOSER..." Warning:** `PlaySFX('story', 'evil_laugh')` -> `PlayVoice('darling_hide')`
- [ ] **On 3x Door Knocks:** Play `knock.wav` **3 times** with **0.9s** gaps (sequential, never layered)
- [ ] **On Kitchen Door Voice Line:** `PlayVoice('know_youre_in_there')`

### Act 3: Chase & Ending
- [ ] **On Golden Key Pickup (Critical — `plan.md` Section 10):**
  1. Stop all music immediately
  2. `PlaySFX('story', 'clang')` (full volume — loudest sound in game)
  3. `PlaySFX('story', 'rumble')` (sustained 2–3s)
  4. After `0.2s` delay -> `PlayMusic('chase')`
- [ ] **On Chase Start:** Start `tick.wav` loop (audible over chase music)
- [ ] **On Escape (Front Door Opens):**
  1. Stop all music (true silence)
  2. `PlayVoice('ending_whisper')`
  3. After `2.0s` silence -> `PlaySFX('story', 'evil_laugh_distant')` (lower volume + reverb)
  4. Play `knock.wav` **3 times** with **1.0s** gaps

### Act 4: Ambient Tension (`plan.md` Section 20.2)
- [ ] **Periodic Light Flicker:** Every ~3 minutes, `PlaySFX('world', 'light_flicker')` — brief, subtle, must **not** interrupt movement, interactions, dialogue, or task panels

## Final Verification Checklist
- [ ] Calm loop is seamless (no click at loop point)
- [ ] Key pickup is the loudest moment (`clang` + `rumble` break through music)
- [ ] Timer `tick.wav` is audible over chase music
- [ ] Counterpart footsteps audible behind player, quieter than player footsteps
- [ ] Ending has 2–3s of true silence before `ending_whisper`
- [ ] 3x knocks play sequentially (`0.9s` kitchen, `1.0s` ending)
- [ ] No missing audio files in console
- [ ] `CREDITS.md` updated with all sources and licenses
