// Recorta, limpa e comprime a arte de arte-original/ e grava o resultado em assets/.
// Uso: node ferramentas/preparar-sprites.js   (precisa do Microsoft Edge instalado)
//
// O Node cria um servidor local, abre o Edge escondido e usa o canvas do navegador
// para processar as imagens. Assim não é preciso instalar nenhum pacote.
const fs = require('fs');
const os = require('os');
const path = require('path');
const http = require('http');
const { spawn } = require('child_process');

const ROOT = path.join(__dirname, '..');
const PACK = 'arte-original/FantasyDungeon_v1.4_PNG_Godot_GameMaker/';
const EDGE = [
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
].find(p => fs.existsSync(p));

const jobs = [];

// --- Magos jogáveis: só converte para WebP ---
for (const name of ['lutador', 'arcanista', 'invocador']) {
  jobs.push({ op: 'copy', src: `arte-original/personagens-jogaveis/${name}.png`, out: `personagens/${name}` });
}

// --- Monstros: junta idle, walk, attack, hurt e death em uma folha 4 x 20 ---
const MONSTERS = [
  'bat', 'toxicbat', 'goblin', 'shadowgoblin', 'skeleton', 'archer', 'elitearcher', 'slime',
  'frostslime', 'orc', 'fireorc', 'slimeking', 'bloodskeleton', 'hero', 'necromancer', 'boss',
];
for (const name of MONSTERS) {
  jobs.push({
    op: 'atlas',
    srcs: ['idle', 'walk', 'attack', 'hurt', 'death'].map(a => `${PACK}characters/${name}/${name}_${a}_sheet.png`),
    out: `inimigos/${name}`,
    frame: 192,
  });
}

// --- NPCs: apenas a primeira linha (de frente) ---
for (const name of ['merchant', 'villager', 'mage']) {
  jobs.push({ op: 'crop', src: `${PACK}characters/${name}/${name}_idle_sheet.png`, rect: [0, 0, 1024, 256], w: 768, h: 192, out: `npcs/${name}` });
}

// --- Blocos de cenário: corta as bordas defeituosas. rect = x, y, largura, altura ---
const TILES = {
  floor_plain: [4, 4, 120, 120], floor_cracked: [4, 4, 120, 120], floor_crack2: [4, 4, 120, 120],
  floor_light: [4, 4, 120, 120], floor_mossy: [4, 4, 120, 120], cave_floor: [4, 4, 120, 120],
  dirt_floor: [6, 6, 114, 98], bone_floor: [6, 6, 116, 116], floor_plank: [28, 4, 72, 120],
  lava: [6, 6, 116, 116], wall_a: [4, 2, 120, 102], wall_crack: [4, 2, 120, 102],
  wall_moss: [4, 2, 120, 102], wall_torch: [4, 4, 120, 120], wall_wood: [8, 4, 112, 120],
  skull_wall: [4, 2, 120, 102], coffin_wall: [4, 2, 120, 102], crystal_wall: [4, 4, 120, 120],
  spikes_0: [4, 4, 120, 120], spikes_1: [4, 4, 120, 120], spikes_2: [4, 4, 120, 120],
  door_wood_closed: [2, 2, 124, 124], door_wood_open: [2, 2, 124, 124],
  archway: [2, 2, 124, 124], stairs: [2, 2, 124, 124],
};
for (const [name, rect] of Object.entries(TILES)) {
  jobs.push({ op: 'crop', src: `${PACK}tileset/${name}.png`, rect, w: 128, h: 128, out: `cenario/${name}` });
}

