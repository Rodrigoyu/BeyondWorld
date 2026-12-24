// Desenho do chão, paredes, vila, portais, baús e armadilhas.
const HUB_THEME = {
  floors: ['floor_mossy', 'floor_mossy', 'floor_cracked'], rareFloor: 'floor_plain',
  wall: 'wall_moss', accents: ['wall_torch'], top: '#1c2a26', decor: ['mushroom', 'pot', 'bones'], blocks: ['pillar'],
};
const DECOR_HEIGHT = {
  cobweb: 38, bones: 24, skulls: 30, mushroom: 26, pot: 32, sack: 32,
  candles: 24, jar_red: 38, jar_red_broken: 24, jar_green: 38, jar_green_broken: 24,
};
// Objetos sólidos que não têm a altura padrão de 60 pixels
const BLOCK_HEIGHT = {
  statue: 84, coffin: 84, sarcophagus: 90, sarcophagus_broken: 78, tomb: 54, tomb_broken: 48,
  column: 140, pedestal: 104, torch_post: 92, old_crate: 58,
};
// As peças das catacumbas ficam em outra pasta de assets
const CATACOMB_OBJECTS = new Set([
  'candles', 'jar_red', 'jar_red_broken', 'jar_green', 'jar_green_broken', 'sarcophagus', 'sarcophagus_broken',
  'tomb', 'tomb_broken', 'column', 'pedestal', 'torch_post', 'old_crate',
]);
const objectPath = name => `${CATACOMB_OBJECTS.has(name) ? 'catacumba' : 'objetos'}/${name}`;

// Percorre só os blocos que aparecem na tela
function forVisibleTiles(fn) {
  const halfW = viewW / zoom / 2 + TILE_SIZE;
  const halfH = viewH / zoom / 2 + TILE_SIZE;
  const x0 = Math.max(0, toTile(player.x - halfW));
  const x1 = Math.min(mapW - 1, toTile(player.x + halfW));
  const y0 = Math.max(0, toTile(player.y - halfH));
  const y1 = Math.min(mapH - 1, toTile(player.y + halfH));
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) fn(x, y);
}

function drawTile(name, x, y) {
  const img = sprite(`cenario/${name}`);
  // meio pixel a mais esconde as emendas entre blocos
  if (isReady(img)) ctx.drawImage(img, x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, TILE_SIZE + 0.5);
}

const isBorder = (x, y) => !x || !y || x === mapW - 1 || y === mapH - 1;

// Parede sozinha pode virar um objeto (caixa, estátua, pilar...)
function blockObject(t, x, y) {
  if (isBorder(x, y) || CARDINAL_DIRS.some(([dx, dy]) => map[y + dy][x + dx])) return null;
  return tileHash(x, y, 3) < 0.65 ? t.blocks[(tileHash(x, y, 4) * t.blocks.length) | 0] : null;
}

function drawFloorAndWalls() {
  const t = theme || HUB_THEME;
  forVisibleTiles((x, y) => {
    const h = tileHash(x, y);
    const solid = map[y][x];
    if (!solid || blockObject(t, x, y)) {
      drawTile(h < 0.1 ? t.rareFloor : t.floors[(h * 97 | 0) % t.floors.length], x, y);
      ctx.fillStyle = `rgba(10,6,24,${0.12 + tileHash(x, y, 1) * 0.14})`;
      ctx.fillRect(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, TILE_SIZE + 0.5);
      if (!solid && t.puddles && tileHash(x, y, 8) < 0.13) drawPuddle(x, y);
      if (!solid && map[y - 1]?.[x]) { // sombra da parede de cima
        ctx.fillStyle = '#0005';
        ctx.fillRect(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, 14);
      }
      return;
    }
    if (map[y + 1]?.[x] === 0) {
      drawTile(tileHash(x, y, 2) < 0.16 ? t.accents[(h * t.accents.length) | 0] : t.wall, x, y);
    } else { // topo da parede, visto de cima
      drawTile(t.wall, x, y);
      ctx.globalAlpha = isBorder(x, y) ? 0.75 : 0.5;
      ctx.fillStyle = t.top;
      ctx.fillRect(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, TILE_SIZE + 0.5);
      ctx.globalAlpha = 1;
    }
    ctx.fillStyle = '#ffffff1f';
    if (map[y - 1]?.[x] === 0) ctx.fillRect(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE, 4);
    if (map[y]?.[x - 1] === 0) ctx.fillRect(x * TILE_SIZE, y * TILE_SIZE, 3, TILE_SIZE);
    if (map[y]?.[x + 1] === 0) ctx.fillRect((x + 1) * TILE_SIZE - 3, y * TILE_SIZE, 3, TILE_SIZE);
  });
}

