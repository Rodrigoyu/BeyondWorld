// Efeitos passageiros: animações, partículas, anéis, números, corpos e rastros.
const STRIPS = {
  fire: { frames: 5, first: 2, w: 192, h: 192 }, // os 2 primeiros quadros são o projétil
  hit: { frames: 5, first: 0, w: 160, h: 160 },
  slash: { frames: 4, first: 0, w: 256, h: 256 },
  lightning: { frames: 4, first: 0, w: 224, h: 700, standing: true },
  levelup: { frames: 4, first: 0, w: 160, h: 380, standing: true },
};
const MAX_PARTICLES = 350;

let effects = [];
let particles = [];
let rings = [];
let numbers = [];
let corpses = [];
let ghosts = [];

function clearEffects() {
  effects = [];
  particles = [];
  rings = [];
  numbers = [];
  corpses = [];
  ghosts = [];
}

const addEffect = (strip, x, y, width, duration, angle = 0) =>
  effects.push({ strip, x, y, width, duration, angle, t: 0 });

const addRing = (x, y, radius, color) => rings.push({ x, y, radius, color, t: 0 });

const addNumber = (x, y, text, color, size) =>
  numbers.push({ x: x + rand() * 14 - 7, y, text, color, size, t: 0 });

function addParticle(x, y, vx, vy, life, color, size) {
  if (particles.length < MAX_PARTICLES) particles.push({ x, y, vx, vy, life, max: life, color, size });
}

function burst(x, y, color, count, speed) {
  for (let i = 0; i < count; i++) {
    const a = rand() * Math.PI * 2;
    const v = speed * (0.4 + rand() * 0.6);
    addParticle(x, y, Math.cos(a) * v, Math.sin(a) * v, 0.3 + rand() * 0.35, color, 3 + rand() * 3);
  }
}

const addCorpse = e => corpses.push({ sprite: e.sprite, size: e.size, x: e.x, y: e.y, r: e.r, angle: e.angle, t: 0 });

const addGhost = () => ghosts.push({ x: player.x, y: player.y, pose: fighterPose(), t: 0 });

function updateEffects(dt) {
  const age = (list, limit) => list.filter(o => (o.t += dt) < limit(o));
  effects = age(effects, o => o.duration);
  rings = age(rings, () => 0.35);
  numbers = age(numbers, () => 0.8);
  corpses = age(corpses, () => 2.5);
  ghosts = age(ghosts, () => 0.25);
  particles = particles.filter(p => (p.life -= dt) > 0);
  for (const p of particles) {
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    p.vx *= 0.94;
    p.vy *= 0.94;
  }
}

