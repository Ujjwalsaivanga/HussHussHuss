# The Butterfly Effect

> One tiny tilt in a miniature world turns an entire house upside down.

**The Butterfly Effect** is a 2D pixel-art mystery adventure built in **Godot 4.8** by **Team Anvaya** for **Game Jam Hyderabad 2026** around the theme **"Small Beginnings"**.

---

## Storyline Brief (Spoiler-Free)

On a quiet afternoon, a girl and her orange tabby cat pull an old cardboard box out from under her bed and uncover a delicate glass miniature replica of her own bedroom. When she gently nudges one tiny corner of the model, the miniature tilts back on its own—and the real house answers in kind. Gravity flips, the floor gives way, and both of them tumble into a darkened, upside-down attic.

To set the house right, she must piece clues together across four connected rooms—lighting the attic, solving a physical counterbalance mechanism, repairing what breaks along the way, and restoring a missing keepsake. Yet setting gravity back to normal is only the beginning: once she looks closer at the miniature room, something inside it notices her back, and an escalating series of uncanny glitches turns a simple puzzle house into a desperate race to escape.

### Core Highlights
- **Thematic Core ("Small Beginnings"):** Every major consequence—inverted gravity, flooded pipes, uncanny notes, and the final nightmare—ripples outward from a single small interaction with a miniature room.
- **Four-Room Top-Down 3/4 Exploration:** Seamless transitions between the **Attic**, **Bedroom**, **Living Room**, and **Kitchen**, complete with trailing orange cat AI (`Cat.gd`) and reactive facial emotions (`NEUTRAL`, `HAPPY`, `SAD`, `FEARED`).
- **Tactile Interactive Minigames:** Click-and-drag cobweb sweeping, spark-dragging fire ignition, 2.5D seesaw gravity balancing, 3-valve pipe alignment, tablecloth physics revealing hidden codes, spot-the-difference photo inspection, and a 4-digit suitcase lock.
- **Escalating Horror & Multi-Room Chase:** Scripted cutscenes, dynamic light blackouts (`FlickerManager`), house-wide audio-visual disturbances (`HideAndSeekController`), and a tense pathfinding pursuit (`FinalChaseController` + `CounterpartChaser`) with obstacle hopping.
- **Adaptive Multi-Bus Audio:** Crossfading/hard-cut music state machine (`intro_calm`, `calm`, `dramatic`, `unsettling`, `puzzle`, `chase`), spatial panner whispers, looping room ambience, and procedural DSP SFX.

---

## Controls

Controls are handled directly in GDScript (`scripts/Player.gd`, `scripts/RoomBase.gd`, `scripts/IntroSequence.gd`, and modal task scripts).

### Gameplay Controls
| Input | Action |
| --- | --- |
| `W A S D` / `Arrow Keys` | Move character (8-directional, normalized diagonal speed) |
| `E` | Interact with highlighted objects, climb ladders, or use doors & stairs |
| `Left Click` | Click nearby interactables, doors, inventory slot, or minigame controls |
| `Right Click` / `Shift + Left Click` | Reverse valve rotation in the Kitchen sink puzzle |
| `Space` / `Enter` | Advance or dismiss dialogue |
| `Space` (during Final Chase) | Hop over low obstacles |
| `I` or `Shift + B` | Toggle Bag / Inventory drawer (or click the top-right slot) |
| `Esc` | Close active panels / Bag (or skip intro during `IntroSequence`) |
| Hold `Space` (`0.85s`) | Skip cutscenes |

### Accessibility & Player Settings
Saved automatically to `user://chase_settings.cfg` via `GameState`:
- **Audio Mute** (`MainMenu -> Settings`)
- **Player Speed Multiplier** (`0.6x`–`1.8x` in `MainMenu -> Settings`)
- **Touch Controls (`Auto` / `Always On` / `Off`)** (`MainMenu -> Settings` — automatically displays a multitouch virtual thumbstick, `USE [E]`, `HOP [Space]`, `BAG`, cutscene `SKIP`, and `< / >` valve buttons via `MobileTouchHUD` on phones/tablets)
- **Reduce Shake & Flicker** (toggleable in Finale HUD / Pause menu to cap screen shake and flashing)

