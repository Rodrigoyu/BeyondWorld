# GDD: Visão geral e sistemas

RPG de ação 2D visto de cima, inspirado em Sword Art Online (SAO), The King's Avatar (TKA) e Shangri-La Frontier (SLF). O jogo é **offline**, e os amigos podem entrar no seu mundo para jogar em **co-op** ou **duelar**.

> Itens marcados com **(testar)** são valores iniciais, para ajustar jogando.
> Itens marcados com **(a definir)** ainda precisam de uma decisão.

## 1. Conceito central: sem classes, apenas armas e habilidades

- **Sem classes fixas:** o que define o papel do jogador é a **arma equipada** e as **habilidades** que ele libera usando ela.
- **Proficiência:** usar uma arma aumenta a proficiência com ela e libera habilidades novas.
- **Troca rápida (Guarda-Chuva de Mil Chances, TKA):** o jogador leva até **3 armas**, ou uma **arma transformável** (ex.: espada que vira lança ou chicote).
- **Troca no combo:** trocar de arma no tempo certo cancela o resto da animação do golpe e permite continuar o combo com a outra arma.

## 2. Combate: habilidade acima do nível

Tempo real, com foco em reflexo, posicionamento e leitura do inimigo.

### Skill Chain (SAO)
- Depois de certos acertos, a arma **brilha** por um instante. Encaixar o próximo golpe nesse tempo continua a corrente.
- Cada elo dá **+15% de dano, até +60%** **(testar)**, e reduz o custo de estamina.
- A corrente acaba ao errar o tempo, errar o golpe ou levar dano.

### Defesa
- **Parry:** aparar no momento certo atordoa o inimigo (*Stagger*).
- **Esquiva perfeita:** desviar no último instante deixa **só o inimigo que errou** lento e garante crítico no próximo golpe. O tempo não para para os amigos.
- A janela do parry e da esquiva é **igual para todos**. Atributos não mudam essa janela. Alguns equipamentos e títulos dão um bônus pequeno no parry, com limite.

### Críticos e estados
- **Pelas costas:** acertar o inimigo por trás dá crítico.
- **Estados:** *lançado*, *derrubado* e *atordoado*. Alguns golpes causam um estado, e outros ficam mais fortes contra ele. É assim que os combos se formam.
- **Postura:** golpes pesados enchem a barra de postura do inimigo. Quando ela enche, ele fica atordoado.

### Diferença de nível
- Um jogador habilidoso de nível baixo pode vencer um inimigo muito mais forte.
- Não há redução extra por diferença de nível: a curva de defesa da Fórmula de Dano já deixa a luta mais longa, mas possível.

## 3. Atributos e progressão

Distribuição livre de pontos. Cada atributo precisa ter um motivo para ser escolhido:

| Atributo | O que faz |
|---|---|
| **FOR** (Força) | Dano pesado, quebra de postura e golpes que não são interrompidos com facilidade |
| **AGI** (Agilidade) | Velocidade de movimento e de ataque |
| **DES** (Destreza) | Dano crítico e troca de arma mais rápida |
| **VIT** (Vitalidade) | Vida máxima e resistência a status negativos |
| **INT** (Intelecto) | Mana, velocidade de conjuração e armas mágicas ou mecânicas |
| **SOR** (Sorte) | Itens raros, eventos aleatórios e missões secretas |

### Títulos
Ações incomuns liberam títulos com bônus permanentes. Exemplos: derrotar um chefe sem armadura, fazer 100 parries seguidos, explorar uma caverna sem tocha.

### Cenários e habilidades únicas (SLF)
- **Cenários Únicos** são missões escondidas que dão **habilidades únicas**.
- A habilidade fica no personagem para sempre e vai com ele para o mundo dos amigos.
- **O que a mantém única no offline:** alguns cenários se excluem. Ao concluir um, os outros daquele grupo se fecham para esse personagem. Assim, cada jogador acaba com um conjunto diferente, e habilidades únicas não podem ser ensinadas, trocadas ou vendidas.

## 4. Offline, co-op e duelos

### Offline
- O jogo inteiro pode ser jogado sozinho e sem internet.
- Cada jogador tem um **personagem** e um **mundo**, salvos no próprio computador.

### Co-op
- Até **4 jogadores**. Um abre o mundo dele e os outros entram.

| Fica com o personagem (vai junto) | Fica com o mundo (é de quem abriu) |
|---|---|
| Nível, atributos e proficiências | Regiões abertas e guardiões derrotados |
| Itens, equipamentos e ouro | Missões do mundo e estado das cidades |
| Habilidades únicas e títulos | Chefes únicos derrotados |

