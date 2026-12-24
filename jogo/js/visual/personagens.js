// Desenho do mago, das invocações e dos monstros.
const FIGHTER_FRAME = 176;
const MONSTER_FRAME = 192;

// Morador passeando: linhas baixo, esquerda, cima, direita
function drawWalker(w) {
  const img = sprite('npcs/villager_walk');
  if (!isReady(img)) return;
  const row = Math.abs(w.dx) > Math.abs(w.dy) ? (w.dx < 0 ? 1 : 3) : w.dy < 0 ? 2 : 0;
  const col = w.pause > 0 ? 0 : (((gameTime + w.seed) * 7) | 0) % 4;
  drawShadow(w.x, w.y - 2, 16);
  ctx.drawImage(img, col * 192, row * 192, 192, 192, w.x - 46, w.y - 84, 92, 92);
}

// ---------- Mago ----------
// Escolhe a linha e a coluna da folha de sprites conforme a ação
function fighterPose() {
  const facingLeft = Math.cos(player.angle) < 0;
  const isBrawler = player.cls === 0;

  if (player.actTime > 0) {
    const t = player.actTime;
    if (player.pose === 2 && (elementIndex === 0 || !isBrawler)) {
      return { row: 5, col: t > 0.2 ? 1 : t > 0.1 ? 2 : 3, flip: facingLeft };
    }
    if (player.pose === 2) return { row: 4, col: t > 0.18 ? 2 : 0, flip: facingLeft };
    if (isBrawler) return { row: 4, col: player.combo === 2 ? 2 : player.combo, flip: facingLeft };
    return { row: 4, col: t > 0.12 ? 1 : t > 0.06 ? 2 : 0, flip: facingLeft };
  }
  if (player.dashTime > 0) {
    // de costas ao subir, de lado nas outras direções
    const up = player.dy < 0 && Math.abs(player.dy) >= Math.abs(player.dx);
    return {
      row: 8,
      col: (up ? 2 : 0) + (player.dashTime < 0.08 ? 1 : 0),
      flip: player.dx < 0 || (!player.dx && facingLeft),
    };
  }
  if (player.hurtTime > 0) return { row: 6, col: 0, flip: facingLeft };
  if (player.moving) {
    const col = ((gameTime * 8) | 0) % 4;
    if (Math.abs(player.dx) > Math.abs(player.dy)) return { row: 3, col, flip: player.dx < 0 };
    return { row: player.dy > 0 ? 1 : 2, col, flip: false };
  }
  const s = Math.sin(player.angle);
  const col = s > 0.75 ? 0 : s < -0.75 ? 1 : 2;
  return { row: 0, col, flip: col === 2 && facingLeft };
}

function drawFighterAt(x, y, pose, alpha) {
  const img = sprite(player.sprite);
  if (!isReady(img)) return;
  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.translate(x, y);
  if (pose.flip) ctx.scale(-1, 1);
  ctx.drawImage(img, pose.col * FIGHTER_FRAME, pose.row * FIGHTER_FRAME, FIGHTER_FRAME, FIGHTER_FRAME, -44, -64, 88, 88);
  ctx.restore();
}

function drawPlayer() {
  drawShadow(player.x, player.y + 22, 17);
  const blink = player.invuln > 0 && !player.shield && player.dashTime <= 0;
  drawFighterAt(player.x, player.y, fighterPose(), blink && (gameTime * 20) % 2 < 1 ? 0.45 : 1);
}

function drawGhosts() {
  for (const g of ghosts) drawFighterAt(g.x, g.y, g.pose, 0.35 * (1 - g.t / 0.25));
}

// ---------- Invocações: linha 7 da folha do Invocador ----------
function drawAlly(ally) {
  const img = sprite('personagens/invocador');
  if (!isReady(img)) return;
  const size = ally.isDemon ? 112 : 88;
  const bob = Math.sin(gameTime * 6 + ally.seed) * 2;
  ctx.globalAlpha = Math.min(1, ally.life);
  ctx.drawImage(img, ally.isDemon ? FIGHTER_FRAME : 0, 7 * FIGHTER_FRAME, FIGHTER_FRAME, FIGHTER_FRAME,
    ally.x - size / 2, ally.y + 18 - size + bob, size, size);
  ctx.globalAlpha = 1;
  // tempo que falta para a invocação sumir
  drawBar(ally.x - 20, ally.y - (ally.isDemon ? 66 : 50), 40, ally.life / ally.maxLife, '#c59bff', 4);
}

