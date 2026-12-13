# The Butterfly Effect

> One small tilt in a miniature world turns an ordinary house upside down.

Built for the jam theme **"Small Beginnings"**.

---

## Story (Spoiler-Free)

You wake up in a quiet house where something feels slightly off—gravity itself is inverted, the attic is pitch black, and a tiny miniature room in your bedroom holds a strange connection to the real house around you. Alongside your orange cat, you explore the attic, bedroom, living room, and kitchen to uncover notes, fix broken household mechanisms, and restore order before the house's darker presence catches up to you.

### What Makes It Interesting
- **A "Small Beginning" with House-Wide Consequences:** A tiny shift inside a miniature model ripples outward into inverted rooms, floating furniture, flickering lights, and escalating supernatural events.
- **2D Top-Down 3/4 Exploration + Tactile Mini-Games:** Every major object opens a dedicated interactive panel—sweeping cobwebs with the mouse, balancing a 2.5D seesaw puzzle, turning leaking sink valves by audio-visual feedback, pulling a tablecloth, and dialing a 4-digit combination lock.
- **Expressive Pixel Characters & Companion AI:** The protagonist blinks and shifts facial emotions (`NEUTRAL`, `HAPPY`, `SAD`, `FEARED`), while her cat trails her path across rooms.
- **Dynamic Audio & Atmosphere:** Calm storybook themes gradually give way to unsettling drones, periodic light flickers, scripted cutscenes, and a multi-room chase sequence.

---

## Implemented Features

- **4-Act Interactive Intro (`scenes/IntroSequence.tscn`):** Sets up the house and the reality-tilting miniature event before dropping into gameplay.
- **4 Connected Rooms:**
  - **Attic (`scenes/Attic.tscn`):** Darkness lighting circle (`PointLight2D`), wall torch holder, floating broom, interactive cobweb sweeping, and ladder hatch down to the Bedroom.
  - **Bedroom (`scenes/Bedroom.tscn`):** Bed, table lamp (2.5D seesaw mini-game), miniature showcase (`MiniatureDoubleSequence`), 5-difference notice board puzzle, combination-locked vintage suitcase, dresser drawer with golden key, and a wall hook for the restored dreamcatcher.
  - **Living Room (`scenes/LivingRoom.tscn`):** Fireplace spark mini-game, rolling wooden cart, Mom's box on top of the cupboard, and doorways/stairs to the Bedroom and Kitchen.
  - **Kitchen (`scenes/Kitchen.tscn`):** Fridge H2O note, 3-valve leaking sink puzzle with dynamic water/puddle effects, wet note pickup under the drain, counter tablecloth pull & glowing code chit, hiding spot, and locked back exit door.
- **Bag / Inventory & Item Combining:** Single quick-slot HUD in the top-right plus an expandable Bag panel (`I` or `Shift+B`) to inspect/equip items and combine parts into a restored item.
- **Hide-and-Seek & Final Chase (`HideAndSeekController`, `FinalChaseController`):** House-wide weird events, cutscene sequence, counterpart pursuit (`CounterpartChaser`) across rooms, obstacle hopping (`Space`), and escape lock unlocking.
- **Procedural Audio & Ambient Flicker (`AudioManager`, `StoryAudio`, `FlickerManager`):** Dynamic music transitions, pooled SFX categories (`UI`, `World`, `Story`, `Footsteps`), and periodic ambient light flickers.

---

## Controls

Controls are handled directly in GDScript (`scripts/Player.gd`, `scripts/RoomBase.gd`, `scripts/IntroSequence.gd`, and task panels) rather than `project.godot` InputMap actions.

### Gameplay Controls
| Input | Action |
| --- | --- |
| `W A S D` / `Arrow Keys` | Move character (4/8-directional, normalized diagonal speed) |
| `E` | Interact with highlighted object / climb ladders / use doors & stairs |
| `Left Click` | Click nearby interactables, doors, inventory slot, or mini-game controls |
| `Right Click` / `Shift + Left Click` | Reverse valve rotation in the Kitchen sink puzzle |
| `Space` / `Enter` | Advance or close dialogue box |
| `Space` (during Final Chase) | Hop over low obstacles |
| `I` or `Shift + B` | Toggle Bag / Inventory panel (also clickable via top-right slot) |
| `Esc` | Close Bag panel (or skip intro during `IntroSequence`) |
| Hold `Space` (`0.85s`) | Skip intro / warning cutscene |

