# THE BUTTERFLY EFFECT
## Game Design Document — v3.1 (consolidated)

> **How to read this:** Confirmed decisions are the current design. Anything marked **(Proposed)** was suggested but not approved. Anything marked **(Parked)** is intentionally set aside for now. Section 17 lists everything still open.

---

# 1. Game Overview

**Working title:** *The Butterfly Effect*
**Game jam theme:** **SMALL BEGINNINGS**

One tiny, ordinary action (tilting a miniature room, tilting a lamp bulb) triggers a much bigger chain of events. The game starts in a dark, strange attic and gradually becomes magical, mysterious, unsettling and frightening. A counterpart from inside the miniature becomes independent and may take her place.

## Core player experience
- Explore a connected house.
- Interact with objects and complete small task-style mini-games.
- Follow clues and riddles from object to object (no room-selection menu).
- Collect and combine items in an inventory.
- Watch the miniature counterpart become more independent and threatening.
- Survive a hide-and-seek / barricade sequence and a final timed chase.
- Escape through the front door, followed by an unsettling final message.

---

# 2. Visual Style and Camera

## Pixel art
- Detailed, cute, warm-toned pixel art. Pixelated but not chunky, blurry or oversimplified.
- Objects, characters and interactive details are easy to recognise.
- Cosy where lit, increasingly unsettling through lighting, animation, composition and sound.
- The supplied pixel-art room/shop image is the visual reference (**asset still to be attached**).

## Camera
- **Fixed side-on view** throughout. No top-down switch.
- For interactions the camera may smoothly zoom to the object and then return. The zoom is an effect only.

## Visual layers
1. **Room environment:** complete room artwork (one background per room).
2. **Interactive object:** the object the player approaches.
3. **Task interface:** a separate UI overlay. Do not draw mini-game UIs into the room art.

## Periodic light flicker (ambient)
- House lights flicker briefly about **every 3 minutes**.
- Brief and subtle, never a sustained blackout. Must not interrupt movement, interactions, dialogue or task panels.
- Separate from scripted lighting events.
- May become slightly more frequent as the story darkens.
- *(Optional, not chosen)* the phone flashlight flickers with it while in the attic.

---

# 3. Main Character, Pet Cat and Idle Animations

## Pet cat
- Always follows the main character, everywhere, throughout the game.
- Idle: moves its tail every few seconds.
- **Not decided:** the cat's role in hide-and-seek and the chase; how it handles ladders, doors and the barricade. Do not assume it is caught, harmed or separated.

## Main character
- Idle: blinks every few seconds.
- Walks normally (not affected by inverted gravity).

## Idle animation notes
Brief, occasional, staggered, subtle. They must never interrupt movement, interactions, dialogue or task animations.

## Phone (functional item)
- Her phone is a functional item. It is her **flashlight**.
- It shows **no signal**, so she cannot call for help.
- It shows **no messages**. Warnings and important sounds appear in the normal dialogue/caption bar.
- **(Parked)** phone-camera sightings of the counterpart; photographing the notice board with the phone.

---

# 4. Controls, Interaction and Task UI

Task screens are inspired by *Among Us*.

## Standard interaction flow
1. Player approaches an interactive object.
2. Prompt appears, e.g. **`E – Interact`**.
3. Player presses E.
4. Camera zooms to the object.
5. A separate task panel opens.
6. Player completes the mini-game.
7. Clear success or retry feedback.
8. Panel closes and camera returns to normal.

Not every interaction needs a task panel. Quick actions (e.g. opening a door in the chase) use a simple E interaction. Use a consistent panel style across all mini-games.

## Reaching ceiling objects (ladder rule)
While gravity is inverted, **every pickup and task is at ceiling height**.
- A fixed **ladder** sits under each one.
- She climbs with up/down. At the **top of the ladder** the **E** prompt appears and the task panel opens from there.
- No physics system is needed. This reuses the house ladder.

**Controls still undefined:** movement keys, whether jump exists (see Section 17).

---

# 5. Opening Sequence — Attic and Inverted Gravity

## Core rules
- The game **starts in the attic**.
- Gravity is inverted for **objects only**, across the **whole house**. Key loose props are stuck to the ceiling. The character walks normally.
- The attic starts dark. She has **limited vision (a circle around her)** from her phone flashlight.
- Every other room is **well lit with clear vision**. The rest of the house has power.
- The attic **exists from the start**. It is not created by a fall.
- The **miniature-tilt scene is not shown at the start.** It appears later as a short **in-engine flashback** at the moment she tilts the lamp bulb (Scene 4).
- **Cause clue:** the miniature in the bedroom showcase is visibly **tilted**, a static sprite she passes in Scene 2.

