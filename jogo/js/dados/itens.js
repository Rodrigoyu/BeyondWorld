// Pergaminhos (habilidades Q e E). A posição na lista é gravada no progresso:
// adicione itens novos sempre no fim.
const ITEMS = [
  {
    name: 'Anel do Redemoinho', short: 'Giro', icon: 'giro', desc: 'Golpeia tudo ao redor', cd: 6,
    use: () => {
      player.swing = 0.3;
      player.isSpin = true;
      dealMelee(130, 7, player.dmg * 2.5, 'magico');
      playSound('golpe');
    },
  },
  {
    name: 'Orbe da Nova', short: 'Nova', icon: 'nova', desc: 'Orbes em todas as direções', cd: 7,
    use: () => {
      for (let i = 0; i < 16; i++) {
        spawnShot(player.x, player.y, (i * Math.PI) / 8, player.dmg * 1.6, true, '#ffd76a');
      }
      playSound('magia');
    },
  },
  {
    name: 'Cálice Rubro', short: 'Cura', icon: 'cura', desc: 'Recupera 30% da vida', cd: 18,
    use: () => {
      healPlayer(player.maxHp * 0.3);
      playSound('cura');
    },
  },
  {
    name: 'Ampulheta Gélida', short: 'Gelo', icon: 'gelo', desc: 'Congela os inimigos próximos por 3s', cd: 12,
    use: () => {
      for (const e of enemies) {
        if (distTo(e, player) < 300) e.ice = e.type === 3 ? 1.5 : 3;
      }
      burst(player.x, player.y, '#a8e6ff', 40, 320);
      playSound('magia');
    },
  },
  {
    name: 'Escudo Rúnico', short: 'Escudo', icon: 'escudo', desc: 'Você fica invulnerável por 3s', cd: 14,
    use: () => {
      player.invuln = 3;
      player.shield = 3;
      playSound('magia');
    },
  },
  {
    name: 'Talismã Zumbi', short: 'Zumbi', icon: 'zumbi', desc: 'Invoca um zumbi (máx. 3 invocações)', cd: 8,
    use: () => {
      spawnAlly(false);
      playSound('magia');
    },
  },
  {
    name: 'Cajado do Meteoro', short: 'Meteoro', icon: 'meteoro', desc: 'Um meteoro cai no inimigo mais próximo', cd: 9,
    use: () => {
      const target = findNearestEnemy(player, 460) || {
        x: player.x + Math.cos(player.angle) * 160,
        y: player.y + Math.sin(player.angle) * 160,
      };
      spawnZone({ x: target.x, y: target.y, r: 105, delay: 0.45, dmg: player.dmg * 4, fromPlayer: true });
    },
  },
  {
    name: 'Corrente de Raios', short: 'Raio', icon: 'raio', desc: 'Um raio salta entre 5 inimigos', cd: 8,
    use: () => {
      strikeEnemies(5, player.dmg * 2.4);
    },
  },
];

const SCROLL_PRICE = 60;
const MEAL_PRICE = 15;
const MEAL_HP = 25;

const POTION_PRICE = 25;
const POTION_HEAL = 0.4; // parte da vida recuperada

// Equipamentos permanentes da vila. A posição também é gravada no progresso.
const GEAR = [
  { name: 'Cajado de Carvalho', icon: 'cajado', desc: '+15% de dano', price: 80, apply: p => { p.dmg *= 1.15; } },
  { name: 'Manto Reforçado', icon: 'manto', desc: '+30 de vida', price: 70, apply: p => { p.maxHp += 30; p.hp += 30; } },
  { name: 'Amuleto de Mana', icon: 'anel', desc: 'Mana recarrega mais rápido', price: 60, apply: p => { p.manaRegen += 3; } },
  { name: 'Botas Leves', icon: 'botas', desc: '+10% de velocidade', price: 50, apply: p => { p.spd *= 1.1; } },
  { name: 'Grimório Antigo', icon: 'grimorio', desc: 'Habilidades recarregam 15% mais rápido', price: 180, apply: p => { p.skillCdMult *= 0.85; } },
  { name: 'Brasão de Arkaroti', icon: 'brasao', desc: 'Recebe 12% menos dano', price: 220, apply: p => { p.armor *= 0.88; } },
];