// --- Objetos soltos: recorta a região e apara o vazio. Medidas em folhas de 1024 px ---
const ENV = `${PACK}tileset/environment/`;
const PROPS = {
  chest: ['props', [90, 95, 230, 225]], barrel: ['props', [420, 60, 210, 255]], crate: ['props', [715, 95, 210, 230]],
  skulls: ['props', [355, 410, 265, 215]], pot: ['props', [710, 420, 220, 205]], mushroom: ['props', [115, 725, 160, 165]],
  gold: ['props', [710, 720, 260, 185]], bookshelf: ['props2', [60, 60, 280, 300]], weapons: ['props2', [385, 80, 250, 270]],
  potions: ['props2', [700, 100, 250, 260]], anvil: ['props2', [55, 500, 250, 170]], table: ['props2', [370, 455, 300, 225]],
  sack: ['props2', [90, 725, 210, 215]], lantern: ['props2', [385, 720, 140, 230]], bones: ['props2b', [210, 700, 200, 140]],
  pillar: ['props2b', [425, 655, 190, 185]], coffin: ['deco_shadows', [60, 30, 180, 325]],
  statue: ['deco_shadows', [480, 25, 180, 330]], banner: ['deco_shadows', [700, 30, 240, 330]],
  cobweb: ['deco_shadows', [70, 385, 185, 165]],
};
for (const [name, [sheet, rect]] of Object.entries(PROPS)) {
  jobs.push({ op: 'trim', src: `${ENV}${sheet}.png`, rect, max: 128, out: `objetos/${name}`, clean: sheet === 'deco_shadows' });
}

// --- Animações de cenário ---
const rowOf = (xs, y, w, h) => xs.map(x => [x, y, w, h]);
jobs.push({ op: 'frames', src: `${ENV}animated_tiles.png`, rects: rowOf([72, 316, 550, 780], 688, 180, 216), cw: 112, ch: 134, out: 'cenario/chest_anim' });
jobs.push({ op: 'frames', src: `${ENV}brazier_anim.png`, rects: rowOf([46, 292, 538, 776], 388, 196, 204), cw: 128, ch: 128, out: 'cenario/brazier_anim' });
jobs.push({ op: 'frames', src: `${ENV}water_anim.png`, rects: rowOf([48, 296, 536, 780], 402, 186, 170), cw: 128, ch: 128, out: 'cenario/water_anim' });

// --- Efeitos: tiras de quadros. bounds = divisões horizontais em folhas de 2048 px ---
const VFX = {
  fire: { bounds: [0, 431, 781, 1170, 1610, 2048], y: [700, 1300], cw: 192, ch: 192, scale: 0.45, anchor: 'center' },
  hit: { bounds: [0, 410, 792, 1213, 1622, 2048], y: [800, 1300], cw: 160, ch: 160, scale: 0.5, anchor: 'center' },
  lightning: { bounds: [0, 442, 981, 1460, 2048], y: [200, 1800], cw: 224, ch: 700, scale: 0.46, anchor: 'bottom' },
  slash: { bounds: [0, 431, 911, 1485, 2048], y: [700, 1350], cw: 256, ch: 256, scale: 0.45, anchor: 'center' },
  levelup: { bounds: [0, 383, 770, 1170, 1574], y: [500, 1500], cw: 160, ch: 380, scale: 0.45, anchor: 'bottom' },
};
for (const [name, cfg] of Object.entries(VFX)) {
  jobs.push({ op: 'strip', src: `${PACK}vfx/vfx_${name}.png`, out: `efeitos/${name}`, ...cfg });
}
jobs.push({ op: 'copy', src: `${PACK}vfx/glow_warm.png`, out: 'efeitos/glow' });

// --- Ícones ---
const ICONS = {
  // elementos
  fogo: 'spell_elemental_1', agua: 'spell_elemental_7', terra: 'spell_elemental_10', ar: 'spell_elemental_8',
  // pergaminhos
  giro: 'spell_elemental_9', nova: 'spell_elemental_14', cura: 'icons_potions_0', gelo: 'spell_nature_arc_7',
  escudo: 'icons_shields_14', zumbi: 'spell_holy_dark_6', meteoro: 'spell_elemental_15', raio: 'spell_elemental_5',
  // equipamentos e comida
  cajado: 'icons_magic_wpn_2', manto: 'icons_consum_10', anel: 'icons_keys_jewel_10', botas: 'spell_nature_arc_9',
  grimorio: 'icons_scrolls_15', brasao: 'icons_shields_7', ensopado: 'icons_consum_0',
  // bênçãos
  furia: 'icons_swords_6', pressa: 'spell_nature_arc_8', vigor: 'icons_gems_0', vento: 'spell_elemental_8',
  sede: 'spell_holy_dark_10', eco: 'spell_holy_dark_11', multidao: 'spell_nature_arc_6', fonte: 'icons_potions_1',
  sifao: 'spell_nature_arc_14', couraca: 'icons_shields_5', precisao: 'spell_nature_arc_4',
  // magias de cada classe
  especial0: 'spell_elemental_12', especial1: 'spell_elemental_4', especial2: 'spell_holy_dark_14',
  pocao: 'icons_potions_8',
  // atributos e gerais
  agilidade: 'spell_nature_arc_9', fisico: 'icons_swords_0', magico: 'icons_magic_wpn_15', defesa: 'icons_shields_1',
  moeda: 'icons_gems_6', pergaminho: 'icons_scrolls_1', mapa: 'icons_scrolls_6', bigorna: 'icons_blunt_2', olho: 'spell_nature_arc_10',
};
for (const [name, src] of Object.entries(ICONS)) {
  jobs.push({ op: 'copy', src: `${PACK}icons/${src}.png`, out: `icones/${name}` });
}

