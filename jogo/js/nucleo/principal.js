// Laço principal e inicialização.
let lastTime = 0;

function update(dt) {
  updateEffects(dt);
  shake = shake > 0.5 ? shake * 0.0001 ** dt : 0;
  if (hitStop > 0) {
    hitStop -= dt;
    return;
  }
  gameTime += dt;
  updateTimers(dt);
  updatePlayer(dt);

  if ((flowTimer -= dt) <= 0) {
    flowTimer = 0.25;
    computeFlowField();
    exploreAround();
  }

  updateWalkers(dt);
  if (updatePortals()) return;
  streamEnemies();
  updateAllies(dt);
  updateChests();
  updateSpikes();
  if (state !== 'play') return;
  if (!updateEnemies(dt) || !updateProjectiles(dt) || !updateZones(dt)) return;
  processDeaths();
  if (state === 'play') separateBodies();
}

function loop(now) {
  const dt = clamp((now - lastTime) / 1000, 0, 0.033);
  lastTime = now;
  if (state === 'play') update(dt);
  draw();
  requestAnimationFrame(loop);
}

resizeCanvas();
preloadCommonSprites();
showMainMenu();
requestAnimationFrame(loop);
