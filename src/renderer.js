import { ASSET_MANIFEST, CANVAS_H, CANVAS_W, HOUSE, LADDERS, ROOMS, SPRITE_SHEETS } from './config.js';

const spriteCache = new Map();

function loadSprite(key) {
  if (spriteCache.has(key)) return spriteCache.get(key);
  const url = ASSET_MANIFEST.sprites[key];
  const entry = { loaded: false, img: null };
  spriteCache.set(key, entry);
  if (!url) return entry;

  const img = new Image();
  img.onload = () => {
    entry.loaded = true;
    entry.img = img;
  };
  img.src = url;
  return entry;
}

// Preload all sprites at startup so animations appear immediately
for (const key of Object.keys(ASSET_MANIFEST.sprites)) {
  loadSprite(key);
}

function drawSheetFrame(ctx, sheetKey, frameIndex, dx, dy, dw, dh, flipX = false) {
  const entry = loadSprite(sheetKey);
  const meta = SPRITE_SHEETS[sheetKey];
  if (!entry.loaded || !meta) return false;

  const idx = Math.max(0, Math.min(meta.count - 1, frameIndex));
  const sx = idx * meta.frameW;
  ctx.save();
  if (flipX) {
    ctx.translate(dx + dw * 0.5, dy + dh * 0.5);
    ctx.scale(-1, 1);
    ctx.drawImage(entry.img, sx, 0, meta.frameW, meta.frameH, -dw * 0.5, -dh * 0.5, dw, dh);
  } else {
    ctx.drawImage(entry.img, sx, 0, meta.frameW, meta.frameH, dx, dy, dw, dh);
  }
  ctx.restore();
  return true;
}

function drawRoomBackdrop(ctx, room, spriteKey, opts = {}) {
  const entry = loadSprite(spriteKey);
  if (!entry.loaded) return false;
  const img = entry.img;
  const anchorY = opts.anchorY ?? 1.0; // 1.0 = bottom-aligned to floorY
  const dim = opts.dim ?? 0.16;

  ctx.save();
  ctx.beginPath();
  ctx.rect(room.x, room.y, room.w, room.h);
  ctx.clip();

  const scale = Math.max(room.w / img.width, room.h / img.height);
  const dw = img.width * scale;
  const dh = img.height * scale;
  const dx = room.x + (room.w - dw) * 0.5;
  const dy = room.y + (room.h - dh) * anchorY;

  ctx.drawImage(img, dx, dy, dw, dh);
  if (dim > 0) {
    ctx.fillStyle = `rgba(14, 10, 18, ${dim})`;
    ctx.fillRect(room.x, room.y, room.w, room.h);
  }
  ctx.restore();
  return true;
}

function drawPlant(ctx, x, y, scale = 1) {
  ctx.fillStyle = '#a85a3a';
  ctx.fillRect(x - 7 * scale, y - 12 * scale, 14 * scale, 12 * scale);
  ctx.fillStyle = '#3f7d4c';
  ctx.beginPath();
  ctx.arc(x - 4 * scale, y - 16 * scale, 6 * scale, 0, Math.PI * 2);
  ctx.arc(x + 4 * scale, y - 18 * scale, 7 * scale, 0, Math.PI * 2);
  ctx.arc(x, y - 22 * scale, 6 * scale, 0, Math.PI * 2);
  ctx.fill();
}

function drawBalconyPlants(ctx, startX, endX, floorY) {
  ctx.strokeStyle = '#5c4b6e';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.moveTo(startX, floorY - 28);
  ctx.lineTo(endX, floorY - 28);
  ctx.stroke();

  for (let rx = startX + 18; rx < endX; rx += 28) {
    ctx.beginPath();
    ctx.moveTo(rx, floorY - 28);
    ctx.lineTo(rx, floorY);
    ctx.stroke();
  }

  drawPlant(ctx, startX + 42, floorY, 1.0);
  drawPlant(ctx, startX + 130, floorY, 0.85);
  drawPlant(ctx, endX - 54, floorY, 1.1);
}

