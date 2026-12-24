Árvore de Habilidades (_Weapon Skills_) de **Adagas Duplas**, **Espada**, **Lança**, **Arco Longo** e **Cajado Mágico**.

O sistema segue a regra central do jogo: **sem classes fixas**. O jogador desbloqueia e evolui habilidades usando a própria arma (aumentando o nível de Maestria dela). Cada arma tem **3 Tiers (Níveis)** com escolhas pensadas para encaixar **Skill Chains (SAO)**, **Perfect Dodge / Crítico (SLF)** e **Troca Rápida de Arma no meio do combo (TKA)**.

### 1. Regras Gerais de Maestria e _Skill Chain_

- **Desbloqueio:** Usar uma arma em combate gera **XP de Maestria**.
    
    - **Tier 1:** Desbloqueado no Nível de Maestria 1 (Base).
        
    - **Tier 2:** Desbloqueado na Maestria 10 (Especialização).
        
    - **Tier 3 (_Ultimate / Finisher_):** Desbloqueado na Maestria 25.
        
- **Escolha em cada Tier:** nos Tiers 1 e 2, o jogador equipa **uma das duas** habilidades. Com o Tier 3, são **3 habilidades ativas por arma** (teclas `E`, `R` e `F`). A escolha pode ser trocada de graça fora de combate.
    
- **Multiplicador:** é o **total** da habilidade. Em habilidades de vários hits, ele é dividido entre os hits.
    
- **Distância:** 1 metro = 1 bloco do mapa.
        
- **Sinal de _Skill Chain_ (SAO):** Toda habilidade deixa um brilho na arma por **0.5s** ao terminar. Usar a próxima habilidade nesse tempo ativa o **Chain** (`+15%` de dano por elo, até `+60%` no 5º golpe, e `-50%` de custo de estamina).
    
- **Tag `[Swap Cancel]` (TKA):** Habilidades marcadas assim permitem trocar para outra arma no exato frame do acerto, cancelando o _recovery_ da animação.
    

### 2. Árvore de Habilidades: **Adagas Duplas** _(Velocidade, Crítico e Sangramento)_

- **Estilo:** _Glass Cannon_ ágil (foco em `AGI` e `DES`). Ideal para builds estilo **Sunraku** — pouca postura, mas altíssimo _DPS_ em combos rápidos.
    
- **Passiva da Arma:** O golpe pelas costas já é crítico garantido para todas as armas. Com adagas, ele também causa **+20% de dano** e aplica 1 acúmulo de _Sangramento_ (veja a Fórmula de Dano).
    

|**Tier**|**Nome da Skill**|**Custo (Est. / MP)**|**Recarga**|**Multiplicador (Mskill​)**|**Stagger (Sbase​)**|**Efeito e Uso Tático**|
|---|---|---|---|---|---|---|
|**Tier 1**|**Passo Sombrio (_Shadow Step_)**|`15 Est.`|`5s`|`1.1x`|`4`|_Dash_ curto que atravessa o inimigo e para **atrás dele**. Garante crítico no próximo ataque básico. **`[Swap Cancel]`**|
|**Tier 1**|**Corte em X (_Twin Fang_)**|`18 Est.`|`4s`|`1.3x` (2 hits)|`6`|Dois cortes rápidos que aplicam 2 acúmulos de _Sangramento_. Ótima para iniciar _Skill Chains_.|
|**Tier 2**|**Vendaval de Lâminas (_Bleed Flurry_)**|`24 Est.` / `10 MP`|`9s`|`1.6x` (4 hits)|`10`|Sequência frenética no lugar. Se o inimigo já estiver com _Sangramento_, estoura o efeito dando dano bônus imediato.|
|**Tier 2**|**Aparar Relâmpago (_Phantom Parry_)**|`12 Est.`|`8s`|`1.4x` (contra-ataque)|`25`|Postura curta de 0.3s. Se sofrer um golpe durante ela, realiza um **Parry Perfeito** e já teleporta para as costas do chefe.|
|**Tier 3**|**Eclipse Retalhador (_Starburst Rush_)**|`30 Est.` / `25 MP`|`25s`|`2.4x` (6 hits)|`20`|_Ultimate:_ Combo de 6 golpes ultra-rápidos com avanço. A cada acerto crítico, reduz o _cooldown_ em 1 segundo.|

### 3. Árvore de Habilidades: **Espada** _(Equilíbrio, Parry e Skill Chains)_

- **Estilo:** Duelista versátil (foco em `FOR`, `AGI` e `DES`). Inspirada em **Sword Art Online** — fácil de encaixar _Parries_ e excelente para segurar o ritmo de qualquer chefe.
    
- **Passiva da Arma:** A janela de _Parry Perfeito_ ganha **+0.02s** (respeitando o limite de 0.20s) e o 3º hit do combo básico sempre causa dano extra de _Postura_.
    