## Build approach (keep it easy)
- Only **key props** are inverted: firestick, broom, mess and chit, the bedroom table lamp and a few chairs.
- Each key prop has two positions: **ceiling** and **floor**.
- Each room keeps a **single background**.
- "Gravity returns" is a short animation that moves props from ceiling to floor, with a sound and some dust. No physics.

## Scene 1 — Dark attic
1. She starts in the dusty, dark attic with her phone flashlight and limited vision.
2. The attic has an **empty bracket** (no fireplace) where a firestick must be placed.
3. She heads for the ladder down into the house.

## Scene 2 — Living room: the firestick
1. She travels down through the lit rooms. Attic to bedroom is by ladder. *(Proposed)* Bedroom to living room is by stairs. In the bedroom she passes the **tilted miniature** (the cause clue).
2. The **firestick** is stuck to the ceiling above the living-room fireplace. She climbs the ladder beneath it and presses E at the top to start the task.
3. **Fireplace mini task** (zoom in):
   - **Step A — Arrange:** drag logs and kindling into the correct order.
   - **Step B — Spark:** strike sparks with a short timing beat.
   - Success lights the stack and the firestick. Failure shows retry feedback.

## Scene 3 — Attic: light, broom, chit
1. She places the lit firestick in the attic bracket. **The attic lights up** and limited vision ends.
2. The **broom, the mess and the chit** are all stuck to the attic ceiling. She climbs the attic ladder and **sweeps upward** (hold E).
3. Sweeping reveals the **glowing chit**, which drops into her hands, with a **riddle**.
4. The riddle points to the next object.

All of Scene 3 happens **while objects are still inverted**.

## Scene 4 — Bedroom: the lamp bulb
1. The clue leads her to the **bedroom table lamp**, which is stuck upside down on the ceiling (a ceiling bulb would not change under inverted gravity, so a lamp reads more clearly).
2. She climbs the ladder. At the top, **bulb mini task** (zoom in): tilt the bulb left and right with the arrow keys to keep a glowing spark inside the filament path until it makes contact.
   - It echoes the miniature tilt: another small tilt with a big consequence.
   - Failure shows retry feedback.
3. On success, **gravity returns to normal**. Props drop to their floor positions with sound and dust.
4. **Flashback (in-engine, about 5 seconds):** the same tilting motion and sound show her tilting the miniature earlier. This reveals the cause of the anomaly.
5. Back in the room, **the counterpart in the miniature opens its eyes**.

## After gravity returns — the miniature counterpart (confirmed)
- The bulb tilt both **restores gravity and wakes the counterpart**. Small action, bigger consequence.
- The counterpart first **copies** her movements for a few seconds, then begins moving **before** her.
- It is **visible in the miniature on every bedroom visit** from now on, so its later absence (Section 10) is noticeable.
- The glass-drop beat is **removed for now**. No glass falls or shatters in this plan.
- The warning line (Section 7, Object 2) is delivered through the diary, after she has seen the counterpart move on its own.
- **All remaining task objects happen after gravity returns.** The bulb tilt is the end of the opening act.

## The mother's connection
- The mother once had the same miniature room.
- The player learns this from an old photograph in a diary.
- The mother's history is **not yet established**. Keep the mystery intact.

---

# 6. Continuous Progression — No Room Menu

- One continuous sequence. Riddles and clues lead from object to object.
- Riddles are designed later and not written in this document.
- Task-slot counts per room are **not being tracked for now**. The earlier 10-object target is set aside until the story is settled.

---

# 7. Confirmed Task Objects and Inventory Chain

## Opening objects
- **Living-room fireplace / firestick** — arrange-then-spark mini task (Section 5, Scene 2).
- **Bedroom table lamp bulb** — tilt-balance mini task; restores gravity and wakes the counterpart (Section 5, Scene 4).

## Object — Kitchen sink / leaking tap
1. Player notices the leaking tap, presses E, camera zooms in.
2. **Three rotating valves** turn continuously.
3. Stop each valve when its indicator is in the green target zone.
4. Wrong timing means the leak continues and the player retries.
5. All three correct shows **“Leak Fixed!”**
*(This happens after gravity returns, so the water falls normally.)*

## Object — Living-room storage box “Mom's Stuff”
1. The box is on top of a cupboard. Interacting opens it.
2. It reveals several stored items and a **diary**.
3. A photograph shows the mother in her prime, smiling and holding the same miniature room.
4. The next page has a warning:
   > **“It doesn't copy you forever. Eventually, it takes your place.”**

## Object — Bedroom notice board
1. A spot-the-difference task compares two versions of a family photograph.
2. The player circles differences with a red marker.
3. When all are found, the player receives the **mother's woven dreamcatcher** (incomplete, one tassel missing) into the inventory.

## Object — Kitchen dining cloth
1. The player lifts or inspects the cloth.
2. A **folded code paper** is underneath. It is collected into the inventory.

