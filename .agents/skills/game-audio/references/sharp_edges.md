# Sharp Edges & AI Red Flags (Audio)

Monitor and avoid these failure modes when implementing or wiring audio:

| Red Flag | Why It Hurts | Rule |
| --- | --- | --- |
| **Creating new AudioSources at runtime** | Causes random audio dropouts during the chase sequence. | Always use the pre-allocated pool of 10 sources. |
| **Normalizing the metallic clang** | Removes the horror beat at golden-key pickup. | `clang.wav` and `rumble.wav` must remain louder than music; never normalize them down. |
| **Filling the ending silence** | Ruins the GDD ending beat after escape. | Ending requires **true silence** after stopping music until `ending_whisper.wav` plays. |
| **Layering 3 knock files simultaneously** | Phase-cancellation makes it sound like one weak knock. | Play one `knock.wav` sequentially 3 times (0.9s gaps in Act 2; 1.0s gaps in Act 3). |
| **Using linear volume instead of dB** | Volume sliders feel wrong (too loud until the last 5%). | Convert all linear slider values using `linear_to_db()` or engine equivalent. |
| **Hallucinated APIs** | Breaks compilation or causes runtime errors. | Verify every engine method (e.g., Godot `AudioStreamPlayer` vs Unity `AudioSource`) before using it. |
| **Ghost Revert / Duplicate functions** | Overwrites fine-tuned code or creates conflicting handlers. | Check if `AudioManager` already has a function; extend it instead of recreating it. |
| **Scope Creep** | Breaks unrelated gameplay code under jam time pressure. | Only edit audio scripts and specific scene trigger hooks. |