<details>
<summary><strong>Playtest & Debug Shortcuts (Built into RoomBase & Kitchen)</strong></summary>

| Key | Effect |
| --- | --- |
| `1` / `2` / `3` / `4` | Warp to Attic / Bedroom / Living Room / Kitchen |
| `G` | Toggle upside-down gravity (`story_step` `0` vs `4`) |
| `V` | Trigger Kitchen leak warning cutscene |
| `0` | Jump to Living Room Cupboard Box on the rolling cart |
| `5` | Jump to Kitchen Sink task (`at_sink`) |
| `6` | Mark Kitchen Sink puzzle solved |
| `7` | Jump to Bedroom Notice Board (`at_board`) |
| `8` | Jump to Kitchen Tablecloth (`at_cloth`) |
| `9` | Jump to Bedroom Suitcase (`at_suitcase`) |
| `M` | Jump to Bag Dreamcatcher + Tassel merge (`at_merge`) |
| `K` | Start Hide-and-Seek sequence |
| `J` | Jump to Post-Hide-and-Seek Bedroom crash & Golden Key flow |
| `B` (without Shift) | Jump into Final Chase (`Bedroom`) |
| `L` | Jump to Kitchen Back Door escape segment in Final Chase |

</details>

---

## How to Run & Deploy

### Requirements
- **Godot Engine `4.8.stable.official`** (`6b1d9928d`, `GL Compatibility` renderer)

### Run Locally
1. Clone the repository:
   ```sh
   git clone https://github.com/Ujjwalsaivanga/HussHussHuss.git
   cd HussHussHuss
   ```
2. Open **Godot 4.8**, click **Import**, select `project.godot`, wait for asset import to finish, and press **F5** (launches `res://scenes/MainMenu.tscn`).
3. Or launch directly from the command line:
   ```sh
   # Fullscreen (default project setting: 640x360 viewport with integer scaling)
   /path/to/Godot --path .

   # Windowed mode for screen-sharing or testing
   /path/to/Godot --path . --windowed
   ```

### Build & Deploy (Web / Desktop)
`export_presets.cfg` includes **Web** (single-threaded HTML5 for both phone and desktop browsers), **Windows Desktop**, and **macOS** presets:
1. Open `project.godot` in Godot 4.8 and install **Export Templates** once via **Editor -> Manage Export Templates**.
2. Export via **Project -> Export** or CLI (`--headless --export-release "Web" build/web/index.html`):
   - **Web (Phone + PC Browser):** Uses `variant/thread_support=false` (`GL Compatibility`, `640x360` responsive canvas), so `build/web/` deploys cleanly to **GitHub Pages**, **Vercel**, **Netlify**, or **itch.io** without extra `COOP/COEP` headers.
   - **Desktop (Windows / macOS):** Export standalone executables via the `Windows Desktop` or `macOS` presets.
3. `project.godot` ships with only runtime gameplay autoloads (`AudioManager`, `StoryAudio`, `GameState`, `FlickerManager`)—no editor/automation plugins need to be stripped before export.

---

## How the Game Is Built (Architecture)

