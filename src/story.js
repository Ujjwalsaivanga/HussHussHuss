import { audio } from './audio.js';
import { HOUSE } from './config.js';

export function setCameraZoom(state, targetX, targetY, zoom = 1.75) {
  state.camera.targetX = targetX;
  state.camera.targetY = targetY;
  state.camera.targetZoom = zoom;
}

export function resetCameraZoom(state) {
  state.camera.targetX = 480;
  state.camera.targetY = 270;
  state.camera.targetZoom = 1.0;
}

export function isStoolAtCupboard(stool) {
  return stool && stool.x >= 375 && stool.x + stool.w <= 475;
}

export function addInventoryItem(state, ui, item) {
  if (!state.inventory.some((x) => x.id === item.id)) {
    state.inventory.push(item);
    ui.renderInventory(state.inventory, () => handleInventoryCombine(state, ui));
    ui.animateItemToBag(item.icon);
  }
}

export function handleInventoryCombine(state, ui) {
  const hasDream = state.inventory.some((x) => x.id === 'dreamcatcher_incomplete');
  const hasTassel = state.inventory.some((x) => x.id === 'tassel');
  if (!hasDream || !hasTassel) return;

  state.inventory = state.inventory.filter(
    (x) => x.id !== 'dreamcatcher_incomplete' && x.id !== 'tassel'
  );
  state.dreamcatcherRestored = true;
  addInventoryItem(state, ui, {
    id: 'dreamcatcher_restored',
    name: "Mother's Woven Dreamcatcher (Restored)",
    icon: '🕸️',
  });
  audio.playSfx('success');

  // Section 9: Hide-and-Seek / Kitchen Door Sequence begins!
  state.hideAndSeekPhase = 'need_barricade';
  ui.bagDrawer.classList.add('hidden');
  ui.showCaption('[GETTING CLOSER...] [A distorted laugh echoes through the house]', 4.5);
  audio.playSfx('clang');
  audio.playMusic('chase');
  ui.say('MOTHER', 'Darling, hide.');
  updateObjective(state, ui);
}

export function updateObjective(state, ui) {
  if (state.escaped) {
    ui.setChallenge('Escaped! — THIS IS NOT OVER.');
    return;
  }
  if (state.chaseActive) {
    ui.setChallenge('ESCAPE! — Reach the Kitchen Backdoor with the Golden Key! (Space/W to jump obstacles)');
    return;
  }
  if (state.drawerGlowing && !state.hasGoldenKey) {
    ui.setChallenge('Grab the glowing Golden Key from the bedroom desk drawer!');
    return;
  }
  if (state.miniatureInspected && !state.dreamcatcherHung) {
    ui.setChallenge('Hang the restored dreamcatcher on the bedroom wall.');
    return;
  }
  if (state.hideAndSeekPhase === 'need_barricade') {
    ui.setChallenge('Run to the kitchen, close the kitchen door, and barricade it!');
    return;
  }
  if (state.hideAndSeekPhase === 'knocking') {
    ui.setChallenge('Stay quiet behind the barricaded kitchen door...');
    return;
  }
  if (state.hideAndSeekPhase === 'need_open_door') {
    ui.setChallenge('Open the kitchen door.');
    return;
  }
  if (state.hideAndSeekPhase === 'inspect_miniature') {
    ui.setChallenge('Inspect the miniature in the bedroom.');
    return;
  }

  if (!state.hasLitStick && !state.atticIlluminated) {
    ui.setChallenge('1. Climb down to the living room and light the firewood stick at the fireplace.');
  } else if (!state.atticIlluminated) {
    ui.setChallenge('2. Bring the lit stick back to the attic and place it in the wall holder.');
  } else if (!state.hasCleanBroom) {
    ui.setChallenge('3. Find the dusty broomstick in the attic and clean it.');
  } else if (!state.messCleaned) {
    ui.setChallenge('4. Use the clean broomstick to sweep the mess in the attic.');
  } else if (!state.riddleRead) {
    ui.setChallenge('5–6. Inspect the glowing chit in the attic to read its riddle.');
  } else if (!state.lampFixed) {
    ui.setChallenge('7. Adjust the tall light lamp in the bedroom to restore gravity.');
  } else if (!state.boxOpened) {
    if (!isStoolAtCupboard(state.stool)) {
      ui.setChallenge('8. Drag the stool to the wooden cupboard in the living room to reach the cardboard box.');
    } else {
      ui.setChallenge('8. Stand on the stool and open the cardboard box atop the cupboard.');
    }
  } else if (!state.sinkFixed) {
    ui.setChallenge('9. The kitchen sink is overflowing! Stop all 3 valves in the green zone.');
  } else if (!state.visionBoardDone) {
    ui.setChallenge('10. Inspect the vision board in the bedroom and spot 5 differences.');
  } else if (!state.clothLifted) {
    ui.setChallenge('11. Lift the cloth on the kitchen counter to find the hidden code.');
  } else if (!state.suitcaseUnlocked) {
    ui.setChallenge('12. Enter the 4-digit code on the suitcase in the bedroom.');
  } else if (!state.dreamcatcherRestored) {
    ui.setChallenge('13. Open Bag in the top-right and combine the Tassel + Dreamcatcher!');
  }
}