function drawEffects() {
  for (const p of particles) {
    ctx.globalAlpha = clamp((p.life / p.max) * 1.5, 0, 1);
    ctx.fillStyle = p.color;
    ctx.fillRect(p.x - p.size / 2, p.y - p.size / 2, p.size, p.size);
  }
  ctx.globalAlpha = 1;

  for (const ring of rings) {
    const k = ring.t / 0.35;
    ctx.globalAlpha = 1 - k;
    ctx.strokeStyle = ring.color;
    ctx.lineWidth = 10 * (1 - k) + 1;
    ctx.beginPath();
    ctx.arc(ring.x, ring.y, ring.radius * (0.3 + k * 0.7), 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.globalAlpha = 1;

  for (const fx of effects) {
    const strip = STRIPS[fx.strip];
    const img = sprite(`efeitos/${fx.strip}`);
    if (!isReady(img)) continue;
    const frame = strip.first + Math.min(strip.frames - strip.first - 1, ((fx.t / fx.duration) * (strip.frames - strip.first)) | 0);
    const h = (fx.width * strip.h) / strip.w;
    ctx.save();
    ctx.translate(fx.x, fx.y);
    ctx.rotate(fx.angle);
    ctx.drawImage(img, frame * strip.w, 0, strip.w, strip.h, -fx.width / 2, strip.standing ? -h : -h / 2, fx.width, h);
    ctx.restore();
  }
}

function drawNumbers() {
  for (const n of numbers) {
    ctx.globalAlpha = clamp((0.8 - n.t) * 4, 0, 1);
    drawText(n.text, n.x, n.y - n.t * 50, n.size, 'center', n.color);
  }
  ctx.globalAlpha = 1;
}

function drawShots() {
  const fireImg = sprite('efeitos/fire');
  for (const shot of shots) {
    if (shot.kind === 'magico' && elementIndex === 0 && isReady(fireImg)) {
      ctx.save();
      ctx.translate(shot.x, shot.y);
      ctx.rotate(shot.angle);
      ctx.drawImage(fireImg, 0, 0, 192, 192, -30, -26, 52, 52);
      ctx.restore();
      continue;
    }
    const tx = shot.vx * 0.045;
    const ty = shot.vy * 0.045;
    ctx.strokeStyle = shot.color + '55';
    ctx.lineWidth = 9;
    ctx.lineCap = 'round';
    ctx.beginPath();
    ctx.moveTo(shot.x - tx, shot.y - ty);
    ctx.lineTo(shot.x, shot.y);
    ctx.stroke();
    drawDisc(shot.x, shot.y, 10, shot.color + '55');
    drawDisc(shot.x, shot.y, 6, shot.color);
    drawDisc(shot.x, shot.y, 3, '#fff');
  }
}

// ---------- Avisos no chão ----------
function drawWarnings() {
  for (const e of enemies) {
    const strike = e.windup > 0;
    if (!strike && !isCasting(e)) continue;
    const radius = strike ? meleeReach(e) : e.r + 16;
    const progress = 1 - (strike ? e.windup / windupTime(e) : e.timer / castTime(e));
    drawDisc(e.x, e.y, radius, strike ? '#ff3b3b33' : '#ffb54733');
    drawDisc(e.x, e.y, radius * clamp(progress, 0, 1), strike ? '#ff3b3b66' : '#ffb54766');
  }
  for (const zone of zones) {
    const color = zone.fromPlayer ? '#ffb547' : '#ff3b3b';
    drawDisc(zone.x, zone.y, zone.r, color + '2e');
    drawDisc(zone.x, zone.y, zone.r * clamp(1 - zone.time / zone.delay, 0, 1), color + '55');
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(zone.x, zone.y, zone.r, 0, Math.PI * 2);
    ctx.stroke();
  }
}

// Marcas em volta do jogador: magia do Lutador, giro, concentração, aura e escudo
function drawPlayerAuras() {
  const ring = (radius, color, width, from = 0, to = Math.PI * 2) => {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.beginPath();
    ctx.arc(player.x, player.y, radius, from, to);
    ctx.stroke();
  };
  if (player.swing > 0 && player.isSpin) ring(125 * (1.15 - player.swing), '#ffd9b0', 9);
  if (player.wave > 0) {
    const r = 190 - player.wave * 400;
    const color = ELEMENTS[elementIndex].color;
    ring(r, color + '66', 30, player.angle - 1, player.angle + 1);
    ring(r, color, 14, player.angle - 0.95, player.angle + 0.95);
  }
  if (player.calm && player.mana < player.maxMana && !inVillage()) {
    const r = 24 + Math.sin(gameTime * 8) * 4;
    ctx.strokeStyle = '#6fa8ff';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.ellipse(player.x, player.y + 22, r, r * 0.4, 0, 0, Math.PI * 2);
    ctx.stroke();
  }
  const aura = bonus('aura', 0);
  if (aura && !inVillage()) {
    ring(aura, '#ff7a3d55', 5);
    const a = gameTime * 3 + rand();
    addParticle(player.x + Math.cos(a) * aura, player.y + Math.sin(a) * aura, 0, -30, 0.5, '#ff9a3d', 5);
  }
  if (player.shield > 0) {
    drawDisc(player.x, player.y - 14, 42, '#6fb7ff33');
    ctx.strokeStyle = '#a5d4ff';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.arc(player.x, player.y - 14, 42, 0, Math.PI * 2);
    ctx.stroke();
  }
}
