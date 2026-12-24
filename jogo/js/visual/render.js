// Monta o quadro: câmera, mundo ordenado por profundidade, luz e informações.
function resizeCanvas() {
  const dpr = devicePixelRatio || 1;
  viewW = innerWidth;
  viewH = innerHeight;
  canvas.width = viewW * dpr;
  canvas.height = viewH * dpr;
  // a área visível é parecida em qualquer tela: ninguém enxerga mais longe por ter monitor maior
  zoom = clamp(Math.max(viewW / 1280, viewH / 720), 0.8, 3);
}

function draw() {
  const dpr = devicePixelRatio || 1;
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';
  ctx.fillStyle = '#0d0919';
  ctx.fillRect(0, 0, viewW, viewH);
  if (!player || !map || state === 'menu') return;

  ctx.save();
  ctx.translate(viewW / 2, viewH / 2);
  ctx.scale(zoom, zoom);
  ctx.translate(-player.x + (rand() - 0.5) * shake, -player.y + (rand() - 0.5) * shake);
  drawWorld();
  ctx.restore();

  if (inMaze()) drawDarkness();

  // números e nomes ficam acima da escuridão
  ctx.save();
  ctx.translate(viewW / 2, viewH / 2);
  ctx.scale(zoom, zoom);
  ctx.translate(-player.x, -player.y);
  drawPortalLabels();
  drawNumbers();
  ctx.restore();

  drawHud();
}

function drawWorld() {
  if (nature) drawNatureGround();
  else drawFloorAndWalls();
  if (inVillage()) drawFountain();
  drawSpikes();
  drawPortals();
  drawWarnings();
  drawCorpses();
  drawGhosts();

  // quem está mais embaixo na tela é desenhado por cima
  const drawables = [{ y: player.y + 22, draw: drawPlayer }];
  collectScenery(drawables);
  for (const e of enemies) drawables.push({ y: e.y + e.r * 0.9, draw: () => drawEnemy(e) });
  for (const a of allies) drawables.push({ y: a.y + 18, draw: () => drawAlly(a) });
  drawables.sort((a, b) => a.y - b.y);
  for (const d of drawables) d.draw();

  if (inVillage()) drawVillageLife();
  drawShots();
  drawPlayerAuras();
  drawEffects();
}

// O mago carrega luz: longe dele o labirinto escurece
function drawDarkness() {
  const cx = viewW / 2;
  const cy = viewH / 2;
  const light = ctx.createRadialGradient(cx, cy, 170 * zoom, cx, cy, 620 * zoom);
  light.addColorStop(0, 'rgba(10,6,24,0)');
  const strength = theme.light ?? 1;
  light.addColorStop(0.6, `rgba(10,6,24,${0.42 * strength})`);
  light.addColorStop(1, `rgba(10,6,24,${0.8 * strength})`);
  ctx.fillStyle = light;
  ctx.fillRect(0, 0, viewW, viewH);
}
