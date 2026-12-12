import { ASSET_MANIFEST } from './config.js';

class AudioManager {
  constructor() {
    this.ctx = null;
    this.customBuffers = new Map();
    this.checkedAssets = new Set();
    this.currentMusicKey = null;
    this.musicNode = null;
    this.musicEl = null;
    this.muted = false;
  }

  ensureContext() {
    if (!this.ctx) {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (AudioCtx) {
        this.ctx = new AudioCtx();
      }
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
  }

  async tryLoadCustom(key) {
    if (this.checkedAssets.has(key)) {
      return this.customBuffers.get(key) || null;
    }
    this.checkedAssets.add(key);
    const url = ASSET_MANIFEST.audio[key];
    if (!url) return null;

    try {
      const res = await fetch(url, { method: 'HEAD' });
      if (!res.ok) return null;
      this.customBuffers.set(key, url);
      return url;
    } catch {
      return null;
    }
  }

  async playMusic(trackKey) {
    if (this.currentMusicKey === trackKey) return;
    this.currentMusicKey = trackKey;

    if (this.musicEl) {
      this.musicEl.pause();
      this.musicEl = null;
    }
    if (this.musicNode) {
      try {
        this.musicNode.stop();
      } catch {}
      this.musicNode = null;
    }

    if (!trackKey || trackKey === 'none') return;

    const customUrl = await this.tryLoadCustom(trackKey);
    if (customUrl) {
      const audio = new Audio(customUrl);
      audio.loop = true;
      audio.volume = 0.35;
      audio.play().catch(() => {});
      this.musicEl = audio;
      return;
    }

    // Procedural Web Audio ambient fallback
    this.ensureContext();
    if (!this.ctx || this.muted) return;

    const osc = this.ctx.createOscillator();
    const gain = this.ctx.createGain();
    osc.type = trackKey === 'calm' ? 'sine' : 'triangle';
    osc.frequency.value = trackKey === 'calm' ? 146.83 : trackKey === 'unsettling' ? 92.5 : 110;
    gain.gain.value = 0.025;
    osc.connect(gain);
    gain.connect(this.ctx.destination);
    osc.start();
    this.musicNode = osc;
  }

  async playSfx(key) {
    if (this.muted) return;
    const customUrl = await this.tryLoadCustom(key);
    if (customUrl) {
      const audio = new Audio(customUrl);
      audio.volume = 0.5;
      audio.play().catch(() => {});
      return;
    }

    this.ensureContext();
    if (!this.ctx) return;
    const now = this.ctx.currentTime;

    const osc = this.ctx.createOscillator();
    const gain = this.ctx.createGain();
    osc.connect(gain);
    gain.connect(this.ctx.destination);

    if (key === 'interact') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(520, now);
      osc.frequency.exponentialRampToValueAtTime(760, now + 0.09);
      gain.gain.setValueAtTime(0.08, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.11);
      osc.start(now);
      osc.stop(now + 0.12);
    } else if (key === 'success') {
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(440, now);
      osc.frequency.setValueAtTime(659.25, now + 0.08);
      gain.gain.setValueAtTime(0.09, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.28);
      osc.start(now);
      osc.stop(now + 0.3);
    } else if (key === 'rumble') {
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(62, now);
      osc.frequency.linearRampToValueAtTime(42, now + 0.8);
      gain.gain.setValueAtTime(0.11, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.85);
      osc.start(now);
      osc.stop(now + 0.9);
    } else if (key === 'clang') {
      osc.type = 'square';
      osc.frequency.setValueAtTime(190, now);
      osc.frequency.exponentialRampToValueAtTime(75, now + 0.25);
      gain.gain.setValueAtTime(0.1, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.28);
      osc.start(now);
      osc.stop(now + 0.3);
    } else if (key === 'flicker') {
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(120, now);
      gain.gain.setValueAtTime(0.03, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.09);
      osc.start(now);
      osc.stop(now + 0.1);
    } else if (key === 'footstep') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(110, now);
      gain.gain.setValueAtTime(0.025, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.05);
      osc.start(now);
      osc.stop(now + 0.06);
    }
  }
}

export const audio = new AudioManager();
