// Informações na tela: barras, habilidades, chefe, minimapa e botões de toque.
const PAUSE_BUTTON = () => ({ x: viewW - 30, y: 30, r: 18 });

function drawHud() {
  const w = isTouch ? 130 : 200;
  const hero = player.hero;
  drawBar(16, 16, w, player.hp / player.maxHp, '#e8485a', 16);
  drawText(`${Math.ceil(player.hp)} / ${Math.round(player.maxHp)}`, 16 + w / 2, 29, 14);
  drawBar(16, 38, w, player.mana / player.maxMana, '#4f7ff0', 12);
  drawText(String(Math.floor(player.mana)), 16 + w / 2, 49, 13);
  drawBar(16, 56, w, player.stamina / MAX_STAMINA, '#e5c23c', 6);
  drawBar(16, 68, w, hero.xp / xpToNext(hero.level), '#a77bff', 4);
  drawText(`Nível ${hero.level}${hero.points ? ` (${hero.points} ponto${hero.points > 1 ? 's' : ''} para usar)` : ''}`,
    16, 90, 15, 'left', hero.points ? '#ffd76a' : '#f1e8d8');

  const right = viewW - 58;
  drawText(inVillage() ? 'Arkaroti' : `Andar ${floor} de ${TOTAL_FLOORS}`, right, 28, 19, 'right');
  drawText(`${save.gold} de ouro`, right, 48, 16, 'right', '#ffd76a');
  if (inMaze()) drawMinimap();

  const pause = PAUSE_BUTTON();
  drawDisc(pause.x, pause.y, pause.r, '#261d42cc');
  ctx.fillStyle = '#f0b85a';
  ctx.fillRect(pause.x - 6, pause.y - 7, 4, 14);
  ctx.fillRect(pause.x + 2, pause.y - 7, 4, 14);

  drawBossBar();
  if (messageTimer > 0) {
    ctx.globalAlpha = clamp(messageTimer * 2, 0, 1);
    drawText(message, viewW / 2, isTouch ? viewH * 0.24 : viewH - 120, clamp(viewW / 26, 16, 24));
    ctx.globalAlpha = 1;
  }
  if (isTouch) drawTouchControls();
  else if (!inVillage()) drawSkillBar();
}

function drawBossBar() {
  const boss = enemies.filter(e => e.type > 1 && e.awake).sort((a, b) => b.type - a.type)[0];
  if (!boss) return;
  const w = Math.min(440, viewW - 40);
  const y = isTouch ? 112 : 40;
  drawText(boss.name, viewW / 2, y - 8, 20, 'center', '#ffd9b0');
  drawBar(viewW / 2 - w / 2, y, w, boss.hp / boss.maxHp, boss.furious ? '#ff3b3b' : '#b5364a', 12);
}

// ---------- Habilidades (computador) ----------
function getSkills() {
  const cdMult = player.skillCdMult * bonus('cd', 1);
  return [
    { key: 'Esq.', icon: 'fisico', cd: 0 },
    { key: 'Dir.', icon: ELEMENTS[elementIndex].icon, cd: 0, cost: player.magicCost },
    { key: 'R', icon: `especial${player.cls}`, cd: player.specialCd, max: SPECIAL_COOLDOWN * cdMult, cost: SPECIAL_COST },
    ...player.slots.map((slot, i) => ({
      key: 'QE'[i], icon: ITEMS[slot.id].icon, cd: slot.cd, max: ITEMS[slot.id].cd * cdMult,
    })),
    { key: 'F', icon: 'pocao', cd: 0, count: save.potions },
  ];
}

function drawSkillBar() {
  const skills = getSkills();
  const size = 46;
  const gap = 10;
  let x = viewW / 2 - (skills.length * (size + gap) - gap) / 2;
  const y = viewH - size - 28;
  for (const skill of skills) {
    ctx.fillStyle = '#17112acc';
    ctx.fillRect(x - 3, y - 3, size + 6, size + 6);
    drawSkillIcon(skill, x, y, size);
    ctx.strokeStyle = skill.cd > 0 ? '#584a86' : '#f0b85a';
    ctx.lineWidth = 2;
    ctx.strokeRect(x - 3, y - 3, size + 6, size + 6);
    drawText(skill.key, x + size / 2, y + size + 20, 14);
    x += size + gap;
  }
}

