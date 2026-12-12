import { audio } from './audio.js';
import { countPlacedCarts } from './physics.js';

export function triggerGravityEvent(state, ui) {
  if (state.phase !== 'explore_warm') return;
  state.phase = 'gravity_event';
  state.miniatureTilted = true;
  state.gravityFlipTimer = 2.1;
  state.shakeTimer = 1.6;
  audio.playSfx('rumble');
  audio.playMusic('unsettling');

  ui.setChallenge('Hold on — something in the house is shifting...');
  ui.sayBatch([
    { speaker: 'PROTAGONIST', text: 'I barely tilted the miniature house... why is everything shaking?!' },
    { speaker: 'NARRATOR', text: 'Gravity lurches upward, then slams back down. Above the bedroom, a hidden attic tears open into view.' },
  ]);
}

export function enterLimitedVisionPhase(state, ui) {
  state.phase = 'limited_vision';
  state.atticUnlocked = true;
  state.limitedVision = true;
  state.player.onLadder = false;
  state.player.x = 610;
  state.player.y = 490 - state.player.h;
  audio.playSfx('clang');

  updateLimitedVisionChallenge(state, ui);
  ui.sayBatch([
    { speaker: 'PROTAGONIST', text: 'The lights barely reach past my hands... and the bedroom ladder is too high to reach!' },
    { speaker: 'NARRATOR', text: 'Find the two carts in the living room and kitchen, push them to the ladder, and climb up to the bedroom.' },
  ]);
}

export function updateLimitedVisionChallenge(state, ui) {
  if (state.phase !== 'limited_vision') return;
  const placed = countPlacedCarts(state.carts);
  if (placed < 2) {
    ui.setChallenge(`Limited Vision: Place 2 carts by the bedroom ladder (${placed}/2) and climb up.`);
  } else {
    ui.setChallenge('2/2 carts placed! Climb the ladder to reach the bedroom.');
  }
}

export function enterAtticExplorePhase(state, ui) {
  if (state.phase !== 'limited_vision') return;
  state.phase = 'attic_explore';
  state.limitedVision = false;
  audio.playSfx('success');
  ui.setChallenge('Climb the new ladder in the bedroom to investigate the attic.');
  ui.say('PROTAGONIST', 'Made it back up. That ladder wasn’t here before—it leads straight into an attic above the bedroom.');
}

export function pickupGoldenKey(state, ui) {
  if (state.goldenKeyCollected) return;
  state.goldenKeyCollected = true;
  state.scriptedFlickerTimer = 1.1; // Scripted lighting flicker (separate from 3-min ambient flicker)
  audio.playSfx('flicker');
  audio.playSfx('success');

  state.phase = 'prototype_complete';
  ui.setChallenge('Prototype Complete — Explore freely or drop custom assets into assets/.');
  ui.sayBatch([
    { speaker: 'NARRATOR', text: 'As you take the Golden Key, the attic lights violently flicker.' },
    { speaker: 'PROTAGONIST', text: 'Look at the top of the attic... another balcony with plants, just like the one beside my bedroom.' },
  ]);
}