- Ninguém perde itens ao entrar, sair ou perder a conexão. Tudo que o visitante ganha é salvo no computador dele.
- Cada jogador recebe os próprios drops, então ninguém disputa item.
- Inimigos ficam mais fortes conforme o número de jogadores.
- Ajudar a derrotar um guardião conta no seu mundo se você já tiver chegado naquela região **(testar)**.

### Duelos
- **1v1 e 2v2**, por convite: o outro jogador precisa aceitar.
- **Duelo nivelado:** vida e dano dos equipamentos ficam próximos, para decidir por tempo de reação, combo e estratégia (TKA).
- **Duelo livre:** vale a build completa, com todos os bônus.
- Perder um duelo não tira itens, ouro nem experiência.
- Habilidades únicas em duelo nivelado: permitidas, com força reduzida **(testar)**.

## 5. Mundo

- **Mundo contínuo, dividido em regiões:** cada região tem um bioma próprio (SAO + SLF).
- **Guardião da Área:** fecha a passagem para a região seguinte. Pode ser vencido sozinho ou em grupo.
- **Chefes Únicos:** chefes lendários com mecânicas secretas, que não aparecem no mapa. Ao derrotar um, todos na partida recebem o aviso, e a história daquele mundo avança.

## 6. Exemplo de build: "Sombra Versátil"

- **Armas:** duas adagas (rápidas) e uma lança curta (alcance médio).
- **Atributos:** AGI e DES, com pouca vida (*glass cannon*, como o Sunraku de SLF).
- **Como joga:**
  1. Aplica sangramento com as adagas.
  2. Faz uma esquiva perfeita, que deixa o inimigo lento.
  3. Lança o inimigo e troca para a lança no meio do combo.
  4. Acerta o inimigo lançado, que recebe mais dano da lança.
  5. Termina com uma Skill Chain de 4 golpes.

## 7. Primeiro protótipo

**Objetivo:** descobrir se o combate é divertido antes de criar o mundo.

- 1 arena
- 1 boneco de treino e 1 chefe simples
- 2 armas trocáveis: adagas e lança
- Skill Chain, parry e esquiva perfeita
- Entrada de um segundo jogador, para testar co-op e duelo desde o começo

**Estados do personagem:** `IDLE`, `MOVE`, `ATTACK_COMBO_1`, `ATTACK_COMBO_2`, `DODGE`, `PARRY`, `STUNNED`, `SWAP_WEAPON`, `LAUNCHED`, `KNOCKED_DOWN`, `DEAD`.

## 8. Arte

- Continua em 2D visto de cima.
- Os três magos do jogo antigo não serão mais usados.
- O personagem novo não deve ter a arma desenhada no corpo: ela é uma imagem separada, para a troca funcionar com qualquer arma.

## 9. Fora do jogo

- Classes fixas
- Quebrar partes do chefe
- Peso na mochila, mão secundária e chance de falhar ao melhorar armas
- Raid de servidor, Guild War e outros sistemas que dependem de muitos jogadores online
- A história antiga (Arkaroti e os magos)

## 10. Adiado para depois do protótipo

- Durabilidade e reparo
- Minigame da forja
- Arma transformável
- Receitas secretas

## 11. Partes que terão um GDD próprio

- [ ] História e personagens
- [x] Armas e habilidades: [[GDD/GDD DE ARVORE DE HABILIDADE|GDD DE ARVORE DE HABILIDADE]]
- [x] Menu, abas e inventário: [[GDD/GDD Inventário e Equipamentos|GDD Inventário e Equipamentos]]
- [x] HUD e teclas: [[GDD/GDD DE HUD|GDD DE HUD]]
- [x] Forja: [[GDD/GDD FORJA|GDD FORJA]]
- [x] Primeiro chefe único: [[GDD/GDD CHEFE ÚNICO|GDD CHEFE ÚNICO]]
- [x] Números: [[FORMULA DE DANO]], [[tabelas de balanceamento/TABELA DE BALANCEAMENTO|TABELA DE BALANCEAMENTO]] e [[tabelas de balanceamento/TABELA DE BALANCEAMENTO DE HP E MP|TABELA DE BALANCEAMENTO DE HP E MP]]
- [ ] Missões, NPCs e cidades
- [ ] Economia: ouro, preços e lojas
- [ ] Mundo: regiões, inimigos comuns e guardiões
- [ ] O que acontece ao morrer