### Core Runtime & Autoload Singletons (`project.godot`)
- **`GameState` (`scripts/GameState.gd`):** Single source of truth for `story_step` (`0..13`), `current_room`, `spawn_tag`, progression flags (`torch_lit`, `lamp_puzzle_solved`, `sink_fixed`, `board_solved`, `suitcase_unlocked`, `dreamcatcher_restored`, `dreamcatcher_hung`, `golden_key_collected`, `chase_active`), inventory/combine state, signals (`story_step_changed`, `gravity_restored`, `inventory_changed`, `objective_changed`, `dialogue_requested`, `chase_ready`), and settings persistence.
- **`AudioManager` (`src/audio/AudioManager.gd`) & `StoryAudio` (`src/audio/StoryAudio.gd`):**
  - Builds runtime audio bus routing: `Master -> {Music, Voice, SFX -> {UI, World, Story, Footsteps, Spatial}}`.
  - Pre-allocates a **10-player SFX pool** with priority stealing (`UI/Voice=10`, `Story=9`, `World=5`, `Footsteps=2`), isolated stream duplication for `LOOP_FORWARD` ambience (`fire_crackle`, `light_buzz`, `house_rumble`, `breath_heavy`), stereo panner support (`SFX/Spatial`), 0.8s music crossfades, and hard cuts + pitch/volume urgency scaling during the Final Chase.
- **`FlickerManager` (`scripts/FlickerManager.gd`):** Group-driven (`"flickerable"`) ambient and emergency red lighting flicker, brief blackouts, and bulb-pop audio cues with shake/flash capping when accessibility mode is enabled.

### Scene & Room Pipeline
- **Entry & Cutscenes:** `MainMenu` (`scenes/MainMenu.tscn`, WebM/Ogg Theora intro video + Settings) -> `IntroSequence` (`scripts/IntroSequence.gd`, 4-act overworld & Pokémon-style inspect card simulation) -> `Attic`. Also features `BoxVideoCutscenePanel` (cupboard box note) and `MiniatureDoubleSequence` (zoom-in double reveal + paper message).
- **`RoomBase` (`scripts/RoomBase.gd`):** Shared base class inherited by `Attic.gd`, `Bedroom.gd`, `LivingRoom.gd`, and `Kitchen.gd`. Drives:
  - Dynamic upside-down gravity flip (`room_world.scale.y = -1`, reflected spawn & companion cat bounds, eased `restore_gravity()` animation).
  - Y-sorted furniture colliders (`ROOM_FURNITURE_DB`), shader outline highlights on nearby interactables, HUD objective/dialogue box, top-right quick slot + expandable Bag drawer (`[B]`/`[I]`), and fly-to-inventory tweens.
- **2.5D Miniature Puzzle Subsystem (`src/miniature/`):** Self-contained stages (`Stage.INVERTED_INTRO`, `Stage.POUR`, `Stage.SEESAW`, `Stage.RELAY`), launched inside rooms via `MiniatureTaskModal`. During gameplay, solving `Stage.SEESAW` at the Bedroom Table Lamp restores house gravity (`story_step -> 4`).
- **Horror Sequences (`scripts/HideAndSeekController.gd`, `scripts/FinalChaseController.gd`, `scripts/CounterpartChaser.gd`):** Scripted house disturbances (`knock_1..3`, `bedroom_crash`, `frame_drop`), kitchen countdown & cutscene transition, breadcrumb-following counterpart pursuit across rooms, hoppable chase obstacles, and padlocked back-door escape.

### Procedural Asset Synthesis Pipeline
All `.wav` sound effects, whisper cues, supporting loops (`intro_calm.wav`, `dramatic.wav`, `puzzle.wav`), and 2.5D miniature tile sprites (`assets/sprites/miniature/*.png`) were procedurally synthesized via Python DSP/pixel scripts (44.1 kHz 16-bit PCM WAVs with equal-power loop crossfades and DC/edge click removal) alongside hand-authored/team pixel art and `.ogg` stems (`calm.ogg`, `unsettling.ogg`, `chase.ogg`).