### Debug / Developer Shortcuts (`RoomBase.gd`, `Kitchen.gd`)
| Key | Effect |
| --- | --- |
| `1` / `2` / `3` / `4` | Warp to Attic / Bedroom / Living Room / Kitchen |
| `G` | Toggle gravity flipped / normal (`story_step` 0 vs 4) |
| `V` | Trigger warning cutscene |
| `5` | Jump to Kitchen sink task |
| `6` | Complete/skip Kitchen sink puzzle |
| `7` | Jump to Bedroom notice board |
| `8` | Jump to Kitchen tablecloth |
| `9` | Jump to Bedroom suitcase |
| `0` | Jump to Living Room cupboard box |
| `M` | Jump to Dreamcatcher + Tassel merge in Bag |
| `K` | Start Hide-and-Seek sequence |
| `J` | Jump to Golden Key drawer sequence |
| `B` (without Shift) | Start Final Chase debug run |
| `L` | Jump directly to locked Kitchen back door in Final Chase |

---

## How to Run

### Requirements
- **Godot Engine `4.8.stable.official`** (`6b1d9928d`, `GL Compatibility` renderer)

### Open & Play
1. Clone or download the repository and switch to the active branch (`ujjwal`).
2. Open **Godot 4.8** and click **Import**, then select `project.godot` in the project root.
3. Wait for Godot to finish importing assets (`.png`, `.wav`, `.ogg`, `.jpg`).
4. Press **F5** (or click **Run Project**) to start from `res://scenes/IntroSequence.tscn`.

> **Export Note:** No `export_presets.cfg` file is currently configured in the repository. Before creating a public Web or Desktop export, add export presets in **Project → Export** and disable the `McpInteractionServer` autoload (`res://mcp_interaction_server.gd`) in `project.godot`.

---

## Folder Structure

```text
.
├── .agents/          # Antigravity agent skills (e.g. game-audio) and workflow config
├── assets/           # Pixel art, cutscenes, item icons, music (.ogg/.wav), SFX, and voice lines
│   ├── attic/        # Attic walls, floor, broom, cobwebs, torch frames, chits
│   ├── audio/        # music/, sfx/{ui,world,story,footsteps}/, and voice/
│   ├── bedroom/      # Room shell, furniture, notice board, suitcase, dreamcatcher, miniature sprites
│   ├── characters/   # Girl, cat, and counterpart sprites
│   ├── cutscenes/    # Kitchen door cutscene sprite sheets and audio
│   ├── items/        # Inventory item sprites (tassel, golden key, torches)
│   ├── kitchen/      # Kitchen walls/floor, sink, fridge, tablecloth
│   ├── living/       # Living room walls, fireplace frames, cart, furniture, box cutscene frames
│   └── sprites/      # 2.5D miniature puzzle tiles and character sheet
├── data/             # JSON puzzle data (board_differences.json)
├── docs/             # Project notes and audio checklist
├── scenes/           # Godot .tscn scenes for rooms, player, cat, intro, and UI panels
├── scripts/          # Core GDScript gameplay, room controllers, puzzles, chase, and GameState
├── skills/           # Workspace skill directory
├── src/              # Modular subsystems: audio/ (AudioManager, StoryAudio) and miniature/ (2.5D puzzles)
├── tests/            # Verification and test scripts/scenes
├── CREDITS.md        # Asset attribution and license tracking
├── mcp_interaction_server.gd  # Local MCP debug/automation server autoload
├── plan.md           # Design notes and confirmed layout/mechanics details
└── project.godot     # Engine configuration (640x360 viewport, integer scaling, autoloads)
```

---

## How It Works

