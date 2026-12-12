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
    player: 'assets/sprites/player.png',
    counterpart: 'assets/sprites/counterpart.png',
    cat: 'assets/sprites/cat.png',
    phone: 'assets/sprites/phone.png',
    atticDarkBg: 'assets/sprites/room_attic_dark_bg.png',
    atticLitBg: 'assets/sprites/room_attic_lit_bg.png',
    bedroomBg: 'assets/sprites/room_bedroom_bg.png',
    kitchenBg: 'assets/sprites/room_kitchen_bg.png',
    livingBg: 'assets/sprites/room_living_bg.png',
    fireplaceSheet: 'assets/sprites/fireplace_sequence_sheet.png',
    firestickSheet: 'assets/sprites/firestick_sequence_sheet.png',
    atticBracketEmpty: 'assets/sprites/attic_bracket_empty.png',
    broomSheet: 'assets/sprites/broom_ceiling_sequence_sheet.png',
    messSheet: 'assets/sprites/ceiling_mess_sequence_sheet.png',
    chitSheet: 'assets/sprites/glowing_chit_sequence_sheet.png',
    ladder: 'assets/sprites/ladder_wood.png',
    uiLogs: 'assets/sprites/ui_fireplace_logs.png',
    uiKindling: 'assets/sprites/ui_fireplace_kindling.png',
    uiFlint: 'assets/sprites/ui_fireplace_flint.png',
    diningCloth: 'assets/sprites/dining_cloth.png',
    diningClothLifted: 'assets/sprites/dining_cloth_lifted.png',
    uiDiningCloth: 'assets/sprites/ui_dining_cloth.png',
    uiDiningClothLifted: 'assets/sprites/ui_dining_cloth_lifted.png',
    uiCodePaper: 'assets/sprites/ui_code_paper.png',
    suitcaseLocked: 'assets/sprites/suitcase_locked.png',
    suitcaseOpen: 'assets/sprites/suitcase_open.png',
    uiSuitcaseLocked: 'assets/sprites/ui_suitcase_locked.png',
    uiSuitcaseOpen: 'assets/sprites/ui_suitcase_open.png',
    uiSuitcaseLock: 'assets/sprites/ui_suitcase_lock.png',
    uiMissingTassel: 'assets/sprites/ui_missing_tassel.png',
  },
};

export const SPRITE_SHEETS = {
  fireplaceSheet: { frameW: 180, frameH: 200, count: 6 },
  firestickSheet: { frameW: 104, frameH: 192, count: 6 },
  broomSheet: { frameW: 128, frameH: 230, count: 3 },
  messSheet: { frameW: 168, frameH: 136, count: 2 },
  chitSheet: { frameW: 160, frameH: 156, count: 2 },
};
