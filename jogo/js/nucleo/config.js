// Constantes gerais e pequenas funções usadas no jogo inteiro.
const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const overlay = document.getElementById('overlay');

const TILE_SIZE = 64;
const TOTAL_FLOORS = 5;
const LABS_PER_FLOOR = 5;
const MAX_SLOTS = 2;
const MAX_SUMMONS = 3;
const MAX_POTIONS = 3;
const MAX_COLLISION_RADIUS = 26;

const MAX_STAMINA = 100;
const DASH_COST = 35;
const STAMINA_REGEN = 22;

// Distâncias em que os monstros acordam e voltam a dormir
const WAKE_RANGE = 800;
const SLEEP_RANGE = 1000;

const rand = Math.random;
const dist = Math.hypot;
const clamp = (v, min, max) => Math.max(min, Math.min(max, v));
const pick = list => list[(rand() * list.length) | 0];
const angleTo = (from, to) => Math.atan2(to.y - from.y, to.x - from.x);
const distTo = (a, b) => dist(a.x - b.x, a.y - b.y);

function shuffle(list) {
  const out = [...list];
  for (let i = out.length - 1; i > 0; i--) {
    const j = (rand() * (i + 1)) | 0;
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

// Número fixo entre 0 e 1 para cada bloco: a decoração não muda a cada quadro
function tileHash(x, y, seed = 0) {
  const n = Math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453;
  return n - Math.floor(n);
}