|**Tier**|**Nome da Skill**|**Custo (Est. / MP)**|**Recarga**|**Multiplicador (Mskill​)**|**Stagger (Sbase​)**|**Efeito e Uso Tático**|
|---|---|---|---|---|---|---|
|**Tier 1**|**Corte Vertical (_Vertical Slash_)**|`15 Est.`|`2s`|`1.3x`|`10`|Golpe rápido de cima para baixo. Recarga baixa — a base perfeita para encadear combos. **`[Swap Cancel]`**|
|**Tier 1**|**Avanço Diagonal (_Slant Dash_)**|`18 Est.`|`5s`|`1.2x`|`8`|Corta em diagonal avançando 3 metros. Excelente para fechar distância após um _Perfect Dodge_.|
|**Tier 2**|**Estocada Sônica (_Sonic Leap_)**|`22 Est.` / `10 MP`|`9s`|`1.7x`|`16`|Salto curto seguido de estocada pesada. Ideal para **cancelar ataques carregados** (ex: Fase 2 de _Kaelen_).|
|**Tier 2**|**Contra-Lâmina (_Deflect Edge_)**|`14 Est.`|`8s`|`1.5x`|`30`|Se usada no exato frame do ataque inimigo, defende com dano zero, gera **+30 de Stagger** e abre imediatamente o brilho de _Skill Chain_.|
|**Tier 3**|**Lâmina do Horizonte (_Vorpal Strike_)**|`30 Est.` / `25 MP`|`25s`|`2.6x`|`28`|_Ultimate:_ Avanço em linha reta de longo alcance com onda de choque. Causa **`+40%` de dano extra** se o alvo estiver em _Stagger_.|

### 4. Árvore de Habilidades: **Lança** _(Alcance, Quebra de Guarda e Controle)_

