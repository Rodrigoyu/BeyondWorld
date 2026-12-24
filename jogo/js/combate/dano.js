// Regras de dano, cura, experiência e morte.

// Atributos: pontos ganhos por nível, na ordem de ATTRIBUTES
const attr = i => player.hero.attrs[i];
const speedMult = () => (1 + attr(0) * 0.02) * bonus('spd', 1);
const attackCooldown = () => (player.cd / (1 + attr(0) * 0.02)) * bonus('atk', 1);
const physicalMult = () => 1 + attr(1) * 0.08;
const magicMult = () => (1 + attr(2) * 0.08) * bonus('dmg', 1);
const damageTaken = () => 0.96 ** attr(3) * player.armor * bonus('def', 1);

// kind: 'fisico' (gera mana), 'magico' (aplica o elemento), 'aliado' (zumbi) ou 'puro' (armadilhas)
function damageEnemy(e, base, kind) {
  if (e.hp <= 0) return;
  let dmg = base;
  if (kind === 'fisico') dmg *= physicalMult();
  if (kind === 'magico' || kind === 'aliado') dmg *= magicMult();

  const crit = kind !== 'puro' && rand() < player.crit;
  if (crit) dmg *= 2;

  e.hp -= dmg;
  e.awake = true;
  e.flash = 0.12;
  addNumber(e.x, e.y - e.size * 0.45, String(Math.round(dmg)), crit ? '#ffd23d' : '#fff', crit ? 24 : 17);
  addEffect('hit', e.x, e.y - e.size * 0.2, 46 + e.r, 0.22);
  playSound('acerto');

  if (kind === 'fisico') {
    player.mana = Math.min(player.maxMana, player.mana + player.manaGain);
    if (bonus('leechHit', 0)) healPlayer(bonus('leechHit', 0), false);
  }
  if (kind === 'magico') {
    applyElement(e);
    const splash = bonus('splash', 0);
    if (splash) {
      for (const other of enemies) {
        if (other !== e && distTo(other, e) < splash + other.r) damageEnemy(other, base * 0.4 * magicMult(), 'puro');
      }
      addRing(e.x, e.y, splash, ELEMENTS[elementIndex].color);
    }
  }
}

function applyElement(e) {
  const weak = e.type === 3 ? 0.35 : 1; // o guardião resiste a controle
  ELEMENTS[elementIndex].apply(e);
  e.root = Math.max(e.root, bonus('root', 0) * weak);
  e.slow = Math.max(e.slow, bonus('slow', 0));
  burst(e.x, e.y - 10, ELEMENTS[elementIndex].color, 5, 110);
}

function healPlayer(amount, show = true) {
  const healed = Math.min(player.maxHp - player.hp, amount);
  if (healed <= 0) return;
  player.hp += healed;
  if (!show) return;
  addNumber(player.x, player.y - 60, `+${Math.round(healed)}`, '#8dff7a', 18);
  for (let i = 0; i < 12; i++) {
    addParticle(player.x + rand() * 40 - 20, player.y + rand() * 20 - 5, 0, -50 - rand() * 50, 0.9, '#8dff7a', 4);
  }
}

function hurtPlayer(base) {
  if (state !== 'play') return;
  if (player.dashTime > 0 && !player.dodged) {
    player.dodged = true;
    player.mana = Math.min(player.maxMana, player.mana + 15);
    notify('Esquiva perfeita! +15 de mana');
  }
  if (player.invuln > 0) return;

  const dmg = base * damageTaken();
  shake = 8;
  player.hp = Math.max(0, player.hp - dmg);
  player.invuln = 0.5;
  player.hurtTime = 0.2;
  addNumber(player.x, player.y - 56, `-${Math.round(dmg)}`, '#ff6b6b', 20);
  burst(player.x, player.y - 10, '#ff5d6c', 10, 160);
  playSound('ferido');
  if (player.hp <= 0) onPlayerDeath();
}

function onPlayerDeath() {
  const reward = 4 + floor * 3;
  ashes += reward;
  saveStorage('cinzas', ashes);
  const lostGold = Math.ceil(save.gold / 2);
  save.gold -= lostGold;
  persist();
  playSound('derrota');
  showDefeat(reward, lostGold);
}

function gainXp(amount) {
  const hero = player.hero;
  hero.xp += amount;
  while (hero.xp >= xpToNext(hero.level)) {
    hero.xp -= xpToNext(hero.level);
    hero.level++;
    hero.points++;
    player.maxHp += HP_PER_LEVEL;
    healPlayer(player.maxHp * 0.2);
    addEffect('levelup', player.x, player.y + 26, 90, 0.7);
    notify(`Nível ${hero.level}! 1 ponto de atributo (tecla C)`);
    playSound('nivel');
  }
}

function processDeaths() {
  const dead = enemies.filter(e => e.hp <= 0).sort((a, b) => a.type - b.type);
  if (!dead.length) return;
  enemies = enemies.filter(e => e.hp > 0);
  for (const enemy of dead) if (state === 'play') onEnemyKilled(enemy);
}

function onEnemyKilled(enemy) {
  const spec = ENEMY_TYPES[enemy.type];
  const mult = 1 + (floor - 1) * 0.25;
  save.gold += Math.round(spec.gold * mult);
  player.mana = Math.min(player.maxMana, player.mana + 10);
  healPlayer(player.leech + bonus('leechKill', 0), false);
  addCorpse(enemy);
  playSound('morte');
  gainXp(Math.round(spec.xp * mult));
  persist();

  if (enemy.type === 2) onChiefKilled(enemy);
  if (enemy.type === 3) onFloorBossKilled();
}

function onChiefKilled(enemy) {
  shots = [];
  zones = [];
  shake = 14;
  chooseItem(() => chooseBoon(() => {
    if (currentLab === bossLab) {
      const [bx, by] = findBossSpawn(enemy.x, enemy.y);
      player.invuln = Math.max(player.invuln, 1.5);
      const boss = spawnEnemy(bx, by, 3);
      shake = 18;
      playSound('chefe');
      notify(`${boss.name} despertou!`);
      return;
    }
    clearedLabs[currentLab] = true;
    const hint = revealHint();
    addPortal(enemy.x / TILE_SIZE, enemy.y / TILE_SIZE, 'saida', 'Voltar', enterHub, { wait: true });
    notify(hint ? `Pista: risque do mapa ${hint}` : 'O guardião não está aqui');
  }));
}

function onFloorBossKilled() {
  enemies = [];
  dormant = [];
  shots = [];
  zones = [];
  shake = 20;
  save.unlocked = Math.max(save.unlocked, floor + 1);
  persist();
  if (floor === TOTAL_FLOORS) showVictory();
  else chooseBoon(climb);
}

function findBossSpawn(x, y) {
  if (dist(x - player.x, y - player.y) >= 120) return [x, y];
  const base = Math.atan2(y - player.y, x - player.x);
  for (const radius of [150, 110, 70]) {
    for (let k = 0; k < 8; k++) {
      const a = base + (k * Math.PI) / 4;
      const nx = player.x + Math.cos(a) * radius;
      const ny = player.y + Math.sin(a) * radius;
      if (!hitsWall(nx, ny, MAX_COLLISION_RADIUS)) return [nx, ny];
    }
  }
  return [x, y];
}
