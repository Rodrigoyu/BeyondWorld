// Golpe físico, magia, especial, dash e itens.

// Combo: golpe, golpe e finalizador (mais dano, área e empurrão)
const COMBO = [
  { dmg: 1, arc: 1.2, reach: 0, push: 10, lunge: 8, stop: 0.04, shake: 3 },
  { dmg: 1, arc: 1.2, reach: 0, push: 10, lunge: 8, stop: 0.04, shake: 3 },
  { dmg: 1.45, arc: 2.2, reach: 14, push: 36, lunge: 18, stop: 0.09, shake: 9 },
];

// Acerta tudo dentro do arco e devolve quem foi atingido
function dealMelee(range, arc, dmg, kind) {
  const targets = enemies.filter(e => {
    const a = angleTo(player, e) - player.angle;
    const diff = Math.abs(Math.atan2(Math.sin(a), Math.cos(a)));
    return e.hp > 0 && distTo(e, player) < range + e.r && diff <= arc && hasLineOfSight(player, e);
  });
  for (const e of targets) damageEnemy(e, dmg, kind);
  return targets;
}

function performAttack() {
  const cooldown = attackCooldown();
  const chained = gameTime - player.lastAttack < cooldown + 0.45;
  player.combo = chained ? (player.combo + 1) % COMBO.length : 0;
  player.lastAttack = gameTime;
  const step = COMBO[player.combo];
  const finisher = player.combo === 2;

  player.attackCd = cooldown * (finisher ? 1.6 : 0.8);
  player.actTime = 0.18;
  player.pose = 1;
  player.swing = 0.15;
  player.isSpin = false;
  pushEntity(player, player.angle, step.lunge);
  playSound('golpe');

  const reach = 40 + step.reach + player.extra * 10;
  const hits = dealMelee(reach, step.arc, player.dmg * player.physical * 0.85 * step.dmg, 'fisico');
  addEffect('slash', player.x + Math.cos(player.angle) * 26, player.y - 8 + Math.sin(player.angle) * 26,
    (finisher ? 150 : 104) + player.extra * 14, 0.16, player.angle + Math.PI);

  for (const e of hits) {
    pushEntity(e, angleTo(player, e), e.type > 1 ? step.push * 0.2 : step.push);
    if (finisher && e.type < 2) e.windup = 0; // o finalizador interrompe o ataque
    hitStop = step.stop;
    shake = Math.max(shake, step.shake);
  }
}

function spendMana(cost) {
  if (player.mana < cost) {
    notify('Mana insuficiente');
    return false;
  }
  player.mana -= cost;
  return true;
}

function performMagic() {
  if (player.magicCd > 0 || state !== 'play' || !spendMana(player.magicCost)) return;
  player.magicCd = 0.45 * bonus('cd', 1);
  player.actTime = 0.3;
  player.pose = 2;
  playSound('magia');

  if (player.cls === 0) {
    player.wave = 0.25;
    dealMelee(190, 1, player.dmg * 1.8, 'magico');
  } else if (player.cls === 1) {
    const halfSpread = 2 + player.extra;
    for (let i = -halfSpread; i <= halfSpread; i++) {
      const orb = spawnShot(player.x, player.y, player.angle + i * 0.14, player.dmg * 0.9, true, ELEMENTS[elementIndex].color);
      orb.kind = 'magico';
    }
  } else {
    spawnAlly(true);
  }
}

function performSpecial() {
  if (!player || state !== 'play' || inVillage()) return;
  if (player.specialCd > 0) {
    notify(`Especial pronto em ${Math.ceil(player.specialCd)}s`);
    return;
  }
  if (!spendMana(SPECIAL_COST)) return;
  player.specialCd = SPECIAL_COOLDOWN * player.skillCdMult * bonus('cd', 1);
  player.actTime = 0.3;
  player.pose = 2;
  player.invuln = Math.max(player.invuln, 0.6);
  shake = 16;

  if (player.cls === 0) {
    for (const e of enemies) {
      if (distTo(e, player) < 230 + e.r) {
        damageEnemy(e, player.dmg * 5, 'magico');
        pushEntity(e, angleTo(player, e), e.type > 1 ? 15 : 60);
      }
    }
    for (let i = 0; i < 9; i++) {
      const a = (i * Math.PI * 2) / 8;
      const r = i === 8 ? 0 : 130;
      addEffect('fire', player.x + Math.cos(a) * r, player.y + Math.sin(a) * r, 170, 0.45);
    }
    addRing(player.x, player.y, 230, ELEMENTS[elementIndex].color);
    playSound('explosao');
  } else if (player.cls === 1) {
    strikeEnemies(8, player.dmg * 5);
  } else {
    for (let i = 0; i < MAX_SUMMONS; i++) spawnAlly(true);
    healPlayer(player.maxHp * 0.3);
    burst(player.x, player.y, '#b48cff', 40, 260);
    playSound('chefe');
  }
}

// Raios nos inimigos mais próximos (especial do Arcanista e Corrente de Raios)
function strikeEnemies(count, dmg) {
  const targets = enemies
    .filter(e => e.hp > 0 && distTo(e, player) < 480)
    .sort((a, b) => distTo(a, player) - distTo(b, player))
    .slice(0, count);
  for (const e of targets) {
    addEffect('lightning', e.x, e.y + e.r, 110, 0.35);
    damageEnemy(e, dmg, 'magico');
  }
  playSound('raio');
}

function performDash() {
  if (!player || player.dashCd > 0 || state !== 'play') return;
  if (!inVillage()) { // na vila o dash é livre
    if (player.stamina < DASH_COST) {
      notify('Sem estamina');
      return;
    }
    player.stamina -= DASH_COST;
  }
  player.dashCd = 0.3;
  player.dodged = false;
  player.dashTime = 0.15;
  player.invuln = Math.max(player.invuln, 0.3);
  playSound('dash');
}

function usePotion() {
  if (!player || state !== 'play' || inVillage()) return;
  if (!save.potions) return notify('Sem poções: compre no Alquimista');
  if (player.hp >= player.maxHp) return notify('A vida já está cheia');
  save.potions--;
  persist();
  healPlayer(player.maxHp * POTION_HEAL);
  playSound('cura');
}

function useItemSlot(index) {
  if (!player || state !== 'play' || inVillage()) return;
  const slot = player.slots[index];
  if (!slot || slot.cd > 0) return;
  slot.cd = ITEMS[slot.id].cd * player.skillCdMult * bonus('cd', 1);
  ITEMS[slot.id].use();
}