export function placeStickInHolder(state, ui) {
  if (!state.hasLitStick || state.atticIlluminated) return;
  state.atticIlluminated = true;
  state.hasLitStick = false;
  audio.playSfx('success');
  ui.say(
    'PROTAGONIST',
    'Placed the lit stick in the holder—now the whole attic is lit! There is a dusty broomstick nearby and a mess on the floor.'
  );
  updateObjective(state, ui);
}

export function startFirewoodTask(state, ui) {
  setCameraZoom(state, 315, 455, 1.85);
  ui.openTask({
    mode: 'drag_fire',
    title: 'TASK: LIGHT FIREWOOD STICK',
    desc: 'Drag the firewood stick into the fireplace flame to light it.',
    onComplete: () => {
      state.hasLitStick = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      ui.say('PROTAGONIST', 'Got it! The firewood stick is lit. Now back up to place it in the attic holder.');
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startBroomTask(state, ui) {
  setCameraZoom(state, 185, 155, 1.85);
  ui.openTask({
    mode: 'scrub_clean',
    title: 'TASK: CLEAN DUSTY BROOMSTICK',
    desc: 'Move your mouse around to wipe the thick dust off the broomstick.',
    onComplete: () => {
      state.hasCleanBroom = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      ui.say('PROTAGONIST', 'Much better. Now I can use this broomstick to clean up that mess.');
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startMessTask(state, ui) {
  setCameraZoom(state, 295, 158, 1.85);
  ui.openTask({
    mode: 'scrub_clean',
    title: 'TASK: SWEEP THE MESS',
    desc: 'Move your mouse around to sweep away the pile of debris.',
    onComplete: () => {
      state.messCleaned = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      ui.say('NARRATOR', 'Sweeping the mess reveals a faintly glowing chit underneath!');
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startChitRiddleTask(state, ui) {
  setCameraZoom(state, 295, 162, 2.0);
  ui.openTask({
    mode: 'confirm',
    title: 'GLOWING CHIT — RIDDLE',
    desc:
      'A glass-hearted sentinel standing beside / The place where your head and your worries abide. / I keep back the dark—till a shadow draws near— / Find me in the bedroom and pull the light here.',
    buttonLabel: 'Close Chit',
    onComplete: () => {
      if (!state.riddleRead) {
        state.riddleRead = true;
        audio.playSfx('success');
        ui.say(
          'PROTAGONIST',
          '"A glass-hearted sentinel standing beside the place where your head abides..." That’s the tall lamp in my bedroom!'
        );
      }
      resetCameraZoom(state);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startBedroomLampTask(state, ui) {
  setCameraZoom(state, 262, 260, 1.85);
  ui.openTask({
    mode: 'twist_knob',
    title: 'TASK: BEDROOM TALL LAMP',
    desc: 'Twist the dimmer knob until it reaches the correct brightness.',
    onComplete: () => {
      state.lampFixed = true;
      state.furnitureUpsideDown = false;
      resetCameraZoom(state);
      audio.playSfx('success');
      audio.playMusic('calm');
      ui.sayBatch([
        { speaker: 'NARRATOR', text: 'Gravity is restored! Every room and piece of furniture settles back to normal.' },
        {
          speaker: 'RIDDLE',
          text: 'High in the living room, perched out of easy sight, / I hold old family memories and warnings for the night. / Look atop the wooden cupboard where forgotten relics stay— / What your mother left behind will show the shadowed way.',
        },
      ]);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startCardboardBoxTask(state, ui) {
  setCameraZoom(state, 436, 385, 1.85);
  ui.openTask({
    mode: 'box_anim',
    title: 'MOTHER’S CARDBOARD BOX',
    desc: 'Standing on the stool, you bring down and open the cardboard box...',
    buttonLabel: 'Continue',
    onComplete: () => {
      state.boxOpened = true;
      state.boxOnFloor = true;
      state.sinkOverflowing = true;
      state.player.grabbedStool = null;
      resetCameraZoom(state);
      audio.playSfx('clang');
      audio.playMusic('unsettling');
      ui.say('PROTAGONIST', 'I set the box on the floor... Wait—hear that rushing water?! The kitchen sink is overflowing!');
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startKitchenSinkTask(state, ui) {
  setCameraZoom(state, 595, 445, 1.85);
  ui.openTask({
    mode: 'three_valves',
    title: 'TASK: FIX OVERFLOWING SINK',
    desc: 'Stop all 3 rotating valves when each indicator reaches the green target zone.',
    onComplete: () => {
      state.sinkFixed = true;
      state.sinkOverflowing = false;
      resetCameraZoom(state);
      audio.playSfx('success');
      ui.sayBatch([
        { speaker: 'NARRATOR', text: 'Tap fixed! The kitchen sink stops overflowing.' },
        {
          speaker: 'RIDDLE',
          text: 'Pinned upon the bedroom wall where captured moments stay, / Smiling faces freeze in time from some forgotten day. / Look closely at the photographs to spot what does not fit— / Between the frames a woven charm is waiting to be lit.',
        },
      ]);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startVisionBoardTask(state, ui) {
  setCameraZoom(state, 395, 255, 1.9);
  ui.openTask({
    mode: 'spot_diff',
    title: 'TASK: BEDROOM VISION BOARD',
    desc: 'Spot the 5 differences between the family photos (0/5)',
    onComplete: () => {
      state.visionBoardDone = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      addInventoryItem(state, ui, {
        id: 'dreamcatcher_incomplete',
        name: "Mother's Woven Dreamcatcher (Missing 1 Tassel)",
        icon: '🕸️',
      });
      ui.sayBatch([
        {
          speaker: 'NARRATOR',
          text: '5/5 differences found! You receive Mother’s woven dreamcatcher—though one tassel is missing.',
        },
        {
          speaker: 'RIDDLE',
          text: 'Spread across the kitchen counter, soft and neatly laid, / I cover more than crumbs and plates within the quiet shade. / Lift the cloth and look beneath where hidden numbers sleep— / A folded scrap of paper holds the secret you must keep.',
        },
      ]);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startKitchenClothTask(state, ui) {
  setCameraZoom(state, 560, 440, 1.85);
  ui.openTask({
    mode: 'dining_cloth',
    title: 'KITCHEN COUNTER CLOTH',
    desc: 'Something papery crinkles underneath the checkered dining cloth.',
    targetCode: '4827',
    buttonLabel: 'Collect Code Paper',
    onComplete: () => {
      state.clothLifted = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      addInventoryItem(state, ui, {
        id: 'code_paper',
        name: 'Folded Paper (Code: 4827)',
        icon: '📄',
      });
      ui.sayBatch([
        { speaker: 'NARRATOR', text: 'Collected Folded Paper (Code: 4827) into your Bag.' },
        {
          speaker: 'RIDDLE',
          text: 'Packed and latched inside your bedroom, waiting to be freed, / My metal clasps hold fast until you enter what I need. / Use the numbers from the kitchen to unlock my guarded space— / Inside you’ll find the missing thread to put back in its place.',
        },
      ]);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startSuitcaseTask(state, ui) {
  setCameraZoom(state, 165, 310, 1.9);
  ui.openTask({
    mode: 'code_lock',
    title: 'BEDROOM SUITCASE',
    desc: 'Enter the 4-digit code from the folded paper in your Bag.',
    targetCode: '4827',
    onComplete: () => {
      state.suitcaseUnlocked = true;
      resetCameraZoom(state);
      audio.playSfx('success');
      addInventoryItem(state, ui, {
        id: 'tassel',
        name: 'Missing Tassel',
        icon: '🧶',
      });
      ui.say(
        'PROTAGONIST',
        'The suitcase unlocked! Inside is the missing tassel—open Bag in the top-right to combine it with the dreamcatcher!'
      );
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startBarricadeTask(state, ui) {
  state.kitchenDoorClosed = true;
  setCameraZoom(state, 480, 430, 1.75);
  ui.showCaption('[Footsteps approaching rapidly]', 3.0);
  ui.openTask({
    mode: 'barricade',
    title: 'BARRICADE KITCHEN DOOR',
    desc: 'Stack kitchen objects against the door before the footsteps reach you!',
    onComplete: () => {
      resetCameraZoom(state);
      state.hideAndSeekPhase = 'knocking';
      state.knockTimer = 3.2;
      state.doorShakeTimer = 1.8;
      ui.showCaption('[Three slow knocks on the door — KNOCK. KNOCK. KNOCK.]', 3.4);
      audio.playSfx('clang');
      ui.say('COUNTERPART', "I know you're in there.");
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function openKitchenDoorAfterKnocks(state, ui) {
  state.kitchenDoorClosed = false;
  state.hideAndSeekPhase = 'inspect_miniature';
  audio.playSfx('clang');
  ui.showCaption('[A loud glass crash echoes from the bedroom]', 3.5);
  ui.say('PROTAGONIST', 'That crash came from my bedroom! I need to inspect the miniature.');
  updateObjective(state, ui);
}

export function startMiniatureInspectTask(state, ui) {
  setCameraZoom(state, 218, 290, 1.9);
  ui.openTask({
    mode: 'empty_miniature',
    title: 'SHATTERED MINIATURE',
    desc: 'The glass is shattered, and the miniature is completely empty—no counterpart inside.',
    buttonLabel: 'Close',
    onComplete: () => {
      state.miniatureInspected = true;
      resetCameraZoom(state);
      ui.sayBatch([
        { speaker: 'PROTAGONIST', text: 'The miniature is empty... where did she go?!' },
        {
          speaker: 'RIDDLE',
          text: 'Now woven whole with every thread restored into its place, / Return the charm to where it hung within your sleeping space. / Upon the bedroom wall it waits to guard the quiet air— / Hang back the dreamcatcher before the shadow settles there.',
        },
      ]);
      updateObjective(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function hangDreamcatcherOnWall(state, ui) {
  state.dreamcatcherHung = true;
  state.drawerGlowing = true;
  state.inventory = state.inventory.filter((x) => x.id !== 'dreamcatcher_restored');
  ui.renderInventory(state.inventory, () => handleInventoryCombine(state, ui));
  audio.playSfx('success');
  ui.say('NARRATOR', 'As you hang the dreamcatcher on the bedroom wall, the desk drawer slides open on its own, glowing from within!');
  updateObjective(state, ui);
}

export function grabGoldenKeyFromDrawer(state, ui) {
  setCameraZoom(state, 218, 305, 1.9);
  ui.openTask({
    mode: 'confirm',
    title: 'GLOWING DESK DRAWER',
    desc: 'A shining Golden Key rests inside the drawer.',
    buttonLabel: 'Take Golden Key',
    onComplete: () => {
      state.hasGoldenKey = true;
      state.drawerGlowing = false;
      resetCameraZoom(state);
      addInventoryItem(state, ui, {
        id: 'golden_key',
        name: 'Golden Key',
        icon: '🔑',
      });
      startFinalChase(state, ui);
    },
    onCancel: () => resetCameraZoom(state),
  });
}

export function startFinalChase(state, ui) {
  state.chaseActive = true;
  state.chaseTimer = 20.0;
  state.bedroomDoorOpen = false;
  state.shakeTimer = 1.2;
  state.ambientFlickerTimer = 0.7;
  state.player.x = 220;
  state.player.y = HOUSE.bedroomFloorY - state.player.h;
  state.counterpart = { x: 112, y: HOUSE.bedroomFloorY - 42, w: 22, h: 42 };
  state.obstacles = [
    { x: 290, y: HOUSE.bedroomFloorY, w: 26, h: 20, label: 'Fallen Chair' },
    { x: 235, y: HOUSE.groundFloorY, w: 30, h: 22, label: 'Fallen Table' },
    { x: 640, y: HOUSE.groundFloorY, w: 28, h: 22, label: 'Fallen Crate' },
  ];

  audio.playSfx('clang');
  audio.playSfx('rumble');
  audio.playMusic('chase');
  ui.showCaption('[CLANG! A deep rumble & distorted laugh echo through the bedroom!]', 4.0);
  ui.say('PROTAGONIST', 'She’s here! Open the bedroom door and run—if the front door won’t open, get to the kitchen backdoor!');
  ui.setChaseTimer(state.chaseTimer);
  updateObjective(state, ui);
}

export function failChase(state, ui) {
  state.chaseActive = false;
  ui.setChaseTimer(null);
  audio.playSfx('clang');
  ui.showOverlay(
    'SHE FOUND YOU.',
    'The counterpart caught you before you could reach the kitchen backdoor.',
    'Retry Chase',
    () => {
      startFinalChase(state, ui);
    }
  );
}

export function triggerEnding(state, ui) {
  state.chaseActive = false;
  state.escaped = true;
  ui.setChaseTimer(null);
  audio.playMusic('none');
  ui.showOverlay('THIS IS NOT OVER.', '“It’s not over...”', null, null);
  setTimeout(() => {
    audio.playSfx('clang');
    ui.showCaption('[KNOCK. KNOCK. KNOCK.]', 4.0);
  }, 1800);
  updateObjective(state, ui);
}
