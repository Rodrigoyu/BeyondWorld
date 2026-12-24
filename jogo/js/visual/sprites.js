// Carregamento das imagens de assets/.
const SPRITES = {};

// A versão em arquivo único define EMBEDDED com as imagens embutidas
const assetUrl = path => (typeof EMBEDDED !== 'undefined' && EMBEDDED[path]) || `assets/${path}.webp`;

function sprite(path) {
  if (!SPRITES[path]) {
    const img = new Image();
    img.src = assetUrl(path);
    SPRITES[path] = img;
  }
  return SPRITES[path];
}

const isReady = img => img.complete && img.naturalWidth > 0;

const loadMonsterSprite = name => sprite(`inimigos/${name}`);

// Baixa os monstros do labirinto e do guardião antes de aparecerem
function loadThemeSprites() {
  for (const kind of ['melee', 'ranged', 'chief']) loadMonsterSprite(theme[kind].sprite);
  loadMonsterSprite(FLOOR_BOSSES[floor - 1].sprite);
}

function preloadCommonSprites() {
  for (const c of CLASSES) sprite(c.sprite);
  for (const name of Object.keys(STRIPS)) sprite(`efeitos/${name}`);
  for (const name of ['mage', 'villager', 'merchant']) sprite(`npcs/${name}`);
  for (const name of ['spikes_0', 'spikes_1', 'spikes_2', 'chest_anim', 'door_wood_closed', 'door_wood_open', 'stairs', 'archway']) {
    sprite(`cenario/${name}`);
  }
  for (const list of [ITEMS, ELEMENTS]) for (const entry of list) sprite(`icones/${entry.icon}`);
  for (const i of [0, 1, 2]) sprite(`icones/especial${i}`);
  sprite('icones/fisico');
  sprite('icones/pocao');
  sprite('npcs/villager_walk');
  sprite('natureza/tileset');
}

// Desenha com a base da imagem no ponto (x, y), mantendo a proporção
function drawStanding(path, x, y, height) {
  const img = sprite(path);
  if (!isReady(img)) return;
  const w = (img.naturalWidth / img.naturalHeight) * height;
  ctx.drawImage(img, x - w / 2, y - height, w, height);
}

function drawShadow(x, y, w) {
  ctx.fillStyle = '#0006';
  ctx.beginPath();
  ctx.ellipse(x, y, w, w * 0.35, 0, 0, Math.PI * 2);
  ctx.fill();
}

function drawDisc(x, y, r, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.arc(x, y, Math.max(0, r), 0, Math.PI * 2);
  ctx.fill();
}

function drawText(text, x, y, size = 16, align = 'center', color = '#f1e8d8') {
  ctx.textAlign = align;
  ctx.font = `700 ${size}px Alegreya, Georgia, serif`;
  ctx.lineWidth = 3;
  ctx.lineJoin = 'round';
  ctx.strokeStyle = '#120c20cc';
  ctx.strokeText(text, x, y);
  ctx.fillStyle = color;
  ctx.fillText(text, x, y);
}

function drawBar(x, y, w, ratio, color, h = 8) {
  ctx.fillStyle = '#0009';
  ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
  ctx.fillStyle = color;
  ctx.fillRect(x, y, w * clamp(ratio, 0, 1), h);
  ctx.fillStyle = '#ffffff2e';
  ctx.fillRect(x, y, w * clamp(ratio, 0, 1), h * 0.35);
}
