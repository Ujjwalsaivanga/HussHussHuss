import { ASSET_MANIFEST, SPRITE_SHEETS } from './config.js';

const uiImages = {};
for (const k of [
  'fireplaceSheet',
  'firestickSheet',
  'broomSheet',
  'messSheet',
  'uiDiningCloth',
  'uiDiningClothLifted',
  'uiCodePaper',
  'uiSuitcaseLock',
  'uiSuitcaseOpen',
  'uiMissingTassel',
]) {
  const img = new Image();
  img.src = ASSET_MANIFEST.sprites[k];
  uiImages[k] = img;
}

function drawUiImage(ctx, key, dx, dy, dw, dh) {
  const img = uiImages[key];
  if (!img || !img.complete || !img.naturalWidth) return false;
  ctx.imageSmoothingEnabled = false;
  ctx.drawImage(img, dx, dy, dw, dh);
  return true;
}

function drawUiSheetFrame(ctx, key, idx, dx, dy, dw, dh) {
  const img = uiImages[key];
  const meta = SPRITE_SHEETS[key];
  if (!img || !img.complete || !img.naturalWidth || !meta) return false;
  const f = Math.max(0, Math.min(meta.count - 1, idx));
  ctx.imageSmoothingEnabled = false;
  ctx.drawImage(img, f * meta.frameW, 0, meta.frameW, meta.frameH, dx, dy, dw, dh);
  return true;
}

