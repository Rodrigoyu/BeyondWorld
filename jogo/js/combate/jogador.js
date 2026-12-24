// Movimento, mira e recursos do jogador.
const PLAYER_TIMERS = [
  'attackCd', 'magicCd', 'specialCd', 'dashCd', 'dashTime', 'invuln', 'shield', 'hurtTime', 'actTime', 'swing', 'wave',
];

function updateTimers(dt) {
  for (const key of PLAYER_TIMERS) player[key] = Math.max(0, player[key] - dt);
  for (const slot of player.slots) slot.cd = Math.max(0, slot.cd - dt);
  player.stamina = Math.min(MAX_STAMINA, player.stamina + STAMINA_REGEN * dt);
  messageTimer -= dt;
}

function readMovement() {
  if (stick) return [(stick.x - stick.ox) / 40, (stick.y - stick.oy) / 40];
  return [
    (keys.d || keys.arrowright ? 1 : 0) - (keys.a || keys.arrowleft ? 1 : 0),
    (keys.s || keys.arrowdown ? 1 : 0) - (keys.w || keys.arrowup ? 1 : 0),
  ];
}

function updatePlayer(dt) {
  let [ix, iy] = readMovement();
  // dash parado vai na direção em que o mago está virado
  if (player.dashTime > 0 && !ix && !iy) {
    ix = Math.cos(player.angle);
    iy = Math.sin(player.angle);
  }
  const len = Math.max(1, dist(ix, iy));
  const speed = player.spd * speedMult() * (player.dashTime > 0 ? 3.5 : 1) * dt;
  moveEntity(player, (ix / len) * speed, (iy / len) * speed);

  aimPlayer(ix, iy);

  const attacking = mouse.left || keys.j;
  const casting = mouse.right || keys.k;
  if (attacking && !inVillage() && player.attackCd <= 0) performAttack();
  if (casting && !inVillage()) performMagic();

  player.moving = !!(ix || iy);
  player.dx = ix;
  player.dy = iy;
  player.calm = !player.moving && !attacking && !casting;
  player.mana = Math.min(player.maxMana, player.mana + player.manaRegen * (player.calm ? 3.5 : 1) * dt);

  if (player.dashTime > 0) addGhost();
  updateFireAura(dt);
}

function aimPlayer(ix, iy) {
  if (!isTouch && usingMouse) {
    player.angle = Math.atan2(mouse.y - viewH / 2, mouse.x - viewW / 2);
    return;
  }
  // toque ou só teclado: mira sozinho no inimigo mais próximo
  const target = findNearestEnemy(player, 400);
  if (target) player.angle = angleTo(player, target);
  else if (ix || iy) player.angle = Math.atan2(iy, ix);
}

// Arcanista de fogo: chamas em volta ferem quem se aproxima
let auraTimer = 0;
function updateFireAura(dt) {
  const radius = bonus('aura', 0);
  if (!radius || inVillage() || (auraTimer -= dt) > 0) return;
  auraTimer = 0.5;
  for (const e of enemies) {
    if (distTo(e, player) < radius + e.r) damageEnemy(e, player.dmg * 0.35 * magicMult(), 'puro');
  }
}
