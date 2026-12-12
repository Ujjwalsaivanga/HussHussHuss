# THE BUTTERFLY EFFECT
## Complete Game Design Document
### Story • Rooms • Objects • Tasks • Inventory • Characters • Animations • Dialogue • Audio • Chase

> **Document purpose:** This document consolidates the game concept and decisions discussed so far. Confirmed decisions are recorded as the current design. Ideas that have only been suggested, but not approved, are marked **Proposed / undecided** so they are not mistaken for final decisions.

---

# 1. Game Overview

**Working title:** *The Butterfly Effect*  
**Game jam theme:** **SMALL BEGINNINGS**

The game explores how one tiny, ordinary action can trigger a much bigger chain of events.

The main character casually tilts a miniature room inside a showcase in her bedroom. That small action affects the real room, pulls her into a strange sequence of events, and eventually reveals that something inside the miniature is becoming independent and may take her place.

The game begins as a cosy, ordinary experience and gradually becomes magical, mysterious, unsettling and frightening.

## Core player experience

- Explore a connected house.
- Interact with objects and complete small task-style mini-games.
- Discover clues and connect objects through an inventory.
- Follow a continuous sequence guided by clues rather than choosing rooms from a room-selection menu.
- Watch the miniature counterpart become more independent and threatening.
- Experience a hide-and-seek sequence and a final timed chase.
- Reach the front door and escape, followed by an unsettling final message.

---

# 2. Visual Style and Camera

## Pixel-art direction

The visual style should be:

- Detailed, cute and warm-toned pixel art.
- Pixelated, but not overly chunky, blurry or simplistic.
- Clear enough that objects, characters and interactive details are easy to recognise.
- Cosy and inviting at the beginning.
- Gradually more unsettling through lighting, animation, composition and sound as the story progresses.

The supplied pixel-art room/shop image is the visual reference for the overall look.

## Camera perspective

- Keep the same **fixed side-on view** throughout the game.
- Do not switch to a top-down perspective.
- Rooms should be designed as complete environment assets in this side-on view.
- For object interactions, the camera may smoothly zoom towards the selected object and then return to the normal room view.
- The zoom is an interaction effect; it does not change the game's overall perspective.

## Room artwork and task artwork

Keep the environment and task interface as separate visual layers:

1. **Room environment:** The complete room artwork.
2. **Interactive object:** The object the player approaches.
3. **Task interface:** A separate UI overlay that appears when the player interacts.

Do not draw the mini-game interface directly into the room artwork.

## Periodic light flickering (environmental behaviour)

Throughout gameplay, the house lights briefly flicker approximately **every 3 minutes**. This is an ambient, recurring effect that makes the house feel unstable even during calm exploration.

- It is **separate from scripted lighting events**, such as the flickering that occurs during the golden-key pickup (Section 10).
- The flicker should be brief and subtle — a short interruption, not a sustained blackout.
- It should not interrupt movement, interactions, dialogue or task panels.
- As the story darkens, the same effect can become slightly more frequent or pronounced, but the base behaviour is a roughly 3-minute interval.

---

# 3. Main Character, Pet Cat and Idle Animations

The main character is accompanied by a **pet cat**.

## Pet cat — confirmed behaviour

- The pet cat always follows the main character.
- It follows the main character wherever she goes throughout the game.
- The cat is a recurring companion, not a one-room decoration.
- The cat should remain part of the experience as the story moves from cosy exploration into the strange and frightening events.

**Not yet decided:** The cat's exact actions during the hide-and-seek sequence and final timed chase have not been specified. Do not assume that the cat is caught, harmed, separated, or given a special story role unless that is decided later.

## Idle animations — confirmed

When the characters are standing idle:

- **Main character:** She blinks every few seconds.
- **Pet cat:** The cat moves its tail every few seconds.

These are small looping idle animations that make the characters feel alive even when the player is not moving.

### Implementation notes

- The main character's blink should be brief and occasional, not a constant repeated motion.
- The cat's tail movement should also happen every few seconds, with a natural pause between movements.
- The two idle animations do not need to happen at exactly the same time. Staggering them makes the scene feel more natural.
- These are ambient idle animations; they should not interrupt movement, interactions, dialogue or task animations.
- Keep the animations subtle so they fit the detailed pixel-art style.