## Object — Living-room suitcase
1. A code-entry task panel opens.
2. The player enters the code from the folded paper.
3. The suitcase unlocks. The **missing tassel** is inside and is collected.
4. The tassel is combined with the dreamcatcher in the inventory, and the dreamcatcher is **restored**.

**Chain:** Dining cloth → code paper → suitcase → missing tassel → restored dreamcatcher.

The restored dreamcatcher offers some protection or a warning and can delay the counterpart's takeover. It cannot permanently defeat the counterpart. *(Its exact mechanical effect is still undefined.)*

## Remaining objects
Further task objects and mini-games are **not yet decided**. Earlier ideas that were never approved: floor lamp, refrigerator, bedside drawers, stove.

---

# 8. Inventory

Inventory UI for collected items. It must not get cluttered with everything the player touches.

## Confirmed items
1. **Phone** — functional item (flashlight, no signal).
2. **Mother's woven dreamcatcher** — collected incomplete, restored with the tassel.
3. **Folded code paper** — unlocks the suitcase.
4. **Missing tassel** — found in the suitcase.
5. **Golden front-door key** — found in the bedroom drawer, used at the front door.

The firestick is consumed when placed in the attic bracket. Whether the glowing chit, diary photograph and other items are inventory items is **not yet decided**.

---

# 9. Hide-and-Seek / Kitchen Door Sequence

This happens after the dreamcatcher has been restored and is in the inventory.

1. A sudden warning appears in the caption bar:
   > **“GETTING CLOSER...”**
2. An evil laugh plays.
3. A faint voice, sounding like the mother, says:
   > **“Darling, hide.”**
4. The player runs to the kitchen and closes the door.
5. The player **barricades the door** with kitchen objects while footsteps approach.
6. Footsteps stop. There is a little silence.
7. The door gets three knocks (door animation and shake):
   > **KNOCK. KNOCK. KNOCK.**
8. A voice from the other side, sounding like her actual mother, says:
   > **“I know you're in there.”**
9. After a little silence, the player opens the door.
10. A **loud crash** is heard from the bedroom: the showcase's wooden door bangs open and a stack of books falls.
11. She goes to the bedroom to investigate.

The question of whether the voice is really the mother must stay unresolved.

---

# 10. Bedroom Discovery — Empty Miniature and Golden Key

1. She reaches the bedroom. The showcase's wooden door is flung open and a stack of books lies fallen (the source of the crash).
2. She hangs the restored dreamcatcher on the wall.
3. **The miniature is empty.** The counterpart must not be visible inside it. Because it was visible on every earlier visit, its absence is obvious.
4. After the dreamcatcher is hung, a **drawer opens**.
5. She searches the drawer and finds the **golden key**.
6. As she grabs the key, a very loud sound plays:
   - sudden metallic **CLANG**, then a deep distorted rumble;
   - the screen may shake;
   - bedroom lights flicker;
   - a distorted trace of the evil laugh follows.

---

# 11. Final Chase — Timed Escape

Begins the moment she has the golden key.

## Activation
1. Clang and rumble play, and the evil laugh starts again.
2. **The counterpart appears** and begins chasing.
3. A countdown bar appears at the top of the screen: **ESCAPE! — 20 seconds remaining**.
4. The player has about **20 seconds** to reach the main entrance. *(Play-test for fairness.)*

## Counterpart behaviour
- Follows continuously at a uniform speed, **slightly slower** than the player.
- No teleporting.
- Mistakes, getting stuck or losing time to obstacles close the gap.
- If it catches the player, the chase fails.

## Route and obstacles

| Area | Obstacle | Player action |
|---|---|---|
| Bedroom | Closed bedroom door (**not locked**) | Approach and press **E – Open Door** |
| Bedroom exit / route | Fallen furniture | Navigate or jump over it |
| Hallway | Objects in the way | Move around them |
| Living room | Fallen chair or table | Navigate or jump over it |
| Main entrance | Front door | **E – Unlock** with the golden key |

*(The hallway, stairs and front-door positions are not yet in the house layout. See Section 16.)*

## Failure
- A short failure transition plays. A message such as **“SHE FOUND YOU.”** is **Proposed**.
- The player restarts **only the chase**, from the moment the key was collected. All progress stays.

## Escape
The player reaches the front door, presses **E – Unlock**, the door opens and she escapes outside.

---

# 12. Ending — “This Is Not Over”

1. She escapes through the front door.
2. Fade to black.
3. Music stops. A few seconds of silence.
4. On-screen message:
   > **THIS IS NOT OVER.**
5. *(Proposed)* A low distorted whisper: “It's not over...”
6. The same evil laugh returns, but distant.
7. Three knocks: **KNOCK. KNOCK. KNOCK.**
8. End.

---

# 13. Dialogue and Captions

## Dialogue box
A consistent box at the bottom of the screen showing the speaker name, the line, and **“Press E to continue”** when needed.

