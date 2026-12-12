import {
  FLICKER_BASE_INTERVAL_SEC,
  FLICKER_DARK_INTERVAL_SEC,
  HOUSE,
} from './config.js';
import { audio } from './audio.js';
import { GameUI } from './ui.js';
import { renderGame } from './renderer.js';
import { getRoomName, updateCounterpart, updatePhysics } from './physics.js';
import {
  failChase,
  grabGoldenKeyFromDrawer,
  handleInventoryCombine,
  hangDreamcatcherOnWall,
  isStoolAtCupboard,
  openKitchenDoorAfterKnocks,
  placeStickInHolder,
  resetCameraZoom,
  startBarricadeTask,
  startBedroomLampTask,
  startBroomTask,
  startCardboardBoxTask,
  startChitRiddleTask,
  startFirewoodTask,
  startKitchenClothTask,
  startKitchenSinkTask,
  startMessTask,
  startMiniatureInspectTask,
  startSuitcaseTask,
  startVisionBoardTask,
  triggerEnding,
  updateObjective,
} from './story.js';

const canvas = document.getElementById('game-canvas');
const ctx = canvas.getContext('2d');
const keys = new Set();

function createInitialState() {
  return {
    furnitureUpsideDown: true,
    limitedVision: true,
    hasLitStick: false,
    atticIlluminated: false,
    hasCleanBroom: false,
    messCleaned: false,
    riddleRead: false,
    lampFixed: false,
    boxOpened: false,
    boxOnFloor: false,
    sinkOverflowing: false,
    sinkFixed: false,
    visionBoardDone: false,
    clothLifted: false,
    suitcaseUnlocked: false,
    dreamcatcherRestored: false,
    hideAndSeekPhase: null,
    kitchenDoorClosed: false,
    knockTimer: 0,
    doorShakeTimer: 0,
    miniatureInspected: false,
    dreamcatcherHung: false,
    drawerGlowing: false,
    hasGoldenKey: false,
    chaseActive: false,
    chaseTimer: 0,
    bedroomDoorOpen: false,
    escaped: false,
    shakeTimer: 0,
    counterpart: null,
    obstacles: [],
    inventory: [],
    cat: {
      x: 96,
      y: HOUSE.atticFloorY - 22,
      w: 22,
      h: 22,
      facing: 1,
      moving: false,
    },
    ambientFlickerCountdown: FLICKER_BASE_INTERVAL_SEC,
    ambientFlickerTimer: 0,
    flickerAlpha: 0,
    camera: {
      x: 480,
      y: 270,
      zoom: 1.0,
      targetX: 480,
      targetY: 270,
      targetZoom: 1.0,
    },
    stool: { x: 225, y: HOUSE.groundFloorY, w: 32, h: 24 },
    player: {
      x: 120,
      y: HOUSE.atticFloorY - 42,
      w: 22,
      h: 42,
      vy: 0,
      facing: 1,
      onGround: true,
      onLadder: false,
      grabbedStool: null,
      stepTimer: 0,
    },
  };
}

let state = createInitialState();

const ui = new GameUI((action) => {
  if (action === 'flicker') {
    triggerAmbientFlicker();
  } else if (action === 'vision') {
    state.limitedVision = !state.limitedVision;
  } else if (action === 'reset') {
    state = createInitialState();
    ui.hideOverlay();
    ui.setChaseTimer(null);
    resetCameraZoom(state);
    ui.renderInventory(state.inventory, () => handleInventoryCombine(state, ui));
    updateObjective(state, ui);
    ui.say(
      'PROTAGONIST',
      'I landed in the attic... Every room’s furniture is upside down! Only the attic is dark—let me head down to the living room and light the firewood stick beside the fireplace.'
    );
    audio.playMusic('unsettling');
  }
});

function triggerAmbientFlicker() {
  state.ambientFlickerTimer = 0.36;
  audio.playSfx('flicker');
}

function updateCatCompanion(state, dt) {
  const c = state.cat;
  const p = state.player;
  if (!c || !p) return;

  const pFloorY = p.y + p.h;
  const cFloorY = c.y + c.h;
  // Snap vertically if the player climbed to another floor
  if (Math.abs(pFloorY - cFloorY) > 56) {
    c.x = p.x - p.facing * 26;
    c.y = pFloorY - c.h;
    c.facing = p.facing;
    c.moving = false;
    return;
  }

  const targetX = p.x - p.facing * 24;
  const dx = targetX - c.x;
  if (Math.abs(dx) > 4) {
    const spd = Math.abs(dx) > 65 ? 160 : 115;
    c.x += Math.sign(dx) * Math.min(Math.abs(dx), spd * dt);
    c.facing = dx >= 0 ? 1 : -1;
    c.moving = true;
  } else {
    c.facing = p.facing;
    c.moving = false;
  }
  c.y += (pFloorY - c.h - c.y) * Math.min(1, dt * 12);
}