---

# 4. Interaction and Task UI

The task interaction style is inspired by the small task screens in *Among Us*.

## Standard interaction flow

1. The player approaches an interactive object.
2. An interaction prompt appears, such as **`E – Interact`**.
3. The player presses E.
4. The camera smoothly zooms towards the object.
5. A separate task panel opens over the environment.
6. The player completes the mini-game or interaction.
7. The game displays clear success or retry feedback.
8. The task panel closes and the camera returns to the normal room view.

Use a consistent visual style for task panels, even though the mini-games themselves can be different.

Not every interaction needs a full task panel. Some actions, such as opening a door during the final chase, should simply use a quick E-button interaction.

---

# 5. Story and Full Game Progression

## 5.1 Opening — the miniature room

1. The main character is in her bedroom.
2. There is a miniature room inside a showcase in the bedroom.
3. She casually tilts the miniature.
4. The actual bedroom tilts in response.
5. The connection between the miniature and the real room is shown through an animation/video.
6. The strange effect causes her to fall into the attic.

This is the first important example of the game's central idea: a small, ordinary action causes a much bigger consequence.

## 5.2 Attic sequence

The attic is dusty, dark and neglected.

1. The character lands in the attic.
2. She lights the fireplace to illuminate the room.
3. She finds a broomstick.
4. She uses the broomstick to clean the mess.
5. Cleaning reveals a glowing chit.
6. She discovers a riddle on the chit.
7. The clue points her towards the next object.

The attic fireplace is used to light the attic. It is separate from any possible later fireplace interaction in the living room.

## 5.3 Return to the actual bedroom — the miniature starts behaving differently

After the attic progression, the character returns to her actual bedroom.

1. The miniature counterpart appears inside the miniature room.
2. At first, it copies the main character's movements.
3. Then it begins moving **before** the main character does.
4. It drops a glass inside the miniature.
5. At the same time, a real glass falls and shatters in the actual bedroom.
6. A threatening message appears:

   > **“It doesn't copy you forever. Eventually, it takes your place.”**

The character realises that the miniature counterpart is not simply copying her. It is gradually taking over the real house/reality and intends to replace her.

## 5.4 The mother's connection

- The mother once had the same miniature room.
- The player discovers this through an old photograph in a diary.
- The photograph shows the mother in her prime, smiling and holding the same miniature room.
- A warning appears on the next page of the diary.

The mother's exact history and the full explanation of her connection to the miniature are not yet established. Keep the mystery intact.

---

# 6. Continuous Progression — No Room-Selection Menu

The player does **not** choose a room from a room-selection screen.

- The game follows one continuous sequence.
- Riddles and clues lead the player from one object to the next.
- The player moves through the connected house as the story directs.
- The riddles are to be designed later; they are intentionally not written in this document.

The original target was **10 main task objects**, distributed across the rooms:

- Bedroom: 3 objects.
- Kitchen: 4 objects.
- Living room: 3 objects.

The first five confirmed task objects are listed below. The remaining object ideas are not finalised.

---

# 7. Confirmed Task Objects and Inventory Chain

## Object 1 — Kitchen sink / leaking tap

**Room:** Kitchen  
**Object:** Leaking kitchen tap

### Interaction and mini-game

1. The player notices that the kitchen tap is leaking.
2. The player approaches and presses E.
3. The camera zooms in on the sink.
4. The task panel opens.
5. The mini-game displays **three rotating valves**.
6. Each valve rotates continuously.
7. The player must stop each valve when its indicator reaches the correct green target zone.
8. If the timing is wrong, the valve continues/leak remains and the player can retry.
9. When all three valves are stopped correctly, show:

   > **“Leak Fixed!”**

This is the first approved task object.

## Object 2 — Living room storage box labelled “Mom's Stuff”

**Room:** Living room  
**Object:** Storage box on top of a cupboard

### Interaction and discovery

1. The player interacts with the storage box.
2. The box opens and reveals several stored items and a diary.
3. The player inspects the diary.
4. A photograph shows the mother in her prime, smiling and holding the same miniature room.
5. On the next page, the player finds a warning.

The exact warning dialogue is:

> **“It doesn't copy you forever. Eventually, it takes your place.”**

This object establishes the mother's connection to the miniature and gives the player a reason to fear what is happening.

