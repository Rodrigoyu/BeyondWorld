// Vila de Arkaroti: praça, lojas, bar, lago, baú de elementos e entrada da torre.

// x, y, largura e altura em blocos
const BUILDINGS = [
  { x: 12, y: 1, w: 3, h: 4, name: 'Torre dos Labirintos', tower: true, open: () => openTowerDoor() },
  { x: 5, y: 3, w: 4, h: 3, name: 'Pergaminhos', color: '#3f6fa8', icon: 'pergaminho', open: () => openScrolls() },
  { x: 18, y: 3, w: 4, h: 3, name: 'Equipamentos', color: '#a8583f', icon: 'bigorna', open: () => openGear() },
  { x: 3, y: 10, w: 4, h: 3, name: 'Bar', color: '#8a6a2f', icon: 'ensopado', open: () => openBar() },
  { x: 20, y: 10, w: 4, h: 3, name: 'Alquimista', color: '#4f7d4a', icon: 'pocao', open: () => openAlchemist() },
];
const TABLES = [[8, 11], [7, 14]];
const FOUNTAIN = [13, 9];
const ELEMENT_CHEST = [18, 9];
const MERCHANT_SPOT = [21.4, 6.75];

const VILLAGE_STONE = [[10, 8, 7, 4]];
const VILLAGE_PATHS = [[12, 5, 3, 3], [6, 6, 15, 1], [12, 12, 3, 1], [4, 13, 19, 1], [17, 10, 2, 1]];
const VILLAGE_POND = [11, 15, 5, 2];

// Natureza dentro da vila: nome e bloco. Estas ocupam o bloco inteiro e bloqueiam a passagem.
const VILLAGE_TREES = [
  ['tree_big', 10, 4], ['tree_small', 16, 4], ['tree_small', 3, 5], ['tree_big', 24, 6], ['tree_big', 2, 8],
  ['tree_small', 8, 17], ['tree_big', 5, 16], ['tree_small', 18, 17], ['tree_big', 22, 16], ['tree_small', 2, 14],
  ['bush', 8, 9], ['bush', 23, 4], ['bush', 4, 7], ['bush', 24, 13], ['bush', 17, 15],
  ['rock_big', 9, 15], ['log', 20, 16], ['rock_big', 19, 7],
];
// Plantas baixas em volta do lago: posição em blocos
const VILLAGE_PLANTS = [
  ['reeds_a', 10.8, 15.6], ['reeds_b', 16.3, 16.2], ['reeds_a', 15.6, 17.4], ['reeds_b', 11.4, 17.5],
  ['blade', 10.6, 16.8], ['blade', 16.4, 15.3], ['mushroom_b', 21.3, 17.3], ['mushroom_a', 6.2, 17.2],
  ['bush_small', 9.4, 7.7], ['bush_small', 9.5, 12.4], ['bush_small', 17.5, 7.8], ['bush_small', 17.6, 12.4],
];

// Enfeites: imagem, posição em blocos (ponto do chão) e altura em pixels
const VILLAGE_DECOR = [
  ['barrel', 4.6, 5.9, 46], ['sack', 9.3, 5.95, 38], ['bookshelf', 9.4, 4.9, 62],
  ['anvil', 17.5, 5.9, 38], ['weapons', 22.5, 5.95, 56], ['crate', 22.5, 4.8, 46],
  ['barrel', 2.6, 12.9, 46], ['barrel', 7.35, 12.9, 46], ['potions', 19.5, 12.9, 56], ['pot', 24.4, 12.1, 36],
  ['lantern', 11.4, 5.9, 46], ['lantern', 15.6, 5.9, 46], ['lantern', 10.2, 12, 46], ['lantern', 16.8, 12, 46],
  ['lantern', 10.2, 8.3, 46], ['lantern', 16.8, 8.3, 46],
  ['banner', 12.35, 4.7, 74], ['banner', 14.65, 4.7, 74],
];

// Moradores que passeiam: pontos do caminho, em blocos
const WALKER_ROUTES = [
  [[6.5, 6.8], [12.4, 6.8], [12.4, 7.6], [10.8, 8.6], [10.8, 11.5], [12.5, 13.5], [5.5, 13.6], [12.5, 13.5], [10.8, 11.5], [10.8, 8.6], [12.4, 6.8]],
  [[22.4, 13.7], [14.5, 13.6], [14.6, 12.2], [16.2, 11.4], [16.2, 8.6], [14.6, 6.8], [19, 6.8], [14.6, 6.8], [16.2, 8.6], [16.2, 11.4], [14.6, 12.2], [14.5, 13.6]],
];
let walkers = [];