function drawLadder(ctx, x, topY, bottomY, width, highlight = false) {
  const ladderSpr = loadSprite('ladder');
  if (ladderSpr.loaded) {
    ctx.save();
    ctx.beginPath();
    ctx.rect(x, topY, width, bottomY - topY);
    ctx.clip();
    const img = ladderSpr.img;
    const segH = Math.round(width * (img.height / img.width));
    for (let y = topY; y < bottomY; y += segH) {
      ctx.drawImage(img, x, y, width, segH);
    }
    if (highlight) {
      ctx.strokeStyle = 'rgba(242, 184, 102, 0.7)';
      ctx.lineWidth = 2;
      ctx.strokeRect(x, topY, width, bottomY - topY);
    }
    ctx.restore();
    return;
  }

  ctx.strokeStyle = highlight ? '#f2b866' : '#8a6946';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.moveTo(x + 4, topY);
  ctx.lineTo(x + 4, bottomY);
  ctx.moveTo(x + width - 4, topY);
  ctx.lineTo(x + width - 4, bottomY);
  ctx.stroke();

  ctx.lineWidth = 2;
  for (let ry = topY + 14; ry < bottomY - 6; ry += 18) {
    ctx.beginPath();
    ctx.moveTo(x + 4, ry);
    ctx.lineTo(x + width - 4, ry);
    ctx.stroke();
  }
}

function drawRoomFurniture(ctx, room, upsideDown, drawFn) {
  ctx.save();
  if (upsideDown) {
    ctx.translate(0, room.y + room.floorY);
    ctx.scale(1, -1);
  }
  drawFn();
  ctx.restore();
}