## Object 3 — Bedroom notice board

**Room:** Bedroom  
**Object:** Notice board containing family photographs

### Interaction and mini-game

1. The player interacts with the notice board.
2. A spot-the-difference task opens.
3. The player compares two versions of a family photograph.
4. The player uses a red marker to circle the differences.
5. After all differences are found, the player receives the mother's woven dreamcatcher.

### Item obtained

- Mother's woven dreamcatcher.
- It is initially incomplete because one tassel is missing.
- The dreamcatcher is added to the inventory.

## Object 4 — Kitchen counter / dining cloth

**Room:** Kitchen  
**Object:** Dining cloth on the kitchen counter

### Interaction and discovery

1. The next clue leads the player to the dining cloth.
2. The player lifts or inspects the cloth.
3. A folded piece of paper is discovered underneath.
4. The paper has a code written on it.
5. The player collects the code paper into the inventory.

### Item obtained

- Folded code paper.

## Object 5 — Living room suitcase

**Room:** Living room  
**Object:** Suitcase

### Interaction and mini-game

1. The next clue leads the player to the suitcase.
2. The player interacts with it.
3. A code-entry task panel appears.
4. The player enters the code found on the folded paper from the kitchen.
5. The suitcase unlocks.
6. The missing tassel is found inside.
7. The player collects the tassel.
8. The player combines the tassel with the incomplete dreamcatcher in the inventory.
9. The dreamcatcher is restored.

### Inventory chain

The sequence is deliberately connected:

**Dining cloth → code paper → suitcase → missing tassel → restored dreamcatcher**

The restored dreamcatcher has a later story purpose: it offers some protection or a warning and can delay the counterpart's takeover, but it should not permanently defeat the counterpart.

---

# 8. Inventory

The game has an inventory UI for collected items.

## Confirmed inventory items

1. **Mother's woven dreamcatcher** — first collected incomplete, then restored by combining it with the missing tassel.
2. **Folded code paper** — contains the code used to unlock the suitcase.
3. **Missing tassel** — found inside the suitcase and combined with the dreamcatcher.
4. **Golden front-door key** — found later in the bedroom drawer and used to unlock the main entrance during the final chase.

Some tasks give collectible items and some simply restore or change something in the environment. The inventory should not become cluttered with every object the player touches.

---

# 9. Hide-and-Seek / Kitchen Door Sequence

This sequence happens after the dreamcatcher has been restored and is in the player's inventory.

## Warning and mother's voice

1. A sudden warning appears:

   > **“GETTING CLOSER...”**

2. An evil laugh sound effect plays.
3. A faint voice is heard. It sounds like the mother and says:

   > **“Darling, hide.”**

4. The player runs to the kitchen.
5. The player closes the kitchen door.
6. The player must barricade the door using objects available in the kitchen while footsteps approach.

The barricading is a gameplay sequence in which the player moves available in-game objects to block the kitchen door. It is a distinct action sequence, not necessarily one of the 10 main task objects.

## Knocking animation

After the door is barricaded:

1. The footsteps stop.
2. There is a little silence.
3. The door receives three knocks. This is a separate door animation:

   > **KNOCK. KNOCK. KNOCK.**

4. The door reacts/shakes with the knocks.
5. A voice from the other side says:

   > **“I know you're in there.”**

At this point, the voice sounds like the mother. The main character is shocked because it sounds like her actual mother.

## Leaving the kitchen

1. After a little silence, the player opens the kitchen door.
2. A loud crash is heard from the bedroom.
3. The main character goes to the bedroom to investigate.

The uncertainty around whether the voice was genuinely the mother or something impersonating her should remain unresolved.

---

# 10. Bedroom Discovery — Empty Miniature and Golden Key

## Shattered glass and dreamcatcher

1. The main character reaches the bedroom after hearing the loud crash.
2. The glass is shattered.
3. She hangs the restored dreamcatcher on the wall.
4. At this point, **there is no counterpart visible inside the miniature**. The miniature is empty.

Do not show the counterpart standing inside the miniature during this scene. Its absence is important.

## Drawer opens and key is found

1. After the dreamcatcher is hung, a drawer opens.
2. The player searches through a few things inside the drawer.
3. The player finds a **golden key**.
4. As the main character grabs the key, a very loud sound effect plays.

