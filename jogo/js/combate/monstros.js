// Criação e comportamento dos monstros e chefes.
const MAX_ENEMIES_FOR_SUMMON = 12;

function enemyVariant(type, forcedTheme) {
  if (type === 3) return FLOOR_BOSSES[floor - 1];
  const t = forcedTheme || theme;
  return [t.melee, t.ranged, t.chief][type];
}

function spawnEnemy(x, y, type, forcedTheme) {
  const spec = ENEMY_TYPES[type];
  const v = enemyVariant(type, forcedTheme);
  const hp = spec.hp * (v.hp ?? 1) * (1 + (floor - 1) * HP_PER_FLOOR);
  const enemy = {
    x, y, type,
    sprite: v.sprite,
    name: v.name || '',
    patterns: v.patterns || [],
    shotColor: v.shot || '#ff5d8f',
    minion: v.minion,
    hp, maxHp: hp,
    r: spec.r,
    size: spec.size * (v.size ?? 1),
    spd: spec.spd * (v.spd ?? 1),
    dmg: spec.dmg * (v.dmg ?? 1) * (1 + (floor - 1) * DMG_PER_FLOOR),
    timer: 2, shotsFired: 0,
    windup: 0, rest: 0, charge: 0, spiral: 0, spiralTick: 0, chargeAngle: 0,
    burn: 0, burnTick: 0, slow: 0, ice: 0, root: 0,
    flash: 0, angle: Math.PI / 2, moving: false, furious: false,
    seed: rand() * 9,
    awake: type === 3,
  };
  loadMonsterSprite(v.sprite);
  enemies.push(enemy);
  return enemy;
}

// Acorda os monstros próximos e guarda os distantes (o guardião nunca dorme)
function streamEnemies() {
  const waking = dormant.filter(e => distTo(e, player) < WAKE_RANGE);
  const sleeping = enemies.filter(e => e.type !== 3 && distTo(e, player) > SLEEP_RANGE);
  if (!waking.length && !sleeping.length) return;
  for (const e of sleeping) e.awake = false;
  enemies = enemies.filter(e => !sleeping.includes(e)).concat(waking);
  dormant = dormant.filter(e => !waking.includes(e)).concat(sleeping);
}

const meleeReach = e => e.r + player.r + 30;
const windupTime = e => (e.type > 1 ? 0.7 : 0.5);
const castTime = e => (e.type === 3 ? 0.8 : 0.5);
const isCasting = e => e.type > 0 && e.awake && e.timer < castTime(e);

function updateEnemies(dt) {
  const count = enemies.length; // quem nascer agora só age no próximo quadro
  for (let i = 0; i < count; i++) {
    const e = enemies[i];
    if (e.hp > 0) updateEnemy(e, dt);
    if (state !== 'play') return false;
  }
  return true;
}

function updateEnemy(e, dt) {
  e.flash = Math.max(0, e.flash - dt);
  e.slow = Math.max(0, e.slow - dt);
  e.root = Math.max(0, e.root - dt);
  e.rest = Math.max(0, e.rest - dt);
  e.moving = false;
  updateBurn(e, dt);
  if (e.ice > 0) {
    e.ice -= dt;
    return;
  }

  const d = distTo(player, e);
  if (!e.awake) {
    e.awake = d < 330 && hasLineOfSight(e, player);
    return;
  }

  if (e.charge > 0) return updateCharge(e, dt);
  if (e.spiral > 0) return updateSpiral(e, dt);
  if (!e.windup) e.angle = angleTo(e, player);

  // golpe corpo a corpo: avisa no chão e só depois acerta
  if (e.windup > 0) {
    e.windup = Math.max(0, e.windup - dt);
    if (!e.windup) {
      e.rest = 0.8;
      if (distTo(player, e) < meleeReach(e)) hurtPlayer(e.dmg);
    }
    return;
  }
  if (!e.rest && d < meleeReach(e) - 8) {
    e.windup = windupTime(e);
    return;
  }

  e.timer -= dt * (e.furious ? 1.35 : 1);
  const keepsDistance = e.type === 1 && d <= 230 && hasLineOfSight(e, player);
  if (!isCasting(e) && !keepsDistance && !e.root) {
    walkToward(e, player, e.spd * dt * (e.slow > 0 ? 0.5 : 1));
    e.moving = true;
  }

  if (e.type > 0 && e.timer <= 0) {
    if (e.type === 1) archerShot(e);
    else chiefAttack(e);
  }
}

