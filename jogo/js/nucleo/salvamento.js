// Progresso gravado no navegador. As chaves são as mesmas da versão antiga,
// então ouro, itens e cinzas continuam valendo.
const save = loadSave();
let ashes = loadNumber('cinzas', 0, Infinity);
let elementIndex = loadNumber('elemento', 0, 3);

function readStorage(key) {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

function saveStorage(key, value) {
  try {
    localStorage.setItem(key, value);
  } catch {
    // Armazenamento bloqueado: o jogo funciona, só não grava
  }
}

function loadNumber(key, min, max) {
  const value = Math.floor(Number(readStorage(key)));
  return Number.isFinite(value) && value >= min && value <= max ? value : min;
}

function loadSave() {
  const base = {
    gold: 0,
    scrolls: [],  // pergaminhos comprados
    equipped: [], // pergaminhos levados para a torre
    gear: [],     // equipamentos comprados
    meal: false,
    potions: 0,
    unlocked: 1,  // andar mais alto liberado
    seenIntro: false,
    sound: true,
    heroes: [],
  };
  let data = {};
  try {
    data = JSON.parse(readStorage('vila') || '{}') || {};
  } catch {
    // Dados corrompidos: começa do zero
  }
  const merged = { ...base, ...data };
  merged.unlocked = clamp(Math.floor(merged.unlocked) || 1, 1, TOTAL_FLOORS + 1);
  merged.potions = clamp(Math.floor(merged.potions) || 0, 0, MAX_POTIONS);
  // um registro de nível para cada classe de mago
  merged.heroes = [0, 1, 2].map(i => ({
    level: 0, xp: 0, points: 0, attrs: [0, 0, 0, 0], ...merged.heroes?.[i],
  }));
  return merged;
}

function persist() {
  saveStorage('vila', JSON.stringify(save));
}