### Sound effect at the key pickup

The preferred sound design discussed was:

- A sudden, very loud metallic **CLANG**.
- Followed by a deep, distorted rumble.
- The screen may briefly shake.
- The bedroom lights flicker.
- A distorted trace of the earlier evil laugh can be used as the next sound.

The metallic clang and rumble make collecting the key feel like a major trigger, rather than an ordinary inventory pickup.

---

# 11. Final Chase — Timed Escape

The final chase begins the moment the main character has the golden key.

## Chase activation

1. The loud metallic clang and rumble play.
2. The evil laugh starts again.
3. **The counterpart appears at this moment.**
4. A countdown timer/time bar appears at the top of the screen.
5. The player has a very short amount of time — approximately **20 seconds** — to reach the main entrance.
6. The counterpart starts chasing the main character.

The 20-second value is the current target idea and should be play-tested for fairness and difficulty.

## Timer UI

The timer is visible at the top of the screen throughout the chase.

Example layout:

**ESCAPE! — 20 seconds remaining**

A countdown/time bar shrinks as time runs out. The timer should be clear and readable without blocking the game view.

## Counterpart chase behaviour

- The counterpart follows the player continuously.
- Its movement speed is uniform and slightly slower than the player's.
- It should not teleport or randomly jump ahead.
- If the player makes mistakes, gets stuck or loses time to obstacles, the distance between the player and the counterpart decreases.
- If the counterpart catches the player, the chase fails.

The threat comes from the player having to navigate the house quickly while being pursued.

## Chase route and obstacles

The player must travel from the bedroom to the main entrance.

Obstacles are placed along the route. The discussed examples include:

| Area | Obstacle / interaction | Player action |
|---|---|---|
| Bedroom | Closed bedroom door | Approach and press **E** to open it |
| Bedroom exit / route | Fallen furniture | Navigate or jump over it |
| Hallway | Objects scattered in the way | Move around them |
| Living room | Fallen chair or table | Navigate or jump over it |
| Main entrance | Front door | Use the golden key |

### Important clarification — bedroom door

The bedroom door is **not locked**. The player does not need to find another key or complete an unlocking mini-game.

- The player simply approaches the closed bedroom door.
- The **`E – Open Door`** prompt appears.
- Pressing E triggers a quick door-opening animation.
- The player continues running.

The front door is different: it is the door that requires the golden key.

## If the counterpart catches the player

- The chase fails.
- A short failure transition/animation plays.
- A failure message may appear, such as **“SHE FOUND YOU.”** This wording was suggested but is not yet confirmed.
- The player restarts **only the chase section**, from the moment the golden key is collected.
- The player does not replay the entire game.
- Previously completed puzzles, collected items and story progress remain completed.

## Escape

1. The player reaches the main entrance before the timer expires.
2. The player approaches the front door.
3. The **`E – Unlock`** prompt appears.
4. The player uses the golden key.
5. The door unlocks and opens.
6. The main character escapes outside.

---

# 12. Ending — “This Is Not Over”

The escape should not feel like a completely reassuring victory.

## Ending sequence

1. The main character escapes through the front door.
2. The screen fades to black.
3. The background music stops.
4. There is a few seconds of silence.
5. A final message appears:

   > **THIS IS NOT OVER.**

6. A low, distorted whisper says something like:

   > **“It's not over...”**

   This whisper wording is a proposed sound/dialogue option; the confirmed on-screen message is **“THIS IS NOT OVER.”**

7. The same evil laugh heard earlier returns, but sounds distant.
8. Three knocks are heard:

   > **KNOCK. KNOCK. KNOCK.**

9. End.

The ending leaves the player wondering whether the main character truly escaped the counterpart, or whether the threat has followed her.

---

# 13. Dialogue and Caption System

The game uses dialogue at the bottom of the screen when needed. Captions are also used for important sounds.

## Dialogue box

Use a consistent dialogue box at the bottom of the screen.

The dialogue box can show:

- The speaker's name.
- The spoken line.
- A small prompt such as **“Press E to continue”** when the player needs to advance dialogue.

Possible speakers:

- **Main character:** Thoughts, confusion and reactions.
- **Mother:** Voiceovers, memories and mysterious warnings.
- **Counterpart:** Short, unsettling messages.
- **Narration:** Only when necessary.