### Folder Structure
```text
.
├── assets/
│   ├── attic/             # Attic room art, broom, cobwebs, torches, chits
│   ├── audio/
│   │   ├── music/         # calm.ogg, unsettling.ogg, chase.ogg, intro_calm.wav, dramatic.wav, puzzle.wav
│   │   ├── sfx/           # ui/, world/, story/, footsteps/ WAV sound effects
│   │   └── voice/         # Character voice & whisper cues
│   ├── bedroom/           # Bedroom art, notice board, suitcase, dreamcatcher, miniature showcase
│   ├── characters/        # Girl, cat, and counterpart sprite sheets
│   ├── cutscenes/         # Main menu video, kitchen door, and box video cutscene assets
│   ├── items/             # Inventory item icons (torches, tassel, golden key)
│   ├── kitchen/           # Kitchen tiles, sink, fridge, tablecloth
│   ├── living/            # Living room walls/floor, fireplace animation, cart, furniture
│   └── sprites/           # 2.5D miniature puzzle tiles and player blink/idle sheet
├── data/                  # board_differences.json (5-difference notice board spec)
├── docs/                  # Internal notes & audio checklist
├── scenes/                # MainMenu, IntroSequence, Attic, Bedroom, LivingRoom, Kitchen, Player, Cat, UI panels
├── scripts/               # Gameplay, room logic, puzzles, controllers, GameState, FlickerManager
├── src/
│   ├── audio/             # AudioManager.gd, StoryAudio.gd
│   └── miniature/         # Standalone & modal 2.5D miniature puzzle levels
├── tests/                 # Headless Godot verification scripts and test scenes
├── CREDITS.md             # Asset source & license attribution table
├── LICENSE                # MIT License for source code
├── plan.md                # Master design & integration notes
└── project.godot          # Engine config (640x360 viewport, integer scaling, autoloads)
```

---

## Testing & Verification

Headless verification suites in `tests/` can be executed directly with Godot 4.8:

```sh
GODOT=/path/to/Godot

"$GODOT" --headless --path . --script res://tests/verify_intro.gd
"$GODOT" --headless --path . --script res://tests/verify_member2_sound.gd
"$GODOT" --headless --path . --script res://tests/verify_mobile_touch.gd
"$GODOT" --headless --path . --script res://tests/verify_opening.gd
"$GODOT" --headless --path . --script res://tests/verify_miniature_double.gd
"$GODOT" --headless --path . res://tests/audio_test.tscn -- --run-cp2-tests
"$GODOT" --headless --path . res://tests/story_sequence_test.tscn
"$GODOT" --headless --path . res://src/miniature/MiniaturePuzzle.tscn -- --test-stages
```

*(Note: `tests/verify_box_and_sink.gd` and `tests/kitchen_tasks_test.gd` are legacy/WIP test scripts from earlier iterations and are superseded by the suites above.)*

---

## Team & Roles — Team Anvaya

- **Ujjwal (`ujjwalsaivanga`):** Game Concept, Narrative Cutscenes (`IntroSequence`, `MiniatureDoubleSequence`), 2.5D Gravity Puzzles (`MiniaturePuzzle`), Audio Engineering & DSP Synthesis (`AudioManager`, `StoryAudio`, SFX/music integration)
- **Hari Sanjana (`Hari Sanjana`):** Lead Gameplay Systems, `MainMenu` & Settings, Room Flip & Cart Flow (`RoomBase`), `HideAndSeekController`, `FinalChaseController` + `CounterpartChaser` AI, `FlickerManager`, and Finale Sequences
- **Vasist (`Vasist05`):** Puzzle Minigames (`KitchenTaskPanel` sink/valves/cloth, `NoticeBoardPanel` spot-the-difference, Suitcase `7392` lock), Bag/Inventory & Item Combining, World Mechanics & Documentation
- **Geetasree (`Geetasree`):** Early Gameplay & Environment Prototyping

---

## Contributing & Open-Source Notes

Contributions, bug fixes, new rooms/puzzles, accessibility improvements, and additional audio/art packs are welcome!

1. **Adding a Room:** Create a scene in `scenes/` extending `RoomBase` (`scripts/RoomBase.gd`), register it in `GameState.ROOM_SCENES`, and hook exit `spawn_tag` / `target_tag` coordinates.
2. **Adding a Task:** Add progression booleans to `GameState.gd`, build a modal panel in `scripts/` (or add a stage to `src/miniature/MiniaturePuzzle.gd`), and expose proximity interaction via `_get_room_interactable()` / `_on_room_interact()`.
3. **Submitting PRs:** Keep `git diff --check` clean, import new assets via Godot (`--headless --import --quit`), verify affected `tests/*.gd` / `tests/*.tscn` checks pass, and record new assets in [CREDITS.md](CREDITS.md).

