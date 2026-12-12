# Credits & Asset Licenses

> **Non-negotiable:** List every external asset (audio, sprites, fonts) added to `assets/` along with its author, source URL, and license.

## Default Prototype Assets (Built-in)
- **Procedural Pixel-Art Renderer (`src/renderer.js`):** Built-in HTML5 Canvas fallback graphics (MIT / Project-owned).
- **Procedural Web Audio Synthesizer (`src/audio.js`):** Built-in Web Audio API fallback SFX & ambient music (MIT / Project-owned).

## Custom Assets (Add below as you drop files into `assets/`)
| Asset Path | Creator / Source | License | Notes |
| --- | --- | --- | --- |
| `assets/audio/music/calm.ogg` | _TBD_ | _TBD_ | Replace placeholder when ready |
| `assets/audio/music/unsettling.ogg` | _TBD_ | _TBD_ | Replace placeholder when ready |
| `assets/audio/music/chase.ogg` | _TBD_ | _TBD_ | Replace placeholder when ready |
| `assets/sprites/` | _TBD_ | _TBD_ | Custom pixel art sprites |

---

# Credits & Asset Licenses (`src/miniature`)

## Sprites & Art

| Asset Path | Creator / Source | License | Notes |
| --- | --- | --- | --- |
| `assets/sprites/miniature/{bark,crate,dirt_side,exit_door,gong,grass_top,plank,stone,stone_tile,tree,water_tile}.png` | Project-generated procedural pixel art | CC0 / Original | 2.5D miniature puzzle props & tiles |
| `assets/sprites/miniature/character_sheet.png` | Team-supplied character artwork | Project-internal | 5-frame blinking / eye-tracking sheet |

## Audio

- Delegates to `AudioManager` & `StoryAudio` (`assets/audio/...` in `ujjwal` branch) when mounted in *The Butterfly Effect*, with `MiniatureSfxSynth` procedural fallback standalone.
