// Efeito básico de cada elemento, aplicado por magias em qualquer classe.
const ELEMENTS = [
  {
    name: 'Fogo', icon: 'fogo', color: '#ff7a3d', desc: 'Queima o inimigo por 1s',
    apply: e => { e.burn = 1; },
  },
  {
    name: 'Água', icon: 'agua', color: '#4db4ff', desc: 'Deixa o inimigo lento por 2s',
    apply: e => { e.slow = 2; },
  },
  {
    name: 'Terra', icon: 'terra', color: '#c9a05a', desc: 'Atordoa o inimigo por um instante',
    apply: e => { e.ice = Math.max(e.ice, e.type === 3 ? 0.3 : 1); },
  },
  {
    name: 'Ar', icon: 'ar', color: '#c8f4e8', desc: 'Empurra o inimigo para longe',
    apply: e => pushEntity(e, angleTo(player, e), e.type === 3 ? 12 : 40),
  },
];

// Efeito extra de cada elemento em cada classe (fichas em documentos/personagem).
// dmg: dano mágico | splash: raio do dano em área | cd: recarga | aura: queima quem chega perto
// leechHit / leechKill: cura por golpe / por morte | spd, atk: velocidade | def: dano recebido
// root: prende o inimigo por alguns segundos | slow: segundos extras de lentidão
const ELEMENT_BONUS = [
  [ // Lutador
    { desc: 'Lutador: +35% de dano mágico', dmg: 1.35 },
    { desc: 'Lutador: golpes físicos curam 2 de vida', leechHit: 2 },
    { desc: 'Lutador: recebe 20% menos dano e prende o inimigo', def: 0.8, root: 0.8 },
    { desc: 'Lutador: mais velocidade e golpes mais rápidos', spd: 1.12, atk: 0.8 },
  ],
  [ // Arcanista
    { desc: 'Arcanista: aura de chamas fere quem se aproxima', aura: 95 },
    { desc: 'Arcanista: a magia espalha dano em área', splash: 80 },
    { desc: 'Arcanista: +20% de dano e impacto em área', dmg: 1.2, splash: 65 },
    { desc: 'Arcanista: habilidades recarregam 25% mais rápido', cd: 0.75 },
  ],
  [ // Invocação
    { desc: 'Invocação: as criaturas causam dano em área', splash: 80 },
    { desc: 'Invocação: impede o inimigo de andar', root: 1.2 },
    { desc: 'Invocação: ganha 5 de vida por inimigo derrotado', leechKill: 5 },
    { desc: 'Invocação: deixa o inimigo lento', slow: 2.5 },
  ],
];

// Valor do bônus atual, ou o padrão se a combinação não tiver esse efeito
const bonus = (key, fallback) => ELEMENT_BONUS[player.cls][elementIndex][key] ?? fallback;