// ---------- Monstros ----------
// Cada animação ocupa 4 linhas: baixo, cima, esquerda, direita
const ANIM = { idle: 0, walk: 1, attack: 2, hurt: 3, death: 4 };

function facingRow(name, angle) {
  const c = Math.cos(angle);
  const s = Math.sin(angle);
  const dir = Math.abs(c) > Math.abs(s) ? (c < 0 ? 2 : 3) : s < 0 ? 1 : 0;
  // os morcegos vieram em outra ordem: baixo, direita, cima, esquerda
  return name.endsWith('bat') ? [0, 2, 3, 1][dir] : dir;
}

function monsterFrame(e) {
  const loop = speed => (((gameTime + e.seed) * speed) | 0) % 4;
  if (e.windup > 0) return ['attack', e.windup / windupTime(e) > 0.4 ? 0 : 1];
  if (e.rest > 0.45) return ['attack', e.rest > 0.62 ? 2 : 3];
  if (e.spiral > 0 || isCasting(e)) return ['attack', 1];
  if (e.charge > 0) return ['walk', loop(16)];
  if (e.flash > 0 && e.type < 2) return ['hurt', 1];
  return e.moving ? ['walk', loop(8)] : ['idle', loop(5)];
}

function drawMonsterFrame(name, anim, col, row, x, y, r, size) {
  const img = loadMonsterSprite(name);
  if (!isReady(img)) return;
  // os pés ficam a 93% da altura do quadro
  ctx.drawImage(img, col * MONSTER_FRAME, (ANIM[anim] * 4 + row) * MONSTER_FRAME, MONSTER_FRAME, MONSTER_FRAME,
    x - size / 2, y + r * 0.9 - size * 0.93, size, size);
}

function drawEnemy(e) {
  const flying = e.sprite.endsWith('bat');
  const y = flying ? e.y - 8 + Math.sin(gameTime * 5 + e.seed) * 4 : e.y;
  drawShadow(e.x, e.y + e.r * 0.8, e.r * 1.2);
  const [anim, col] = monsterFrame(e);
  const row = facingRow(e.sprite, e.angle);
  drawMonsterFrame(e.sprite, anim, col, row, e.x, y, e.r, e.size);
  if (e.flash > 0) {
    ctx.globalCompositeOperation = 'lighter';
    ctx.globalAlpha = 0.7;
    drawMonsterFrame(e.sprite, anim, col, row, e.x, y, e.r, e.size);
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = 'source-over';
  }
  drawStatus(e);

  if (e.type < 2 && e.hp < e.maxHp) drawBar(e.x - 18, e.y - e.size * 0.62, 36, e.hp / e.maxHp, '#ff5d6c', 4);
}

function drawStatus(e) {
  if (e.ice > 0) {
    ctx.globalAlpha = 0.5;
    drawDisc(e.x, e.y - e.r * 0.4, e.r * 1.5, elementIndex === 2 ? '#d9b36c' : '#a8e6ff');
    ctx.globalAlpha = 1;
  }
  const mark = e.root > 0 ? '#c9a05a' : e.slow > 0 ? ELEMENTS[1].color : null;
  if (!mark) return;
  ctx.strokeStyle = mark;
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.ellipse(e.x, e.y + e.r * 0.8, e.r * 1.3, e.r * 0.5, 0, 0, Math.PI * 2);
  ctx.stroke();
}

function drawCorpses() {
  for (const c of corpses) {
    ctx.globalAlpha = clamp((2.5 - c.t) * 2, 0, 1);
    // a folha de morte do cavaleiro só tem a primeira linha completa
    const row = c.sprite === 'hero' ? 0 : facingRow(c.sprite, c.angle);
    drawMonsterFrame(c.sprite, 'death', Math.min(3, (c.t * 9) | 0), row, c.x, c.y, c.r, c.size);
  }
  ctx.globalAlpha = 1;
}
