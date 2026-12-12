import { HOUSE, LADDERS, ROOMS } from './config.js';
import { audio } from './audio.js';

export function getRoomName(player, atticUnlocked) {
  const cx = player.x + player.w / 2;
  const cy = player.y + player.h / 2;

  if (atticUnlocked && cy <= HOUSE.atticFloorY + 5) {
    return ROOMS.attic.name;
  }
  if (cy <= HOUSE.bedroomFloorY + 5) {
    return cx < HOUSE.midX ? ROOMS.bedroom.name : ROOMS.balcony.name;
  }
  return cx < HOUSE.midX ? ROOMS.livingRoom.name : ROOMS.kitchen.name;
}

export function countPlacedCarts(carts) {
  return carts.filter((c) => c.x >= 95 && c.x + c.w <= 220).length;
}

export function updatePhysics(state, keys, dt) {
  const { player, carts } = state;

  // During gravity reversal cutscene, float upward then settle
  if (state.gravityFlipTimer > 0) {
    state.gravityFlipTimer -= dt;
    if (state.gravityFlipTimer > 1.1) {
      player.vy = -140;
      player.y = Math.max(HOUSE.bedroomFloorY - 120, player.y + player.vy * dt);
    } else {
      player.vy = 260;
      player.y = Math.min(HOUSE.groundFloorY - player.h, player.y + player.vy * dt);
      if (player.y >= HOUSE.groundFloorY - player.h) {
        player.onGround = true;
      }
    }
    return;
  }

  const moveSpeed = player.grabbedCart ? 115 : 175;
  const climbSpeed = 125;

  let moveX = 0;
  if (keys.has('KeyA') || keys.has('ArrowLeft')) moveX -= 1;
  if (keys.has('KeyD') || keys.has('ArrowRight')) moveX += 1;

  let moveY = 0;
  if (keys.has('KeyW') || keys.has('ArrowUp')) moveY -= 1;
  if (keys.has('KeyS') || keys.has('ArrowDown')) moveY += 1;

  if (moveX !== 0) {
    player.facing = moveX;
  }

  // Check ladder availability
  const placedCarts = countPlacedCarts(carts);
  const bedLadderReachable =
    state.phase !== 'limited_vision' || placedCarts >= 2;

  const activeLadders = [];
  activeLadders.push({
    ...LADDERS.bedroom,
    effectiveBottom: bedLadderReachable
      ? LADDERS.bedroom.bottomY
      : LADDERS.bedroom.brokenBottomY,
    reachable: bedLadderReachable,
  });
  if (state.atticUnlocked) {
    activeLadders.push({
      ...LADDERS.attic,
      effectiveBottom: LADDERS.attic.bottomY,
      reachable: true,
    });
  }

  const playerCx = player.x + player.w / 2;
  const playerBottom = player.y + player.h;

  // Determine if near a ladder
  let nearLadder = null;
  for (const lad of activeLadders) {
    const ladCx = lad.x + lad.width / 2;
    if (
      Math.abs(playerCx - ladCx) < 26 &&
      playerBottom >= lad.topY - 6 &&
      playerBottom <= lad.effectiveBottom + 10
    ) {
      nearLadder = lad;
      break;
    }
  }

  if (nearLadder && nearLadder.reachable && moveY !== 0 && !player.grabbedCart) {
    player.onLadder = true;
    player.x = nearLadder.x + nearLadder.width / 2 - player.w / 2;
    player.y += moveY * climbSpeed * dt;

    const minY = nearLadder.topY - player.h;
    const maxY = nearLadder.bottomY - player.h;
    if (player.y <= minY) {
      player.y = minY;
      player.onLadder = false;
      player.onGround = true;
    } else if (player.y >= maxY) {
      player.y = maxY;
      player.onLadder = false;
      player.onGround = true;
    }
    return;
  }

  if (player.onLadder && (!nearLadder || !nearLadder.reachable)) {
    player.onLadder = false;
  }

  if (!player.onLadder) {
    const prevX = player.x;
    player.x += moveX * moveSpeed * dt;

    // Room horizontal bounds based on current floor
    const floorLevel = player.y + player.h;
    let minX = HOUSE.leftX + 10;
    let maxX = HOUSE.midX - 10 - player.w;

    if (floorLevel > HOUSE.bedroomFloorY + 20) {
      // Ground floor: Living Room + Kitchen
      maxX = HOUSE.rightX - 10 - player.w;
    }

    player.x = Math.max(minX, Math.min(maxX, player.x));

    // Move grabbed cart with player
    if (player.grabbedCart) {
      const dx = player.x - prevX;
      player.grabbedCart.x = Math.max(
        HOUSE.leftX + 12,
        Math.min(HOUSE.rightX - 12 - player.grabbedCart.w, player.grabbedCart.x + dx)
      );
    }

    // Footstep sound throttle
    if (moveX !== 0) {
      player.stepTimer += dt;
      if (player.stepTimer >= 0.28) {
        player.stepTimer = 0;
        audio.playSfx('footstep');
      }
    } else {
      player.stepTimer = 0.2;
    }

    // Snap to nearest floor below
    if (floorLevel <= HOUSE.atticFloorY + 12 && state.atticUnlocked) {
      player.y = HOUSE.atticFloorY - player.h;
    } else if (floorLevel <= HOUSE.bedroomFloorY + 12) {
      player.y = HOUSE.bedroomFloorY - player.h;
    } else {
      player.y = HOUSE.groundFloorY - player.h;
    }
  }
}