function drawPuddle(x, y) {
  const cx = (x + 0.5) * TILE_SIZE;
  const cy = (y + 0.55) * TILE_SIZE;
  ctx.fillStyle = '#2f8f96aa';
  ctx.beginPath();
  ctx.ellipse(cx, cy, 27, 15 + tileHash(x, y, 9) * 6, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#a8f0ea66';
  ctx.fillRect(cx - 14 + Math.sin(gameTime * 1.5 + x) * 4, cy - 5, 13, 2);
  ctx.fillRect(cx + 2 - Math.sin(gameTime * 1.5 + y) * 4, cy + 4, 9, 2);
}

// Objetos com altura entram na lista ordenada junto com os personagens
function collectScenery(drawables) {
  if (inVillage()) return collectVillageScenery(drawables);
  for (const chest of chests) {
    drawables.push({ y: chest.y + 20, draw: () => drawChest(chest) });
  }
  if (nature) return collectNature(drawables);
  const t = theme || HUB_THEME;
  forVisibleTiles((x, y) => {
    const cx = (x + 0.5) * TILE_SIZE;
    const bottom = (y + 1) * TILE_SIZE - 6;
    const block = map[y][x] && blockObject(t, x, y);
    if (block) {
      drawables.push({ y: bottom, draw: () => {
        drawShadow(cx, bottom - 3, 26);
        drawStanding(objectPath(block), cx, bottom, BLOCK_HEIGHT[block] || 60);
        if (block === 'torch_post') drawFlame(cx, bottom - 66);
      } });
    } else if (!map[y][x] && tileHash(x, y, 5) < 0.05 && !isSpikeTile(x, y) && !nearPortal(x, y)) {
      const name = t.decor[(tileHash(x, y, 6) * t.decor.length) | 0];
      const dy = y * TILE_SIZE + 20 + tileHash(x, y, 7) * 34;
      drawables.push({ y: dy, draw: () => {
        drawStanding(objectPath(name), cx, dy, DECOR_HEIGHT[name]);
        if (name === 'candles') drawGlow(cx, dy - 16, 55 + Math.sin(gameTime * 9 + x) * 4, 0.9);
      } });
    }
  });
}

function drawFlame(x, y) {
  drawGlow(x, y, 85 + Math.sin(gameTime * 11 + x) * 5, 1);
  const flicker = Math.sin(gameTime * 17 + x) * 2;
  drawDisc(x, y, 7, '#ff7a2d');
  drawDisc(x, y - 4 + flicker * 0.4, 5, '#ffb84a');
  drawDisc(x, y - 3, 2.5, '#fff3c0');
}

const nearPortal = (x, y) => portals.some(p => Math.abs(p.x / TILE_SIZE - x - 0.5) < 1.2 && Math.abs(p.y / TILE_SIZE - y - 0.5) < 1.2);
const isSpikeTile = (x, y) => spikes.some(s => s.tx === x && s.ty === y);

function drawChest(chest) {
  const img = sprite('cenario/chest_anim');
  if (!isReady(img)) return;
  const frame = chest.openedAt === null ? 0 : Math.min(3, ((gameTime - chest.openedAt) * 10) | 0);
  if (!frame) drawGlow(chest.x, chest.y, 60, 0.5);
  ctx.drawImage(img, frame * 112, 0, 112, 134, chest.x - 23, chest.y - 34, 46, 55);
}

function drawSpikes() {
  for (const s of spikes) {
    const stage = spikeStage(s);
    if (theme.looseSpikes) drawLooseSpikes(s, stage);
    else drawTile(`spikes_${stage}`, s.tx, s.ty);
  }
}

// Espinhos soltos: saem direto do chão do labirinto
function drawLooseSpikes(s, stage) {
  const x = s.tx * TILE_SIZE;
  const y = s.ty * TILE_SIZE;
  ctx.fillStyle = ['#00000038', '#ff9a3d30', '#ff3b3b38'][stage];
  ctx.fillRect(x + 3, y + 3, TILE_SIZE - 6, TILE_SIZE - 6);
  const img = sprite(`catacumba/spike_${stage * 2}`);
  if (!isReady(img)) return;
  ctx.imageSmoothingEnabled = false;
  for (const [dx, dy] of [[4, 2], [33, 2], [4, 32], [33, 32]]) ctx.drawImage(img, x + dx, y + dy, 26, 28);
  ctx.imageSmoothingEnabled = true;
}

function drawGlow(x, y, radius, alpha = 1) {
  const img = sprite('efeitos/glow');
  if (!isReady(img)) return;
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  ctx.globalAlpha = alpha;
  ctx.drawImage(img, x - radius, y - radius, radius * 2, radius * 2);
  ctx.restore();
}

// ---------- Portais ----------
function drawPortals() {
  for (const p of portals) {
    const pulse = 0.6 + Math.sin(gameTime * 3) * 0.2;
    if (p.kind === 'loja') {
      ctx.strokeStyle = `rgba(240,184,90,${pulse})`;
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.ellipse(p.x, p.y, 24, 12, 0, 0, Math.PI * 2);
      ctx.stroke();
    } else if (p.kind === 'porta') {
      drawPortalImage(p.disabled ? 'door_wood_open' : 'door_wood_closed', p.x, p.y - 26, 104, p.disabled ? 0.45 : 1);
      if (!p.disabled) drawGlow(p.x, p.y, 70, pulse);
    } else if (p.kind === 'portao') {
      drawPortalImage('archway', p.x, p.y - 26, 130, 1);
      drawGlow(p.x, p.y - 10, 100, 1);
    } else if (p.kind === 'saida') {
      drawPortalImage('stairs', p.x, p.y, 58, 1);
      drawGlow(p.x, p.y, 55, pulse);
    }
  }
}

function drawPortalImage(name, x, y, size, alpha) {
  const img = sprite(`cenario/${name}`);
  if (!isReady(img)) return;
  ctx.globalAlpha = alpha;
  ctx.drawImage(img, x - size / 2, y - size / 2, size, size);
  ctx.globalAlpha = 1;
}

const LABEL_OFFSET = { loja: -20, npc: -66, porta: 46, portao: -100, saida: -38 };

function drawPortalLabels() {
  for (const p of portals) {
    drawText(p.label, p.x, p.y + LABEL_OFFSET[p.kind], 16, 'center', p.disabled ? '#9a90b0' : '#ffe2ad');
    if (p.note) drawText(p.note, p.x, p.y + LABEL_OFFSET[p.kind] + 18, 14, 'center', '#ff9c8f');
  }
}

// ---------- Vila ----------
function drawFountain() {
  const [fx, fy] = FOUNTAIN.map(v => (v + 0.5) * TILE_SIZE);
  const water = sprite('cenario/water_anim');
  drawDisc(fx, fy + 5, 47, '#0005');
  drawDisc(fx, fy, 45, '#5f5a70');
  drawDisc(fx, fy, 40, '#a39bb5');
  if (isReady(water)) {
    ctx.save();
    ctx.beginPath();
    ctx.arc(fx, fy, 33, 0, Math.PI * 2);
    ctx.clip();
    ctx.drawImage(water, (((gameTime * 5) | 0) % 4) * 128, 8, 128, 112, fx - 34, fy - 34, 68, 68);
    ctx.restore();
  }
  drawDisc(fx, fy, 11, '#8b849c');
  drawDisc(fx, fy - 2, 7, '#c9c2d8');
  if (state === 'play' && rand() < 0.6) {
    const a = rand() * Math.PI * 2;
    addParticle(fx, fy - 6, Math.cos(a) * 45, Math.sin(a) * 30 - 35, 0.5, '#bfe6ff', 3);
  }
}

// Fumaça das chaminés e borboletas
function drawVillageLife() {
  if (state === 'play') {
    for (const b of BUILDINGS) {
      if (!b.tower && rand() < 0.07) {
        addParticle((b.x + b.w - 0.75) * TILE_SIZE, (b.y - 0.55) * TILE_SIZE, 10 + rand() * 12, -30 - rand() * 15, 1.6, '#d8d2e055', 9);
      }
    }
  }
  for (let i = 0; i < 9; i++) {
    const t = gameTime * 0.35 + i * 7.3;
    const x = (3 + tileHash(i, 1, 41) * (mapW - 6)) * TILE_SIZE + Math.sin(t * 2.1) * 90;
    const y = (3 + tileHash(i, 2, 41) * (mapH - 6)) * TILE_SIZE + Math.sin(t * 3.3) * 50;
    const wing = 2 + Math.abs(Math.sin(gameTime * 14 + i)) * 5;
    ctx.fillStyle = ['#ffd76a', '#ff9fc4', '#bfe6ff'][i % 3];
    ctx.beginPath();
    for (const side of [-1, 1]) { // asa de cima maior que a de baixo
      ctx.moveTo(x, y);
      ctx.lineTo(x + side * wing, y - 6);
      ctx.lineTo(x + side * wing, y);
      ctx.lineTo(x + side * wing * 0.7, y + 4);
      ctx.closePath();
    }
    ctx.fill();
    ctx.fillStyle = '#2a1c2e';
    ctx.fillRect(x - 0.75, y - 4, 1.5, 7);
  }
}

function drawHouse(g, b) {
  const T = TILE_SIZE;
  const x = b.x * T, y = b.y * T, w = b.w * T, h = b.h * T;
  const roof = h * 0.6;
  g.fillStyle = '#0005';
  g.fillRect(x + 4, y + h - 4, w + 4, 12);
  for (let i = 0; i < b.w; i++) {
    for (let j = 1; j < b.h; j++) g.drawImage(sprite('cenario/wall_wood'), x + i * T, y + j * T, T + 0.5, T);
  }
  // chaminé
  g.fillStyle = '#4a4252';
  g.fillRect(x + w - 60, y - 40, 24, 44);
  g.fillStyle = '#6d6478';
  g.fillRect(x + w - 63, y - 44, 30, 8);
  // telhado de telhas em fileiras
  const rows = 7;
  for (let r = 0; r < rows; r++) {
    const ry = y - 18 + (r * (roof + 18)) / rows;
    const inset = (rows - r) * 3 - 8;
    g.fillStyle = '#241a22'; // fundo escuro entre as telhas
    g.fillRect(x + inset, ry, w - inset * 2, (roof + 18) / rows + 1);
    for (let sx = x + inset - (r % 2) * 8; sx < x + w - inset; sx += 16) {
      const left = Math.max(sx, x + inset);
      const right = Math.min(sx + 15, x + w - inset);
      if (right <= left) continue;
      g.fillStyle = b.color;
      g.fillRect(left, ry, right - left, (roof + 18) / rows + 1);
      g.fillStyle = `rgba(0,0,0,${0.08 + tileHash(sx, r) * 0.22})`;
      g.fillRect(left, ry, right - left, (roof + 18) / rows + 1);
    }
    g.fillStyle = '#0005';
    g.fillRect(x + inset, ry + (roof + 18) / rows - 2, w - inset * 2, 3);
  }
  g.drawImage(sprite('cenario/door_wood_closed'), x + w / 2 - 34, y + h - 70, 68, 70);
  // janelas acesas
  for (const wx of [x + 26, x + w - 62]) {
    g.fillStyle = '#2d1d14';
    g.fillRect(wx, y + h - 56, 36, 32);
    g.fillStyle = '#ffcf75';
    g.fillRect(wx + 4, y + h - 52, 13, 24);
    g.fillRect(wx + 19, y + h - 52, 13, 24);
  }
  // placa
  g.fillStyle = '#2d1d14';
  g.fillRect(x + w / 2 - 25, y + 14, 50, 50);
  g.fillStyle = '#6b4a2c';
  g.fillRect(x + w / 2 - 22, y + 17, 44, 44);
  g.drawImage(sprite(`icones/${b.icon}`), x + w / 2 - 19, y + 20, 38, 38);
}

function drawTower(g, b) {
  const T = TILE_SIZE;
  const top = -NATURE_PAD;
  g.fillStyle = '#0006';
  g.fillRect(b.x * T - 6, (b.y + b.h) * T - 6, b.w * T + 14, 16);
  for (let y = top; y < b.y + b.h; y++) {
    for (let x = b.x; x < b.x + b.w; x++) {
      const torch = (y === 2 || y === -1) && x !== b.x + 1;
      g.drawImage(sprite(`cenario/${torch ? 'wall_torch' : 'wall_a'}`), x * T, y * T, T + 0.5, T + 0.5);
    }
  }
  // luz fria e bordas para dar volume
  const shade = g.createLinearGradient(b.x * T, 0, (b.x + b.w) * T, 0);
  shade.addColorStop(0, '#000a');
  shade.addColorStop(0.35, '#6a57a333');
  shade.addColorStop(1, '#000a');
  g.fillStyle = shade;
  g.fillRect(b.x * T, top * T, b.w * T, (b.y + b.h - top) * T);
  g.drawImage(sprite('cenario/archway'), (b.x + 0.5) * T, (b.y + b.h - 2) * T, T * 2, T * 2);
}

function collectVillageScenery(drawables) {
  const T = TILE_SIZE;
  const stand = (name, x, y, h) => drawables.push({ y, draw: () => {
    drawShadow(x, y - 3, h * 0.35);
    drawStanding(`objetos/${name}`, x, y, h);
  } });
  for (const [name, x, y, h] of VILLAGE_DECOR) stand(name, x * T, y * T, h);
  for (const [x, y] of TABLES) stand('table', (x + 0.5) * T, (y + 1) * T - 4, 52);
  collectNature(drawables);
  for (const w of walkers) drawables.push({ y: w.y, draw: () => drawWalker(w) });
  stand('chest', (ELEMENT_CHEST[0] + 0.5) * T, (ELEMENT_CHEST[1] + 1) * T - 4, 62);
  for (const p of portals) if (p.kind === 'npc') drawables.push({ y: p.y, draw: () => drawNpc(p.sprite, p.x, p.y) });
  const [mx, my] = MERCHANT_SPOT.map(v => v * T);
  drawables.push({ y: my, draw: () => drawNpc('npcs/merchant', mx, my) });
}

function drawNpc(path, x, y) {
  const img = sprite(path);
  if (!isReady(img)) return;
  drawShadow(x, y - 2, 18);
  ctx.drawImage(img, (((gameTime * 4) | 0) % 4) * 192, 0, 192, 192, x - 46, y - 84, 92, 92);
}