Not every interaction needs dialogue. Sometimes an animation or sound effect should communicate the event on its own.

## Captions

Captions should show important environmental sounds as well as spoken dialogue.

Examples of caption style:

- `[A faint ticking sound...]`
- `[Three slow knocks on the door]`
- `[A distorted laugh echoes through the house]`
- `[Footsteps approaching rapidly]`

Keep captions small and unobtrusive near the bottom of the screen. Spoken dialogue should appear in the dialogue box; sound captions should be visually distinguishable from character dialogue.

---

# 14. Audio Design — Three Audio Layers

The agreed audio design uses **three separate audio layers**. These layers work together throughout the game.

## Layer 1 — Background music

Background music establishes the emotional atmosphere and changes gradually as the story progresses.

### Phase 1 — Cozy beginnings

- Soft, cosy lo-fi beats.
- Gentle piano, soft drums and warm ambient sounds.
- The music feels comfortable and familiar.
- This plays during the ordinary opening.

### Phase 2 — Gravity starts behaving strangely

- The lo-fi continues, but becomes more mystical.
- Add soft bells, reversed piano notes and dreamy synths.
- Use slightly unusual rhythms.
- The music still feels magical, but something is not quite right.

### Phase 3 — The glowing chit / mystery begins

- The music gradually becomes darker and more unsettling.
- Introduce low drones, irregular ticking and distant whispers.
- Some notes may sound slightly out of tune.
- The music should create the feeling that something is watching.

### Phase 4 — The counterpart and hide-and-seek

- The music becomes more tense.
- Use irregular percussion and unsettling pulses.
- Let the music occasionally drop into silence.
- Build anticipation around the counterpart and the kitchen-door sequence.

### Phase 5 — The final chase

- Use fast, intense percussion.
- Add heavy bass pulses and rapid rhythmic patterns.
- Build intensity as the timer decreases.
- The music should make the player feel urgency and panic.
- At the escape, stop the music suddenly.

### Phase 6 — “This Is Not Over”

- Do not immediately restart background music.
- Begin with silence.
- Use a distant distorted whisper.
- Bring back the evil laugh.
- Finish with the three knocks.

## Layer 2 — Environmental sound effects

These sounds make the house and its objects feel present.

Examples discussed:

- Footsteps.
- Doors opening and closing.
- The glass falling and shattering.
- The tap leaking.
- The attic fireplace being lit.
- The broom cleaning the attic.
- Objects moving while barricading the kitchen door.
- Three knocks on the kitchen door.
- The loud crash heard from the bedroom.
- The metallic clang and deep rumble when the golden key is picked up.
- The final three knocks after the escape.

## Layer 3 — Character sounds

These are sounds connected to characters and voices.

Examples discussed:

- Main-character dialogue and reactions.
- The mother's faint voice saying **“Darling, hide.”**
- The voice outside the kitchen door saying **“I know you're in there.”**
- The evil laugh.
- The distorted whisper at the ending.

## Important audio principle — reuse and transform the opening melody

Keep a recurring musical motif from the opening lo-fi track.

As the game becomes scarier, gradually distort or alter that same melody. By the chase, the player should still be able to recognise the original cosy tune, but it should sound unsettling.

This links the emotional journey back to the theme: something that began small and innocent has turned into something much bigger.

## Use silence deliberately

Do not let the music do all the horror work.

- Background music establishes atmosphere.
- Environmental sound effects make events feel real.
- Character sounds communicate emotion, dialogue and threat.
- Silence after a loud or unsettling event can be more effective than immediately adding another scary sound.

---

# 15. Overall Emotional Progression

The intended emotional progression is:

| Stage | Feeling | Audio / presentation |
|---|---|---|
| 1. Opening | Comfort | Cozy lo-fi, warm visuals |
| 2. Gravity changes | Wonder | Mystical lo-fi, dreamy sounds |
| 3. Glowing chit | Suspicion | Darker, unsettled music |
| 4. Counterpart | Fear | Tense music, strange sounds and pauses |
| 5. Hide-and-seek / chase | Panic | Intensified music, fast movement and countdown |
| 6. Ending | Dread | Silence, distorted whisper, distant laugh and knocks |

The experience should transform gradually. The beginning should genuinely feel cosy so that the later changes have a strong contrast.