### Rooms & Interactions
- **`GameState` (`scripts/GameState.gd`):** Global autoload holding `story_step`, `current_room`, `spawn_tag`, boolean progression flags (`torch_lit`, `lamp_puzzle_solved`, `sink_fixed`, `board_solved`, `suitcase_unlocked`, `dreamcatcher_restored`, `golden_key_collected`, `chase_active`, etc.), `inventory`, `held_item`, and signals (`story_step_changed`, `gravity_restored`, `inventory_changed`, `dialogue_requested`).
- **`RoomBase` (`scripts/RoomBase.gd`):** Base class extended by `Attic.gd`, `Bedroom.gd`, `LivingRoom.gd`, and `Kitchen.gd`. It handles Y-sorting, gravity-flip visual inversion (`room_world`), exit areas, HUD/objective/dialogue display, top-right inventory slot + Bag panel, fly-to-inventory animations, and ambient flicker hooks.
- **Room-Specific Logic:** Each room overrides `_get_room_interactable()`, `_on_room_interact()`, and `_on_room_click_custom()` to expose proximity prompts and open modal mini-games (`MiniatureTaskModal`, `KitchenTaskPanel`, `DustSweepPanel`, `NoticeBoardPanel`, `LightTorchPanel`, `BedroomDrawerPanel`).

### Adding a New Room or Task
- **New Room:**
  1. Create a scene in `scenes/` whose root extends `RoomBase` (`scripts/RoomBase.gd`).
  2. Register its scene path in `GameState.ROOM_SCENES` (`scripts/GameState.gd`).
  3. Define exit entries in the new room (and matching entrance exits in adjacent rooms) using `spawn_tag` / `target_tag`.
- **New Task / Mini-Game:**
  1. Add progression flags to `scripts/GameState.gd`.
  2. Create a modal/panel script in `scripts/` (or a `MiniaturePuzzle.Stage` in `src/miniature/`).
  3. Wire proximity detection in the target room's `_get_room_interactable()` and trigger it inside `_on_room_interact()`.

---

## Screenshots

> **TODO:** Add final gameplay screenshots to `docs/screenshots/` and update the links below.

- `![Intro Sequence](TODO: path/to/intro.png)`
- `![Attic](TODO: path/to/attic.png)`
- `![Bedroom](TODO: path/to/bedroom.png)`
- `![Living Room](TODO: path/to/living_room.png)`
- `![Kitchen](TODO: path/to/kitchen.png)`

---

## Known Issues & Unfinished Work

- **No Export Presets:** `export_presets.cfg` is not yet created; `McpInteractionServer` is still active in `project.godot` autoloads and should be removed/disabled before shipping a public build.
- **Placeholder Fallbacks:** Several scripts retain `_create_placeholder_tex` fallbacks for minor props/textures if an asset fails to load.
- **Pending Attributions:** `CREDITS.md` still has `_TBD_` entries for user-supplied music (`calm.ogg`, `unsettling.ogg`, `chase.ogg`), voice lines, and some team-supplied sprites.
- **Minor Runtime Warnings:** `GameState.gd` has an unused `chase_ready` signal warning, and `AudioManager.gd` creates `Music`, `SFX`, and `Voice` audio buses dynamically at runtime.
- **Design Open Items (`plan.md`):** Whether the attic's top balcony is interactive or decorative is not finalized.

---

## Team & Roles

> **TODO:** Fill in each team member's specific role(s) (Programming, Art, Audio, Narrative, Level Design).

- **ujjwal (`ujjwalsaivanga`)** — *TODO*
- **Hari Sanjana** — *TODO*
- **Vasist05** — *TODO*
- **Geetasree** — *TODO*

---

## Credits

Details tracked in [CREDITS.md](CREDITS.md):

- **Project-Generated Audio (`CC0 / Original`):**
  - `assets/audio/music/{intro_calm,dramatic,puzzle}.wav` (Python synthesis)
  - `assets/audio/sfx/ui/*`, `assets/audio/sfx/world/*`, `assets/audio/sfx/story/*`, `assets/audio/sfx/footsteps/*` (Python synthesis)
- **User-Supplied Audio (*License TODO*):**
  - `assets/audio/music/{calm,unsettling,chase}.ogg`
  - `assets/audio/voice/{darling_hide,know_youre_in_there,ending_whisper}.wav`