export class GameUI {
  constructor(onProtoAction) {
    this.challengeEl = document.getElementById('challenge-text');
    this.roomPillEl = document.getElementById('room-pill');
    this.chaseTimerEl = document.getElementById('chase-timer');
    this.speakerEl = document.getElementById('dialogue-speaker');
    this.dialogueEl = document.getElementById('dialogue-text');
    this.dialogueBox = document.getElementById('dialogue-box');
    this.dialogueHint = document.getElementById('dialogue-hint');
    this.interactPrompt = document.getElementById('interact-prompt');
    this.captionBar = document.getElementById('caption-bar');
    this.captionTimer = 0;
    this.flyItemEl = document.getElementById('fly-item');

    this.bagToggle = document.getElementById('bag-toggle');
    this.bagDrawer = document.getElementById('bag-drawer');
    this.bagList = document.getElementById('bag-list');
    this.bagCombineBtn = document.getElementById('bag-combine-btn');
    this.onCombine = null;

    this.protoToggle = document.getElementById('proto-toggle');
    this.protoPanel = document.getElementById('proto-panel');

    this.endingOverlay = document.getElementById('ending-overlay');
    this.endingTitle = document.getElementById('ending-title');
    this.endingSub = document.getElementById('ending-sub');
    this.endingBtn = document.getElementById('ending-btn');

    this.taskModal = document.getElementById('task-modal');
    this.taskTitle = document.getElementById('task-title');
    this.taskDesc = document.getElementById('task-desc');
    this.taskCanvas = document.getElementById('task-canvas');
    this.taskCtx = this.taskCanvas.getContext('2d');
    this.taskBarFill = document.getElementById('task-bar-fill');
    this.taskActionBtn = document.getElementById('task-action-btn');
    this.taskCloseBtn = document.getElementById('task-close-btn');

    this.activeTask = null;
    this.taskProgress = 0;

    this.queue = [];
    this.activeLine = null;
    this.charIndex = 0;
    this.typeTimer = 0;

    this.dialogueBox.addEventListener('click', () => this.advance());
    this.bagToggle.addEventListener('click', () => {
      this.bagDrawer.classList.toggle('hidden');
      this.protoPanel.classList.add('hidden');
    });
    this.bagCombineBtn.addEventListener('click', () => {
      if (this.onCombine) this.onCombine();
    });

    this.protoToggle.addEventListener('click', () => {
      this.protoPanel.classList.toggle('hidden');
      this.bagDrawer.classList.add('hidden');
    });
    this.protoPanel.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-action]');
      if (!btn) return;
      onProtoAction(btn.dataset.action);
      this.protoPanel.classList.add('hidden');
    });

    this.taskActionBtn.addEventListener('click', () => this.stepTask());
    this.taskCloseBtn.addEventListener('click', () => this.closeTask());

    this.bindTaskCanvasEvents();
  }

  renderInventory(items, onCombine) {
    this.onCombine = onCombine;
    this.bagToggle.textContent = `Bag (${items.length})`;
    if (items.length === 0) {
      this.bagList.innerHTML = '<div class="bag-item">Empty</div>';
      this.bagCombineBtn.classList.add('hidden');
      return;
    }

    this.bagList.innerHTML = items
      .map((item) => `<div class="bag-item">${item.icon} ${item.name}</div>`)
      .join('');

    const canCombine =
      items.some((x) => x.id === 'dreamcatcher_incomplete') &&
      items.some((x) => x.id === 'tassel');
    if (canCombine) {
      this.bagCombineBtn.classList.remove('hidden');
    } else {
      this.bagCombineBtn.classList.add('hidden');
    }
  }

  animateItemToBag(icon) {
    this.flyItemEl.textContent = icon;
    this.flyItemEl.style.left = '50%';
    this.flyItemEl.style.top = '50%';
    this.flyItemEl.style.opacity = '1';
    this.flyItemEl.style.transform = 'scale(1.4)';
    this.flyItemEl.classList.remove('hidden');

    requestAnimationFrame(() => {
      this.flyItemEl.style.left = '88%';
      this.flyItemEl.style.top = '4%';
      this.flyItemEl.style.opacity = '0.2';
      this.flyItemEl.style.transform = 'scale(0.5)';
    });

    setTimeout(() => {
      this.flyItemEl.classList.add('hidden');
      this.bagToggle.classList.add('pop');
      setTimeout(() => this.bagToggle.classList.remove('pop'), 300);
    }, 650);
  }

  showCaption(text, duration = 3.2) {
    this.captionBar.textContent = text;
    this.captionBar.classList.remove('hidden');
    this.captionTimer = duration;
  }

  setChaseTimer(seconds) {
    if (seconds === null) {
      this.chaseTimerEl.classList.add('hidden');
    } else {
      this.chaseTimerEl.textContent = `ESCAPE: ${Math.max(0, seconds).toFixed(1)}s`;
      this.chaseTimerEl.classList.remove('hidden');
    }
  }

  showOverlay(title, sub, buttonText = null, onClick = null) {
    this.endingTitle.textContent = title;
    this.endingSub.textContent = sub;
    if (buttonText && onClick) {
      this.endingBtn.textContent = buttonText;
      this.endingBtn.classList.remove('hidden');
      this.endingBtn.onclick = () => {
        this.endingOverlay.classList.add('hidden');
        onClick();
      };
    } else {
      this.endingBtn.classList.add('hidden');
    }
    this.endingOverlay.classList.remove('hidden');
  }

  hideOverlay() {
    this.endingOverlay.classList.add('hidden');
  }

  getCanvasPos(e) {
    const rect = this.taskCanvas.getBoundingClientRect();
    return {
      x: ((e.clientX - rect.left) / rect.width) * this.taskCanvas.width,
      y: ((e.clientY - rect.top) / rect.height) * this.taskCanvas.height,
    };
  }

  bindTaskCanvasEvents() {
    this.taskCanvas.addEventListener('pointerdown', (e) => {
      if (!this.activeTask) return;
      const pos = this.getCanvasPos(e);

      if (this.activeTask.mode === 'drag_fire') {
        const stick = this.activeTask.stick;
        if (Math.hypot(pos.x - stick.x, pos.y - stick.y) < 38) {
          this.activeTask.dragging = true;
          this.taskCanvas.setPointerCapture(e.pointerId);
        }
      } else if (this.activeTask.mode === 'twist_knob') {
        const knob = this.activeTask.knob;
        if (Math.hypot(pos.x - knob.x, pos.y - knob.y) < 62) {
          this.activeTask.dragging = true;
          this.taskCanvas.setPointerCapture(e.pointerId);
          this.updateKnobFromPos(pos);
        }
      } else if (this.activeTask.mode === 'three_valves') {
        for (const v of this.activeTask.valves) {
          if (v.locked) continue;
          if (Math.hypot(pos.x - v.x, pos.y - v.y) < 38) {
            const norm = ((v.angle % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
            if (norm >= 1.22 * Math.PI && norm <= 1.78 * Math.PI) {
              v.locked = true;
              v.feedback = 'Locked!';
            } else {
              v.feedback = 'Missed! Retry';
            }
            const lockedCount = this.activeTask.valves.filter((x) => x.locked).length;
            this.taskProgress = Math.round((lockedCount / 3) * 100);
            this.taskBarFill.style.width = `${this.taskProgress}%`;
            if (lockedCount === 3) {
              this.taskDesc.textContent = 'Tap Fixed! All 3 valves stopped in the green zone.';
              this.activeTask.finishedDelay = 0.65;
            }
            this.renderTaskCanvas();
            break;
          }
        }
      } else if (this.activeTask.mode === 'spot_diff') {
        for (const d of this.activeTask.diffs) {
          if (d.found) continue;
          if (Math.hypot(pos.x - d.rx, pos.y - d.y) < 16 || Math.hypot(pos.x - d.lx, pos.y - d.y) < 16) {
            d.found = true;
            const foundCount = this.activeTask.diffs.filter((x) => x.found).length;
            this.taskProgress = Math.round((foundCount / 5) * 100);
            this.taskBarFill.style.width = `${this.taskProgress}%`;
            this.taskDesc.textContent = `Spot the 5 differences between the family photos (${foundCount}/5)`;
            this.renderTaskCanvas();
            if (foundCount === 5) {
              this.activeTask.finishedDelay = 0.55;
            }
            break;
          }
        }
      } else if (this.activeTask.mode === 'code_lock') {
        for (const btn of this.activeTask.keypad) {
          if (pos.x >= btn.x && pos.x <= btn.x + btn.w && pos.y >= btn.y && pos.y <= btn.y + btn.h) {
            if (btn.label === 'CLR') {
              this.activeTask.codeInput = '';
              this.activeTask.codeStatus = '';
            } else if (btn.label === 'OK') {
              if (this.activeTask.codeInput === this.activeTask.targetCode) {
                this.activeTask.codeStatus = 'Unlocked!';
                this.taskProgress = 100;
                this.taskBarFill.style.width = '100%';
                this.activeTask.finishedDelay = 0.45;
              } else {
                this.activeTask.codeStatus = 'Wrong code!';
                this.activeTask.codeInput = '';
              }
            } else if (this.activeTask.codeInput.length < 4) {
              this.activeTask.codeInput += btn.label;
              this.activeTask.codeStatus = '';
            }
            this.renderTaskCanvas();
            break;
          }
        }
      } else if (this.activeTask.mode === 'dining_cloth' && !this.activeTask.clothLifted) {
        this.stepTask();
      } else if (this.activeTask.mode === 'barricade') {
        for (const item of this.activeTask.barricadeItems) {
          if (!item.placed && Math.hypot(pos.x - item.x, pos.y - item.y) < 34) {
            item.placed = true;
            const placedCount = this.activeTask.barricadeItems.filter((x) => x.placed).length;
            this.taskProgress = Math.round((placedCount / 3) * 100);
            this.taskBarFill.style.width = `${this.taskProgress}%`;
            this.renderTaskCanvas();
            if (placedCount === 3) {
              this.activeTask.finishedDelay = 0.45;
            }
            break;
          }
        }
      }
    });

    this.taskCanvas.addEventListener('pointermove', (e) => {
      if (!this.activeTask) return;
      const pos = this.getCanvasPos(e);

      if (this.activeTask.mode === 'drag_fire' && this.activeTask.dragging) {
        this.activeTask.stick.x = Math.max(24, Math.min(296, pos.x));
        this.activeTask.stick.y = Math.max(24, Math.min(136, pos.y));
        this.renderTaskCanvas();
      } else if (this.activeTask.mode === 'scrub_clean') {
        this.activeTask.cursor = pos;
        let clearedAny = false;
        for (const spot of this.activeTask.spots) {
          if (!spot.cleared && Math.hypot(pos.x - spot.x, pos.y - spot.y) < 22) {
            spot.cleared = true;
            clearedAny = true;
          }
        }
        if (clearedAny) {
          const doneCount = this.activeTask.spots.filter((s) => s.cleared).length;
          this.taskProgress = Math.round((doneCount / this.activeTask.spots.length) * 100);
          this.taskBarFill.style.width = `${this.taskProgress}%`;
          if (this.taskProgress >= 100) {
            this.completeTask();
            return;
          }
        }
        this.renderTaskCanvas();
      } else if (this.activeTask.mode === 'twist_knob' && this.activeTask.dragging) {
        this.updateKnobFromPos(pos);
      } else if (this.activeTask.mode === 'spot_diff') {
        this.activeTask.cursor = pos;
        this.renderTaskCanvas();
      }
    });

    this.taskCanvas.addEventListener('pointerup', () => {
      if (!this.activeTask) return;
      if (this.activeTask.mode === 'drag_fire' || this.activeTask.mode === 'twist_knob') {
        this.activeTask.dragging = false;
      }
    });
  }

  updateKnobFromPos(pos) {
    const knob = this.activeTask.knob;
    let angle = Math.atan2(pos.y - knob.y, pos.x - knob.x) + Math.PI / 2;
    if (angle > Math.PI) angle -= Math.PI * 2;
    knob.angle = Math.max(-2.2, Math.min(2.2, angle));

    const diff = knob.angle - knob.targetAngle;
    if (Math.abs(diff) <= 0.16) {
      knob.status = 'Correct Brightness!';
    } else if (diff < 0) {
      knob.status = 'Too Low';
    } else {
      knob.status = 'Too High';
    }
    this.renderTaskCanvas();
  }

  openTask({ mode = 'confirm', title, desc, buttonLabel = 'Done', targetCode = '4827', onComplete, onCancel }) {
    const keypad = [];
    const labels = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'CLR', '0', 'OK'];
    for (let i = 0; i < labels.length; i++) {
      const col = i % 3;
      const row = Math.floor(i / 3);
      keypad.push({
        label: labels[i],
        x: 170 + col * 44,
        y: 18 + row * 32,
        w: 38,
        h: 26,
      });
    }

    this.activeTask = {
      mode,
      onComplete,
      onCancel,
      dragging: false,
      animTime: 0,
      finishedDelay: null,
      stick: { x: 64, y: 110 },
      fire: { x: 252, y: 105 },
      cursor: { x: -100, y: -100 },
      spots: [],
      knob: { x: 115, y: 85, angle: -1.7, targetAngle: 0.65, status: 'Too Low' },
      valves: [
        { x: 64, y: 78, angle: 0, speed: 3.1, locked: false, feedback: '' },
        { x: 160, y: 78, angle: 1.4, speed: 3.8, locked: false, feedback: '' },
        { x: 256, y: 78, angle: 2.8, speed: 4.5, locked: false, feedback: '' },
      ],
      diffs: [
        { lx: 46, rx: 196, y: 52, found: false },
        { lx: 96, rx: 246, y: 56, found: false },
        { lx: 64, rx: 214, y: 88, found: false },
        { lx: 112, rx: 262, y: 96, found: false },
        { lx: 82, rx: 232, y: 122, found: false },
      ],
      barricadeItems: [
        { label: 'Chair', x: 75, y: 60, placed: false },
        { label: 'Crate', x: 75, y: 115, placed: false },
        { label: 'Table', x: 155, y: 115, placed: false },
      ],
      targetCode,
      clothLifted: false,
      codeInput: '',
      codeStatus: '',
      keypad,
    };
    this.taskProgress = 0;
    this.taskTitle.textContent = title;
    this.taskDesc.textContent = desc;
    this.taskBarFill.style.width = '0%';
    this.taskCanvas.classList.remove('scrub-cursor');

    if (mode === 'confirm') {
      this.taskCanvas.classList.add('hidden');
      this.taskActionBtn.classList.remove('hidden');
      this.taskActionBtn.textContent = buttonLabel;
    } else if (mode === 'dining_cloth') {
      this.taskCanvas.classList.remove('hidden');
      this.taskActionBtn.classList.remove('hidden');
      this.taskActionBtn.textContent = 'Lift Dining Cloth';
      this.renderTaskCanvas();
    } else if (mode === 'box_anim' || mode === 'empty_miniature') {
      this.taskCanvas.classList.remove('hidden');
      this.taskActionBtn.classList.remove('hidden');
      this.taskActionBtn.textContent = buttonLabel;
      this.taskProgress = 100;
      this.taskBarFill.style.width = '100%';
      this.renderTaskCanvas();
    } else if (mode === 'scrub_clean' || mode === 'spot_diff') {
      this.taskCanvas.classList.remove('hidden');
      this.taskCanvas.classList.add('scrub-cursor');
      this.taskActionBtn.classList.add('hidden');
      if (mode === 'scrub_clean') {
        for (let i = 0; i < 22; i++) {
          this.activeTask.spots.push({
            x: 42 + ((i * 53) % 236),
            y: 34 + ((i * 37) % 94),
            r: 10 + (i % 3) * 3,
            cleared: false,
          });
        }
      }
      this.renderTaskCanvas();
    } else {
      this.taskCanvas.classList.remove('hidden');
      this.taskActionBtn.classList.add('hidden');
      this.renderTaskCanvas();
    }

    this.taskModal.classList.remove('hidden');
  }

  renderTaskCanvas() {
    if (!this.activeTask) return;
    const ctx = this.taskCtx;
    const w = this.taskCanvas.width;
    const h = this.taskCanvas.height;
    ctx.clearRect(0, 0, w, h);

    const mode = this.activeTask.mode;

    if (mode === 'drag_fire') {
      const fx = this.activeTask.fire.x;
      const fy = this.activeTask.fire.y;
      const fpIdx = 4 + (Math.floor(performance.now() / 160) % 2);
      if (!drawUiSheetFrame(ctx, 'fireplaceSheet', fpIdx, fx - 54, fy - 62, 108, 120)) {
        ctx.fillStyle = '#3d2a30';
        ctx.fillRect(fx - 38, fy - 42, 76, 70);
        ctx.fillStyle = '#ff7b29';
        ctx.beginPath();
        ctx.arc(fx, fy + 6, 18, 0, Math.PI * 2);
        ctx.fill();
      }

      const sx = this.activeTask.stick.x;
      const sy = this.activeTask.stick.y;
      const stIdx =
        this.taskProgress > 75
          ? 3 + (Math.floor(performance.now() / 140) % 2)
          : this.taskProgress > 40
          ? 2
          : this.taskProgress > 12
          ? 1
          : 0;
      ctx.save();
      ctx.translate(sx, sy);
      ctx.rotate(-0.28);
      if (!drawUiSheetFrame(ctx, 'firestickSheet', stIdx, -24, -46, 48, 88)) {
        ctx.fillStyle = '#8b5732';
        ctx.fillRect(-28, -5, 56, 10);
      }
      ctx.restore();

      ctx.fillStyle = 'rgba(255,255,255,0.68)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Drag stick into the fireplace', 12, 20);
    } else if (mode === 'scrub_clean') {
      ctx.fillStyle = '#2d243b';
      ctx.fillRect(28, 22, w - 56, h - 44);
      const messIdx = this.taskProgress > 45 ? 1 : 0;
      drawUiSheetFrame(ctx, 'messSheet', messIdx, w * 0.5 - 64, h * 0.5 - 48, 128, 96);
      ctx.fillStyle = 'rgba(255,255,255,0.6)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Move mouse around to clean', 12, 18);

      for (const spot of this.activeTask.spots) {
        if (spot.cleared) continue;
        ctx.fillStyle = 'rgba(155, 145, 132, 0.85)';
        ctx.beginPath();
        ctx.arc(spot.x, spot.y, spot.r, 0, Math.PI * 2);
        ctx.fill();
      }

      const c = this.activeTask.cursor;
      const brIdx = 1 + (Math.floor(performance.now() / 140) % 2);
      if (!drawUiSheetFrame(ctx, 'broomSheet', brIdx, c.x - 18, c.y - 32, 36, 64)) {
        ctx.strokeStyle = '#f2b866';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(c.x, c.y, 18, 0, Math.PI * 2);
        ctx.stroke();
      }
    } else if (mode === 'twist_knob') {
      const k = this.activeTask.knob;
      ctx.fillStyle = '#2b2438';
      ctx.beginPath();
      ctx.arc(k.x, k.y, 44, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#6c5c85';
      ctx.lineWidth = 3;
      ctx.stroke();

      ctx.save();
      ctx.translate(k.x, k.y);
      ctx.rotate(k.angle);
      ctx.fillStyle = '#f2b866';
      ctx.fillRect(-3, -38, 6, 20);
      ctx.restore();

      const norm = (k.angle + 2.2) / 4.4;
      ctx.fillStyle = `rgba(255, 220, 120, ${0.15 + norm * 0.85})`;
      ctx.beginPath();
      ctx.arc(245, 72, 24, 0, Math.PI * 2);
      ctx.fill();

      ctx.font = 'bold 14px sans-serif';
      ctx.fillStyle =
        k.status === 'Correct Brightness!'
          ? '#6ee7b7'
          : k.status === 'Too High'
          ? '#fca5a5'
          : '#93c5fd';
      ctx.fillText(k.status, 198, 128);

      ctx.fillStyle = 'rgba(255,255,255,0.55)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Drag around the knob to twist', 12, 20);
    } else if (mode === 'box_anim') {
      const t = Math.min(1, this.activeTask.animTime / 1.2);
      ctx.fillStyle = '#8b6342';
      ctx.fillRect(115, 68, 90, 62);
      ctx.fillStyle = '#a87d56';
      ctx.save();
      ctx.translate(115, 68);
      ctx.rotate(-t * 1.1);
      ctx.fillRect(0, -8, 45, 8);
      ctx.restore();
      ctx.save();
      ctx.translate(205, 68);
      ctx.rotate(t * 1.1);
      ctx.fillRect(-45, -8, 45, 8);
      ctx.restore();

      const rise = t * 28;
      ctx.fillStyle = `rgba(242, 184, 102, ${0.3 + t * 0.7})`;
      ctx.beginPath();
      ctx.arc(160, 66 - rise, 14, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#fff5d6';
      ctx.fillRect(152, 59 - rise, 16, 12);

      ctx.fillStyle = 'rgba(255,255,255,0.65)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Mother’s Cardboard Box (Animation Placeholder)', 18, 20);
    } else if (mode === 'three_valves') {
      ctx.fillStyle = 'rgba(255,255,255,0.6)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Click each valve when its needle hits the green zone', 12, 18);

      for (const v of this.activeTask.valves) {
        ctx.strokeStyle = '#34d399';
        ctx.lineWidth = 6;
        ctx.beginPath();
        ctx.arc(v.x, v.y, 28, 1.22 * Math.PI, 1.78 * Math.PI);
        ctx.stroke();

        ctx.fillStyle = v.locked ? '#1e3a32' : '#2b2438';
        ctx.beginPath();
        ctx.arc(v.x, v.y, 23, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = v.locked ? '#34d399' : '#6c5c85';
        ctx.lineWidth = 2;
        ctx.stroke();

        ctx.save();
        ctx.translate(v.x, v.y);
        ctx.rotate(v.angle);
        ctx.fillStyle = v.locked ? '#6ee7b7' : '#f2b866';
        ctx.fillRect(-2, 0, 22, 4);
        ctx.restore();

        ctx.font = '11px sans-serif';
        ctx.fillStyle = v.locked ? '#6ee7b7' : '#fca5a5';
        ctx.fillText(v.feedback || 'Click to Stop', v.x - 30, v.y + 44);
      }
    } else if (mode === 'spot_diff') {
      const foundCount = this.activeTask.diffs.filter((d) => d.found).length;
      ctx.fillStyle = 'rgba(255,255,255,0.75)';
      ctx.font = 'bold 12px sans-serif';
      ctx.fillText(`Differences: ${foundCount}/5`, 12, 18);

      ctx.fillStyle = '#382e47';
      ctx.fillRect(18, 28, 130, 114);
      ctx.fillRect(172, 28, 130, 114);
      ctx.strokeStyle = '#9c86b8';
      ctx.lineWidth = 2;
      ctx.strokeRect(18, 28, 130, 114);
      ctx.strokeRect(172, 28, 130, 114);

      for (const ox of [18, 172]) {
        ctx.fillStyle = '#d9b596';
        ctx.beginPath();
        ctx.arc(ox + 45, 72, 11, 0, Math.PI * 2);
        ctx.arc(ox + 85, 76, 10, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#5a4366';
        ctx.fillRect(ox + 33, 84, 24, 38);
        ctx.fillRect(ox + 73, 87, 24, 35);
      }

      for (const d of this.activeTask.diffs) {
        ctx.fillStyle = '#f2b866';
        ctx.beginPath();
        ctx.arc(d.rx, d.y, 4, 0, Math.PI * 2);
        ctx.fill();

        if (d.found) {
          ctx.strokeStyle = '#6ee7b7';
          ctx.lineWidth = 2;
          ctx.beginPath();
          ctx.arc(d.lx, d.y, 10, 0, Math.PI * 2);
          ctx.stroke();
          ctx.beginPath();
          ctx.arc(d.rx, d.y, 10, 0, Math.PI * 2);
          ctx.stroke();
        }
      }

      const c = this.activeTask.cursor;
      ctx.strokeStyle = '#f87171';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(c.x, c.y, 9, 0, Math.PI * 2);
      ctx.stroke();
    } else if (mode === 'code_lock') {
      if (this.activeTask.codeStatus === 'Unlocked!') {
        drawUiImage(ctx, 'uiSuitcaseOpen', 14, 18, 138, 108);
        drawUiImage(ctx, 'uiMissingTassel', 180, 18, 114, 114);
        ctx.fillStyle = '#6ee7b7';
        ctx.font = 'bold 13px sans-serif';
        ctx.fillText('Suitcase Unlocked!', 16, 140);
        return;
      }

      ctx.fillStyle = '#231c30';
      ctx.fillRect(18, 12, 132, 34);
      ctx.strokeStyle = '#6c5c85';
      ctx.lineWidth = 2;
      ctx.strokeRect(18, 12, 132, 34);

      ctx.fillStyle = '#f2b866';
      ctx.font = 'bold 22px monospace';
      ctx.fillText(this.activeTask.codeInput.padEnd(4, '_'), 48, 36);

      drawUiImage(ctx, 'uiSuitcaseLock', 40, 50, 88, 76);

      ctx.font = 'bold 11px sans-serif';
      ctx.fillStyle = '#fca5a5';
      ctx.fillText(this.activeTask.codeStatus || 'Enter 4-digit code', 22, 142);

      for (const btn of this.activeTask.keypad) {
        ctx.fillStyle = btn.label === 'OK' ? '#34d399' : btn.label === 'CLR' ? '#7f1d1d' : '#2f2740';
        ctx.fillRect(btn.x, btn.y, btn.w, btn.h);
        ctx.strokeStyle = '#5c4e75';
        ctx.lineWidth = 1;
        ctx.strokeRect(btn.x, btn.y, btn.w, btn.h);
        ctx.fillStyle = btn.label === 'OK' ? '#0f291e' : '#f4efe6';
        ctx.font = 'bold 12px sans-serif';
        ctx.fillText(btn.label, btn.x + 11, btn.y + 17);
      }
    } else if (mode === 'barricade') {
      // Kitchen door on right, click objects to stack against door
      ctx.fillStyle = '#4a352a';
      ctx.fillRect(240, 26, 44, 114);
      ctx.fillStyle = 'rgba(255,255,255,0.65)';
      ctx.font = '11px sans-serif';
      ctx.fillText('Click kitchen objects to barricade the door!', 12, 18);

      for (let i = 0; i < this.activeTask.barricadeItems.length; i++) {
        const it = this.activeTask.barricadeItems[i];
        const dx = it.placed ? 210 : it.x;
        const dy = it.placed ? 48 + i * 32 : it.y;
        ctx.fillStyle = it.placed ? '#34d399' : '#8b6548';
        ctx.fillRect(dx - 26, dy - 14, 52, 26);
        ctx.fillStyle = '#18141c';
        ctx.font = 'bold 11px sans-serif';
        ctx.fillText(it.label, dx - 16, dy + 3);
      }
    } else if (mode === 'dining_cloth') {
      if (!this.activeTask.clothLifted) {
        if (!drawUiImage(ctx, 'uiDiningCloth', 70, 22, 180, 112)) {
          ctx.fillStyle = '#c4544e';
          ctx.fillRect(72, 34, 176, 92);
          ctx.fillStyle = '#f5ebd8';
          for (let sx = 86; sx < 236; sx += 28) {
            ctx.fillRect(sx, 36, 12, 88);
          }
        }
        ctx.fillStyle = 'rgba(255,255,255,0.68)';
        ctx.font = '11px sans-serif';
        ctx.fillText('Click the cloth to lift it', 12, 18);
      } else {
        if (!drawUiImage(ctx, 'uiDiningClothLifted', 18, 28, 134, 92)) {
          ctx.fillStyle = '#c4544e';
          ctx.fillRect(22, 36, 98, 80);
        }
        if (!drawUiImage(ctx, 'uiCodePaper', 166, 20, 136, 106)) {
          ctx.fillStyle = '#f5ebd8';
          ctx.fillRect(172, 26, 124, 94);
        }
        ctx.fillStyle = '#382124';
        ctx.font = 'bold 14px monospace';
        ctx.fillText('CODE:', 212, 64);
        ctx.font = 'bold 20px monospace';
        ctx.fillText(this.activeTask.targetCode, 206, 90);
      }
    } else if (mode === 'empty_miniature') {
      // Shattered glass miniature (empty — no counterpart inside)
      ctx.fillStyle = '#2d243b';
      ctx.fillRect(90, 42, 140, 92);
      ctx.strokeStyle = '#93c5fd';
      ctx.lineWidth = 2;
      ctx.strokeRect(90, 42, 140, 92);
      ctx.beginPath();
      ctx.moveTo(90, 42);
      ctx.lineTo(145, 95);
      ctx.lineTo(190, 62);
      ctx.stroke();
      ctx.fillStyle = 'rgba(255,255,255,0.65)';
      ctx.font = '11px sans-serif';
      ctx.fillText('The miniature is shattered and completely empty...', 34, 22);
    }
  }

  stepTask() {
    if (!this.activeTask) return;
    const mode = this.activeTask.mode;
    if (mode === 'dining_cloth') {
      if (!this.activeTask.clothLifted) {
        this.activeTask.clothLifted = true;
        this.taskProgress = 50;
        this.taskBarFill.style.width = '50%';
        this.taskDesc.textContent = `A folded note was hidden beneath the cloth! Code: ${this.activeTask.targetCode}`;
        this.taskActionBtn.textContent = 'Collect Code Paper';
        this.renderTaskCanvas();
        return;
      }
      this.taskProgress = 100;
      this.taskBarFill.style.width = '100%';
      this.completeTask();
    } else if (mode === 'confirm' || mode === 'box_anim' || mode === 'empty_miniature') {
      this.taskProgress = 100;
      this.taskBarFill.style.width = '100%';
      this.completeTask();
    }
  }

  completeTask() {
    if (!this.activeTask) return;
    const done = this.activeTask.onComplete;
    this.activeTask = null;
    this.taskModal.classList.add('hidden');
    if (done) done();
  }

  closeTask() {
    if (!this.activeTask) return;
    const cancel = this.activeTask.onCancel;
    this.activeTask = null;
    this.taskModal.classList.add('hidden');
    if (cancel) cancel();
  }

  isTaskOpen() {
    return this.activeTask !== null;
  }

  setChallenge(text) {
    this.challengeEl.textContent = text;
  }

  setRoom(roomName) {
    this.roomPillEl.textContent = roomName;
  }

  setInteractPrompt(text) {
    if (!text || this.isTaskOpen()) {
      this.interactPrompt.classList.add('hidden');
    } else {
      this.interactPrompt.textContent = text;
      this.interactPrompt.classList.remove('hidden');
    }
  }

  say(speaker, text) {
    this.queue.push({ speaker, text });
    if (!this.activeLine) {
      this.nextLine();
    }
  }

  sayBatch(lines) {
    for (const line of lines) {
      this.queue.push(line);
    }
    if (!this.activeLine) {
      this.nextLine();
    }
  }

  nextLine() {
    if (this.queue.length === 0) {
      this.activeLine = null;
      this.dialogueHint.textContent = 'Explore with A/D & W/S';
      return;
    }
    this.activeLine = this.queue.shift();
    this.speakerEl.textContent = this.activeLine.speaker;
    this.dialogueEl.textContent = '';
    this.charIndex = 0;
    this.typeTimer = 0;
    this.dialogueHint.textContent = '[Space / Click] Continue';
  }

  advance() {
    if (!this.activeLine) return;
    if (this.charIndex < this.activeLine.text.length) {
      this.charIndex = this.activeLine.text.length;
      this.dialogueEl.textContent = this.activeLine.text;
      return;
    }
    this.nextLine();
  }

  update(dt) {
    if (this.captionTimer > 0) {
      this.captionTimer -= dt;
      if (this.captionTimer <= 0) {
        this.captionBar.classList.add('hidden');
      }
    }

    if (this.activeTask) {
      const mode = this.activeTask.mode;

      if (this.activeTask.finishedDelay !== null) {
        this.activeTask.finishedDelay -= dt;
        if (this.activeTask.finishedDelay <= 0) {
          this.completeTask();
          return;
        }
      } else if (mode === 'drag_fire') {
        const s = this.activeTask.stick;
        const f = this.activeTask.fire;
        if (Math.hypot(s.x - f.x, s.y - f.y) < 42) {
          this.taskProgress = Math.min(100, this.taskProgress + dt * 115);
          this.taskBarFill.style.width = `${this.taskProgress}%`;
          this.renderTaskCanvas();
          if (this.taskProgress >= 100) this.completeTask();
        }
      } else if (mode === 'twist_knob') {
        const k = this.activeTask.knob;
        if (k.status === 'Correct Brightness!') {
          this.taskProgress = Math.min(100, this.taskProgress + dt * 140);
        } else {
          this.taskProgress = Math.max(0, this.taskProgress - dt * 90);
        }
        this.taskBarFill.style.width = `${this.taskProgress}%`;
        if (this.taskProgress >= 100) this.completeTask();
      } else if (mode === 'box_anim') {
        this.activeTask.animTime += dt;
        this.renderTaskCanvas();
      } else if (mode === 'three_valves') {
        for (const v of this.activeTask.valves) {
          if (!v.locked) {
            v.angle += v.speed * dt;
          }
        }
        this.renderTaskCanvas();
      }
    }

    if (!this.activeLine) return;
    if (this.charIndex < this.activeLine.text.length) {
      this.typeTimer += dt;
      while (this.typeTimer >= 0.018 && this.charIndex < this.activeLine.text.length) {
        this.typeTimer -= 0.018;
        this.charIndex += 1;
      }
      this.dialogueEl.textContent = this.activeLine.text.slice(0, this.charIndex);
    }
  }
}