- **Estilo:** Pressão à média distância (foco em `FOR` e `DES`). Ótima para alternar com armas curtas (estilo _The King's Avatar_) e controlar a posição do chefe.
    
- **Passiva da Arma:** Acertar o inimigo com a **ponta da lança** (_Sweet Spot_) aumenta o dano e o _Stagger_ em **+20%**.
    

|**Tier**|**Nome da Skill**|**Custo (Est. / MP)**|**Recarga**|**Multiplicador (Mskill​)**|**Stagger (Sbase​)**|**Efeito e Uso Tático**|
|---|---|---|---|---|---|---|
|**Tier 1**|**Perfuração Tripla (_Triple Thrust_)**|`18 Est.`|`4s`|`1.4x` (3 hits)|`10`|Três estocadas rápidas em linha reta com longo alcance. Mantém o chefe longe enquanto enche _Stagger_.|
|**Tier 1**|**Varredura de Haste (_Sweep_)**|`16 Est.`|`5s`|`1.2x`|`14`|Giro amplo de 180º que afasta inimigos pequenos e interrompe ataques leves. **`[Swap Cancel]`**|
|**Tier 2**|**Salto do Dragão (_Dragon Dive_)**|`24 Est.` / `12 MP`|`10s`|`1.8x`|`22`|O jogador salta no ar (fica invencível por 0.4s contra ataques terrestres) e cai cravando a lança no chão.|
|**Tier 2**|**Quebra-Escudo (_Pierce Guard_)**|`20 Est.`|`9s`|`1.5x`|`25`|Estocada penetrante que **ignora posturas defensivas** (como a _Postura de Espelho_ de _Kaelen_).|
|**Tier 3**|**Tempestade de Pontas (_Meteor Lance_)**|`32 Est.` / `25 MP`|`28s`|`2.5x` (5 hits)|`30`|_Ultimate:_ Chuva de estocadas à frente que termina em uma explosão de vento. Empurra e derruba inimigos comuns.|

### 5. Exemplo de Combo Híbrido (A Magia do Sistema TKA + SAO + SLF)

Usando o _Loadout_ rápido com **Adagas Duplas (`1`) → Lança (`2`) → Espada (`3`)**:

1. Começa de **Adagas**: _Passo Sombrio_ (atravessa e vai para as costas) → `[Swap Cancel]` para **Lança**.
    
2. De **Lança**: _Quebra-Escudo_ (ignora a guarda e aplica _Stagger_) → acende o brilho de _Chain_.
    
3. Troca para **Espada**: _Lâmina do Horizonte_ (_Vorpal Strike_) com o chefe atordoado (`Chain 3º hit` + `Stagger 2.0x` + `Bônus de +40%`).
   
### 6. Árvore de Habilidades: **Arco Longo** _(Precisão, Kiting e Crítico à Distância)_

- **Estilo:** Controle de distância e explosão de crítico (foco em `DES` e `AGI`). Ideal para builds ágeis que mantêm pressão enquanto leem os ataques do chefe ou para iniciar o combo à distância antes de trocar para uma arma corpo a corpo.
    
- **Passiva da Arma:** Segurar o ataque básico até o arco **brilhar em dourado** (_Perfect Draw_, ~0.6s) dispara uma flecha com **+30% de velocidade, +25% de dano e Crítico garantido** se acertar pelas costas ou durante um _telegraph_ inimigo.
    

|**Tier**|**Nome da Skill**|**Custo (Est. / MP)**|**Recarga**|**Multiplicador (Mskill​)**|**Stagger (Sbase​)**|**Efeito e Uso Tático**|
|---|---|---|---|---|---|---|
|**Tier 1**|**Disparo Rápido (_Quick Shot_)**|`14 Est.`|`3s`|`1.15x`|`4`|Dispara uma flecha instantânea enquanto o jogador se move. Mantém o contador de _Skill Chain_ ativo sem travar a movimentação. **`[Swap Cancel]`**|
|**Tier 1**|**Salto Evasivo (_Backstep Shot_)**|`18 Est.`|`6s`|`1.25x`|`6`|Dá um salto rápido para trás disparando uma flecha no ar. Ótima para sair de ataques de área e manter a distância segura.|
|**Tier 2**|**Chuva de Flechas (_Arrow Rain_)**|`22 Est.` / `12 MP`|`10s`|`1.6x` (5 hits)|`12`|Dispara uma saraivada em uma área circular no chão. Aplica lentidão leve (`-20%` velocidade) em inimigos comuns e mantém pressão constante de _Stagger_.|
|**Tier 2**|**Flecha Perfurante (_Piercing Shot_)**|`24 Est.` / `10 MP`|`10s`|`1.8x`|`20`|Tiro carregado que atravessa múltiplos alvos e **ignora posturas defensivas** (como a _Postura de Espelho_ de _Kaelen_).|
|**Tier 3**|**Disparo Celestial (_Starfall Arrow_)**|`30 Est.` / `25 MP`|`28s`|`2.6x`|`26`|_Ultimate:_ Carrega um feixe de luz na ponta do arco por 1.0s e dispara uma flecha gigante. Causa **`+35%` de dano extra** se o alvo estiver longe (mais de 6 metros) ou em _Stagger_.|

### 7. Árvore de Habilidades: **Cajado Mágico** _(Burst Elemental, Controle e Suporte Tático)_

- **Estilo:** Dano em área e manipulação do ritmo da luta (foco em `INT` e `DES`). Inspirado nos magos técnicos de **The King's Avatar** — não é um mago parado que só conjura bola de fogo; ele usa feitiços rápidos para abrir janelas de combo e recarregar _Stagger_.
    
- **Passiva da Arma:** A cada 3 feitiços diferentes encadeados em uma _Skill Chain_, o cajado gera uma **Ressonância Arcana** que devolve **15% do MP gasto** e reduz o tempo de conjuração da próxima habilidade em **30%**.
    

|**Tier**|**Nome da Skill**|**Custo (Est. / MP)**|**Recarga**|**Multiplicador (Mskill​)**|**Stagger (Sbase​)**|**Efeito e Uso Tático**|
|---|---|---|---|---|---|---|
|**Tier 1**|**Dardo Arcano (_Arcane Bolt_)**|`8 Est.` / `10 MP`|`1.5s`|`1.2x`|`5`|Projétil mágico rápido com leve curva teleguiada. Ideal para abrir uma _Skill Chain_. **`[Swap Cancel]`**|
|**Tier 1**|**Passo de Éter (_Blink_)**|`16 Est.` / `12 MP`|`6s`|`—` _(Mobilidade)_|`0`|Teletransporte curto na direção do movimento (com frames de invencibilidade). Permite escapar de ataques em área instantaneamente.|
|**Tier 2**|**Lança de Gelo (_Frost Lance_)**|`15 Est.` / `22 MP`|`9s`|`1.7x`|`18`|Invoca 3 lanças de cristal que disparam em linha reta. Aplica **Gelo** (reduz a velocidade de ataque do chefe em `15%` por 3s).|
|**Tier 2**|**Barreira de Espelho (_Arcane Ward_)**|`10 Est.` / `20 MP`|`8s`|`1.4x` (pulso)|`24`|Cria um escudo esférico por 0.4s. Se um golpe inimigo acertar a barreira nesse tempo, **absorve 100% do dano**, explode em área e gera _Stagger_.|
|**Tier 3**|**Supernova do Eclipse (_Meteor Core_)**|`20 Est.` / `45 MP`|`30s`|`2.8x` (área)|`32`|_Ultimate:_ Conjura um círculo rúnico sob o alvo que explode após 1.2s em dano maciço. Se usada enquanto o chefe está em **`STAGGERED`**, a explosão acontece instantaneamente.|

### 8. Como essas 2 armas criam Combos Híbridos com as anteriores

Com o _Loadout_ rápido de 3 slots, o jogador consegue montar estilos completamente diferentes:

- **Build "Caçador Arcano" (`Arco Longo` → `Cajado` → `Adagas Duplas`):**
    
    1. De longe com o **Arco**: _Disparo Rápido_ (`[Swap Cancel]`).
        
    2. Troca para **Cajado**: _Lança de Gelo_ (deixa o chefe mais lento) → _Passo de Éter_ para colar nele.
        
    3. Troca para **Adagas**: _Vendaval de Lâminas_ nas costas aproveitando o crítico e o bônus da _Skill Chain_.