function getNearbyInteractable() {
  const p = state.player;
  const px = p.x + p.w / 2;
  const feetY = p.y + p.h;
  const onGroundLevel = Math.abs(feetY - HOUSE.groundFloorY) < 30;
  const inBedroom = Math.abs(feetY - HOUSE.bedroomFloorY) < 22;

  if (p.grabbedStool) {
    return { type: 'release_stool', label: '[E] Release Stool' };
  }

  // Final Chase interactions
  if (state.chaseActive) {
    if (!state.bedroomDoorOpen && inBedroom && Math.abs(px - 152) < 42) {
      return { type: 'open_bedroom_door', label: '[E] Open Bedroom Door' };
    }
    if (onGroundLevel && px < 135) {
      return { type: 'front_door', label: '[E] Try Front Door' };
    }
    if (onGroundLevel && px > 820) {
      return { type: 'kitchen_backdoor', label: '[E] Unlock Kitchen Backdoor (Golden Key)' };
    }
    return null;
  }

  // Hide & Seek Kitchen Door
  if (state.hideAndSeekPhase === 'need_barricade' && onGroundLevel && Math.abs(px - 495) < 55) {
    return { type: 'barricade_door', label: '[E] Close & Barricade Kitchen Door' };
  }
  if (state.hideAndSeekPhase === 'need_open_door' && onGroundLevel && Math.abs(px - 495) < 55) {
    return { type: 'open_kitchen_door', label: '[E] Open Kitchen Door' };
  }

  // Section 10: Miniature, Wall Hook, Glowing Drawer
  if (state.hideAndSeekPhase === 'inspect_miniature' && !state.miniatureInspected && inBedroom && Math.abs(px - 218) < 40) {
    return { type: 'miniature', label: '[E] Inspect Shattered Miniature' };
  }
  if (state.miniatureInspected && !state.dreamcatcherHung && inBedroom && Math.abs(px - 345) < 40) {
    return { type: 'hang_dreamcatcher', label: '[E] Hang Restored Dreamcatcher' };
  }
  if (state.drawerGlowing && !state.hasGoldenKey && inBedroom && Math.abs(px - 218) < 40) {
    return { type: 'grab_key', label: '[E] Take Glowing Golden Key' };
  }

  // Earlier steps
  if (!state.hasLitStick && !state.atticIlluminated && Math.abs(px - 358) < 42 && onGroundLevel) {
    return { type: 'firewood', label: '[E] Light Firewood Stick' };
  }
  if (state.hasLitStick && !state.atticIlluminated && Math.abs(px - 128) < 38 && Math.abs(feetY - HOUSE.atticFloorY) < 18) {
    return { type: 'holder', label: '[E] Place Lit Stick in Holder' };
  }
  if (state.atticIlluminated && !state.hasCleanBroom && Math.abs(px - 185) < 40 && Math.abs(feetY - HOUSE.atticFloorY) < 18) {
    return { type: 'broom', label: '[E] Clean Dusty Broomstick' };
  }
  if (state.hasCleanBroom && !state.messCleaned && Math.abs(px - 295) < 40 && Math.abs(feetY - HOUSE.atticFloorY) < 18) {
    return { type: 'mess', label: '[E] Clean Mess with Broomstick' };
  }
  if (state.messCleaned && Math.abs(px - 295) < 40 && Math.abs(feetY - HOUSE.atticFloorY) < 18) {
    return { type: 'chit', label: '[E] Read Glowing Chit Riddle' };
  }
  if (state.riddleRead && !state.lampFixed && inBedroom && Math.abs(px - 262) < 40) {
    return { type: 'bedroom_lamp', label: '[E] Adjust Bedroom Tall Lamp' };
  }

  const standingOnStool =
    state.stool &&
    px >= state.stool.x &&
    px <= state.stool.x + state.stool.w &&
    Math.abs(feetY - (HOUSE.groundFloorY - state.stool.h)) < 8;

  if (state.lampFixed && !state.boxOpened && isStoolAtCupboard(state.stool) && standingOnStool && Math.abs(px - 436) < 48) {
    return { type: 'cardboard_box', label: '[E] Open Cardboard Box on Cupboard' };
  }
  if (state.lampFixed && !state.boxOpened && Math.abs(px - (state.stool.x + state.stool.w / 2)) < 42 && onGroundLevel) {
    return { type: 'grab_stool', label: '[E] Grab / Move Stool' };
  }
  if (state.sinkOverflowing && !state.sinkFixed && Math.abs(px - 595) < 46 && onGroundLevel) {
    return { type: 'kitchen_sink', label: '[E] Fix Overflowing Sink' };
  }
  if (state.sinkFixed && !state.visionBoardDone && inBedroom && Math.abs(px - 414) < 42) {
    return { type: 'vision_board', label: '[E] Inspect Vision Board (0/5)' };
  }
  if (state.visionBoardDone && !state.clothLifted && Math.abs(px - 560) < 42 && onGroundLevel) {
    return { type: 'kitchen_cloth', label: '[E] Lift Kitchen Cloth' };
  }
  // Suitcase is now in the Bedroom (x = 166)
  if (state.clothLifted && !state.suitcaseUnlocked && inBedroom && Math.abs(px - 166) < 40) {
    return { type: 'suitcase', label: '[E] Unlock Bedroom Suitcase' };
  }

  return null;
}

