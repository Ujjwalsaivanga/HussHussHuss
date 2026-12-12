export class GameUI {
  constructor(onProtoAction) {
    this.challengeEl = document.getElementById('challenge-text');
    this.roomPillEl = document.getElementById('room-pill');
    this.speakerEl = document.getElementById('dialogue-speaker');
    this.dialogueEl = document.getElementById('dialogue-text');
    this.dialogueBox = document.getElementById('dialogue-box');
    this.dialogueHint = document.getElementById('dialogue-hint');
    this.interactPrompt = document.getElementById('interact-prompt');
    this.protoToggle = document.getElementById('proto-toggle');
    this.protoPanel = document.getElementById('proto-panel');

    this.queue = [];
    this.activeLine = null;
    this.charIndex = 0;
    this.typeTimer = 0;

    this.dialogueBox.addEventListener('click', () => this.advance());
    this.protoToggle.addEventListener('click', () => {
      this.protoPanel.classList.toggle('hidden');
    });
    this.protoPanel.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-action]');
      if (!btn) return;
      onProtoAction(btn.dataset.action);
      this.protoPanel.classList.add('hidden');
    });
  }

  setChallenge(text) {
    this.challengeEl.textContent = text;
  }

  setRoom(roomName) {
    this.roomPillEl.textContent = roomName;
  }

  setInteractPrompt(text) {
    if (!text) {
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
