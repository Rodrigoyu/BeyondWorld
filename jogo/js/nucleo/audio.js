// Sons feitos na hora com WebAudio: não há arquivos de áudio para carregar.
let audio = null;
const lastPlayed = {};

// Os navegadores só liberam som depois do primeiro clique ou tecla
function unlockAudio() {
  const AudioCtx = window.AudioContext || window.webkitAudioContext;
  if (!audio && AudioCtx) audio = new AudioCtx();
  if (audio?.state === 'suspended') audio.resume().catch(() => {});
}

function tone(from, to, duration, type = 'square', volume = 0.06, delay = 0) {
  const start = audio.currentTime + delay;
  const osc = audio.createOscillator();
  const gain = audio.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(from, start);
  osc.frequency.exponentialRampToValueAtTime(Math.max(20, to), start + duration);
  gain.gain.setValueAtTime(volume, start);
  gain.gain.exponentialRampToValueAtTime(0.0001, start + duration);
  osc.connect(gain).connect(audio.destination);
  osc.start(start);
  osc.stop(start + duration);
}

function noise(duration, frequency, volume = 0.12) {
  const buffer = audio.createBuffer(1, audio.sampleRate * duration, audio.sampleRate);
  const data = buffer.getChannelData(0);
  for (let i = 0; i < data.length; i++) data[i] = (rand() * 2 - 1) * (1 - i / data.length);
  const source = audio.createBufferSource();
  const filter = audio.createBiquadFilter();
  const gain = audio.createGain();
  source.buffer = buffer;
  filter.type = 'lowpass';
  filter.frequency.value = frequency;
  gain.gain.value = volume;
  source.connect(filter).connect(gain).connect(audio.destination);
  source.start();
}

const melody = (notes, step, type, volume) =>
  notes.forEach((f, i) => tone(f, f, step * 1.8, type, volume, i * step));

const SOUNDS = {
  golpe: () => noise(0.09, 1800, 0.08),
  acerto: () => { noise(0.08, 900, 0.16); tone(190, 70, 0.08, 'square', 0.04); },
  magia: () => tone(330, 880, 0.18, 'triangle', 0.1),
  explosao: () => { noise(0.4, 500, 0.3); tone(120, 35, 0.35, 'sine', 0.18); },
  raio: () => { noise(0.25, 4000, 0.14); tone(900, 80, 0.2, 'sawtooth', 0.05); },
  dash: () => noise(0.14, 2600, 0.07),
  ferido: () => { tone(220, 70, 0.2, 'sawtooth', 0.09); noise(0.1, 600, 0.15); },
  morte: () => tone(260, 50, 0.22, 'square', 0.04),
  moeda: () => melody([988, 1319], 0.06, 'square', 0.035),
  clique: () => tone(520, 640, 0.05, 'triangle', 0.06),
  cura: () => melody([523, 659, 784], 0.07, 'sine', 0.08),
  nivel: () => melody([523, 659, 784, 1047], 0.09, 'triangle', 0.1),
  chefe: () => { tone(80, 45, 1, 'sawtooth', 0.13); noise(0.9, 260, 0.35); },
  derrota: () => melody([392, 330, 262, 196], 0.18, 'triangle', 0.1),
};

function playSound(name) {
  if (!audio || !save.sound || audio.state !== 'running') return;
  // muitos acertos no mesmo instante viram um som só
  if (audio.currentTime - (lastPlayed[name] ?? -1) < 0.05) return;
  lastPlayed[name] = audio.currentTime;
  SOUNDS[name]();
}