### Licensing & AI Disclosure
- **Source Code:** Licensed under the [MIT License](LICENSE).
- **Assets & Credits:** Tracked in [CREDITS.md](CREDITS.md). Code-generated `.wav` SFX, synthesized backing loops, and `assets/sprites/miniature/*.png` tiles are `CC0 / Original`; team-supplied artwork, cutscenes, `.ogg` stems (`calm.ogg`, `unsettling.ogg`, `chase.ogg`), and voice lines retain their attribution notes in [CREDITS.md](CREDITS.md).
- **AI Tooling Disclosure (Hackathon Rule Transparency):** Development utilized AI coding assistance (Antigravity) for GDScript refactoring, debugging, headless test harnesses, procedural Python DSP audio synthesis, and documentation, alongside human-directed game design, puzzle creation, visual assets, and integration.

---

<details>
<summary><strong>Spoilers: Complete Walkthrough & Puzzle Answers</strong></summary>

1. **Attic -> Living Room (Firestick & Fireplace):** Climb down from the **Attic** to the **Bedroom** and down to the **Living Room**. Climb onto the fireplace ladder to pick up the **Firestick** (`torch_unlit`), interact with the **Fireplace**, and drag a spark onto the flame to light it (`torch_lit`).
2. **Attic (Light, Broom & Cobweb):** Return to the **Attic**, place the lit torch into the wall **Holder**, grab the floating **Broom**, and sweep at least 90% of the **Cobweb** to uncover the glowing **Chit Riddle**.
3. **Bedroom (Table Lamp -> Gravity Restore & Miniature Double):** Interact with the **Table Lamp** beside the bed and solve the **2.5D Seesaw** stage (`Stage.SEESAW`) to restore normal gravity. Then inspect the **Miniature Showcase** (`MiniatureDoubleSequence`) to witness your counterpart drop a paper note (`"I WILL REPLACE YOU SOON."`).
4. **Living Room (Cart & Mom's Box):** Push/align the **Rolling Cart** beneath the cupboard, climb onto it, and open **Mom's Box** to collect the **Half Dreamcatcher** (`dreamcatcher_broken`) and trigger the Kitchen leak alert.
5. **Kitchen (Leaking Sink & Wet Note):** Check the **Fridge H2O Note**, open the **Leaking Sink**, and align the 3 valves to **`[UP, DOWN, RIGHT]`** (`[0, 2, 1]`). Pick up the **Wet Note** (`wet_note`) revealed beneath the drain.
6. **Bedroom (Spot the Difference):** Inspect the **Notice Board** beside the bed and spot all **5 differences** between the two photos to claim the dreamcatcher frame/hook clue.
7. **Kitchen (Tablecloth Code):** Pull the blue-checkered **Tablecloth** off the counter and inspect the hidden chit for the 4-digit code: **`7392`**.
8. **Bedroom (Suitcase & Restored Dreamcatcher):** Unlock the **Vintage Suitcase** with **`7392`** to obtain the **Crimson Tassel** (`tassel`). Open your **Bag** (`I` or `Shift+B`), select **Join Tassel + Dreamcatcher** (`dreamcatcher_restored`), and hang it on the wall nail beside the Bedroom door.
9. **Hide-and-Seek -> Golden Key -> Final Chase:** Survive the **Hide-and-Seek** blackout in the Kitchen hiding spot, investigate the Bedroom crash and newly slid-open **Dresser Drawer** to grab the **Golden Key**, then sprint through **Bedroom -> Living Room -> Kitchen** (hopping obstacles with `Space`) to unlock the **Kitchen Back Door** (`E`) and escape.

</details>
