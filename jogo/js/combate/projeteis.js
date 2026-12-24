// Projéteis e ataques em área com aviso no chão.
function spawnShot(x, y, angle, dmg, fromPlayer, color, speed = fromPlayer ? 520 : 210) {
  const shot = {
    x, y, angle,
    vx: Math.cos(angle) * speed,
    vy: Math.sin(angle) * speed,
    dmg, fromPlayer, color,
    life: fromPlayer ? 0.8 : 3,
    kind: 'aliado',
  };
  shots.push(shot);
  return shot;
}

function updateProjectiles(dt) {
  for (const shot of shots) {
    shot.x += shot.vx * dt;
    shot.y += shot.vy * dt;
    shot.life -= dt;

    if (isWall(shot.x, shot.y)) {
      shot.life = 0;
      burst(shot.x, shot.y, shot.color, 4, 80);
    } else if (shot.fromPlayer) {
      const hit = enemies.find(e => e.hp > 0 && distTo(e, shot) < e.r + 8);
      if (hit) {
        shot.life = 0;
        damageEnemy(hit, shot.dmg, shot.kind);
      }
    } else if (distTo(player, shot) < player.r + 5) {
      shot.life = 0;
      hurtPlayer(shot.dmg);
      if (state !== 'play') return false;
    }
  }
  shots = shots.filter(shot => shot.life > 0);
  return true;
}

function spawnZone({ x, y, r, delay, dmg, fromPlayer }) {
  zones.push({ x, y, r, time: delay, delay, dmg, fromPlayer });
}

function updateZones(dt) {
  for (const zone of zones) {
    zone.time -= dt;
    if (zone.time > 0) continue;
    addEffect('fire', zone.x, zone.y, zone.r * 2.4, 0.4);
    shake = Math.max(shake, zone.fromPlayer ? 10 : 5);
    playSound('explosao');
    if (zone.fromPlayer) {
      for (const e of enemies) if (distTo(e, zone) < zone.r + e.r) damageEnemy(e, zone.dmg, 'magico');
    } else if (distTo(player, zone) < zone.r) {
      hurtPlayer(zone.dmg);
      if (state !== 'play') return false;
    }
  }
  zones = zones.filter(zone => zone.time > 0);
  return true;
}