function startRun(classIndex) {
  const cls = CLASSES[classIndex];
  const hero = save.heroes[classIndex];
  const maxHp = cls.hp + ashes + hero.level * HP_PER_LEVEL;

  player = {
    ...cls,
    cls: classIndex,
    hero,
    r: 15,
    x: 0, y: 0, dx: 0, dy: 0, angle: Math.PI / 2,
    hp: maxHp, maxHp,
    mana: 50, maxMana: 100, manaRegen: 5, manaGain: 9,
    stamina: MAX_STAMINA,
    armor: 1, crit: 0.05, leech: 0, extra: 0, skillCdMult: 1,
    attackCd: 0, magicCd: 0, specialCd: 0, dashCd: 0,
    dashTime: 0, invuln: 0, shield: 0, hurtTime: 0, actTime: 0, swing: 0, wave: 0,
    pose: 0, combo: 0, lastAttack: -9, isSpin: false, moving: false, calm: false, dodged: false,
    slots: save.equipped.filter(id => ITEMS[id]).map(id => ({ id, cd: 0 })),
  };
  for (const id of save.gear) GEAR[id]?.apply(player);
  floor = 1;
  enterVillage();
}

const inRects = (rects, x, y) => rects.some(([rx, ry, w, h]) => x >= rx && y >= ry && x < rx + w && y < ry + h);

function enterVillage() {
  currentLab = VILLAGE;
  theme = null;
  emptyMap(27, 20);
  const [pondX, pondY, pondW, pondH] = VILLAGE_POND;
  for (const { x, y, w, h } of [...BUILDINGS, { x: pondX, y: pondY, w: pondW, h: pondH }]) {
    for (let row = y; row < y + h; row++) map[row].fill(1, x, x + w);
  }
  for (const [x, y] of [...TABLES, FOUNTAIN, ELEMENT_CHEST]) map[y][x] = 1;
  for (const [, x, y] of VILLAGE_TREES) map[y][x] = 1;

  resetRoom(13.5, 7.4);
  createVillageNature();
  for (const b of BUILDINGS) {
    addPortal(b.x + b.w / 2, b.y + b.h + 0.4, 'loja', b.name, b.open);
  }
  addPortal(ELEMENT_CHEST[0] + 0.5, ELEMENT_CHEST[1] + 1.4, 'loja', 'Baú de elementos', () => openChest());
  addPortal(11.2, 7.6, 'npc', 'Ancião', () => openElder(), { sprite: 'npcs/mage' });
  addPortal(15.5, 11.6, 'npc', 'Morador', () => openVillager(), { sprite: 'npcs/villager' });
  walkers = WALKER_ROUTES.map((route, i) => ({
    route, next: 1, x: route[0][0] * TILE_SIZE, y: route[0][1] * TILE_SIZE, dx: 0, dy: 1, pause: i, seed: i * 0.4,
  }));
  notify('Vila de Arkaroti');
}

function createVillageNature() {
  const stone = (x, y) => inRects(VILLAGE_STONE, x, y);
  const path = (x, y) => inRects(VILLAGE_PATHS, x, y);
  const free = (x, y) => map[y][x] === 0 && !stone(x, y) && !path(x, y);
  createNature({
    stone,
    path,
    dark: (x, y) => isOutside(x, y) || VILLAGE_TREES.some(([name, tx, ty]) => name.startsWith('tree') && tx === x && ty === y),
    ponds: [VILLAGE_POND],
    objects: [
      ...forestBorder().filter(o => !(o.x > 11.3 * TILE_SIZE && o.x < 15.7 * TILE_SIZE && o.y < 3 * TILE_SIZE)), // não cobre a torre
      ...VILLAGE_TREES.map(([name, x, y]) => ({ name, x: (x + 0.5) * TILE_SIZE, y: (y + 0.9) * TILE_SIZE })),
      ...VILLAGE_PLANTS.map(([name, x, y]) => ({ name, x: x * TILE_SIZE, y: y * TILE_SIZE })),
      ...scatterPlants(free, 0.13),
    ],
    needs: ['wall_a', 'wall_wood', 'wall_torch', 'archway', 'door_wood_closed'].map(n => `cenario/${n}`)
      .concat(BUILDINGS.filter(b => b.icon).map(b => `icones/${b.icon}`)),
    paint: g => {
      for (const b of BUILDINGS) (b.tower ? drawTower : drawHouse)(g, b);
    },
  });
}

function updateWalkers(dt) {
  for (const w of walkers) {
    if (w.pause > 0) {
      w.pause -= dt;
      continue;
    }
    if (distTo(w, player) < 44) continue; // espera o jogador sair da frente
    const [tx, ty] = w.route[w.next].map(v => v * TILE_SIZE);
    const d = dist(tx - w.x, ty - w.y);
    if (d < 3) {
      w.next = (w.next + 1) % w.route.length;
      if (rand() < 0.35) w.pause = 1 + rand() * 2;
      continue;
    }
    w.dx = (tx - w.x) / d;
    w.dy = (ty - w.y) / d;
    w.x += w.dx * 62 * dt;
    w.y += w.dy * 62 * dt;
  }
}
