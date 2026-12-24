// Lojas, baú, conversas e porta da torre.
function openShop(title, intro, options, onPick, reopen) {
  state = 'shop';
  openOverlay(`<h2>${title}</h2>${intro}`);
  addOptions([...options, { title: 'Sair' }], i => {
    if (i === options.length) return closeOverlay();
    onPick(i);
    if (reopen) reopen();
  });
}

const goldLine = () => `<p>Seu ouro: <b>${save.gold}</b></p>`;

function pay(price) {
  if (save.gold < price) return false;
  save.gold -= price;
  playSound('moeda');
  return true;
}

function openScrolls() {
  const owned = id => save.scrolls.includes(id);
  const equipped = id => save.equipped.includes(id);
  openShop('Loja de Pergaminhos', `${goldLine()}<p class="apagado">Compre uma vez e leve até ${MAX_SLOTS} para a torre.</p>`,
    ITEMS.map((item, id) => ({
      title: item.name,
      desc: `${item.desc} (recarga ${item.cd}s)`,
      icon: item.icon,
      tag: equipped(id) ? 'equipado' : owned(id) ? 'guardado' : `${SCROLL_PRICE} de ouro`,
      disabled: !owned(id) && save.gold < SCROLL_PRICE,
    })),
    id => {
      if (!owned(id)) {
        if (pay(SCROLL_PRICE)) save.scrolls.push(id);
      } else if (equipped(id)) {
        save.equipped = save.equipped.filter(e => e !== id);
      } else {
        save.equipped = [...save.equipped, id].slice(-MAX_SLOTS);
      }
      player.slots = save.equipped.map(e => ({ id: e, cd: 0 }));
      persist();
    }, openScrolls);
}

function openGear() {
  const owned = id => save.gear.includes(id);
  openShop('Loja de Equipamentos', `${goldLine()}<p class="apagado">Equipamentos são permanentes e valem para todos os magos.</p>`,
    GEAR.map((g, id) => ({
      title: g.name, desc: g.desc, icon: g.icon,
      tag: owned(id) ? 'comprado' : `${g.price} de ouro`,
      disabled: owned(id) || save.gold < g.price,
    })),
    id => {
      if (owned(id) || !pay(GEAR[id].price)) return;
      save.gear.push(id);
      GEAR[id].apply(player);
      persist();
    }, openGear);
}

function openBar() {
  openShop('Bar da Vila', goldLine(), [{
    title: save.meal ? 'Ensopado servido' : 'Ensopado',
    desc: save.meal ? 'Vale para a próxima subida' : `+${MEAL_HP} de vida na próxima subida`,
    icon: 'ensopado',
    tag: save.meal ? '' : `${MEAL_PRICE} de ouro`,
    disabled: save.meal || save.gold < MEAL_PRICE,
  }], () => {
    if (pay(MEAL_PRICE)) save.meal = true;
    persist();
  }, openBar);
}

function openAlchemist() {
  const full = save.potions >= MAX_POTIONS;
  openShop('Alquimista', `${goldLine()}<p class="apagado">Você carrega ${save.potions} de ${MAX_POTIONS} poções. Na torre, beba com a tecla F.</p>`, [{
    title: 'Poção de vida',
    desc: `Recupera ${POTION_HEAL * 100}% da vida na hora`,
    icon: 'pocao',
    tag: full ? 'bolsa cheia' : `${POTION_PRICE} de ouro`,
    disabled: full || save.gold < POTION_PRICE,
  }], () => {
    if (pay(POTION_PRICE)) save.potions++;
    persist();
  }, openAlchemist);
}

function openChest() {
  openShop('Baú de elementos', '<p>O elemento equipado muda a sua magia.</p>',
    ELEMENTS.map((el, i) => ({
      title: el.name,
      desc: `${el.desc}<br><small>${ELEMENT_BONUS[player.cls][i].desc}</small>`,
      icon: el.icon,
      tag: i === elementIndex ? 'equipado' : '',
    })),
    i => {
      elementIndex = i;
      saveStorage('elemento', i);
    }, openChest);
}

// ---------- Conversas ----------
const portrait = path => `<div class="retrato" style="background-image:url('${assetUrl(path)}')"></div>`;

function openElder() {
  state = 'shop';
  openOverlay(`<div class="fala">${portrait('npcs/mage')}<div><h2>Ancião</h2><p>${pick(ELDER_LINES)}</p></div></div>`);
  addOptions([
    { title: 'Treinar atributos', icon: 'olho', tag: player.hero.points ? `${player.hero.points} para usar` : '' },
    { title: 'Conte a história da torre', icon: 'pergaminho' },
    { title: 'Sair' },
  ], i => [() => showAttributes(openElder), () => showIntro(openElder), closeOverlay][i]());
}

function openVillager() {
  state = 'shop';
  openOverlay(`<div class="fala">${portrait('npcs/villager')}<div><h2>Morador</h2><p>${pick(VILLAGER_LINES)}</p></div></div>`);
  addOptions([{ title: 'Conversar mais' }, { title: 'Sair' }], i => (i ? closeOverlay() : openVillager()));
}

// ---------- Porta da torre ----------
function openTowerDoor() {
  if (save.unlocked <= 1) return enterTower(1);
  const reachable = Math.min(save.unlocked, TOTAL_FLOORS);
  const floors = Array.from({ length: reachable }, (_, i) => i + 1).reverse();
  openShop('A Torre dos Labirintos', '<p>Os portões dos guardiões derrotados continuam abertos.</p>', [
    ...floors.map(n => ({
      title: `Andar ${n}`,
      desc: n < save.unlocked ? 'Guardião derrotado' : `Guardião: ${FLOOR_BOSSES[n - 1].name}`,
    })),
    { title: 'Recomeçar a torre', desc: 'Volta ao andar 1 com todos os guardiões vivos. Fecha os portões já abertos.' },
  ], i => {
    if (i < floors.length) return enterTower(floors[i]);
    save.unlocked = 1;
    persist();
    enterTower(1);
  });
}
