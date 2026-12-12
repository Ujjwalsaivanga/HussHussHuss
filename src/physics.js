import { HOUSE, LADDERS, ROOMS } from './config.js';
import { audio } from './audio.js';

export function getRoomName(player) {
  const cx = player.x + player.w / 2;
  const feetY = player.y + player.h;

  if (feetY <= HOUSE.atticFloorY + 10) return ROOMS.attic.name;
  if (feetY <= HOUSE.bedroomFloorY + 10) {
    return cx < HOUSE.midX ? ROOMS.bedroom.name : ROOMS.balcony.name;
  }
  return cx < HOUSE.midX ? ROOMS.livingRoom.name : ROOMS.kitchen.name;
}

export function updatePhysics(state, keys, dt) {
  const { player } = state;

  const moveSpeed = player.grabbedStool ? 120 : state.chaseActive ? 185 : 175;
  const climbSpeed = state.chaseActive ? 165 : 135;

  let moveX = 0;
  if (keys.has('KeyA') || keys.has('ArrowLeft')) moveX -= 1;
  if (keys.has('KeyD') || keys.has('ArrowRight')) moveX += 1;

  let moveY = 0;
  if (keys.has('KeyW') || keys.has('ArrowUp')) moveY -= 1;
  if (keys.has('KeyS') || keys.has('ArrowDown')) moveY += 1;

  if (moveX !== 0) {
    player.facing = moveX;
  }

  const activeLadders = [LADDERS.attic, LADDERS.bedroom];
  const playerCx = player.x + player.w / 2;
  const playerBottom = player.y + player.h;

  let nearLadder = null;
  for (const lad of activeLadders) {
    const ladCx = lad.x + lad.width / 2;
    if (
      Math.abs(playerCx - ladCx) < 28 &&
      playerBottom >= lad.topY - 8 &&
      playerBottom <= lad.bottomY + 10
    ) {
      nearLadder = lad;
      break;
    }
  }

  if (nearLadder && moveY !== 0 && !player.grabbedStool) {
    // During chase, closed bedroom door blocks descending the bedroom ladder until opened with E
    if (
      state.chaseActive &&
      !state.bedroomDoorOpen &&
      nearLadder.id === 'ladder_bedroom' &&
      moveY > 0
    ) {
      // Blocked at closed bedroom door
    } else {
      player.onLadder = true;
      player.vy = 0;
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
  }

  if (player.onLadder && !nearLadder) {
    player.onLadder = false;
  }

  if (!player.onLadder) {
    const prevX = player.x;
    player.x += moveX * moveSpeed * dt;

    const feetY = player.y + player.h;
    const onGroundFloor = feetY >= HOUSE.groundFloorY - 26;

    const minX = HOUSE.leftX + 10;
    const maxX = onGroundFloor
      ? HOUSE.rightX - 10 - player.w
      : HOUSE.midX - 10 - player.w;

    player.x = Math.max(minX, Math.min(maxX, player.x));

    // Kitchen door closed blocks crossing midX on ground floor
    if (state.kitchenDoorClosed && onGroundFloor) {
      if (prevX >= HOUSE.midX && player.x < HOUSE.midX + 4) {
        player.x = HOUSE.midX + 4;
      } else if (prevX + player.w <= HOUSE.midX && player.x + player.w > HOUSE.midX - 4) {
        player.x = HOUSE.midX - 4 - player.w;
      }
    }

    // During chase, fallen obstacles slow/block unless jumped over
    if (state.chaseActive && state.obstacles) {
      for (const obs of state.obstacles) {
        if (
          Math.abs(feetY - obs.y) < 12 &&
          player.x + player.w > obs.x &&
          player.x < obs.x + obs.w
        ) {
          player.x = prevX;
        }
      }
    }

    if (player.grabbedStool) {
      const dx = player.x - prevX;
      player.grabbedStool.x = Math.max(
        HOUSE.leftX + 12,
        Math.min(HOUSE.midX - 12 - player.grabbedStool.w, player.grabbedStool.x + dx)
      );
    }

    if (moveX !== 0) {
      player.stepTimer += dt;
      if (player.stepTimer >= 0.28) {
        player.stepTimer = 0;
        audio.playSfx('footstep');
      }
    } else {
      player.stepTimer = 0.2;
    }

    // Jump during chase (Space or W when not on ladder)
    if (state.chaseActive && player.onGround && (keys.has('Space') || keys.has('KeyW'))) {
      player.vy = -270;
      player.onGround = false;
    }

    const floors = [HOUSE.atticFloorY, HOUSE.bedroomFloorY, HOUSE.groundFloorY];
    let nearest = floors[0];
    let bestDist = Math.abs(feetY - nearest);
    for (const f of floors) {
      const d = Math.abs(feetY - f);
      if (d < bestDist) {
        bestDist = d;
        nearest = f;
      }
    }

    let targetFloorY = nearest;
    if (
      state.lampFixed &&
      !player.grabbedStool &&
      nearest === HOUSE.groundFloorY &&
      state.stool &&
      playerCx >= state.stool.x &&
      playerCx <= state.stool.x + state.stool.w
    ) {
      targetFloorY = HOUSE.groundFloorY - state.stool.h;
    }

    if (player.y + player.h < targetFloorY) {
      player.onGround = false;
    }

    if (!player.onGround) {
      player.vy += 760 * dt;
      player.y += player.vy * dt;
    }

    if (player.y + player.h >= targetFloorY) {
      player.y = targetFloorY - player.h;
      player.vy = 0;
      player.onGround = true;
    }
  }
}

export function updateCounterpart(state, dt) {
  if (!state.chaseActive || !state.counterpart) return false;
  const c = state.counterpart;
  const p = state.player;
  const speed = 138; // Uniform speed, slightly slower than player

  const cFeet = c.y + c.h;
  const pFeet = p.y + p.h;

  // If counterpart is in Bedroom and player is on ground floor, move to Bedroom ladder (x=135) and climb down
  if (cFeet <= HOUSE.bedroomFloorY + 12 && pFeet > HOUSE.bedroomFloorY + 20) {
    const targetX = LADDERS.bedroom.x + 6;
    if (Math.abs(c.x - targetX) > 4) {
      c.x += Math.sign(targetX - c.x) * speed * dt;
    } else {
      c.y += 120 * dt;
      if (c.y + c.h >= HOUSE.groundFloorY) {
        c.y = HOUSE.groundFloorY - c.h;
      }
    }
  } else {
    c.x += Math.sign(p.x - c.x) * speed * dt;
  }

  // Check if caught
  return Math.abs(c.x - p.x) < 20 && Math.abs(c.y - p.y) < 24;
}
