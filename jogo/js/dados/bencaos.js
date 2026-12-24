// Bênçãos: melhorias que valem até o fim da subida.
const BOONS = [
  { name: 'Fúria', icon: 'furia', desc: '+25% de dano', apply: p => { p.dmg *= 1.25; } },
  { name: 'Pressa', icon: 'pressa', desc: 'Ataques 18% mais rápidos', apply: p => { p.cd *= 0.82; } },
  { name: 'Vigor', icon: 'vigor', desc: '+30 de vida máxima e cura total', apply: p => { p.maxHp += 30; p.hp = p.maxHp; } },
  { name: 'Vento', icon: 'vento', desc: '+12% de velocidade', apply: p => { p.spd *= 1.12; } },
  { name: 'Sede', icon: 'sede', desc: 'Cura 4 a cada inimigo derrotado', apply: p => { p.leech += 4; } },
  { name: 'Eco', icon: 'eco', desc: 'Habilidades recarregam 25% mais rápido', apply: p => { p.skillCdMult *= 0.75; } },
  { name: 'Multidão', icon: 'multidao', desc: 'Mais alcance, orbes e duração das invocações', apply: p => { p.extra++; } },
  { name: 'Fonte', icon: 'fonte', desc: 'Mana recarrega 60% mais rápido', apply: p => { p.manaRegen *= 1.6; } },
  { name: 'Sifão', icon: 'sifao', desc: 'Golpes físicos geram 50% mais mana', apply: p => { p.manaGain *= 1.5; } },
  { name: 'Couraça', icon: 'couraca', desc: 'Recebe 15% menos dano', apply: p => { p.armor *= 0.85; } },
  { name: 'Precisão', icon: 'precisao', desc: '+15% de chance de dano dobrado', apply: p => { p.crit += 0.15; } },
];
