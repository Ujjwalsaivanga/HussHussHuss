import {
  FLICKER_BASE_INTERVAL_SEC,
  FLICKER_DARK_INTERVAL_SEC,
  HOUSE,
} from './config.js';
import { audio } from './audio.js';
import { GameUI } from './ui.js';
import { renderGame } from './renderer.js';
import {
  countPlacedCarts,
  getRoomName,
  updatePhysics,
} from './physics.js';
import {
  enterAtticExplorePhase,
  enterLimitedVisionPhase,
  pickupGoldenKey,
  triggerGravityEvent,
  updateLimitedVisionChallenge,
} from './story.js';

const canvas = document.getElementById('game-canvas');
const ctx = canvas.getContext('2d');
const keys = new Set();

function createInitialState() {
  return {
    phase: 'explore_warm',
    atticUnlocked: false,
    miniatureTilted: false,
    limitedVision: false,
    goldenKeyCollected: false,
    gravityFlipTimer: 0,
    shakeTimer: 0,
    ambientFlickerCountdown: FLICKER_BASE_INTERVAL_SEC,
    ambientFlickerTimer: 0,
    scriptedFlickerTimer: 0,
    flickerAlpha: 0,
    player: {
      x: 200,
      y: HOUSE.groundFloorY - 42,
      w: 22,
      h: 42,
      vx: 0,
      vy: 0,
      facing: 1,
      onGround: true,
      onLadder: false,
      grabbedCart: null,
      stepTimer: 0,
    },
    carts: [
      { id: 'cart_1', x: 380, y: HOUSE.groundFloorY, w: 36, h: 28 },
      { id: 'cart_2', x: 690, y: HOUSE.groundFloorY, w: 36, h: 28 },
    ],
  };
}

let state = createInitialState();

const ui = new GameUI((action) => {
  if (action === 'flicker') {
    triggerAmbientFlicker();
  } else if (action === 'gravity') {
    if (state.phase === 'explore_warm') {
      triggerGravityEvent(state, ui);
    }
  } else if (action === 'vision') {
    state.limitedVision = !state.limitedVision;
  } else if (action === 'reset') {
    state = createInitialState();
    ui.setChallenge('Explore the house and inspect the miniature in the bedroom.');
    ui.say('NARRATOR', 'Prototype reset. The house feels warm and quiet again.');
    audio.playMusic('calm');
  }
});

function triggerAmbientFlicker() {
  state.ambientFlickerTimer = 0.36;
  audio.playSfx('flicker');
}

function getNearbyInteractable() {
  const p = state.player;
  const px = p.x + p.w / 2;
  const py = p.y + p.h;

  // Miniature in Bedroom
  if (
    !state.miniatureTilted &&
    Math.abs(px - 218) < 38 &&
    Math.abs(py - HOUSE.bedroomFloorY) < 16
  ) {
    return { type: 'miniature', label: '[E] Inspect Miniature House' };
  }

  // Golden Key in Attic
  if (
    state.atticUnlocked &&
    !state.goldenKeyCollected &&
    Math.abs(px - 163) < 36 &&
    Math.abs(py - HOUSE.atticFloorY) < 16
  ) {
    return { type: 'golden_key', label: '[E] Take Golden Key' };
  }

  // Carts on ground floor
  if (p.grabbedCart) {
    return { type: 'release_cart', label: '[E] Release Cart' };
  }
  for (const cart of state.carts) {
    const cx = cart.x + cart.w / 2;
    if (Math.abs(px - cx) < 42 && Math.abs(py - cart.y) < 16) {
      return { type: 'grab_cart', cart, label: '[E] Grab / Push Cart' };
    }
  }

  return null;
}

function handleInteract() {
  const target = getNearbyInteractable();
  if (!target) return;

  audio.playSfx('interact');
  if (target.type === 'miniature') {
    triggerGravityEvent(state, ui);
  } else if (target.type === 'golden_key') {
    pickupGoldenKey(state, ui);
  } else if (target.type === 'grab_cart') {
    state.player.grabbedCart = target.cart;
  } else if (target.type === 'release_cart') {
    state.player.grabbedCart = null;
    updateLimitedVisionChallenge(state, ui);
  }
}

window.addEventListener('keydown', (e) => {
  keys.add(e.code);
  audio.playMusic(state.phase === 'explore_warm' ? 'calm' : 'unsettling');

  if (e.code === 'KeyE') {
    handleInteract();
  } else if (e.code === 'Space' || e.code === 'Enter') {
    ui.advance();
  }
});

window.addEventListener('keyup', (e) => {
  keys.delete(e.code);
});

let lastTime = performance.now();
function loop(now) {
  const dt = Math.min(0.05, (now - lastTime) / 1000);
  lastTime = now;

  // Update timers
  if (state.shakeTimer > 0) state.shakeTimer = Math.max(0, state.shakeTimer - dt);

  // Transition from gravity event into limited-vision sequence
  if (state.phase === 'gravity_event' && state.gravityFlipTimer <= 0) {
    enterLimitedVisionPhase(state, ui);
  }

  // Periodic ambient light flicker (~3 minutes, non-interrupting)
  state.ambientFlickerCountdown -= dt;
  if (state.ambientFlickerCountdown <= 0) {
    triggerAmbientFlicker();
    state.ambientFlickerCountdown =
      state.phase === 'explore_warm'
        ? FLICKER_BASE_INTERVAL_SEC
        : FLICKER_DARK_INTERVAL_SEC;
  }

  // Calculate flicker overlay alpha (ambient or scripted)
  let flicker = 0;
  if (state.ambientFlickerTimer > 0) {
    state.ambientFlickerTimer = Math.max(0, state.ambientFlickerTimer - dt);
    flicker = Math.sin(state.ambientFlickerTimer * 45) > 0 ? 0.42 : 0.12;
  }
  if (state.scriptedFlickerTimer > 0) {
    state.scriptedFlickerTimer = Math.max(0, state.scriptedFlickerTimer - dt);
    flicker = Math.max(flicker, Math.sin(state.scriptedFlickerTimer * 35) > 0 ? 0.72 : 0.25);
  }
  state.flickerAlpha = flicker;

  // Physics & progression checks
  updatePhysics(state, keys, dt);

  if (state.phase === 'limited_vision') {
    updateLimitedVisionChallenge(state, ui);
    if (
      state.player.y + state.player.h <= HOUSE.bedroomFloorY + 4 &&
      countPlacedCarts(state.carts) >= 2
    ) {
      enterAtticExplorePhase(state, ui);
    }
  }

  // UI updates
  ui.setRoom(getRoomName(state.player, state.atticUnlocked));
  const nearby = getNearbyInteractable();
  ui.setInteractPrompt(nearby ? nearby.label : null);
  ui.update(dt);

  // Render
  renderGame(ctx, state);

  requestAnimationFrame(loop);
}

requestAnimationFrame(loop);
