// O que todas as salas têm em comum: limpar, criar mapa e usar portais.
function emptyMap(w, h) {
  mapW = w;
  mapH = h;
  map = Array.from({ length: h }, (_, y) =>
    Array.from({ length: w }, (_, x) => (x && y && x < w - 1 && y < h - 1 ? 0 : 1))
  );
}

function resetRoom(tileX, tileY) {
  player.x = tileX * TILE_SIZE;
  player.y = tileY * TILE_SIZE;
  enemies = [];
  dormant = [];
  shots = [];
  zones = [];
  allies = [];
  portals = [];
  chests = [];
  spikes = [];
  explored = null;
  nature = null;
  walkers = [];
  hitStop = 0;
  flowTimer = 0;
  clearEffects();
  closeOverlay();
}

// kind: 'porta', 'saida', 'portao', 'loja' ou 'npc'
// wait: só ativa depois que o jogador se afasta e volta
function addPortal(tileX, tileY, kind, label, action, extra = {}) {
  const portal = {
    x: tileX * TILE_SIZE, y: tileY * TILE_SIZE, kind, label, action, wait: false, disabled: false, ...extra,
  };
  portals.push(portal);
  return portal;
}

function updatePortals() {
  for (const portal of portals) {
    const d = distTo(portal, player);
    if (portal.wait) {
      if (d >= 48) portal.wait = false;
      continue;
    }
    if (!portal.disabled && d < 30) {
      portal.wait = true;
      portal.action();
      return true;
    }
  }
  return false;
}