- **Sprites & Art:**
  - `assets/sprites/miniature/{bark,crate,dirt_side,exit_door,gong,grass_top,plank,stone,stone_tile,tree,water_tile}.png` — Project-generated procedural pixel art (`CC0 / Original`)
  - `assets/sprites/miniature/character_sheet.png` — Team-supplied character artwork (`Project-internal`)
  - Room, character, item, and cutscene sprites (`assets/{attic,bedroom,living,kitchen,characters,items,cutscenes}/`) — Team-supplied (*License / Source TODO*)
- **Fonts:** Godot default built-in UI font (no custom font files in repo)
- **AI & Development Tools:**
  - **Antigravity** (AI coding, debugging, audio/gameplay integration, and documentation assistance)
  - *TODO: List any external AI art/audio generation tools used for sprites or voice lines, if applicable.*

---

<details>
<summary><strong>Spoilers: Full Walkthrough & Puzzle Answers</strong></summary>

1. **Attic (Darkness & First Clues):**
   - Climb down the hatch to the **Bedroom**, then down the stairs to the **Living Room**.
2. **Living Room (Firestick & Fireplace):**
   - Climb the ladder above the fireplace to grab the unlit **Firestick** (`torch_unlit`).
   - Interact with the **Fireplace** and drag the spark onto the logs to get the **Lit Firestick** (`torch_lit`).
3. **Attic (Light & Broom & Cobweb):**
   - Return to the **Attic** and place the **Lit Firestick** into the wall **Holder** to light the room.
   - Climb the ladder to collect the floating **Broom** (`clean_broom`).
   - Use the broom on the large **Cobweb** (drag to sweep at least 90% clear) to reveal the glowing **Chit Riddle** (`chit_riddle`).
4. **Bedroom (Restore Gravity):**
   - The riddle points to the **Table Lamp** above the bed (*"Too dim, you squint. Too bright, you blink. Find the middle..."*).
   - Interact with the **Table Lamp** and complete the **2.5D Seesaw** mini-game (`Stage.SEESAW`) to restore normal gravity across the house.
5. **Living Room (Mom's Box):**
   - Push/align the rolling **Cart** under the cupboard (`cart_placed`), climb onto it, and open **Mom's Box** to obtain the **Half Dreamcatcher** (`dreamcatcher_broken` / `dreamcatcher_incomplete`).
6. **Kitchen (Sink Leak & Wet Note):**
   - Read the **H2O Note** on the **Fridge**: *"Hot rises, so Red looks to the sky. Cold sinks, so Blue looks to the ground. Green goes with the flow, and the flow runs to the right."*
   - Open the **Leaking Sink** panel and turn the 3 valves to **`[UP, DOWN, RIGHT]`** (`SINK_SOLUTION = [0, 2, 1]`).
   - Pick up the **Wet Note** (`wet_note`) from under the sink drain.
7. **Bedroom (Notice Board):**
   - The wet note points to the **Notice Board** beside the bed. Find all **5 differences** between the two photos (`Shelf item`, `Wall tapestry`, `Vase flowers`, `Sofa cushion`, `Mother necklace` in `data/board_differences.json`).
8. **Kitchen (Tablecloth Code):**
   - Pull the blue-checkered **Tablecloth** off the counter and pick up the glowing paper to get the 4-digit code: **`7392`**.
9. **Bedroom (Suitcase & Restored Dreamcatcher):**
   - Interact with the **Vintage Travel Suitcase** and enter **`7392`** to collect the **Crimson Tassel** (`tassel`).
   - Open the **Bag** (`I` or `Shift+B`) and click **Join Tassel + Dreamcatcher** to create the **Whole Dreamcatcher** (`dreamcatcher_restored`).
   - Hang it on the wall hook beside the Bedroom door (`dreamcatcher_hung`).
10. **Hide-and-Seek & Final Escape:**
    - Complete the **Hide-and-Seek** sequence (head to the Kitchen hiding spot when prompted).
    - Open the **Bedroom Drawer** to collect the **Golden Key** (`golden_key`).
    - During the **Final Chase**, run from the Counterpart (hopping low obstacles with `Space`) through the **Bedroom → Living Room → Kitchen** and unlock the **Kitchen Back Door** (`E`) to escape.

</details>
