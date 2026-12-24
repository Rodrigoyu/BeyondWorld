// Geração dos labirintos: corredores, monstros, baús e armadilhas.
const MAZE_SIZE = 33;
const MAZE_DIRS = [[2, 0], [-2, 0], [0, 2], [0, -2]];
const OPEN_WALLS = 0.75; // parte das paredes internas removida para dar espaço à luta

function carveMaze() {
  mapW = MAZE_SIZE;
  mapH = MAZE_SIZE;
  map = Array.from({ length: mapH }, () => Array(mapW).fill(1));

  const stack = [[1, 1]];
  map[1][1] = 0;
  while (stack.length) {
    const [x, y] = stack.at(-1);
    const options = MAZE_DIRS.filter(([dx, dy]) => map[y + dy]?.[x + dx] === 1);
    if (!options.length) {
      stack.pop();
      continue;
    }
    const [dx, dy] = pick(options);
    map[y + dy / 2][x + dx / 2] = 0;
    map[y + dy][x + dx] = 0;
    stack.push([x + dx, y + dy]);
  }

  const walls = [];
  for (let y = 1; y < mapH - 1; y++) {
    for (let x = 1; x < mapW - 1; x++) if (map[y][x]) walls.push([x, y]);
  }
  for (const [x, y] of shuffle(walls).slice(0, (walls.length * OPEN_WALLS) | 0)) map[y][x] = 0;
}

function enterMaze(labIndex) {
  currentLab = labIndex;
  theme = floorThemes[labIndex];
  carveMaze();
  resetRoom(1.5, 1.5);
  explored = map.map(row => row.map(() => false));

  // só usa blocos que o jogador consegue alcançar, longe da entrada e do covil do chefe
  computeFlowField();
  const freeTiles = [];
  map.forEach((row, y) => row.forEach((cell, x) => {
    if (!cell && flow[y][x] < FLOW_INF && x + y > 7 && x + y < (MAZE_SIZE - 2) * 2 - 2) freeTiles.push([x, y]);
  }));

  spawnGroups(freeTiles);
  const center = v => (v + 0.5) * TILE_SIZE;
  spawnEnemy(center(mapW - 2), center(mapH - 2), 2);
  dormant = enemies;
  enemies = [];

  const spots = shuffle(freeTiles);
  for (const [x, y] of spots.splice(0, 4)) chests.push({ x: center(x), y: center(y), openedAt: null });
  for (const [x, y] of spots.splice(0, 16)) spikes.push({ tx: x, ty: y, offset: rand() * SPIKE_CYCLE, hit: new Set() });

  addPortal(1.5, 1.5, 'saida', 'Sair do labirinto', enterHub, { wait: true });
  if (theme.outdoor) createForestMaze();
  loadThemeSprites();
  notify(`${theme.name}: encontre o chefe`);
}

// Grupos de 5 ou 6 monstros: o labirinto é dividido em 3 x 3 setores
function spawnGroups(freeTiles) {
  const SECTOR = 11;
  for (let sy = 0; sy < 3; sy++) {
    for (let sx = 0; sx < 3; sx++) {
      if ((!sx && !sy) || (sx === 2 && sy === 2)) continue; // entrada e covil do chefe
      const sector = freeTiles.filter(([x, y]) => toSector(x) === sx && toSector(y) === sy);
      if (!sector.length) continue;
      const [cx, cy] = pick(sector);
      const area = shuffle(sector.filter(([x, y]) => Math.abs(x - cx) + Math.abs(y - cy) <= 2));
      const size = 5 + ((rand() * 2) | 0);
      for (let k = 0; k < size; k++) {
        const [x, y] = area[k % area.length];
        spawnEnemy((x + 0.5) * TILE_SIZE, (y + 0.5) * TILE_SIZE, k < 2 ? 1 : 0);
      }
    }
  }
  function toSector(v) {
    return Math.min(2, (v / SECTOR) | 0);
  }
}

// ---------- Baús ----------
function updateChests() {
  for (const chest of chests) {
    if (chest.openedAt !== null || distTo(chest, player) > 46) continue;
    chest.openedAt = gameTime;
    const gold = 10 + ((rand() * 12) | 0) + floor * 5;
    save.gold += gold;
    persist();
    addNumber(chest.x, chest.y - 40, `+${gold} de ouro`, '#ffd76a', 17);
    burst(chest.x, chest.y - 10, '#ffd76a', 16, 150);
    playSound('moeda');
    if (rand() < 0.4) healPlayer(player.maxHp * 0.25);
  }
}

// ---------- Armadilhas de espinhos: ferem o jogador e também os monstros ----------
const SPIKE_CYCLE = 3.2;
// 0: recolhidos, 1: avisando, 2: levantados
function spikeStage(spike) {
  const t = (gameTime + spike.offset) % SPIKE_CYCLE;
  return t < 1.7 ? 0 : t < 2.3 ? 1 : 2;
}

function updateSpikes() {
  for (const spike of spikes) {
    if (spikeStage(spike) !== 2) {
      if (spike.hit.size) spike.hit.clear();
      continue;
    }
    const over = body => toTile(body.x) === spike.tx && toTile(body.y) === spike.ty && !spike.hit.has(body);
    if (over(player) && player.invuln <= 0) {
      spike.hit.add(player);
      hurtPlayer(16 * (1 + (floor - 1) * DMG_PER_FLOOR));
      if (state !== 'play') return;
    }
    for (const e of enemies) {
      if (!over(e)) continue;
      spike.hit.add(e);
      damageEnemy(e, 25 + floor * 5, 'puro');
    }
  }
}

// Registra no minimapa o que está em volta do jogador
function exploreAround() {
  if (!explored) return;
  const px = toTile(player.x);
  const py = toTile(player.y);
  for (let y = Math.max(0, py - 5); y <= Math.min(mapH - 1, py + 5); y++) {
    for (let x = Math.max(0, px - 6); x <= Math.min(mapW - 1, px + 6); x++) explored[y][x] = true;
  }
}
