export const CANVAS_W = 960;
export const CANVAS_H = 540;

// House geometry (2D side-view cross-section)
// Left column: Attic (above Bedroom) -> Bedroom -> Living Room
// Right column: Balcony (beside Bedroom, decorative only) -> Kitchen (beside Living Room, below Balcony)
export const HOUSE = {
  leftX: 90,
  midX: 480,
  rightX: 870,
  atticTopY: 55,
  atticFloorY: 175,
  bedroomFloorY: 330,
  groundFloorY: 490,
};

export const ROOMS = {
  attic: {
    id: 'attic',
    name: 'Attic',
    x: 90,
    y: 55,
    w: 390,
    h: 120,
    floorY: 175,
  },
  bedroom: {
    id: 'bedroom',
    name: 'Bedroom',
    x: 90,
    y: 175,
    w: 390,
    h: 155,
    floorY: 330,
  },
  balcony: {
    id: 'balcony',
    name: 'Balcony (Decorative)',
    x: 480,
    y: 175,
    w: 390,
    h: 155,
    floorY: 330,
    decorativeOnly: true,
  },
  livingRoom: {
    id: 'livingRoom',
    name: 'Living Room',
    x: 90,
    y: 330,
    w: 390,
    h: 160,
    floorY: 490,
  },
  kitchen: {
    id: 'kitchen',
    name: 'Kitchen',
    x: 480,
    y: 330,
    w: 390,
    h: 160,
    floorY: 490,
  },
};

export const LADDERS = {
  attic: {
    id: 'ladder_attic',
    x: 415,
    topY: 175,
    bottomY: 330,
    width: 34,
  },
  bedroom: {
    id: 'ladder_bedroom',
    x: 135,
    topY: 330,
    bottomY: 490,
    width: 34,
  },
};

// Periodic ambient light flickering (Section 20.2: ~3 minutes = 180s)
export const FLICKER_BASE_INTERVAL_SEC = 180;
export const FLICKER_DARK_INTERVAL_SEC = 135;

// Asset manifest: drop files into assets/ to override procedural defaults
export const ASSET_MANIFEST = {
  audio: {
    calm: 'assets/audio/music/calm.ogg',
    unsettling: 'assets/audio/music/unsettling.ogg',
    chase: 'assets/audio/music/chase.ogg',
    interact: 'assets/audio/sfx/ui/interact.wav',
    success: 'assets/audio/sfx/ui/success.wav',
    fail: 'assets/audio/sfx/ui/fail.wav',
    rumble: 'assets/audio/sfx/story/rumble.wav',
    clang: 'assets/audio/sfx/story/clang.wav',
    flicker: 'assets/audio/sfx/world/flicker.wav',
    footstep: 'assets/audio/sfx/footsteps/player_run.wav',
  },
  sprites: {
    girl: 'assets/characters/girl.png',
    girl_idle: 'assets/characters/girl_idle.png',
    girl_walk_side: 'assets/characters/girl_walk_side.png',
    girl_climb: 'assets/characters/girl_climb.png',
    cat: 'assets/characters/cat.png',
    cat_idle: 'assets/characters/cat_idle.png',
    cat_walk: 'assets/characters/cat_walk.png',
    miniature: 'assets/sprites/miniature.png',
    goldenKey: 'assets/sprites/golden_key.png',
  },
};