export function renderGame(ctx, state) {
  const now = performance.now();
  ctx.imageSmoothingEnabled = false;

  const skyGrad = ctx.createLinearGradient(0, 0, 0, CANVAS_H);
  skyGrad.addColorStop(0, '#181424');
  skyGrad.addColorStop(1, '#261f33');
  ctx.fillStyle = skyGrad;
  ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);

  ctx.save();
  if (state.shakeTimer > 0) {
    const mag = Math.min(7, state.shakeTimer * 6);
    ctx.translate((Math.random() - 0.5) * mag, (Math.random() - 0.5) * mag);
  }

  const cam = state.camera;
  ctx.translate(CANVAS_W / 2, CANVAS_H / 2);
  ctx.scale(cam.zoom, cam.zoom);
  ctx.translate(-cam.x, -cam.y);

  // Stars
  ctx.fillStyle = 'rgba(255,245,220,0.35)';
  for (let i = 0; i < 24; i++) {
    const sx = ((i * 137) % (CANVAS_W - 40)) + 20;
    const sy = ((i * 73) % 160) + 12;
    ctx.fillRect(sx, sy, 2, 2);
  }

  ctx.fillStyle = '#15121b';
  ctx.fillRect(0, HOUSE.groundFloorY, CANVAS_W, CANVAS_H - HOUSE.groundFloorY);

  // --- HOUSE ROOM BACKGROUNDS (Flat side-on pixel art from assets/) ---
  if (!drawRoomBackdrop(ctx, ROOMS.livingRoom, 'livingBg', { anchorY: 1.0, dim: 0.14 })) {
    ctx.fillStyle = '#3d2c28';
    ctx.fillRect(ROOMS.livingRoom.x, ROOMS.livingRoom.y, ROOMS.livingRoom.w, ROOMS.livingRoom.h);
  }

  if (!drawRoomBackdrop(ctx, ROOMS.kitchen, 'kitchenBg', { anchorY: 1.0, dim: 0.16 })) {
    ctx.fillStyle = '#33313b';
    ctx.fillRect(ROOMS.kitchen.x, ROOMS.kitchen.y, ROOMS.kitchen.w, ROOMS.kitchen.h);
  }

  if (!drawRoomBackdrop(ctx, ROOMS.bedroom, 'bedroomBg', { anchorY: 1.0, dim: 0.16 })) {
    ctx.fillStyle = '#443235';
    ctx.fillRect(ROOMS.bedroom.x, ROOMS.bedroom.y, ROOMS.bedroom.w, ROOMS.bedroom.h);
  }

  // Balcony (decorative with plants)
  ctx.fillStyle = 'rgba(25, 22, 36, 0.45)';
  ctx.fillRect(ROOMS.balcony.x, ROOMS.balcony.y, ROOMS.balcony.w, ROOMS.balcony.h);
  drawBalconyPlants(ctx, ROOMS.balcony.x + 16, ROOMS.balcony.x + ROOMS.balcony.w - 16, ROOMS.balcony.floorY);

  // Attic (switches cleanly between unlit and lit pixel art!)
  const atticKey = state.atticIlluminated ? 'atticLitBg' : 'atticDarkBg';
  if (!drawRoomBackdrop(ctx, ROOMS.attic, atticKey, { anchorY: 0.85, dim: state.atticIlluminated ? 0.08 : 0.25 })) {
    ctx.fillStyle = state.atticIlluminated ? '#3a2d36' : '#16121c';
    ctx.fillRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);
  }
  drawBalconyPlants(ctx, ROOMS.attic.x + 12, ROOMS.attic.x + ROOMS.attic.w - 12, ROOMS.attic.y);

  // Subtle dark-red tension tint during final chase
  if (state.chaseActive) {
    ctx.fillStyle = 'rgba(60, 8, 18, 0.22)';
    ctx.fillRect(ROOMS.livingRoom.x, ROOMS.attic.y, ROOMS.livingRoom.w + ROOMS.kitchen.w, HOUSE.groundFloorY - ROOMS.attic.y);
  }

  // --- DOORS ---
  ctx.fillStyle = '#4f3529';
  ctx.fillRect(90, 420, 10, 70);
  ctx.strokeStyle = '#1c161d';
  ctx.lineWidth = 1.5;
  ctx.strokeRect(90, 420, 10, 70);

  ctx.fillStyle = state.chaseActive ? '#34d399' : '#4f3529';
  ctx.fillRect(860, 420, 10, 70);
  ctx.strokeRect(860, 420, 10, 70);

  if (state.kitchenDoorClosed) {
    const shakeX = state.doorShakeTimer > 0 ? Math.sin(state.doorShakeTimer * 55) * 3 : 0;
    ctx.fillStyle = '#6b4b35';
    ctx.fillRect(476 + shakeX, 418, 8, 72);
    ctx.strokeRect(476 + shakeX, 418, 8, 72);
  }

  if (state.chaseActive && !state.bedroomDoorOpen) {
    ctx.fillStyle = '#8b5e3c';
    ctx.fillRect(133, 326, 38, 6);
    ctx.strokeRect(133, 326, 38, 6);
  }

  // --- INTERACTIVE FURNITURE & SEQUENCES ---
  const flip = state.furnitureUpsideDown;

  drawRoomFurniture(ctx, ROOMS.livingRoom, flip, () => {
    // Living-room cupboard & "Mom's Stuff" cardboard box
    ctx.fillStyle = '#5e402b';
    ctx.fillRect(415, 378, 44, 112);
    ctx.fillStyle = '#785237';
    ctx.fillRect(419, 384, 16, 100);
    ctx.fillRect(439, 384, 16, 100);
    ctx.strokeStyle = '#1c161d';
    ctx.lineWidth = 1.5;
    ctx.strokeRect(415, 378, 44, 112);

    if (!state.boxOnFloor) {
      ctx.fillStyle = '#b58958';
      ctx.fillRect(422, 356, 30, 22);
      ctx.strokeRect(422, 356, 30, 22);
    }
  });

  if (state.boxOnFloor) {
    ctx.fillStyle = '#b58b60';
    ctx.fillRect(384, 468, 28, 22);
    ctx.strokeStyle = '#1c161d';
    ctx.lineWidth = 1.5;
    ctx.strokeRect(384, 468, 28, 22);
  }

  // Living Room Fireplace (animated burning loop from fireplace_sequence_sheet.png!)
  const fpFrame = 4 + (Math.floor(now / 180) % 2);
  if (!drawSheetFrame(ctx, 'fireplaceSheet', fpFrame, 284, 422, 62, 68)) {
    ctx.fillStyle = '#4a353b';
    ctx.fillRect(286, 434, 58, 56);
    ctx.fillStyle = '#ff8a3d';
    ctx.beginPath();
    ctx.arc(315, 478, 8, 0, Math.PI * 2);
    ctx.fill();
  }
  // Unlit Firestick leaning beside fireplace
  if (!state.hasLitStick && !state.atticIlluminated) {
    if (!drawSheetFrame(ctx, 'firestickSheet', 0, 348, 452, 20, 38)) {
      ctx.fillStyle = '#7a4d2c';
      ctx.fillRect(352, 478, 22, 6);
    }
  }

  // Movable Stool
  if (state.lampFixed && state.stool) {
    const s = state.stool;
    ctx.fillStyle = '#9c6e49';
    ctx.fillRect(s.x, s.y - s.h, s.w, 6);
    ctx.fillStyle = '#6b4b34';
    ctx.fillRect(s.x + 4, s.y - s.h + 6, 5, s.h - 6);
    ctx.fillRect(s.x + s.w - 9, s.y - s.h + 6, 5, s.h - 6);
    ctx.strokeStyle = '#1c161d';
    ctx.lineWidth = 1.2;
    ctx.strokeRect(s.x, s.y - s.h, s.w, 6);
  }

  // Kitchen interactive props (counter cloth + sink + overflow)
  drawRoomFurniture(ctx, ROOMS.kitchen, flip, () => {
    const clothSpr = loadSprite(state.clothLifted ? 'diningClothLifted' : 'diningCloth');
    if (clothSpr.loaded) {
      ctx.drawImage(clothSpr.img, 543, state.clothLifted ? 428 : 432, 34, 16);
    } else {
      ctx.fillStyle = state.clothLifted ? '#5da392' : '#319684';
      ctx.fillRect(546, state.clothLifted ? 430 : 436, 28, 8);
      ctx.strokeStyle = '#1c161d';
      ctx.lineWidth = 1.2;
      ctx.strokeRect(546, state.clothLifted ? 430 : 436, 28, 8);
    }

    ctx.fillStyle = '#cbd5e1';
    ctx.fillRect(592, 424, 6, 14);
    ctx.fillRect(592, 424, 14, 4);
  });

  if (state.sinkOverflowing) {
    const wave = (now / 120) % 10;
    ctx.fillStyle = 'rgba(96, 165, 250, 0.88)';
    ctx.fillRect(598, 428 + wave, 4, 14);
    ctx.fillRect(552, 484, 96, 6);
  }

  // Bedroom interactive props (Suitcase, Desk+Miniature+Drawer, Tall Lamp)
  drawRoomFurniture(ctx, ROOMS.bedroom, flip, () => {
    const suitSpr = loadSprite(state.suitcaseUnlocked ? 'suitcaseOpen' : 'suitcaseLocked');
    if (suitSpr.loaded) {
      ctx.drawImage(suitSpr.img, 148, 304, 34, 26);
    } else {
      ctx.fillStyle = state.suitcaseUnlocked ? '#7d5438' : '#573927';
      ctx.fillRect(150, 306, 32, 24);
      ctx.strokeStyle = '#d4af37';
      ctx.lineWidth = 1.5;
      ctx.strokeRect(150, 306, 32, 24);
    }

    // Desk & Glowing Drawer
    ctx.fillStyle = '#5e4332';
    ctx.fillRect(190, 292, 58, 38);
    ctx.strokeStyle = '#1c161d';
    ctx.strokeRect(190, 292, 58, 38);
    ctx.fillStyle = state.drawerGlowing ? '#fde047' : '#422c20';
    ctx.fillRect(198, 300, 42, 10);

    // Miniature House on desk
    ctx.fillStyle = state.miniatureInspected ? '#93c5fd' : '#e6bd70';
    ctx.fillRect(208, 276, 20, 16);
    ctx.strokeStyle = '#1c161d';
    ctx.strokeRect(208, 276, 20, 16);

    // Tall floor lamp
    ctx.fillStyle = '#4a3b32';
    ctx.fillRect(259, 258, 6, 72);
    ctx.fillRect(252, 326, 20, 4);
    ctx.fillStyle = state.lampFixed ? '#ffe28a' : state.riddleRead ? '#b5d6ff' : '#7c6d56';
    ctx.beginPath();
    ctx.moveTo(248, 260);
    ctx.lineTo(276, 260);
    ctx.lineTo(270, 238);
    ctx.lineTo(254, 238);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
  });

  // Bedroom Vision Board & Dreamcatcher Hook
  ctx.fillStyle = state.sinkFixed && !state.visionBoardDone ? '#b58b58' : '#7a5c3e';
  ctx.fillRect(390, 234, 48, 34);
  ctx.strokeStyle = '#1c161d';
  ctx.lineWidth = 2;
  ctx.strokeRect(390, 234, 48, 34);
  ctx.fillStyle = '#f5ebd8';
  ctx.fillRect(396, 240, 14, 18);
  ctx.fillRect(416, 240, 14, 18);

  ctx.fillStyle = '#d4af37';
  ctx.fillRect(343, 246, 4, 6);
  if (state.dreamcatcherHung) {
    ctx.strokeStyle = '#f2b866';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(345, 258, 8, 0, Math.PI * 2);
    ctx.stroke();
  }

  // Fallen Chase Obstacles
  if (state.chaseActive && state.obstacles) {
    for (const obs of state.obstacles) {
      ctx.fillStyle = '#7c3f2c';
      ctx.fillRect(obs.x, obs.y - obs.h, obs.w, obs.h);
      ctx.strokeStyle = '#fca5a5';
      ctx.lineWidth = 1.5;
      ctx.strokeRect(obs.x, obs.y - obs.h, obs.w, obs.h);
    }
  }

  // --- ATTIC INTERACTIVE OBJECTS (pixel-art sheets!) ---
  // Wall Torch Holder (empty bracket vs mounted lit firestick)
  if (!state.atticIlluminated) {
    const br = loadSprite('atticBracketEmpty');
    if (br.loaded) {
      ctx.drawImage(br.img, 114, 128, 24, 26);
    } else {
      ctx.fillStyle = '#5b4b69';
      ctx.fillRect(122, 136, 12, 16);
    }
  } else {
    // Warm flickering glow around mounted torch
    const glowR = 26 + Math.sin(now * 0.012) * 3;
    const g = ctx.createRadialGradient(130, 124, 3, 130, 124, glowR);
    g.addColorStop(0, 'rgba(255, 210, 100, 0.65)');
    g.addColorStop(1, 'rgba(255, 140, 40, 0)');
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(130, 124, glowR, 0, Math.PI * 2);
    ctx.fill();

    if (!drawSheetFrame(ctx, 'firestickSheet', 5, 114, 110, 26, 48)) {
      ctx.fillStyle = '#ffbe42';
      ctx.beginPath();
      ctx.arc(128, 121, 6, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // Dusty Broomstick in Attic
  if (!state.hasCleanBroom) {
    if (!drawSheetFrame(ctx, 'broomSheet', 0, 172, 128, 26, 46)) {
      ctx.strokeStyle = '#9e7b56';
      ctx.lineWidth = 4;
      ctx.beginPath();
      ctx.moveTo(175, 171);
      ctx.lineTo(202, 148);
      ctx.stroke();
    }
  }

  // Attic Mess -> Glowing Chit pulsing loop
  if (!state.messCleaned) {
    if (!drawSheetFrame(ctx, 'messSheet', 0, 275, 140, 40, 34)) {
      ctx.fillStyle = '#594a42';
      ctx.beginPath();
      ctx.arc(295, 171, 14, Math.PI, 0);
      ctx.fill();
    }
  } else {
    const chitFrame = Math.floor(now / 420) % 2;
    if (!drawSheetFrame(ctx, 'chitSheet', chitFrame, 281, 148, 28, 28)) {
      ctx.fillStyle = '#a7f3d0';
      ctx.fillRect(289, 165, 12, 8);
    }
  }

  // --- LADDERS (wooden pixel ladder) ---
  drawLadder(ctx, LADDERS.attic.x, LADDERS.attic.topY, LADDERS.attic.bottomY, LADDERS.attic.width, false);
  drawLadder(ctx, LADDERS.bedroom.x, LADDERS.bedroom.topY, LADDERS.bedroom.bottomY, LADDERS.bedroom.width, false);

  // --- HOUSE FRAMES ---
  ctx.strokeStyle = '#635375';
  ctx.lineWidth = 4;
  ctx.strokeRect(ROOMS.livingRoom.x, ROOMS.livingRoom.y, ROOMS.livingRoom.w + ROOMS.kitchen.w, ROOMS.livingRoom.h);
  ctx.strokeRect(ROOMS.bedroom.x, ROOMS.bedroom.y, ROOMS.bedroom.w, ROOMS.bedroom.h);
  ctx.strokeRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);

  ctx.strokeStyle = 'rgba(138, 180, 248, 0.45)';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.moveTo(HOUSE.midX, ROOMS.bedroom.y + 8);
  ctx.lineTo(HOUSE.midX, ROOMS.bedroom.floorY - 4);
  ctx.stroke();

  ctx.strokeStyle = '#635375';
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.moveTo(ROOMS.balcony.x, ROOMS.balcony.floorY);
  ctx.lineTo(ROOMS.balcony.x + ROOMS.balcony.w, ROOMS.balcony.floorY);
  ctx.stroke();

  // Subtle room tags
  ctx.fillStyle = 'rgba(255,255,255,0.42)';
  ctx.font = 'bold 10px sans-serif';
  ctx.fillText('ATTIC', ROOMS.attic.x + 10, ROOMS.attic.y + 15);
  ctx.fillText('BEDROOM', ROOMS.bedroom.x + 10, ROOMS.bedroom.y + 15);
  ctx.fillText('BALCONY (DECORATIVE)', ROOMS.balcony.x + 10, ROOMS.balcony.y + 15);
  ctx.fillText('LIVING ROOM', ROOMS.livingRoom.x + 10, ROOMS.livingRoom.y + 15);
  ctx.fillText('KITCHEN', ROOMS.kitchen.x + 10, ROOMS.kitchen.y + 15);

  // --- COUNTERPART (Final Chase) ---
  if (state.chaseActive && state.counterpart) {
    const cp = state.counterpart;
    const cpSpr = loadSprite('counterpart');
    if (cpSpr.loaded) {
      const drawH = 54;
      const drawW = Math.round(drawH * (cpSpr.img.width / cpSpr.img.height));
      const bob = Math.sin(now * 0.02) * 1.5;
      const facing = state.player.x >= cp.x ? 1 : -1;
      ctx.save();
      ctx.translate(cp.x + cp.w * 0.5, cp.y + cp.h + bob);
      ctx.scale(facing, 1);
      ctx.drawImage(cpSpr.img, -drawW * 0.5, -drawH, drawW, drawH);
      ctx.restore();
    } else {
      ctx.fillStyle = '#09070d';
      ctx.fillRect(cp.x + 4, cp.y + 12, 14, 30);
      ctx.fillRect(cp.x + 5, cp.y, 12, 12);
      ctx.fillStyle = '#ef4444';
      ctx.fillRect(cp.x + 7, cp.y + 4, 3, 3);
      ctx.fillRect(cp.x + 12, cp.y + 4, 3, 3);
    }
  }

  // --- COMPANION ORANGE CAT ---
  if (state.cat) {
    const c = state.cat;
    const catSpr = loadSprite('cat');
    if (catSpr.loaded) {
      const ch = 22;
      const cw = Math.round(ch * (catSpr.img.width / catSpr.img.height));
      const bob = c.moving ? Math.abs(Math.sin(now * 0.018)) * -2.2 : 0;
      ctx.save();
      ctx.translate(c.x + c.w * 0.5, c.y + c.h + bob);
      ctx.scale(c.facing, 1);
      ctx.drawImage(catSpr.img, -cw * 0.5, -ch, cw, ch);
      ctx.restore();
    }
  }

  // --- PLAYER (Chibi yellow-jacket girl from main_character_girl.jpg) ---
  const p = state.player;
  const playerSprite = loadSprite('player');
  if (playerSprite.loaded) {
    const drawH = 54;
    const drawW = Math.round(drawH * (playerSprite.img.width / playerSprite.img.height));
    const bob = p.moving && !p.onLadder ? Math.abs(Math.sin(now * 0.018)) * -2.0 : 0;

    ctx.save();
    ctx.translate(p.x + p.w * 0.5, p.y + p.h + bob);
    ctx.scale(p.facing, 1);
    ctx.drawImage(playerSprite.img, -drawW * 0.5, -drawH, drawW, drawH);

    // Held lit firestick (animated) or pixel phone flashlight
    if (state.hasLitStick) {
      const stickFrame = 3 + (Math.floor(now / 150) % 2);
      drawSheetFrame(ctx, 'firestickSheet', stickFrame, 4, -44, 18, 32);
    } else if (!state.atticIlluminated && state.limitedVision) {
      const ph = loadSprite('phone');
      if (ph.loaded) {
        ctx.drawImage(ph.img, 7, -30, 8, 12);
      }
    }
    ctx.restore();
  } else {
    ctx.fillStyle = '#e8c4a2';
    ctx.fillRect(p.x + 5, p.y + 2, 12, 12);
    ctx.fillStyle = '#e06d53';
    ctx.fillRect(p.x + 4, p.y + 14, 14, 16);
  }

  // --- ATTIC-ONLY DARKNESS & PHONE FLASHLIGHT ---
  if (!state.atticIlluminated && state.limitedVision) {
    ctx.save();
    ctx.beginPath();
    ctx.rect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);
    ctx.clip();

    const inAttic = p.y + p.h <= HOUSE.atticFloorY + 20;
    if (inAttic) {
      const px = p.x + p.w / 2;
      const py = p.y + p.h / 2;
      const radius = state.hasLitStick ? 150 : 95;
      const grad = ctx.createRadialGradient(px, py, 24, px, py, radius);
      grad.addColorStop(0, 'rgba(255, 248, 220, 0.04)');
      grad.addColorStop(0.6, 'rgba(8, 6, 12, 0.55)');
      grad.addColorStop(1, 'rgba(6, 5, 10, 0.96)');
      ctx.fillStyle = grad;
    } else {
      ctx.fillStyle = 'rgba(6, 5, 10, 0.93)';
    }
    ctx.fillRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);
    ctx.restore();
  }

  ctx.restore();

  if (state.flickerAlpha > 0) {
    ctx.fillStyle = `rgba(5, 4, 8, ${state.flickerAlpha})`;
    ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);
  }
}