function drawSkillIcon(skill, x, y, size) {
  const img = sprite(`icones/${skill.icon}`);
  if (isReady(img)) {
    ctx.globalAlpha = player.mana < (skill.cost || 0) || skill.count === 0 ? 0.35 : 1;
    ctx.drawImage(img, x, y, size, size);
    ctx.globalAlpha = 1;
  }
  if (skill.count) drawText(String(skill.count), x + size - 7, y + size - 3, 16, 'center', '#ffd76a');
  if (skill.cd > 0) {
    const h = size * clamp(skill.cd / skill.max, 0, 1);
    ctx.fillStyle = '#0d0919b8';
    ctx.fillRect(x, y + size - h, size, h);
    drawText(String(Math.ceil(skill.cd)), x + size / 2, y + size / 2 + 6, 18);
  }
}

// ---------- Minimapa ----------
function drawMinimap() {
  const cell = isTouch ? 2.5 : 4;
  const x0 = viewW - 16 - mapW * cell;
  const y0 = 62;
  ctx.fillStyle = '#0d0919b0';
  ctx.fillRect(x0 - 3, y0 - 3, mapW * cell + 6, mapH * cell + 6);
  ctx.fillStyle = '#8b7cc0';
  for (let y = 0; y < mapH; y++) {
    for (let x = 0; x < mapW; x++) {
      if (explored[y][x] && !map[y][x]) ctx.fillRect(x0 + x * cell, y0 + y * cell, cell, cell);
    }
  }
  const dot = (o, color, r) => {
    const tx = toTile(o.x);
    const ty = toTile(o.y);
    if (explored[ty]?.[tx]) drawDisc(x0 + (o.x / TILE_SIZE) * cell, y0 + (o.y / TILE_SIZE) * cell, r, color);
  };
  for (const c of chests) if (c.openedAt === null) dot(c, '#ffd76a', 2.5);
  for (const p of portals) dot(p, '#7dffb0', 3);
  for (const e of enemies) if (e.awake) dot(e, '#ff5d6c', e.type > 1 ? 4 : 1.8);
  dot(player, '#fff', 3);
}

// ---------- Botões de toque ----------
function getTouchButtons() {
  if (inVillage()) return [{ x: viewW - 80, y: viewH - 80, r: 36, id: 'dash', label: 'Dash' }];
  const skills = getSkills();
  return [
    { x: viewW - 65, y: viewH - 80, r: 38, id: 'attack', skill: skills[0] },
    { x: viewW - 145, y: viewH - 145, r: 33, id: 'magic', skill: skills[1] },
    { x: viewW - 150, y: viewH - 60, r: 30, id: 'dash', label: 'Dash' },
    { x: viewW - 58, y: viewH - 172, r: 30, id: 'special', skill: skills[2] },
    ...player.slots.map((_, i) => ({
      x: viewW - 58 - i * 72, y: viewH - 246 + i * 20, r: 28, id: 'item', index: i, skill: skills[3 + i],
    })),
    { x: viewW - 222, y: viewH - 88, r: 26, id: 'potion', skill: skills.at(-1) },
  ];
}

function drawTouchControls() {
  for (const b of getTouchButtons()) {
    drawDisc(b.x, b.y, b.r, '#f0b85a40');
    if (b.label) drawText(b.label, b.x, b.y + 5, 14);
    else drawSkillIcon(b.skill, b.x - b.r * 0.65, b.y - b.r * 0.65, b.r * 1.3);
  }
  if (stick) {
    drawDisc(stick.ox, stick.oy, 44, '#ffffff1a');
    const d = Math.max(1, dist(stick.x - stick.ox, stick.y - stick.oy) / 40);
    drawDisc(stick.ox + (stick.x - stick.ox) / d, stick.oy + (stick.y - stick.oy) / d, 20, '#ffffff55');
  }
}
