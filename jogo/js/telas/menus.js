// Menu principal, história, pausa, atributos, prêmios e fim de jogo.
function showMainMenu() {
  state = 'menu';
  player = null;
  openOverlay(`
    <h1>A Torre dos Labirintos</h1>
    <p class="centro">Escolha seu mago</p>
  `, { wide: true });

  addOptions(CLASSES.map((c, i) => ({
    title: c.name,
    desc: `${c.desc}<span class="atributos">Agilidade ${heroStat(i, 0)}, Físico ${heroStat(i, 1)}, Mágico ${heroStat(i, 2)}, Defesa ${heroStat(i, 3)}</span>`,
    html: `<div class="mago" style="background-image:url('${assetUrl(c.sprite)}')"></div>`,
    tag: `Nível ${save.heroes[i].level}`,
  })), startWithClass, { grid: true });

  addOptions([
    { title: 'História', icon: 'pergaminho' },
    { title: 'Como jogar', icon: 'mapa' },
  ], i => (i ? showHelp(showMainMenu) : showIntro(showMainMenu)));

  overlay.firstElementChild.insertAdjacentHTML('beforeend', `
    <p class="centro apagado">Cinzas de tentativas passadas: <b>+${ashes} de vida</b></p>
    <p class="centro"><small>Arte: Assets by Nika Studio (nikastudio.itch.io), catacumbas por Szadi art, floresta do pacote TopDownFantasy</small></p>
  `);
}

const heroStat = (cls, i) => CLASSES[cls].base[i] + save.heroes[cls].attrs[i];

function startWithClass(index) {
  if (save.seenIntro) return startRun(index);
  save.seenIntro = true;
  persist();
  showIntro(() => showHelp(() => startRun(index)));
}

function showIntro(after) {
  openOverlay(`<h2>A torre</h2>${INTRO.map(p => `<p>${p}</p>`).join('')}`);
  addOptions([{ title: 'Continuar' }], after);
}

function showHelp(after) {
  openOverlay(`
    <h2>Como jogar</h2>
    <p><b>WASD</b> ou setas: andar. <b>Mouse</b>: mirar.</p>
    <p><b>Botão esquerdo</b> (ou J): golpe físico. O terceiro golpe seguido é mais forte. Golpes recarregam mana.</p>
    <p><b>Botão direito</b> (ou K): magia do elemento equipado.</p>
    <p><b>R</b>: habilidade especial da classe (${SPECIAL_COST} de mana, recarga de ${SPECIAL_COOLDOWN}s).</p>
    <p><b>Espaço</b> ou <b>Shift</b>: dash. Atravessar um golpe na hora certa devolve mana.</p>
    <p><b>Q</b> e <b>E</b>: pergaminhos equipados. <b>F</b>: poção de vida. <b>C</b>: atributos. <b>Esc</b>: pausa.</p>
    <p>Parado, sem atacar, a mana volta mais rápido. Círculos vermelhos no chão avisam onde o golpe vai cair.</p>
    <p class="apagado">No celular, arraste o dedo na esquerda para andar e use os botões da direita. A mira é automática.</p>
  `);
  addOptions([{ title: 'Entendi' }], after);
}

// ---------- Pausa e atributos ----------
function showPause() {
  if (!player || (state !== 'play' && state !== 'pause')) return;
  state = 'pause';
  openOverlay('<h2>Pausa</h2>');
  const inTower = !inVillage();
  const options = [
    { title: 'Continuar', run: closeOverlay },
    { title: 'Atributos', icon: 'olho', tag: player.hero.points ? `${player.hero.points} para usar` : '', run: () => showAttributes(showPause) },
    { title: 'Como jogar', icon: 'mapa', run: () => showHelp(showPause) },
    { title: `Som: ${save.sound ? 'ligado' : 'desligado'}`, run: () => { save.sound = !save.sound; persist(); showPause(); } },
    ...(inTower ? [{ title: 'Voltar à vila', desc: 'Você perde as bênçãos desta subida', run: () => startRun(player.cls) }] : []),
    { title: 'Trocar de mago', desc: inTower ? 'Você perde as bênçãos desta subida' : '', run: showMainMenu },
  ];
  addOptions(options, i => options[i].run());
}

