// Áreas a céu aberto (vila e labirinto da floresta): gramado, caminhos, lagos e árvores.
// O chão não muda, então é pintado uma vez em um canvas separado.
const NATURE_PAD = 3;      // blocos extras em volta do mapa
const NATURE_SCALE = 1.5;  // resolução do canvas do chão
const HALF_TILE = TILE_SIZE / 2; // cada bloco do jogo usa 2 x 2 peças de 16 px

let nature = null;

// path, stone e dark são funções (x, y) => verdadeiro ou falso, em blocos do mapa
// objects: { name, x, y } com o ponto do chão em pixels | paint: desenho extra por cima do chão
function createNature({ path, stone = () => false, dark = () => false, ponds = [], objects, needs = [], paint }) {
  nature = { path, stone, dark, ponds, objects, needs, paint, canvas: null };
}

function drawNatureGround() {
  if (!nature.canvas) {
    const images = ['natureza/tileset', 'cenario/cave_floor', ...nature.needs].map(sprite);
    if (!images.every(isReady)) return;
    nature.canvas = paintNature();
  }
  const pad = NATURE_PAD * TILE_SIZE;
  ctx.drawImage(nature.canvas, -pad, -pad, nature.canvas.width / NATURE_SCALE, nature.canvas.height / NATURE_SCALE);
}