---

# 16. Main Task Object Count and Remaining Design Work

The original target is **10 main task objects**:

| Room | Target total | Confirmed so far | Remaining slots |
|---|---:|---:|---:|
| Bedroom | 3 | 1 — notice board | 2 |
| Kitchen | 4 | 2 — sink, dining cloth | 2 |
| Living room | 3 | 2 — storage box, suitcase | 1 |
| **Total** | **10** | **5** | **5** |

The kitchen barricade, door interactions, attic cleaning, and the final chase are story/gameplay sequences and have not been confirmed as part of the 10 main task-object count.

## Previously suggested but not approved task objects

These were ideas suggested earlier, not confirmed decisions:

- Bedroom floor lamp — brightness-adjustment task.
- Kitchen refrigerator — temperature-control or wiring task.
- Bedroom bedside drawers — object-arrangement task.
- Kitchen stove — knob-sequence task.
- Living room fireplace — restore missing pieces; a compartment might reveal the front-door key.

Do not treat these as final until they are explicitly approved. The golden key is confirmed to be found in a bedroom drawer after the dreamcatcher is hung; therefore, the earlier idea of finding it in the living-room fireplace is not the current design.

---

# 17. Confirmed Details at a Glance

- **Game title:** *The Butterfly Effect* (working title).
- **Theme:** Small Beginnings.
- **Art:** Detailed, warm, cute pixel art; not chunky or blurry.
- **Camera:** Fixed side-on perspective throughout.
- **Task UI:** Separate Among Us-style task overlays; camera zooms to the object.
- **Room progression:** Continuous clue-led sequence; no room-selection menu.
- **Main character idle:** Blinks every few seconds.
- **Pet cat:** Always follows the main character and moves its tail every few seconds while idle.
- **Opening trigger:** Tilting the miniature makes the real bedroom tilt.
- **Attic:** Dark and dusty; fireplace is lit; broom is used to clean; glowing chit is revealed.
- **Counterpart:** Initially copies the main character, then moves before her; eventually disappears from the miniature.
- **Mother connection:** Mother once had the same miniature; photograph and diary reveal this.
- **Diary warning:** “It doesn't copy you forever. Eventually, it takes your place.”
- **Confirmed task objects:** Leaking sink, “Mom's Stuff” storage box/diary, bedroom notice board, kitchen dining cloth, living-room suitcase.
- **Inventory chain:** Code paper unlocks suitcase; suitcase contains missing tassel; tassel restores dreamcatcher.
- **Hide sequence:** “GETTING CLOSER...”; evil laugh; faint mother's voice says “Darling, hide”; player hides in kitchen and barricades the door.
- **Kitchen-door knocks:** Three knocks; voice says “I know you're in there.”
- **Bedroom return:** Player opens kitchen door after a little silence, hears a loud crash in the bedroom and goes there.
- **Empty miniature:** At the bedroom discovery, there is no counterpart in the miniature.
- **Dreamcatcher:** Hung on the bedroom wall.
- **Golden key:** Drawer opens after the dreamcatcher is hung; player searches and finds the golden key.
- **Key pickup sound:** Loud metallic clang followed by a deep distorted rumble.
- **Final chase:** Counterpart appears when the key is collected; timer appears at the top; approximately 20 seconds to reach the main entrance.
- **Chase speed:** Counterpart moves at a uniform speed, slightly slower than the player.
- **Bedroom door during chase:** Not locked; approach and press E to open.
- **Front door:** Use the golden key.
- **Caught:** Restart only the chase, not the whole game.
- **Ending:** Escape, fade to black, silence, “THIS IS NOT OVER.”, distant evil laugh and three knocks.
- **Dialogue/captions:** Dialogue at the bottom when needed; captions for important sound effects.
- **Audio:** Three layers — background music, environmental sound effects and character sounds.
- **Music arc:** Cozy lo-fi → mystical lo-fi → unsettling music → tense hide-and-seek music → intensified chase music → silence and final horror sounds.
- **Recurring musical motif:** The opening lo-fi melody gradually becomes distorted as the story darkens.

---

# 18. Items Still to Decide

These are intentionally left open rather than invented:

