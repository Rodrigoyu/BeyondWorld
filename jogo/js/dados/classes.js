// Os três magos. "base" são os 15 pontos das fichas em documentos/personagem,
// na ordem de ATTRIBUTES.
const CLASSES = [
  {
    name: 'Mago Lutador',
    sprite: 'personagens/lutador',
    desc: 'Rápido e forte de perto. Magia: onda elemental.',
    color: '#ef6a5b',
    hp: 140, dmg: 14, cd: 0.38, spd: 220, magicCost: 30,
    physical: 1, // peso do golpe físico no dano
    base: [5, 2, 4, 4],
    special: { name: 'Punho Vulcânico', short: 'Vulcão', desc: 'explosão elemental em volta de você' },
  },
  {
    name: 'Mago Arcanista',
    sprite: 'personagens/arcanista',
    desc: 'Estrategista de longo alcance. Magia: leque de orbes.',
    color: '#59c3e8',
    hp: 90, dmg: 16, cd: 0.32, spd: 215, magicCost: 20,
    physical: 0.9,
    base: [3, 2, 7, 3],
    special: { name: 'Tempestade Arcana', short: 'Raios', desc: 'raios caem sobre até 8 inimigos' },
  },
  {
    name: 'Mago de Invocação',
    sprite: 'personagens/invocador',
    desc: 'Luta ao lado de criaturas. Magia: invoca um demônio (máx. 3).',
    color: '#7fd67a',
    hp: 100, dmg: 9, cd: 0.5, spd: 210, magicCost: 45,
    physical: 1.2,
    base: [5, 2, 4, 4],
    special: { name: 'Pacto Sombrio', short: 'Pacto', desc: 'invoca três demônios e cura 30% da vida' },
  },
];

const SPECIAL_COST = 60;
const SPECIAL_COOLDOWN = 50;

const ATTRIBUTES = [
  { name: 'Agilidade', icon: 'agilidade', desc: '+2% de velocidade e de rapidez nos golpes' },
  { name: 'Dano físico', icon: 'fisico', desc: '+8% de dano nos golpes físicos' },
  { name: 'Dano mágico', icon: 'magico', desc: '+8% de dano em magias, itens e invocações' },
  { name: 'Defesa', icon: 'defesa', desc: '-4% de dano recebido' },
];

const HP_PER_LEVEL = 4;
const xpToNext = level => 40 + level * 35;