// --- Pixel art de 16 px (floresta e catacumbas): amplia sem borrar ---
// pixel = quantas vezes ampliar | bright = clareia a arte que é escura demais
const FOREST = 'arte-original/TopDownFantasy-Forest/';
const CATACOMBS = 'arte-original/RF_Catacombs_v1.0/';
jobs.push({ op: 'copy', src: `${FOREST}Tiles/Tileset.png`, out: 'natureza/tileset', lossless: true });

const NATURE = {
  tree_big: [8, 142, 76, 100], tree_small: [162, 160, 42, 78], bush: [12, 2, 38, 29], bush_small: [135, 7, 18, 17],
  log: [74, 0, 42, 32], mushroom_a: [168, 8, 16, 16], mushroom_b: [202, 6, 16, 17], mushroom_c: [233, 7, 15, 17],
  reeds_a: [66, 64, 28, 31], reeds_b: [98, 64, 28, 31], blade: [6, 68, 18, 25],
  stones: [136, 108, 16, 14], rock_small: [167, 107, 19, 14], rock_big: [162, 131, 30, 25],
};
for (const [name, rect] of Object.entries(NATURE)) {
  jobs.push({ op: 'trim', src: `${FOREST}Decorations/Decorations.png`, rect, pixel: 4, out: `natureza/${name}` });
}

const CATACOMB_TILES = {
  // pisos: marrom, azulado e esverdeado, cada um com versões lisa, de pedra e rachada
  cat_floor: [736, 208, 32, 32], cat_floor_b: [736, 272, 32, 32], cat_floor_c: [784, 368, 32, 32],
  wet_floor: [832, 208, 32, 32], wet_floor_b: [832, 272, 32, 32], wet_floor_c: [880, 368, 32, 32],
  // paredes de tijolo e de pedra bruta
  cat_wall: [84, 138, 48, 48], cat_wall_bones: [184, 216, 48, 48], cat_wall_bars: [272, 208, 48, 48], cat_wall_cracked: [352, 272, 48, 48],
  wet_wall: [84, 358, 48, 48], wet_wall_rocks: [308, 336, 48, 48], wet_wall_runes: [384, 336, 48, 48],
};
for (const [name, rect] of Object.entries(CATACOMB_TILES)) {
  jobs.push({ op: 'crop', src: `${CATACOMBS}mainlevbuild.png`, rect, w: rect[2] * 4, h: rect[3] * 4, pixel: 4, bright: 1.9, out: `cenario/${name}` });
}
const CATACOMB_PROPS = {
  sarcophagus: ['decorative', [85, 66, 22, 47]], sarcophagus_broken: ['decorative', [85, 120, 22, 41]],
  tomb: ['decorative', [4, 99, 39, 30]], tomb_broken: ['decorative', [4, 134, 39, 26]],
  torch_post: ['decorative', [0, 18, 15, 46]], jar_red: ['decorative', [144, 122, 16, 23]], jar_red_broken: ['decorative', [144, 146, 16, 14]],
  jar_green: ['decorative', [144, 170, 16, 23]], jar_green_broken: ['decorative', [144, 194, 16, 14]],
  candles: ['decorative', [177, 18, 15, 14]], old_crate: ['decorative', [144, 70, 16, 26]],
  column: ['mainlevbuild', [639, 112, 18, 80]], pedestal: ['mainlevbuild', [591, 134, 33, 58]],
};
for (const [name, [sheet, rect]] of Object.entries(CATACOMB_PROPS)) {
  jobs.push({ op: 'trim', src: `${CATACOMBS}${sheet}.png`, rect, pixel: 4, bright: 1.5, out: `catacumba/${name}` });
}
for (let i = 0; i < 5; i++) {
  jobs.push({ op: 'crop', src: `${CATACOMBS}spike_${i}.png`, rect: [0, -1, 13, 14], w: 52, h: 56, pixel: 4, bright: 1.6, out: `catacumba/spike_${i}` });
}