function showAttributes(after = closeOverlay) {
  if (!player) return;
  state = 'pause';
  const hero = player.hero;
  openOverlay(`
    <h2>${player.name}, nível ${hero.level}</h2>
    <p>Experiência: ${hero.xp} de ${xpToNext(hero.level)}. Pontos para distribuir: <b>${hero.points}</b></p>
    <p class="apagado">Cada nível dá 1 ponto e +${HP_PER_LEVEL} de vida. Os pontos são permanentes.</p>
  `);
  addOptions([
    ...ATTRIBUTES.map((a, i) => ({
      title: a.name, desc: a.desc, icon: a.icon, tag: String(heroStat(player.cls, i)), disabled: !hero.points,
    })),
    { title: 'Voltar' },
  ], i => {
    if (i === ATTRIBUTES.length) return after();
    hero.points--;
    hero.attrs[i]++;
    persist();
    showAttributes(after);
  });
}

function confirmLeaveTower() {
  state = 'pause';
  openOverlay('<h2>Voltar à vila?</h2><p>As bênçãos e os itens encontrados nesta subida serão perdidos. Ouro, nível e andares liberados ficam.</p>');
  addOptions([{ title: 'Ficar na torre' }, { title: 'Voltar à vila' }], i => (i ? startRun(player.cls) : closeOverlay()));
}

// ---------- Prêmios ----------
function chooseItem(after) {
  state = 'pick';
  const available = ITEMS.map((_, id) => id).filter(id => !player.slots.some(slot => slot.id === id));
  const options = shuffle(available).slice(0, 3);

  const openList = () => {
    openOverlay('<h2>Escolha um item</h2>');
    addOptions([
      ...options.map(id => ({ title: ITEMS[id].name, desc: ITEMS[id].desc, icon: ITEMS[id].icon, tag: `${ITEMS[id].cd}s` })),
      { title: 'Ficar como estou' },
    ], i => {
      if (i === options.length) return after();
      const item = { id: options[i], cd: 0 };
      if (player.slots.length < MAX_SLOTS) {
        player.slots.push(item);
        return after();
      }
      openOverlay(`<h2>Trocar qual item por ${ITEMS[item.id].name}?</h2>`);
      addOptions([
        ...player.slots.map(s => ({ title: ITEMS[s.id].name, desc: ITEMS[s.id].desc, icon: ITEMS[s.id].icon })),
        { title: 'Voltar' },
      ], slot => {
        if (slot === player.slots.length) return openList();
        player.slots[slot] = item;
        after();
      });
    });
  };
  openList();
}

function chooseBoon(after) {
  state = 'pick';
  const options = shuffle(BOONS).slice(0, 3);
  openOverlay('<h2>Escolha uma bênção</h2>');
  addOptions(options.map(b => ({ title: b.name, desc: b.desc, icon: b.icon })), i => {
    options[i].apply(player);
    closeOverlay();
    after();
  });
}

// ---------- Fim ----------
function showDefeat(reward, lostGold) {
  state = 'over';
  openOverlay(`
    <h2>Você caiu no andar ${floor}</h2>
    <p>A torre devolve <b>${reward} cinzas</b>. Sua próxima tentativa começa com mais vida.</p>
    <p>Você perdeu as bênçãos e ${lostGold} de ouro. Equipamentos, nível e andares liberados ficam.</p>
  `);
  addEndOptions();
}

function showVictory() {
  state = 'over';
  openOverlay(`
    <h2>Os cinco andares foram conquistados</h2>
    <p>O Senhor da Torre caiu e o portão do quinto andar se abriu. Dizem que a torre tem cem andares...</p>
    <p class="apagado">Na porta da torre você pode desafiá-la de novo desde o início, com todos os guardiões de volta.</p>
  `);
  addEndOptions();
}

function addEndOptions() {
  addOptions([{ title: 'Voltar à vila' }, { title: 'Trocar de mago' }], i => (i ? showMainMenu() : startRun(player.cls)));
}
