// A torre: andares e a sala com as portas dos labirintos.
function enterTower(startFloorNumber) {
  if (save.meal) {
    player.maxHp += MEAL_HP;
    player.hp = player.maxHp;
    save.meal = false;
    persist();
  }
  floor = startFloorNumber;
  startFloor();
}

function startFloor() {
  // o chefe de cada andar só pode ser derrotado uma vez; depois o portão fica aberto
  bossLab = floor < save.unlocked ? -1 : (rand() * LABS_PER_FLOOR) | 0;
  floorThemes = shuffle(THEMES).slice(0, LABS_PER_FLOOR);
  clearedLabs = Array(LABS_PER_FLOOR).fill(false);
  hintedLabs = Array(LABS_PER_FLOOR).fill(false);
  enterHub();
  notify(bossLab < 0 ? `Andar ${floor}: o portão está aberto` : `Andar ${floor}: escolha um labirinto`);
}

function enterHub() {
  currentLab = HUB;
  theme = null;
  emptyMap(17, 10);
  resetRoom(8.5, 6);

  floorThemes.forEach((t, i) => {
    addPortal(2.5 + i * 3, 2.1, 'porta', clearedLabs[i] ? 'Explorado' : t.name, () => enterMaze(i), {
      disabled: clearedLabs[i],
      note: !clearedLabs[i] && hintedLabs[i] ? 'O guardião não está aqui' : '',
    });
  });
  addPortal(8.5, 8.4, 'saida', 'Voltar à vila', () => confirmLeaveTower(), { wait: true });
  if (bossLab < 0 && floor < TOTAL_FLOORS) {
    addPortal(14.5, 6.5, 'portao', `Subir ao andar ${floor + 1}`, climb);
  }
}

function climb() {
  floor++;
  healPlayer(player.maxHp * 0.5);
  startFloor();
}

// O chefe derrotado revela mais um labirinto sem o guardião
function revealHint() {
  const wrong = floorThemes.map((_, i) => i).filter(i => i !== bossLab && !clearedLabs[i] && !hintedLabs[i]);
  if (bossLab < 0 || !wrong.length) return '';
  const id = pick(wrong);
  hintedLabs[id] = true;
  return floorThemes[id].name;
}
