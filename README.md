# Butterfly Effect — Playable Prototype

A 2D side-view narrative puzzle prototype built with HTML5 Canvas and vanilla ES Modules. It uses procedural pixel-art and Web Audio API synthesis as defaults, and automatically loads your custom files from `assets/` as you add them.

## House Layout
- **Attic** (top-left, above the Bedroom): Appears right after the gravity event and remains part of the house. Its top is a plant-lined balcony mirroring the Bedroom balcony.
- **Bedroom** (middle-left, below the Attic, above the Living Room): Houses the **Miniature House**.
- **Balcony** (middle-right, beside the Bedroom): Decorative only, with plants.
- **Living Room** (bottom-left, below the Bedroom): Connected to the Bedroom via ladder and to the Kitchen on the right.
- **Kitchen** (bottom-right, beside the Living Room on the same level, below the Balcony).

## Key Prototype Mechanics
- **Top Challenge Bar & Bottom Dialogue Box:** Current objective is always visible at the top; narrative dialogue appears at the bottom.
- **Gravity Event & Attic Reveal:** Tilting the miniature in the Bedroom triggers the gravity event and reveals the Attic above the Bedroom.
- **Limited-Vision Sequence:** After gravity reverses, visibility is restricted to a radius around the main character (similar to *Among Us*). Find **two carts**, position them to reach the ladder, and climb up to the Bedroom.
- **Periodic Light Flickering:** Ambient lights briefly flicker roughly every **3 minutes** (180s) without interrupting gameplay, separate from scripted lighting events (e.g., Golden Key pickup).

## Running the Prototype
```powershell
python -m http.server 8000
```
Then open [http://localhost:8000](http://localhost:8000).

## Controls
- **Move:** `A` / `D` or `←` / `→`
- **Climb Ladder:** `W` / `S` or `↑` / `↓`
- **Interact / Push or Pull Cart:** `E`
- **Advance Dialogue:** `Space` / `Enter` / Click dialogue box
- **Prototype Tools:** Use the collapsible corner menu to jump to phases or test the 3-minute flicker immediately.