Speakers: **Main character** (thoughts, reactions), **Mother** (voiceovers, memories, warnings), **Counterpart** (short, unsettling messages), **Narration** (only when necessary).

## Captions
Important sounds are captioned, visually distinct from dialogue, small and unobtrusive near the bottom. Examples:
- `[A faint ticking sound...]`
- `[Three slow knocks on the door]`
- `[A distorted laugh echoes through the house]`
- `[Footsteps approaching rapidly]`

Warnings such as “GETTING CLOSER...” use this same bar. **Nothing appears as phone messages.**

---

# 14. Audio Design — Three Layers

## Layer 1 — Background music
Music changes gradually with the story.

1. **Cosy beginnings** — soft lo-fi, gentle piano, warm ambience. Plays in the **lit rooms** during Scene 2, carrying the clean base motif.
2. **Gravity behaving strangely** — mystical lo-fi: soft bells, reversed piano, dreamy synths, unusual rhythms. Opens the game in the dark attic as a **slow, reversed music-box version** of the motif. When the attic is lit, the clean motif returns briefly.
3. **Glowing chit / mystery** — darker: low drones, irregular ticking, distant whispers, slightly out-of-tune notes.
4. **Counterpart and hide-and-seek** — tense: irregular percussion, unsettling pulses, drops into silence.
5. **Final chase** — fast intense percussion, heavy bass pulses, building as the timer runs down. Stops suddenly at the escape.
6. **“This Is Not Over”** — no music. Silence, a distant distorted whisper, the evil laugh, three knocks.

## Layer 2 — Environmental effects
Footsteps; doors; the tap; the fireplace sparks and firestick; the broom; ladder climbing; the bulb tilting; props dropping when gravity returns; barricade objects; three knocks on the kitchen door; the loud crash; the key clang and rumble; the final three knocks.

## Layer 3 — Character sounds
Main-character reactions; the mother's voice (“Darling, hide.”); the voice at the door (“I know you're in there.”); the evil laugh; the ending whisper.

## Principles
- **Recurring motif:** keep one melody from the opening track and distort it as the game darkens, so it stays recognisable by the chase.
- **Use silence deliberately** after loud or unsettling moments.

---

# 15. Emotional Progression

| Stage | Feeling | Presentation |
|---|---|---|
| 1. Attic start to chit | Unease, then suspicion | Reversed music-box motif in the dark attic; cosy motif in the lit rooms; darker once the chit appears |
| 2. Bulb tilt, gravity restored | Relief, then fear | Props drop, flashback, the counterpart wakes and copies her |
| 3. Counterpart grows bolder | Dread | Tense music, strange sounds, pauses |
| 4. Hide-and-seek / chase | Panic | Intense music, fast movement, countdown |
| 5. Ending | Dread | Silence, whisper, distant laugh, knocks |

---

# 16. House Layout

- **Left side, top to bottom:** Attic → Bedroom → Living room.
- **Right side:** Balcony (beside the bedroom, **decorative only**, with plants) and Kitchen (beside the living room, **same level**, below the balcony).
- The attic exists from the start. Its top is like another balcony with plants.
- Connections: attic ↔ bedroom by **ladder**. *(Proposed)* bedroom ↔ living room by **stairs**. The **hallway** and **front door** need positions (e.g. front door on the living-room level).
- Whether the attic's top balcony is interactive or decorative is **undecided**.

---

# 17. Still Open

1. The **mother's whereabouts**: why her voice is heard and whether she is alive.
2. The **dreamcatcher's** actual mechanical effect.
3. The **cat's** behaviour (ladders, doors, barricade, chase, ending).
4. **Movement and jump:** the chase says "jump over" and "move around" in a side-on view, and movement keys are undefined.
5. **Chase maths:** what happens when the timer hits 0; whether doors, obstacles and the unlock animation slow either side.
6. **Barricade:** how objects are moved, whether the player can fail, how it is cleared.
7. **Spawn and position** of the counterpart when the key is grabbed.
8. Whether the **diary photograph** and the **"Mom's Stuff" items** are inventory items (the chit drops into her hands in Scene 3).
9. The **remaining task objects**, their mini-games and the final task order (all after gravity returns).
10. The exact **riddles**, additional counterpart sightings, obstacle layout and final timer value, whether "SHE FOUND YOU." is used, and any unconfirmed dialogue.
11. **Layout:** the hallway and front-door positions, the bedroom-to-living-room stairs (Proposed), and whether the attic's top balcony is interactive.
12. **Assets:** attach the pixel-art reference. The tilt flashback is planned as an **in-engine pixel animation**, not a video. Decide voice acting versus text with stylised sound.

---

**Design principle:** Keep the strangeness building gradually, and make every major escalation feel like the consequence of something small that happened earlier.