function paintNature() {
  const c = document.createElement('canvas');
  c.width = (mapW + NATURE_PAD * 2) * TILE_SIZE * NATURE_SCALE;
  c.height = (mapH + NATURE_PAD * 2) * TILE_SIZE * NATURE_SCALE;
  const g = c.getContext('2d');
  g.scale(NATURE_SCALE, NATURE_SCALE);
  g.translate(NATURE_PAD * TILE_SIZE, NATURE_PAD * TILE_SIZE);
  g.imageSmoothingEnabled = false;

  const tiles = sprite('natureza/tileset');
  // desenha a peça (sx, sy) do tileset no quarto (qx, qy) do bloco (x, y)
  const piece = (sx, sy, x, y, qx, qy) =>
    g.drawImage(tiles, sx, sy, 16, 16, x * TILE_SIZE + qx * HALF_TILE, y * TILE_SIZE + qy * HALF_TILE, HALF_TILE, HALF_TILE);
  const eachQuarter = fn => {
    for (let y = -NATURE_PAD; y < mapH + NATURE_PAD; y++) {
      for (let x = -NATURE_PAD; x < mapW + NATURE_PAD; x++) {
        for (const [qx, qy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) fn(x, y, qx, qy);
      }
    }
  };
  // Escolhe borda, canto ou miolo de uma área conforme os vizinhos
  const edge = (inside, x, y, qx, qy) => {
    const nx = x + (qx ? 1 : -1);
    const ny = y + (qy ? 1 : -1);
    const side = inside(nx, y);
    const vertical = inside(x, ny);
    return {
      col: side ? 1 : qx * 2,
      row: vertical ? 1 : qy * 2,
      innerCorner: side && vertical && !inside(nx, ny),
    };
  };

  const isOpen = (x, y) => nature.path(x, y) || nature.stone(x, y);
  const isGrass = (x, y) => !isOpen(x, y);

  // 1. terra por baixo de tudo
  const dirt = [[112, 0], [96, 16], [112, 16], [96, 32], [112, 32]];
  eachQuarter((x, y, qx, qy) => {
    const h = tileHash(x * 2 + qx, y * 2 + qy, 11);
    const [sx, sy] = h < 0.12 ? dirt[(h * 40) | 0] : [96, 0];
    piece(sx, sy, x, y, qx, qy);
  });

  // 2. praça de pedra
  for (let y = 0; y < mapH; y++) {
    for (let x = 0; x < mapW; x++) {
      if (!nature.stone(x, y)) continue;
      g.drawImage(sprite('cenario/cave_floor'), x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, TILE_SIZE + 0.5);
      g.fillStyle = `rgba(214,190,160,${0.16 + tileHash(x, y) * 0.12})`;
      g.fillRect(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE + 0.5, TILE_SIZE + 0.5);
    }
  }

  // 3. grama com borda desfiada em volta dos caminhos
  eachQuarter((x, y, qx, qy) => {
    if (!isGrass(x, y)) return;
    const { col, row, innerCorner } = edge(isGrass, x, y, qx, qy);
    if (innerCorner) return piece(qx ? 48 : 64, qy ? 0 : 16, x, y, qx, qy);
    const h = tileHash(x * 2 + qx, y * 2 + qy, 12);
    if (col === 1 && row === 1 && h < 0.09) return piece(80, ((h * 33) | 0) * 16, x, y, qx, qy);
    piece(col * 16, row * 16, x, y, qx, qy);
  });

  // 4. grama escura embaixo das árvores
  eachQuarter((x, y, qx, qy) => {
    if (!nature.dark(x, y)) return;
    const { col, row } = edge(nature.dark, x, y, qx, qy);
    piece(col * 16, 48 + row * 16, x, y, qx, qy);
  });

  // 5. lagos com vitórias-régias
  for (const [px, py, w, h] of nature.ponds) {
    const inside = (x, y) => x >= px && y >= py && x < px + w && y < py + h;
    eachQuarter((x, y, qx, qy) => {
      if (!inside(x, y)) return;
      const { col, row } = edge(inside, x, y, qx, qy);
      const r = tileHash(x * 2 + qx, y * 2 + qy, 13);
      if (col === 1 && row === 1 && r < 0.4) piece(112, r < 0.15 ? 208 : 224, x, y, qx, qy);
      else piece(col * 16, 160 + row * 16, x, y, qx, qy);
    });
  }

  // tom mais frio para combinar com o resto da arte
  g.fillStyle = 'rgba(28,44,74,0.24)';
  g.fillRect(-NATURE_PAD * TILE_SIZE, -NATURE_PAD * TILE_SIZE, c.width, c.height);

  g.imageSmoothingEnabled = true;
  nature.paint?.(g);
  return c;
}

// ---------- Árvores, arbustos, pedras ----------
function collectNature(drawables) {
  const halfW = viewW / zoom / 2 + 90;
  const halfH = viewH / zoom / 2;
  for (const o of nature.objects) {
    if (Math.abs(o.x - player.x) > halfW || o.y < player.y - halfH - 10 || o.y > player.y + halfH + 210) continue;
    drawables.push({ y: o.y, draw: () => drawNatureObject(o) });
  }
}

function drawNatureObject(o) {
  const img = sprite(`natureza/${o.name}`);
  if (!isReady(img)) return;
  // as imagens foram ampliadas 4 vezes e aparecem com o dobro do tamanho original
  const w = img.naturalWidth / 2;
  const h = img.naturalHeight / 2;
  if (h > 90) {
    // árvores ficam transparentes quando alguém está atrás delas
    const covers = b => Math.abs(b.x - o.x) < w / 2 + 6 && b.y < o.y && b.y > o.y - h - 10;
    const target = covers(player) || enemies.some(covers) ? 0.38 : 1;
    o.alpha = (o.alpha ?? 1) + (target - (o.alpha ?? 1)) * 0.15;
    ctx.globalAlpha = o.alpha;
  }
  ctx.drawImage(img, o.x - w / 2, o.y - h, w, h);
  ctx.globalAlpha = 1;
}

// Árvores em toda a volta do mapa
function forestBorder() {
  const objects = [];
  for (let y = -NATURE_PAD; y < mapH + NATURE_PAD; y++) {
    for (let x = -NATURE_PAD; x < mapW + NATURE_PAD; x++) {
      if (x > 0 && y > 0 && x < mapW - 1 && y < mapH - 1) continue;
      const h = tileHash(x, y, 21);
      objects.push({
        name: h < 0.3 ? 'tree_big' : h < 0.85 ? 'tree_small' : 'bush',
        x: (x + 0.5 + (tileHash(x, y, 22) - 0.5) * 0.4) * TILE_SIZE,
        y: (y + 0.85 + (tileHash(x, y, 23) - 0.5) * 0.25) * TILE_SIZE,
      });
    }
  }
  return objects;
}

// Matinhos, cogumelos e pedrinhas espalhados onde a função permitir
function scatterPlants(allowed, chance) {
  const names = ['blade', 'mushroom_a', 'blade', 'mushroom_c', 'stones', 'bush_small', 'mushroom_b', 'blade'];
  const objects = [];
  for (let y = 1; y < mapH - 1; y++) {
    for (let x = 1; x < mapW - 1; x++) {
      if (tileHash(x, y, 24) > chance || !allowed(x, y)) continue;
      objects.push({
        name: names[(tileHash(x, y, 25) * names.length) | 0],
        x: (x + 0.2 + tileHash(x, y, 26) * 0.6) * TILE_SIZE,
        y: (y + 0.3 + tileHash(x, y, 27) * 0.6) * TILE_SIZE,
      });
    }
  }
  return objects;
}

const isOutside = (x, y) => x <= 0 || y <= 0 || x >= mapW - 1 || y >= mapH - 1;

// Labirinto da floresta: as paredes viram árvores, arbustos, troncos e pedras
function createForestMaze() {
  const objects = forestBorder();
  for (let y = 1; y < mapH - 1; y++) {
    for (let x = 1; x < mapW - 1; x++) {
      if (!map[y][x]) continue;
      const h = tileHash(x, y, 31);
      const name = h < 0.38 ? 'tree_small' : h < 0.46 ? 'tree_big' : h < 0.72 ? 'bush' : h < 0.88 ? 'rock_big' : 'log';
      objects.push({ name, x: (x + 0.5) * TILE_SIZE, y: (y + 0.9) * TILE_SIZE });
    }
  }
  const free = (x, y) => map[y]?.[x] === 0;
  // clareiras de terra: manchas largas, não blocos soltos
  const path = (x, y) => free(x, y) && Math.sin(x * 0.55 + tileHash(1, 1) * 6) + Math.sin(y * 0.6 + x * 0.2) > 0.75;
  objects.push(...scatterPlants((x, y) => free(x, y) && !path(x, y) && !isSpikeTile(x, y) && !nearPortal(x, y), 0.14));
  createNature({ path, dark: (x, y) => isOutside(x, y) || !free(x, y), objects });
}