function handleInteract() {
  if (ui.isTaskOpen() || state.escaped) return;
  const target = getNearbyInteractable();
  if (!target) return;

  audio.playSfx('interact');
  if (target.type === 'firewood') startFirewoodTask(state, ui);
  else if (target.type === 'holder') placeStickInHolder(state, ui);
  else if (target.type === 'broom') startBroomTask(state, ui);
  else if (target.type === 'mess') startMessTask(state, ui);
  else if (target.type === 'chit') startChitRiddleTask(state, ui);
  else if (target.type === 'bedroom_lamp') startBedroomLampTask(state, ui);
  else if (target.type === 'grab_stool') state.player.grabbedStool = state.stool;
  else if (target.type === 'release_stool') {
    state.player.grabbedStool = null;
    updateObjective(state, ui);
  } else if (target.type === 'cardboard_box') startCardboardBoxTask(state, ui);
  else if (target.type === 'kitchen_sink') startKitchenSinkTask(state, ui);
  else if (target.type === 'vision_board') startVisionBoardTask(state, ui);
  else if (target.type === 'kitchen_cloth') startKitchenClothTask(state, ui);
  else if (target.type === 'suitcase') startSuitcaseTask(state, ui);
  else if (target.type === 'barricade_door') startBarricadeTask(state, ui);
  else if (target.type === 'open_kitchen_door') openKitchenDoorAfterKnocks(state, ui);
  else if (target.type === 'miniature') startMiniatureInspectTask(state, ui);
  else if (target.type === 'hang_dreamcatcher') hangDreamcatcherOnWall(state, ui);
  else if (target.type === 'grab_key') grabGoldenKeyFromDrawer(state, ui);
  else if (target.type === 'open_bedroom_door') {
    state.bedroomDoorOpen = true;
    audio.playSfx('success');
  } else if (target.type === 'front_door') {
    ui.showCaption('[The front door is jammed shut! Run to the kitchen backdoor!]');
    audio.playSfx('clang');
  } else if (target.type === 'kitchen_backdoor') {
    triggerEnding(state, ui);
  }
}

window.addEventListener('keydown', (e) => {
  keys.add(e.code);
  if (!state.escaped) {
    audio.playMusic(state.chaseActive || state.hideAndSeekPhase ? 'chase' : 'unsettling');
  }

  if (e.code === 'KeyE') {
    handleInteract();
  } else if (e.code === 'Space' || e.code === 'Enter') {
    if (ui.isTaskOpen()) ui.stepTask();
    else if (!state.chaseActive) ui.advance();
  } else if (e.code === 'Escape' && ui.isTaskOpen()) {
    ui.closeTask();
  }
});

window.addEventListener('keyup', (e) => {
  keys.delete(e.code);
});

let lastTime = performance.now();
function loop(now) {
  const dt = Math.min(0.05, (now - lastTime) / 1000);
  lastTime = now;

  if (state.shakeTimer > 0) state.shakeTimer = Math.max(0, state.shakeTimer - dt);
  if (state.doorShakeTimer > 0) state.doorShakeTimer = Math.max(0, state.doorShakeTimer - dt);

  if (state.hideAndSeekPhase === 'knocking') {
    state.knockTimer -= dt;
    if (state.knockTimer <= 0) {
      state.hideAndSeekPhase = 'need_open_door';
      updateObjective(state, ui);
    }
  }

  state.ambientFlickerCountdown -= dt;
  if (state.ambientFlickerCountdown <= 0) {
    triggerAmbientFlicker();
    state.ambientFlickerCountdown = state.escaped
      ? FLICKER_BASE_INTERVAL_SEC
      : FLICKER_DARK_INTERVAL_SEC;
  }

  if (state.ambientFlickerTimer > 0) {
    state.ambientFlickerTimer = Math.max(0, state.ambientFlickerTimer - dt);
    state.flickerAlpha = Math.sin(state.ambientFlickerTimer * 45) > 0 ? 0.42 : 0.12;
  } else {
    state.flickerAlpha = 0;
  }

  const lerp = Math.min(1, dt * 6);
  state.camera.x += (state.camera.targetX - state.camera.x) * lerp;
  state.camera.y += (state.camera.targetY - state.camera.y) * lerp;
  state.camera.zoom += (state.camera.targetZoom - state.camera.zoom) * lerp;

  if (!ui.isTaskOpen() && !state.escaped) {
    const prevX = state.player.x;
    updatePhysics(state, keys, dt);
    state.player.moving = Math.abs(state.player.x - prevX) > 0.1;
    updateCatCompanion(state, dt);
    updateObjective(state, ui);

    if (state.chaseActive) {
      state.chaseTimer -= dt;
      ui.setChaseTimer(state.chaseTimer);
      const caught = updateCounterpart(state, dt);
      if (caught || state.chaseTimer <= 0) {
        failChase(state, ui);
      }
    }
  }

  ui.setRoom(getRoomName(state.player));
  const nearby = getNearbyInteractable();
  ui.setInteractPrompt(nearby ? nearby.label : null);
  ui.update(dt);

  renderGame(ctx, state);
  requestAnimationFrame(loop);
}

requestAnimationFrame(loop);
