// Paredes, movimento e busca de caminho.
const FLOW_INF = 999;
const CARDINAL_DIRS = [[1, 0], [-1, 0], [0, 1], [0, -1]];

const toTile = v => (v / TILE_SIZE) | 0;

function isWall(x, y) {
  return map[toTile(y)]?.[toTile(x)] !== 0;
}

function hitsWall(x, y, r) {
  return isWall(x - r, y - r) || isWall(x + r, y - r) || isWall(x - r, y + r) || isWall(x + r, y + r);
}

function moveEntity(entity, dx, dy) {
  const r = Math.min(entity.r, MAX_COLLISION_RADIUS);
  if (!hitsWall(entity.x + dx, entity.y, r)) entity.x += dx;
  if (!hitsWall(entity.x, entity.y + dy, r)) entity.y += dy;
}

// Empurra em passos curtos para não atravessar paredes
function pushEntity(entity, angle, distance) {
  const steps = Math.max(1, Math.ceil(distance / 10));
  for (let i = 0; i < steps; i++) {
    moveEntity(entity, (Math.cos(angle) * distance) / steps, (Math.sin(angle) * distance) / steps);
  }
}

function hasLineOfSight(a, b) {
  const steps = (distTo(a, b) / 20) | 0;
  for (let i = 1; i < steps; i++) {
    if (isWall(a.x + ((b.x - a.x) * i) / steps, a.y + ((b.y - a.y) * i) / steps)) return false;
  }
  return true;
}

// Distância de cada bloco até o jogador: os monstros descem esse "relevo"
function computeFlowField() {
  flow = map.map(row => row.map(() => FLOW_INF));
  const startX = toTile(player.x);
  const startY = toTile(player.y);
  if (flow[startY]?.[startX] === undefined) return;

  const queue = [[startX, startY]];
  flow[startY][startX] = 0;
  for (const [x, y] of queue) {
    const next = flow[y][x] + 1;
    for (const [dx, dy] of CARDINAL_DIRS) {
      const nx = x + dx;
      const ny = y + dy;
      if (map[ny]?.[nx] === 0 && flow[ny][nx] > next) {
        flow[ny][nx] = next;
        queue.push([nx, ny]);
      }
    }
  }
}

function walkToward(entity, target, speed) {
  let tx = target.x;
  let ty = target.y;

  if (target === player && flow && !hasLineOfSight(entity, player)) {
    const x = toTile(entity.x);
    const y = toTile(entity.y);
    let best = flow[y]?.[x] ?? FLOW_INF;
    let bx = x;
    let by = y;
    for (const [dx, dy] of CARDINAL_DIRS) {
      const value = flow[y + dy]?.[x + dx];
      if (value < best) {
        best = value;
        bx = x + dx;
        by = y + dy;
      }
    }

    // Alinha ao centro do bloco antes de virar, para não travar em quinas
    const cx = (x + 0.5) * TILE_SIZE;
    const cy = (y + 0.5) * TILE_SIZE;
    if (bx !== x || by !== y) {
      const offCenter = (bx !== x && Math.abs(entity.y - cy) > 6) || (by !== y && Math.abs(entity.x - cx) > 6);
      tx = offCenter ? cx : (bx + 0.5) * TILE_SIZE;
      ty = offCenter ? cy : (by + 0.5) * TILE_SIZE;
    }
  }

  const d = dist(tx - entity.x, ty - entity.y) || 1;
  moveEntity(entity, ((tx - entity.x) / d) * speed, ((ty - entity.y) / d) * speed);
}

function findNearestEnemy(origin, maxRange) {
  return enemies
    .filter(e => e.hp > 0 && distTo(e, origin) < maxRange && hasLineOfSight(origin, e))
    .sort((a, b) => distTo(a, origin) - distTo(b, origin))[0];
}

// Corpos não se atravessam: jogador, invocações e monstros se empurram
function separateBodies() {
  const bodies = [player, ...allies, ...enemies];
  for (let i = 0; i < bodies.length; i++) {
    for (let j = i + 1; j < bodies.length; j++) {
      const a = bodies[i];
      const b = bodies[j];
      const min = a.r + b.r;
      let dx = b.x - a.x;
      let dy = b.y - a.y;
      if (Math.abs(dx) >= min || Math.abs(dy) >= min) continue;
      let d = dist(dx, dy);
      if (d >= min) continue;
      const push = min - d;
      if (!d) {
        dx = rand() - 0.5;
        dy = rand() - 0.5;
        d = dist(dx, dy) || 1;
      }
      const ux = dx / d;
      const uy = dy / d;
      // o jogador nunca é empurrado; o outro corpo recua sozinho
      const share = a === player ? 1 : 0.5;
      if (a !== player) moveEntity(a, -ux * push * 0.5, -uy * push * 0.5);
      moveEntity(b, ux * push * share, uy * push * share);
    }
  }
}