function updateBurn(e, dt) {
  if (e.burn <= 0) return;
  e.burn -= dt;
  e.burnTick += player.dmg * 0.5 * magicMult() * dt;
  addParticle(e.x + rand() * e.r * 2 - e.r, e.y, 0, -60, 0.4, '#ff9a3d', 4);
  if (e.burnTick > 4 || e.burn <= 0) {
    damageEnemy(e, e.burnTick, 'puro');
    e.burnTick = 0;
  }
}

function archerShot(e) {
  e.timer = 2;
  if (hasLineOfSight(e, player)) spawnShot(e.x, e.y, angleTo(e, player), e.dmg, false, e.shotColor);
}

// ---------- Ataques dos chefes ----------
const PATTERNS = {
  anel: e => {
    const count = e.type === 3 ? 14 : 8;
    for (let j = 0; j < count; j++) {
      spawnShot(e.x, e.y, (j * Math.PI * 2) / count + e.shotsFired * 0.3, e.dmg * 0.7, false, e.shotColor);
    }
  },
  leque: e => {
    const half = e.type === 3 ? 3 : 2;
    for (let j = -half; j <= half; j++) {
      spawnShot(e.x, e.y, angleTo(e, player) + j * 0.2, e.dmg * 0.6, false, e.shotColor, 280);
    }
  },
  espiral: e => {
    e.spiral = e.type === 3 ? 24 : 14;
    e.spiralTick = 0;
  },
  investida: e => {
    e.charge = 0.55;
    e.chargeAngle = angleTo(e, player);
    playSound('dash');
  },
  invocar: e => {
    if (enemies.length > MAX_ENEMIES_FOR_SUMMON) return PATTERNS.anel(e);
    for (let j = 0; j < 2; j++) {
      const minion = spawnEnemy(e.x, e.y, 0, e.minion === undefined ? theme : THEMES[e.minion]);
      minion.awake = true;
      pushEntity(minion, rand() * Math.PI * 2, 60);
      burst(minion.x, minion.y, e.shotColor, 14, 130);
    }
  },
  chuva: e => {
    const count = e.type === 3 ? 6 : 4;
    for (let j = 0; j < count; j++) {
      const spread = j ? 190 : 0; // o primeiro cai exatamente no jogador
      spawnZone({
        x: player.x + (rand() - 0.5) * 2 * spread,
        y: player.y + (rand() - 0.5) * 2 * spread,
        r: 62, delay: 0.9 + j * 0.15, dmg: e.dmg * 0.7, fromPlayer: false,
      });
    }
  },
};

function chiefAttack(e) {
  e.timer = e.type === 3 ? 2.2 : 2.6;
  if (!e.furious && e.hp < e.maxHp / 2) {
    e.furious = true;
    shake = 10;
    burst(e.x, e.y, '#ff4d4d', 30, 240);
    notify(`${e.name} ficou furioso!`);
    playSound('chefe');
  }
  PATTERNS[e.patterns[e.shotsFired % e.patterns.length]](e);
  e.shotsFired++;
}

function updateCharge(e, dt) {
  e.charge -= dt;
  e.angle = e.chargeAngle;
  e.moving = true;
  if (!e.root) pushEntity(e, e.chargeAngle, 520 * dt);
  addParticle(e.x, e.y + e.r * 0.6, 0, -20, 0.4, '#cbbfae', 7);
  if (distTo(e, player) < e.r + player.r + 6) hurtPlayer(e.dmg * 0.8);
}

function updateSpiral(e, dt) {
  e.spiralTick -= dt;
  if (e.spiralTick > 0) return;
  e.spiralTick = 0.07;
  e.spiral--;
  const a = e.spiral * 0.42 + e.shotsFired;
  spawnShot(e.x, e.y, a, e.dmg * 0.5, false, e.shotColor);
  spawnShot(e.x, e.y, a + Math.PI, e.dmg * 0.5, false, e.shotColor);
}