// --- Morador andando: a folha tem espaçamento irregular, então recorta quadro a quadro ---
jobs.push({
  op: 'walker', src: `${PACK}characters/villager/villager_sheet.png`, out: 'npcs/villager_walk',
  xs: [120, 315, 510, 700, 900], ys: [40, 250, 480, 715, 960], cell: 192, scale: 0.75,
});

// Este trecho roda dentro do navegador
async function processInBrowser() {
  const jobs = await (await fetch('/jobs')).json();
  const load = src => new Promise((ok, fail) => {
    const img = new Image();
    img.onload = () => ok(img);
    img.onerror = () => fail(new Error('imagem não abriu: ' + src));
    img.src = '/file/' + encodeURIComponent(src);
  });
  const make = (w, h) => {
    const c = document.createElement('canvas');
    c.width = w; c.height = h;
    const g = c.getContext('2d', { willReadFrequently: true });
    g.imageSmoothingQuality = 'high';
    return [c, g];
  };
  // limites da parte visível de uma região
  const bbox = (g, w, h) => {
    const d = g.getImageData(0, 0, w, h).data;
    let x0 = w, y0 = h, x1 = -1, y1 = -1;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      if (d[(y * w + x) * 4 + 3] > 40) {
        x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      }
    }
    if (x1 < 0) throw new Error('região vazia');
    return [x0, y0, x1 - x0 + 1, y1 - y0 + 1];
  };
  // remove o resto roxo que sobrou do fundo original
  const removePurple = (g, w, h) => {
    const img = g.getImageData(0, 0, w, h), d = img.data;
    for (let i = 0; i < d.length; i += 4) {
      if (d[i] > d[i + 1] * 1.6 + 12 && d[i + 2] > d[i + 1] * 1.6 + 12) d[i + 3] = 0;
    }
    g.putImageData(img, 0, 0);
  };
  const region = (img, [x, y, w, h], clean) => {
    const [c, g] = make(w, h);
    g.drawImage(img, x, y, w, h, 0, 0, w, h);
    if (clean) removePurple(g, w, h);
    return [c, g];
  };

  // depois de criar o canvas de saída: pixel art não pode ser suavizada
  const style = (g, j) => {
    if (j.pixel) g.imageSmoothingEnabled = false;
    if (j.bright) g.filter = `brightness(${j.bright})`;
  };

  for (const j of jobs) {
    try {
      let c, g;
      if (j.op === 'atlas') {
        const F = j.frame;
        [c, g] = make(F * 4, F * 4 * j.srcs.length);
        for (let i = 0; i < j.srcs.length; i++) g.drawImage(await load(j.srcs[i]), 0, i * F * 4, F * 4, F * 4);
      } else {
        const img = await load(j.src);
        if (j.op === 'copy') {
          [c, g] = make(img.width, img.height);
          g.drawImage(img, 0, 0);
        } else if (j.op === 'crop') {
          [c, g] = make(j.w, j.h);
          style(g, j);
          g.drawImage(img, ...j.rect, 0, 0, j.w, j.h);
        } else if (j.op === 'trim') {
          const [r, rg] = region(img, j.rect, j.clean);
          const b = bbox(rg, r.width, r.height);
          const s = j.pixel || j.max / Math.max(b[2], b[3]);
          [c, g] = make(Math.round(b[2] * s), Math.round(b[3] * s));
          style(g, j);
          g.drawImage(r, ...b, 0, 0, c.width, c.height);
        } else if (j.op === 'frames') {
          [c, g] = make(j.cw * j.rects.length, j.ch);
          j.rects.forEach((rect, i) => {
            const [r, rg] = region(img, rect);
            g.drawImage(r, ...bbox(rg, r.width, r.height), i * j.cw, 0, j.cw, j.ch);
          });
        } else if (j.op === 'walker') {
          [c, g] = make(j.cell * 4, j.cell * 4);
          for (let row = 0; row < 4; row++) for (let col = 0; col < 4; col++) {
            const [r, rg] = region(img, [j.xs[col], j.ys[row], j.xs[col + 1] - j.xs[col], j.ys[row + 1] - j.ys[row]]);
            const b = bbox(rg, r.width, r.height);
            const w = b[2] * j.scale, h = b[3] * j.scale;
            g.drawImage(r, ...b, col * j.cell + (j.cell - w) / 2, (row + 0.93) * j.cell - h, w, h);
          }
        } else if (j.op === 'strip') {
          const n = j.bounds.length - 1;
          [c, g] = make(j.cw * n, j.ch);
          for (let i = 0; i < n; i++) {
            const [r, rg] = region(img, [j.bounds[i], j.y[0], j.bounds[i + 1] - j.bounds[i], j.y[1] - j.y[0]]);
            const b = bbox(rg, r.width, r.height);
            const s = Math.min(j.scale, j.cw / b[2], j.ch / b[3]);
            const w = b[2] * s, h = b[3] * s;
            g.drawImage(r, ...b, i * j.cw + (j.cw - w) / 2, j.anchor === 'bottom' ? j.ch - h : (j.ch - h) / 2, w, h);
          }
        }
      }
      const blob = await new Promise(ok => c.toBlob(ok, 'image/webp', j.pixel || j.lossless ? 1 : 0.88));
      await fetch('/save/' + encodeURIComponent(j.out), { method: 'POST', body: blob });
    } catch (err) {
      await fetch('/error', { method: 'POST', body: j.out + ': ' + err.message });
    }
  }
  await fetch('/done', { method: 'POST' });
}