1. The exact riddles and clue wording.
2. The remaining five main task objects and their mini-games.
3. The exact order of all 10 task objects, beyond the confirmed object-to-object chains.
4. The detailed explanation of the mother's history with the miniature.
5. The cat's specific behaviour during the hide-and-seek and chase sequences.
6. Whether the player sees the counterpart during any additional moments before the final chase.
7. The exact obstacle layout and final timer value after play-testing.
8. Whether the proposed failure message **“SHE FOUND YOU.”** is used.
9. The precise dialogue and captions for moments where wording has not yet been confirmed.

---

# 19. House Layout

This section defines the confirmed general layout of the house. It adds to, and does not contradict, Sections 1–18.

## Standard layout

From top to bottom, with left/right sides confirmed:

- **Left side (stacked vertically):** Attic → Bedroom → Living room.
- **Right side:** Balcony (at bedroom level) → Kitchen (at living-room level).

So:


- **Attic:** Above the bedroom, on the left side.
- **Bedroom:** Left side, below the attic, above the living room.
- **Balcony:** Beside the bedroom (right side), with plants. The balcony is **just for show** — decorative only, not a gameplay area.
- **Living room:** Below the bedroom, on the left side.
- **Kitchen:** Beside the living room, on the right side, **on the same level as the living room** and below the balcony.

## The attic and the gravity event

- The attic is **above the bedroom**.
- The attic **appears just after the gravity falls** and then becomes part of the layout.
- The top of the attic is like **another balcony** that also has some plants.
- Once the attic has appeared, it remains part of the connected house for the rest of the game.

## Notes

- The balcony beside the bedroom is decorative only; the player does not need to interact with it.
- The attic's top balcony (with plants) mirrors the bedroom balcony, reinforcing the theme that the house is being rearranged by the miniature's influence.
- Whether the attic's top balcony is interactive or decorative is **not yet confirmed** (see Section 20).

---

# 20. Additional Confirmed Details

These additions were confirmed after the original document was written and are recorded here without renumbering Sections 1–18.

## 20.1 Limited-vision navigation (after gravity is reversed)

After gravity is reversed, the main character's vision becomes restricted, similar to the limited-vision mechanic in *Among Us*. The room is only partially visible around her, and she must navigate carefully.

1. The main character has restricted visibility.
2. She must navigate directly to the ladder.
3. She climbs the ladder to reach the other rooms and get the fire from the fireplace.

This is a gameplay/navigation sequence, not one of the 10 main task objects. It reinforces the theme that a small change (the tilted miniature) has escalated into a much bigger disruption of the house and the character's perception.

**Placement note:** The exact position of this sequence relative to the attic sequence (Section 5.2) is not yet confirmed. It occurs after the gravity reversal; whether it happens before, during or after the attic has not been decided.

## 20.2 Periodic light flickering (environmental behaviour)

Throughout gameplay, the house lights briefly flicker approximately **every 3 minutes**. This is an ambient, recurring effect that makes the house feel unstable even during calm exploration.

- It is **separate from scripted lighting events**, such as the flickering that occurs during the golden-key pickup (Section 10).
- The flicker should be brief and subtle — a short interruption, not a sustained blackout.
- It should not interrupt movement, interactions, dialogue or task panels.
- As the story darkens, the same effect can become slightly more frequent or pronounced, but the base behaviour is a roughly 3-minute interval.

## 20.3 Updated confirmed-details additions

The following should be read as additions to Section 17:

- **House layout:** Attic above the bedroom (left side); balcony beside the bedroom (right side, decorative only, with plants); living room below the bedroom (left side); kitchen beside the living room on the same level (right side, below the balcony). The attic appears only after the gravity event and then becomes part of the layout; the top of the attic is like another balcony with plants.
- **Limited vision:** After gravity is reversed, the main character has restricted visibility (similar to *Among Us*); she navigates directly to the ladder to reach other rooms and get the fire from the fireplace.
- **Periodic light flickering:** House lights briefly flicker approximately every 3 minutes throughout gameplay; this is separate from scripted flickering events such as the key pickup.

## 20.4 New item for Section 18 (Items Still to Decide)

10. Whether the attic's top balcony is interactive or decorative, and whether the limited-vision climb happens before, during or after the attic sequence.

---

**Design principle:** Keep the early game warm and inviting, let the strange events build gradually, and make every major escalation feel like the consequence of something small that happened earlier.