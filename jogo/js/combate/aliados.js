// Criaturas invocadas pelo jogador.
function spawnAlly(isDemon) {
  if (allies.length >= MAX_SUMMONS) allies.shift(); // a mais antiga sai
  const life = 20 + player.extra * 4;
  const ally = {
    x: player.x, y: player.y, r: isDemon ? 20 : 14,
    life, maxLife: life, isDemon, attackCd: 0, seed: rand() * 9,
  };
  // aparece ao lado do mago, sem nascer dentro da parede
  pushEntity(ally, rand() * Math.PI * 2, 36);
  allies.push(ally);
  burst(ally.x, ally.y, '#b48cff', 18, 130);
}

function updateAllies(dt) {
  allies = allies.filter(a => (a.life -= dt) > 0);
  for (const ally of allies) {
    ally.attackCd -= dt;
    const target = findNearestEnemy(ally, 280);
    if (target) {
      if (distTo(target, ally) > target.r + ally.r + 6) {
        walkToward(ally, target, 190 * dt);
      } else if (ally.attackCd <= 0) {
        ally.attackCd = 0.6;
        damageEnemy(target, player.dmg * (ally.isDemon ? 3 : 1), ally.isDemon ? 'magico' : 'aliado');
      }
    } else if (distTo(player, ally) > 45) {
      walkToward(ally, player, 260 * dt);
    }
  }
}
