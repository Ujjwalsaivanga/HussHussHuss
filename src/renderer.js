import { ASSET_MANIFEST, CANVAS_H, CANVAS_W, HOUSE, LADDERS, ROOMS } from './config.js';

const spriteCache = new Map();

function loadSprite(key) {
  if (spriteCache.has(key)) return spriteCache.get(key);
  const url = ASSET_MANIFEST.sprites[key];
  const entry = { loaded: false, failed: false, img: null };
  spriteCache.set(key, entry);
  if (!url) return entry;

  const img = new Image();
  img.onload = () => {
    entry.loaded = true;
    entry.img = img;
  };
  img.onerror = () => {
    entry.failed = true;
  };
  img.src = url;
  return entry;
}

function drawSoftShadow(ctx, cx, feetY, rx, ry, alpha = 0.34) {
  ctx.save();
  const grad = ctx.createRadialGradient(cx, feetY, 1, cx, feetY, rx);
  grad.addColorStop(0, `rgba(0, 0, 0, ${alpha})`);
  grad.addColorStop(0.65, `rgba(0, 0, 0, ${alpha * 0.55})`);
  grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
  ctx.fillStyle = grad;
  ctx.beginPath();
  ctx.ellipse(cx, feetY, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
}

function drawSpriteFrame(ctx, img, sx, sy, sw, sh, drawX, drawY, drawW, drawH, flipX = false) {
  ctx.save();
  ctx.imageSmoothingEnabled = false;
  if (flipX) {
    ctx.translate(drawX + drawW, drawY);
    ctx.scale(-1, 1);
    ctx.drawImage(img, sx, sy, sw, sh, 0, 0, drawW, drawH);
  } else {
    ctx.drawImage(img, sx, sy, sw, sh, drawX, drawY, drawW, drawH);
  }
  ctx.restore();
}

function drawGirl(ctx, state) {
  const p = state.player;
  const cx = Math.round(p.x + p.w / 2);
  const feetY = Math.round(p.y + p.h);

  // Soft oval shadow on floor
  if (!p.onLadder) {
    drawSoftShadow(ctx, cx, feetY, 14, 4, p.onGround ? 0.36 : 0.18);
  } else {
    drawSoftShadow(ctx, cx, feetY, 10, 3, 0.2);
  }

  const girlBase = loadSprite('girl');
  const girlIdle = loadSprite('girl_idle');
  const girlWalkSide = loadSprite('girl_walk_side');
  const girlClimb = loadSprite('girl_climb');

  let sheet = null;
  let frameCount = 1;
  let frameIndex = 0;
  let flipX = false;
  let bobY = 0;

  if (p.onLadder && girlClimb.loaded) {
    sheet = girlClimb.img;
    frameCount = 4;
    frameIndex = p.climbingMoving ? Math.floor((p.climbTimer || 0) * 7) % 4 : 0;
  } else if (p.moving && !p.onLadder && girlWalkSide.loaded) {
    sheet = girlWalkSide.img;
    frameCount = 4;
    frameIndex = Math.floor((p.walkTimer || 0) * 9) % 4;
    flipX = p.facing < 0;
  } else if (!p.moving && !p.onLadder && girlIdle.loaded) {
    sheet = girlIdle.img;
    frameCount = 2;
    frameIndex = Math.floor((p.animTime || 0) * 2) % 2;
  } else if (girlBase.loaded) {
    sheet = girlBase.img;
    if (p.onLadder) {
      bobY = p.climbingMoving ? (Math.sin((p.climbTimer || 0) * 14) > 0 ? -1 : 0) : 0;
    } else if (p.moving) {
      bobY = -Math.round(Math.abs(Math.sin((p.walkTimer || 0) * 12)) * 2);
    } else {
      bobY = Math.sin((p.animTime || 0) * 2.4) > 0.25 ? -1 : 0;
    }
  }

  if (sheet) {
    const fw = Math.floor(sheet.width / frameCount);
    const fh = sheet.height;
    const drawW = p.w;
    const drawH = p.h;
    const drawX = Math.round(cx - drawW / 2);
    const drawY = Math.round(feetY - drawH + bobY);

    drawSpriteFrame(ctx, sheet, frameIndex * fw, 0, fw, fh, drawX, drawY, drawW, drawH, flipX);

    // Subtle procedural blink on the base front-facing sprite
    if (sheet === girlBase.img && (p.blinkTimer ?? 1) < 0) {
      ctx.fillStyle = '#fde2d0';
      ctx.fillRect(drawX + 8, drawY + 22, 4, 4);
      ctx.fillRect(drawX + 19, drawY + 22, 4, 4);
      ctx.fillStyle = '#2a1d1f';
      ctx.fillRect(drawX + 8, drawY + 26, 4, 1);
      ctx.fillRect(drawX + 19, drawY + 26, 4, 1);
    }
  } else {
    ctx.fillStyle = '#e8c4a2';
    ctx.fillRect(p.x + 5, p.y + 2, 12, 12);
    ctx.fillStyle = '#3b2c40';
    ctx.fillRect(p.x + 4, p.y, 14, 5);
    ctx.fillStyle = '#e06d53';
    ctx.fillRect(p.x + 4, p.y + 14, 14, 16);
    ctx.fillStyle = '#2d3748';
    ctx.fillRect(p.x + 5, p.y + 30, 5, 12);
    ctx.fillRect(p.x + 12, p.y + 30, 5, 12);
  }

  // Story light cues (lit stick or phone flashlight in dark attic)
  if (state.hasLitStick) {
    const sx = p.facing > 0 ? cx + 12 : cx - 16;
    const sy = feetY - 36 + bobY;
    ctx.fillStyle = '#7a4d2c';
    ctx.fillRect(sx, sy, 4, 12);
    ctx.fillStyle = '#ffbe42';
    ctx.beginPath();
    ctx.arc(sx + 2, sy - 2, 5, 0, Math.PI * 2);
    ctx.fill();
  } else if (!state.atticIlluminated && state.limitedVision) {
    const fx = p.facing > 0 ? cx + 10 : cx - 14;
    ctx.fillStyle = '#9fd3ff';
    ctx.fillRect(fx, feetY - 34 + bobY, 4, 6);
  }
}

function drawCat(ctx, state) {
  const cat = state.cat;
  if (!cat) return;

  const cx = Math.round(cat.cx);
  const feetY = Math.round(cat.feetY);
  const flipX = cat.facing > 0; // cat.png faces left by default

  drawSoftShadow(ctx, cx, feetY, 12, 3.2, 0.32);

  const catBase = loadSprite('cat');
  const catIdle = loadSprite('cat_idle');
  const catWalk = loadSprite('cat_walk');

  if (cat.moving && catWalk.loaded) {
    const fw = Math.floor(catWalk.img.width / 4);
    const fh = catWalk.img.height;
    const frame = Math.floor((cat.walkTimer || 0) * 9) % 4;
    const drawX = Math.round(cx - cat.w / 2);
    const drawY = Math.round(feetY - cat.h);
    drawSpriteFrame(ctx, catWalk.img, frame * fw, 0, fw, fh, drawX, drawY, cat.w, cat.h, flipX);
    return;
  }

  if (!cat.moving && catIdle.loaded) {
    const fw = Math.floor(catIdle.img.width / 2);
    const fh = catIdle.img.height;
    const frame = Math.floor((state.player.animTime || 0) * 2) % 2;
    const drawX = Math.round(cx - cat.w / 2);
    const drawY = Math.round(feetY - cat.h);
    drawSpriteFrame(ctx, catIdle.img, frame * fw, 0, fw, fh, drawX, drawY, cat.w, cat.h, flipX);
    return;
  }

  if (catBase.loaded) {
    const hopY = cat.moving ? -Math.round(Math.abs(Math.sin((cat.hopTimer || 0) * 14)) * 4) : 0;
    const drawX = Math.round(cx - cat.w / 2);
    const drawY = Math.round(feetY - cat.h + hopY);
    const flicking = !cat.moving && (cat.tailTimer ?? 1) < 0;

    if (flicking) {
      // Split body (0..23) and tail (24..31) for a crisp 1px pixel tail flick
      ctx.save();
      ctx.imageSmoothingEnabled = false;
      if (flipX) {
        ctx.translate(drawX + cat.w, drawY);
        ctx.scale(-1, 1);
      } else {
        ctx.translate(drawX, drawY);
      }
      ctx.drawImage(catBase.img, 0, 0, 24, 32, 0, 0, 24, 32);
      ctx.drawImage(catBase.img, 24, 0, 8, 32, 23, -1, 8, 32);
      ctx.restore();
    } else {
      drawSpriteFrame(ctx, catBase.img, 0, 0, catBase.img.width, catBase.img.height, drawX, drawY, cat.w, cat.h, flipX);
    }
  }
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

  // --- HOUSE ROOMS ---
  ctx.fillStyle = '#3d2c28';
  ctx.fillRect(ROOMS.livingRoom.x, ROOMS.livingRoom.y, ROOMS.livingRoom.w, ROOMS.livingRoom.h);

  ctx.fillStyle = '#33313b';
  ctx.fillRect(ROOMS.kitchen.x, ROOMS.kitchen.y, ROOMS.kitchen.w, ROOMS.kitchen.h);

  ctx.fillStyle = '#443235';
  ctx.fillRect(ROOMS.bedroom.x, ROOMS.bedroom.y, ROOMS.bedroom.w, ROOMS.bedroom.h);

  ctx.fillStyle = 'rgba(25, 22, 36, 0.45)';
  ctx.fillRect(ROOMS.balcony.x, ROOMS.balcony.y, ROOMS.balcony.w, ROOMS.balcony.h);
  drawBalconyPlants(ctx, ROOMS.balcony.x + 16, ROOMS.balcony.x + ROOMS.balcony.w - 16, ROOMS.balcony.floorY);

  ctx.fillStyle = state.atticIlluminated ? '#3a2d36' : '#16121c';
  ctx.fillRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);
  drawBalconyPlants(ctx, ROOMS.attic.x + 12, ROOMS.attic.x + ROOMS.attic.w - 12, ROOMS.attic.y);

  // --- DOORS (Front Door, Kitchen Door, Kitchen Backdoor, Bedroom Hatch Door) ---
  // Living Room Front Door (x = 90, won't open)
  ctx.fillStyle = '#4f3529';
  ctx.fillRect(90, 420, 10, 70);

  // Kitchen Backdoor (x = 860, escape target with Golden Key)
  ctx.fillStyle = state.chaseActive ? '#34d399' : '#4f3529';
  ctx.fillRect(860, 420, 10, 70);

  // Kitchen Door (between Living Room and Kitchen, x = 478)
  if (state.kitchenDoorClosed) {
    const shakeX = state.doorShakeTimer > 0 ? Math.sin(state.doorShakeTimer * 55) * 3 : 0;
    ctx.fillStyle = '#6b4b35';
    ctx.fillRect(476 + shakeX, 418, 8, 72);
  }

  // Bedroom Door / Hatch during chase (x = 135, y = 326)
  if (state.chaseActive && !state.bedroomDoorOpen) {
    ctx.fillStyle = '#8b5e3c';
    ctx.fillRect(133, 326, 38, 6);
  }

  // --- ROOM FURNITURE ---
  const flip = state.furnitureUpsideDown;

  drawRoomFurniture(ctx, ROOMS.livingRoom, flip, () => {
    ctx.fillStyle = '#753f3a';
    ctx.fillRect(190, 452, 72, 38);
    ctx.fillRect(184, 464, 84, 26);

    ctx.fillStyle = '#5e402b';
    ctx.fillRect(415, 378, 44, 112);
    ctx.fillStyle = '#785237';
    ctx.fillRect(419, 384, 16, 100);
    ctx.fillRect(439, 384, 16, 100);

    if (!state.boxOnFloor) {
      ctx.fillStyle = '#9c7349';
      ctx.fillRect(422, 356, 30, 22);
      ctx.strokeStyle = '#4a321e';
      ctx.lineWidth = 1.5;
      ctx.strokeRect(422, 356, 30, 22);
    }
  });

  if (state.boxOnFloor) {
    ctx.fillStyle = '#b58b60';
    ctx.fillRect(384, 468, 28, 22);
    ctx.strokeStyle = '#4a321e';
    ctx.lineWidth = 1.5;
    ctx.strokeRect(384, 468, 28, 22);
  }

  // Living Room Fireplace & Firewood Stick
  ctx.fillStyle = '#4a353b';
  ctx.fillRect(286, 434, 58, 56);
  ctx.fillStyle = '#1f1518';
  ctx.fillRect(298, 454, 34, 36);
  ctx.fillStyle = '#ff8a3d';
  ctx.beginPath();
  ctx.arc(315, 478, 8, 0, Math.PI * 2);
  ctx.fill();
  if (!state.hasLitStick && !state.atticIlluminated) {
    ctx.fillStyle = '#7a4d2c';
    ctx.fillRect(352, 478, 22, 6);
  }

  if (state.lampFixed && state.stool) {
    const s = state.stool;
    ctx.fillStyle = '#8b6548';
    ctx.fillRect(s.x, s.y - s.h, s.w, 6);
    ctx.fillStyle = '#6b4b34';
    ctx.fillRect(s.x + 4, s.y - s.h + 6, 5, s.h - 6);
    ctx.fillRect(s.x + s.w - 9, s.y - s.h + 6, 5, s.h - 6);
  }

  // Kitchen furniture
  drawRoomFurniture(ctx, ROOMS.kitchen, flip, () => {
    ctx.fillStyle = '#535866';
    ctx.fillRect(540, 444, 110, 46);
    ctx.fillStyle = '#9aa4b8';
    ctx.fillRect(536, 438, 118, 8);
    ctx.fillStyle = state.clothLifted ? '#94a3b8' : '#e2e8f0';
    ctx.fillRect(546, state.clothLifted ? 430 : 436, 28, 5);
    ctx.fillStyle = '#cbd5e1';
    ctx.fillRect(592, 424, 6, 14);
    ctx.fillRect(592, 424, 14, 4);
    ctx.fillStyle = '#7e8899';
    ctx.fillRect(775, 392, 48, 98);
  });

  if (state.sinkOverflowing) {
    const wave = (Date.now() / 120) % 10;
    ctx.fillStyle = 'rgba(96, 165, 250, 0.85)';
    ctx.fillRect(598, 428 + wave, 4, 14);
    ctx.fillRect(552, 484, 96, 6);
  }

  // Bedroom furniture (Suitcase in Bedroom at x=150..184, Desk+Miniature at x=190..248, Tall Lamp at x=262)
  drawRoomFurniture(ctx, ROOMS.bedroom, flip, () => {
    // Suitcase in Bedroom
    ctx.fillStyle = state.suitcaseUnlocked ? '#6b4d38' : '#4f3526';
    ctx.fillRect(150, 306, 32, 24);
    ctx.strokeStyle = '#d4af37';
    ctx.lineWidth = 1.5;
    ctx.strokeRect(150, 306, 32, 24);

    // Bed
    ctx.fillStyle = '#5c4252';
    ctx.fillRect(280, 294, 105, 36);
    ctx.fillStyle = '#d9cfc7';
    ctx.fillRect(285, 290, 28, 12);

    // Desk & Miniature
    ctx.fillStyle = '#5e4332';
    ctx.fillRect(190, 292, 58, 38);
    ctx.fillStyle = state.drawerGlowing ? '#fde047' : '#422c20';
    ctx.fillRect(198, 300, 42, 10);

    // Miniature on desk
    ctx.fillStyle = state.miniatureInspected ? '#93c5fd' : '#d9b578';
    ctx.fillRect(208, 276, 20, 16);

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
  });

  // Bedroom Vision Board & Dreamcatcher Wall Hook
  ctx.fillStyle = state.sinkFixed && !state.visionBoardDone ? '#9a7852' : '#73583c';
  ctx.fillRect(390, 234, 48, 34);
  ctx.strokeStyle = '#473322';
  ctx.lineWidth = 2;
  ctx.strokeRect(390, 234, 48, 34);
  ctx.fillStyle = '#e5dccb';
  ctx.fillRect(396, 240, 14, 18);
  ctx.fillRect(416, 240, 14, 18);

  // Wall hook for Dreamcatcher (x = 345, y = 250)
  ctx.fillStyle = '#d4af37';
  ctx.fillRect(343, 246, 4, 6);
  if (state.dreamcatcherHung) {
    ctx.strokeStyle = '#f2b866';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(345, 258, 8, 0, Math.PI * 2);
    ctx.stroke();
  }

  // Fallen Obstacles during Chase
  if (state.chaseActive && state.obstacles) {
    for (const obs of state.obstacles) {
      ctx.fillStyle = '#7c3f2c';
      ctx.fillRect(obs.x, obs.y - obs.h, obs.w, obs.h);
      ctx.strokeStyle = '#fca5a5';
      ctx.lineWidth = 1;
      ctx.strokeRect(obs.x, obs.y - obs.h, obs.w, obs.h);
    }
  }

  // Attic Stick Holder & Task Objects
  ctx.fillStyle = '#5b4b69';
  ctx.fillRect(122, 136, 12, 16);
  ctx.fillStyle = '#8b779e';
  ctx.fillRect(119, 136, 18, 5);
  if (state.atticIlluminated) {
    ctx.fillStyle = '#7a4d2c';
    ctx.fillRect(126, 124, 4, 14);
    ctx.fillStyle = '#ffbe42';
    ctx.beginPath();
    ctx.arc(128, 121, 6, 0, Math.PI * 2);
    ctx.fill();
  }

  if (!state.hasCleanBroom) {
    ctx.strokeStyle = '#9e7b56';
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.moveTo(175, 171);
    ctx.lineTo(202, 148);
    ctx.stroke();
    ctx.fillStyle = '#8b8378';
    ctx.fillRect(170, 166, 12, 8);
  }

  if (!state.messCleaned) {
    ctx.fillStyle = '#594a42';
    ctx.beginPath();
    ctx.arc(295, 171, 14, Math.PI, 0);
    ctx.fill();
  } else {
    ctx.fillStyle = 'rgba(130, 245, 220, 0.32)';
    ctx.beginPath();
    ctx.arc(295, 168, 14, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#a7f3d0';
    ctx.fillRect(289, 165, 12, 8);
  }

  // --- LADDERS ---
  drawLadder(ctx, LADDERS.attic.x, LADDERS.attic.topY, LADDERS.attic.bottomY, LADDERS.attic.width, false);
  drawLadder(ctx, LADDERS.bedroom.x, LADDERS.bedroom.topY, LADDERS.bedroom.bottomY, LADDERS.bedroom.width, false);

  // --- HOUSE WALLS & FLOORS ---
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

  // Room labels
  ctx.fillStyle = 'rgba(255,255,255,0.24)';
  ctx.font = 'bold 11px sans-serif';
  ctx.fillText('ATTIC', ROOMS.attic.x + 12, ROOMS.attic.y + 18);
  ctx.fillText('BEDROOM', ROOMS.bedroom.x + 12, ROOMS.bedroom.y + 18);
  ctx.fillText('BALCONY (DECORATIVE)', ROOMS.balcony.x + 12, ROOMS.balcony.y + 18);
  ctx.fillText('LIVING ROOM', ROOMS.livingRoom.x + 12, ROOMS.livingRoom.y + 18);
  ctx.fillText('KITCHEN', ROOMS.kitchen.x + 12, ROOMS.kitchen.y + 18);

  // --- COUNTERPART (During Final Chase) ---
  if (state.chaseActive && state.counterpart) {
    const c = state.counterpart;
    ctx.fillStyle = '#09070d';
    ctx.fillRect(c.x + 4, c.y + 12, 14, 30);
    ctx.fillRect(c.x + 5, c.y, 12, 12);
    ctx.fillStyle = '#ef4444';
    ctx.fillRect(c.x + 7, c.y + 4, 3, 3);
    ctx.fillRect(c.x + 12, c.y + 4, 3, 3);
  }

  // --- CAT & PLAYER ---
  drawCat(ctx, state);
  drawGirl(ctx, state);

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
