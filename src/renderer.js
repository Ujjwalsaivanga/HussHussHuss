import { ASSET_MANIFEST, CANVAS_H, CANVAS_W, HOUSE, LADDERS, ROOMS } from './config.js';
import { countPlacedCarts } from './physics.js';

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
  // Railing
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

export function renderGame(ctx, state) {
  const isDarkPhase = state.phase !== 'explore_warm';

  // Camera shake during gravity event
  ctx.save();
  if (state.shakeTimer > 0) {
    const mag = Math.min(7, state.shakeTimer * 5);
    ctx.translate((Math.random() - 0.5) * mag, (Math.random() - 0.5) * mag);
  }

  // Sky / Night backdrop
  const skyGrad = ctx.createLinearGradient(0, 0, 0, CANVAS_H);
  skyGrad.addColorStop(0, isDarkPhase ? '#0d0b14' : '#1b1829');
  skyGrad.addColorStop(1, isDarkPhase ? '#171222' : '#2b2238');
  ctx.fillStyle = skyGrad;
  ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);

  // Subtle stars
  ctx.fillStyle = 'rgba(255,245,220,0.35)';
  for (let i = 0; i < 24; i++) {
    const sx = ((i * 137) % (CANVAS_W - 40)) + 20;
    const sy = ((i * 73) % 160) + 12;
    ctx.fillRect(sx, sy, 2, 2);
  }

  // Ground line
  ctx.fillStyle = '#15121b';
  ctx.fillRect(0, HOUSE.groundFloorY, CANVAS_W, CANVAS_H - HOUSE.groundFloorY);

  // --- ROOMS ---
  // 1. Living Room (bottom-left)
  ctx.fillStyle = isDarkPhase ? '#231d2b' : '#3d2c28';
  ctx.fillRect(ROOMS.livingRoom.x, ROOMS.livingRoom.y, ROOMS.livingRoom.w, ROOMS.livingRoom.h);

  // 2. Kitchen (bottom-right, same level as Living Room)
  ctx.fillStyle = isDarkPhase ? '#1e212b' : '#33313b';
  ctx.fillRect(ROOMS.kitchen.x, ROOMS.kitchen.y, ROOMS.kitchen.w, ROOMS.kitchen.h);

  // 3. Bedroom (middle-left, above Living Room)
  ctx.fillStyle = isDarkPhase ? '#261e2e' : '#443235';
  ctx.fillRect(ROOMS.bedroom.x, ROOMS.bedroom.y, ROOMS.bedroom.w, ROOMS.bedroom.h);

  // 4. Balcony (middle-right, beside Bedroom — decorative only)
  ctx.fillStyle = 'rgba(25, 22, 36, 0.45)';
  ctx.fillRect(ROOMS.balcony.x, ROOMS.balcony.y, ROOMS.balcony.w, ROOMS.balcony.h);
  drawBalconyPlants(ctx, ROOMS.balcony.x + 16, ROOMS.balcony.x + ROOMS.balcony.w - 16, ROOMS.balcony.floorY);

  // 5. Attic (top-left, above Bedroom — appears after gravity event)
  if (state.atticUnlocked) {
    ctx.fillStyle = '#1d1924';
    ctx.fillRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);

    // Top of the attic: another balcony with plants!
    drawBalconyPlants(ctx, ROOMS.attic.x + 12, ROOMS.attic.x + ROOMS.attic.w - 12, ROOMS.attic.y);
  }

  // --- FURNITURE & PROPS ---
  // Living room sofa & lamp
  ctx.fillStyle = '#753f3a';
  ctx.fillRect(225, 452, 92, 38);
  ctx.fillRect(218, 464, 106, 26);
  ctx.fillStyle = '#4a3b32';
  ctx.fillRect(352, 422, 6, 68);
  ctx.fillStyle = isDarkPhase ? '#806d42' : '#f5cb75';
  ctx.beginPath();
  ctx.moveTo(340, 424);
  ctx.lineTo(370, 424);
  ctx.lineTo(363, 404);
  ctx.lineTo(347, 404);
  ctx.closePath();
  ctx.fill();

  // Kitchen counter & fridge
  ctx.fillStyle = '#535866';
  ctx.fillRect(540, 444, 110, 46);
  ctx.fillStyle = '#9aa4b8';
  ctx.fillRect(536, 438, 118, 8);
  ctx.fillStyle = '#7e8899';
  ctx.fillRect(775, 392, 48, 98);

  // Bedroom bed & desk
  ctx.fillStyle = '#5c4252';
  ctx.fillRect(280, 294, 105, 36);
  ctx.fillStyle = '#d9cfc7';
  ctx.fillRect(285, 290, 28, 12);
  ctx.fillStyle = '#5e4332';
  ctx.fillRect(190, 292, 58, 38);

  // Miniature House on Bedroom desk
  const miniSprite = loadSprite('miniature');
  if (miniSprite.loaded) {
    ctx.save();
    ctx.translate(218, 282);
    if (state.miniatureTilted) ctx.rotate(-0.18);
    ctx.drawImage(miniSprite.img, -14, -14, 28, 28);
    ctx.restore();
  } else {
    ctx.save();
    ctx.translate(218, 286);
    if (state.miniatureTilted) ctx.rotate(-0.2);
    ctx.fillStyle = '#d9b578';
    ctx.fillRect(-12, -14, 24, 18);
    ctx.fillStyle = '#9c4338';
    ctx.beginPath();
    ctx.moveTo(-15, -14);
    ctx.lineTo(0, -26);
    ctx.lineTo(15, -14);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  // Attic Golden Key
  if (state.atticUnlocked && !state.goldenKeyCollected) {
    ctx.fillStyle = '#3d334a';
    ctx.fillRect(150, 145, 26, 30);
    const keySprite = loadSprite('goldenKey');
    if (keySprite.loaded) {
      ctx.drawImage(keySprite.img, 153, 124, 20, 20);
    } else {
      ctx.fillStyle = '#ffd54f';
      ctx.beginPath();
      ctx.arc(163, 132, 6, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillRect(161, 136, 4, 9);
    }
  }

  // --- LADDERS ---
  const placedCarts = countPlacedCarts(state.carts);
  const bedLadderBottom =
    state.phase === 'limited_vision' && placedCarts < 2
      ? LADDERS.bedroom.brokenBottomY
      : LADDERS.bedroom.bottomY;
  drawLadder(
    ctx,
    LADDERS.bedroom.x,
    LADDERS.bedroom.topY,
    bedLadderBottom,
    LADDERS.bedroom.width,
    state.phase === 'limited_vision' && placedCarts >= 2
  );

  if (state.atticUnlocked) {
    drawLadder(
      ctx,
      LADDERS.attic.x,
      LADDERS.attic.topY,
      LADDERS.attic.bottomY,
      LADDERS.attic.width,
      true
    );
  }

  // --- CARTS ---
  const cartSprite = loadSprite('cart');
  for (const cart of state.carts) {
    if (cartSprite.loaded) {
      ctx.drawImage(cartSprite.img, cart.x, cart.y - cart.h, cart.w, cart.h);
    } else {
      ctx.fillStyle = '#7b5b43';
      ctx.fillRect(cart.x, cart.y - cart.h, cart.w, cart.h - 7);
      ctx.fillStyle = '#a88462';
      ctx.fillRect(cart.x + 3, cart.y - cart.h + 3, cart.w - 6, 6);
      ctx.fillStyle = '#222';
      ctx.beginPath();
      ctx.arc(cart.x + 8, cart.y - 4, 5, 0, Math.PI * 2);
      ctx.arc(cart.x + cart.w - 8, cart.y - 4, 5, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // --- HOUSE WALLS & FLOORS ---
  ctx.strokeStyle = '#635375';
  ctx.lineWidth = 4;
  // Ground & Bedroom floors
  ctx.strokeRect(ROOMS.livingRoom.x, ROOMS.livingRoom.y, ROOMS.livingRoom.w + ROOMS.kitchen.w, ROOMS.livingRoom.h);
  ctx.strokeRect(ROOMS.bedroom.x, ROOMS.bedroom.y, ROOMS.bedroom.w, ROOMS.bedroom.h);
  // Glass partition between Bedroom and decorative Balcony
  ctx.strokeStyle = 'rgba(138, 180, 248, 0.45)';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.moveTo(HOUSE.midX, ROOMS.bedroom.y + 8);
  ctx.lineTo(HOUSE.midX, ROOMS.bedroom.floorY - 4);
  ctx.stroke();
  // Balcony floor
  ctx.strokeStyle = '#635375';
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.moveTo(ROOMS.balcony.x, ROOMS.balcony.floorY);
  ctx.lineTo(ROOMS.balcony.x + ROOMS.balcony.w, ROOMS.balcony.floorY);
  ctx.stroke();

  if (state.atticUnlocked) {
    ctx.strokeRect(ROOMS.attic.x, ROOMS.attic.y, ROOMS.attic.w, ROOMS.attic.h);
  }

  // Room labels (subtle)
  ctx.fillStyle = 'rgba(255,255,255,0.22)';
  ctx.font = 'bold 11px sans-serif';
  ctx.fillText('LIVING ROOM', ROOMS.livingRoom.x + 12, ROOMS.livingRoom.y + 18);
  ctx.fillText('KITCHEN', ROOMS.kitchen.x + 12, ROOMS.kitchen.y + 18);
  ctx.fillText('BEDROOM', ROOMS.bedroom.x + 12, ROOMS.bedroom.y + 18);
  ctx.fillText('BALCONY (DECORATIVE)', ROOMS.balcony.x + 12, ROOMS.balcony.y + 18);
  if (state.atticUnlocked) {
    ctx.fillText('ATTIC', ROOMS.attic.x + 12, ROOMS.attic.y + 18);
  }

  // --- PLAYER ---
  const p = state.player;
  const playerSprite = loadSprite('player');
  if (playerSprite.loaded) {
    ctx.drawImage(playerSprite.img, p.x, p.y, p.w, p.h);
  } else {
    // Default pixel-art protagonist
    ctx.fillStyle = '#e8c4a2';
    ctx.fillRect(p.x + 5, p.y + 2, 12, 12); // head
    ctx.fillStyle = '#3b2c40';
    ctx.fillRect(p.x + 4, p.y, 14, 5); // hair
    ctx.fillStyle = '#e06d53';
    ctx.fillRect(p.x + 4, p.y + 14, 14, 16); // sweater
    ctx.fillStyle = '#2d3748';
    ctx.fillRect(p.x + 5, p.y + 30, 5, 12); // left leg
    ctx.fillRect(p.x + 12, p.y + 30, 5, 12); // right leg
  }

  // --- LIMITED VISION (Among Us-style radial visibility mask) ---
  if (state.limitedVision) {
    const px = p.x + p.w / 2;
    const py = p.y + p.h / 2;
    const grad = ctx.createRadialGradient(px, py, 48, px, py, 165);
    grad.addColorStop(0, 'rgba(8, 6, 12, 0)');
    grad.addColorStop(0.65, 'rgba(8, 6, 12, 0.72)');
    grad.addColorStop(1, 'rgba(8, 6, 12, 0.96)');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);
  }

  // --- PERIODIC / SCRIPTED LIGHT FLICKERING ---
  if (state.flickerAlpha > 0) {
    ctx.fillStyle = `rgba(5, 4, 8, ${state.flickerAlpha})`;
    ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);
  }

  ctx.restore();
}
