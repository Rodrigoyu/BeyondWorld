// Valores base por tipo. Cada tema multiplica estes números.
const ENEMY_TYPES = [
  { hp: 100,  r: 13, spd: 110, dmg: 26, size: 92,  xp: 6,   gold: 2 },   // 0: corpo a corpo
  { hp: 80,   r: 12, spd: 75,  dmg: 32, size: 92,  xp: 8,   gold: 3 },   // 1: atirador
  { hp: 850,  r: 26, spd: 90,  dmg: 54, size: 172, xp: 60,  gold: 25 },  // 2: chefe do labirinto
  { hp: 1800, r: 36, spd: 95,  dmg: 83, size: 236, xp: 200, gold: 100 }, // 3: chefe do andar
];

// Quanto vida e dano crescem a cada andar
const HP_PER_FLOOR = 0.4;
const DMG_PER_FLOOR = 0.2;

// Tipos de labirinto. Cada andar sorteia LABS_PER_FLOOR deles. Ataques possíveis em "patterns" estão em combate/monstros.js.
const THEMES = [
  {
    name: 'Ninho dos Morcegos',
    melee: { sprite: 'bat', hp: 0.7, spd: 1.35, dmg: 0.8 },
    ranged: { sprite: 'toxicbat', hp: 0.8, spd: 1.2, shot: '#8dff7a' },
    chief: { sprite: 'toxicbat', name: 'Príncipe dos Morcegos', hp: 0.85, spd: 1.3, patterns: ['leque', 'investida', 'anel'], shot: '#8dff7a' },
    floors: ['cave_floor'], rareFloor: 'floor_cracked', wall: 'wall_crack', accents: ['crystal_wall'], top: '#1d2233',
    decor: ['mushroom', 'cobweb', 'bones'], blocks: ['pillar'],
  },
  {
    name: 'Covil dos Goblins',
    melee: { sprite: 'goblin', hp: 0.9, spd: 1.15 },
    ranged: { sprite: 'shadowgoblin', shot: '#a88bff' },
    chief: { sprite: 'shadowgoblin', name: 'Rei Goblin', spd: 1.1, patterns: ['investida', 'invocar', 'leque'], shot: '#a88bff' },
    floors: ['dirt_floor'], rareFloor: 'dirt_floor', wall: 'wall_wood', accents: ['wall_torch'], top: '#2b1e17',
    decor: ['sack', 'pot', 'bones'], blocks: ['crate', 'barrel'],
  },
  {
    name: 'Cripta dos Esqueletos',
    melee: { sprite: 'skeleton' },
    ranged: { sprite: 'archer', dmg: 1.1, shot: '#f3e3b0' },
    chief: { sprite: 'elitearcher', name: 'Arqueiro Imortal', spd: 0.9, patterns: ['leque', 'espiral', 'invocar'], shot: '#f3e3b0' },
    floors: ['floor_light'], rareFloor: 'bone_floor', wall: 'wall_a', accents: ['coffin_wall', 'skull_wall'], top: '#17161f',
    decor: ['skulls', 'bones', 'cobweb'], blocks: ['statue', 'coffin'],
  },
  {
    name: 'Pântano dos Slimes',
    melee: { sprite: 'slime', hp: 1.25, spd: 0.8 },
    ranged: { sprite: 'frostslime', shot: '#6fc8ff' },
    chief: { sprite: 'frostslime', name: 'Slime Ancestral', hp: 1.2, spd: 0.8, patterns: ['anel', 'invocar', 'chuva'], shot: '#6fc8ff' },
    floors: ['floor_mossy'], rareFloor: 'floor_plain', wall: 'wall_moss', accents: ['wall_moss'], top: '#1a2a20',
    decor: ['mushroom', 'pot', 'mushroom'], blocks: ['pillar', 'barrel'],
  },
  {
    name: 'Fortaleza dos Orcs',
    melee: { sprite: 'orc', hp: 1.3, spd: 0.85, dmg: 1.15, size: 1.12 },
    ranged: { sprite: 'fireorc', hp: 1.2, dmg: 0.95, size: 1.12, shot: '#ff8a3d' },
    chief: { sprite: 'fireorc', name: 'Senhor da Guerra', hp: 1.1, dmg: 1.05, patterns: ['investida', 'chuva', 'anel'], shot: '#ff8a3d' },
    floors: ['floor_crack2'], rareFloor: 'floor_cracked', wall: 'wall_a', accents: ['wall_torch', 'skull_wall'], top: '#241a1c',
    decor: ['skulls', 'sack', 'bones'], blocks: ['weapons', 'anvil', 'crate'],
  },
  {
    name: 'Floresta Perdida',
    outdoor: true, // chão de grama e paredes de árvores: veja visual/natureza.js
    light: 0.5,
    looseSpikes: true,
    melee: { sprite: 'goblin', hp: 0.85, spd: 1.2 },
    ranged: { sprite: 'archer', dmg: 0.95, spd: 1.1, shot: '#e8ff9a' },
    chief: { sprite: 'orc', name: 'Guardião da Mata', hp: 1.1, spd: 1.05, patterns: ['investida', 'invocar', 'leque', 'investida'], shot: '#c8ff6a' },
  },
  {
    name: 'Catacumbas Profundas',
    light: 0.9,
    looseSpikes: true,
    melee: { sprite: 'bloodskeleton', hp: 1.1, spd: 1.05 },
    ranged: { sprite: 'necromancer', hp: 0.9, spd: 0.9, shot: '#b48cff' },
    chief: { sprite: 'skeleton', name: 'Rei Sepultado', hp: 1.05, patterns: ['invocar', 'espiral', 'investida', 'chuva'], shot: '#d9c8ff' },
    floors: ['cat_floor', 'cat_floor_b'], rareFloor: 'cat_floor_c', wall: 'cat_wall',
    accents: ['cat_wall_bones', 'cat_wall_bars', 'cat_wall_cracked'], top: '#150f14',
    decor: ['candles', 'jar_red', 'jar_red_broken', 'candles', 'skulls'],
    blocks: ['sarcophagus', 'tomb', 'column', 'sarcophagus_broken', 'pedestal', 'torch_post'],
  },
  {
    name: 'Ruínas Alagadas',
    light: 0.85,
    looseSpikes: true,
    melee: { sprite: 'frostslime', hp: 1.15, spd: 0.95 },
    ranged: { sprite: 'toxicbat', hp: 0.85, spd: 1.15, shot: '#7dffd0' },
    chief: { sprite: 'slime', name: 'Devorador das Ruínas', hp: 1.25, spd: 0.9, patterns: ['chuva', 'anel', 'investida', 'invocar'], shot: '#7dffd0' },
    floors: ['wet_floor', 'wet_floor_b'], rareFloor: 'wet_floor_c', wall: 'wet_wall',
    accents: ['wet_wall_rocks', 'wet_wall_runes'], top: '#0e1a1a',
    decor: ['jar_green', 'jar_green_broken', 'candles', 'bones'],
    blocks: ['tomb_broken', 'column', 'old_crate', 'pedestal', 'tomb'],
    puddles: true,
  },
];

// Um chefe por andar da torre
const FLOOR_BOSSES = [
  { sprite: 'slimeking', name: 'Rei Slime', spd: 0.85, minion: 3, patterns: ['anel', 'invocar', 'chuva', 'anel'], shot: '#9dff6a' },
  { sprite: 'bloodskeleton', name: 'Campeão de Ossos', minion: 2, patterns: ['investida', 'leque', 'espiral', 'invocar'], shot: '#8fd8ff' },
  { sprite: 'hero', name: 'Cavaleiro Caído', spd: 1.1, minion: 2, patterns: ['investida', 'investida', 'anel', 'leque'], shot: '#bcdcff' },
  { sprite: 'necromancer', name: 'Necromante', spd: 0.85, minion: 2, patterns: ['chuva', 'espiral', 'invocar', 'anel'], shot: '#7dffb0' },
  { sprite: 'boss', name: 'Senhor da Torre', spd: 1.1, hp: 1.15, minion: 4, patterns: ['investida', 'espiral', 'chuva', 'leque', 'invocar'], shot: '#ff5d5d' },
];