if (!EDGE) {
  console.error('Microsoft Edge não encontrado.');
  process.exit(1);
}

const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'sprites-'));
let browser;
let saved = 0;
let errors = 0;

const server = http.createServer((req, res) => {
  const url = decodeURIComponent(req.url);
  if (url === '/') {
    res.setHeader('content-type', 'text/html; charset=utf-8');
    return res.end(`<script>(${processInBrowser})()</script>`);
  }
  if (url === '/jobs') return res.end(JSON.stringify(jobs));
  if (url.startsWith('/file/')) {
    const file = url.slice(6);
    if (!jobs.some(j => j.src === file || j.srcs?.includes(file))) return res.writeHead(404).end();
    return fs.createReadStream(path.join(ROOT, file)).on('error', () => res.writeHead(404).end()).pipe(res);
  }
  const body = [];
  req.on('data', d => body.push(d));
  req.on('end', () => {
    if (url.startsWith('/save/') && jobs.some(j => j.out === url.slice(6))) {
      const out = path.join(ROOT, 'assets', url.slice(6) + '.webp');
      fs.mkdirSync(path.dirname(out), { recursive: true });
      fs.writeFileSync(out, Buffer.concat(body));
      saved++;
    } else if (url === '/error') {
      errors++;
      console.error('ERRO', Buffer.concat(body).toString());
    } else if (url === '/done') {
      console.log(`${saved} imagens prontas, ${errors} erros`);
      res.end();
      browser.kill();
      server.close();
      setTimeout(() => process.exit(errors ? 1 : 0), 300);
      return;
    }
    res.end();
  });
});

server.listen(0, '127.0.0.1', () => {
  const url = `http://127.0.0.1:${server.address().port}/`;
  browser = spawn(EDGE, ['--headless=new', '--disable-gpu', `--user-data-dir=${profile}`, '--remote-debugging-port=0', url], { stdio: 'ignore' });
});
