Interface (HUD) do jogo, projetada para ser limpa, responsiva e funcional em combates frenéticos — misturando a estética holográfica translúcida de **Sword Art Online** com a clareza tática de **Shangri-La Frontier** e **The King's Avatar**.

O objetivo principal da HUD é que o jogador **nunca precise tirar os olhos do centro da tela** durante um combo ou uma luta de chefe.

### 1. Mapa Visual da Tela (Layout em 4 Zonas)

A tela é dividida estrategicamente para deixar o centro (onde o combate acontece) 100% livre:

- **Canto Superior Esquerdo — Status do Jogador:** Barras finas e elegantes de **HP**, **MP** e **Estamina**, além do ícone de Nível e pequenos quadrados de _Buffs/Debuffs_ (ex: _Sangramento_, _Bônus de Perfect Dodge_).
    
- **Abaixo do Status — Amigos (só em co-op):** Nome e barra pequena de **HP** de cada amigo, com aviso quando alguém cai.
    
- **Topo Central — Barra de Chefe (Apenas em Boss Fight):** Nome e título do chefe, barra larga de **HP** e, logo colada embaixo, a **Barra de Postura (_Stagger_)** em amarelo/dourado.
    
- **Canto Inferior Esquerdo — Quickbar Tática (Loadout de 3 Armas):** 3 slots grandes (`1`, `2`, `3`) mostrando a arma equipada no momento (em destaque) e as outras 2 prontas para troca rápida (`Q` passa para a próxima).
    
- **Canto Inferior Direito — Habilidades Ativas (_Weapon Skills_) e Consumíveis:** Slots das skills da arma atual (`E`, `R`, `F`) com anel de _cooldown_ e 3 atalhos rápidos de poção (`4`, `5`, `6`).
    

### 2. Comportamento Dinâmico das Barras (Feedback em Tempo Real)

Para que o jogador sinta o peso de cada erro e acerto sem precisar ler números pequenos:

|**Elemento**|**Cor / Estilo**|**Comportamento Especial**|
|---|---|---|
|**HP do Jogador**|Verde (100%–50%) → Amarelo (49%–25%) → Vermelho (menos de 25%)|**Trailing Bar (Rastro Branco/Vermelho):** Quando toma dano, a barra cheia cai na hora, mas um rastro claro desce devagar em 0.5s para mostrar o tamanho do impacto.|
|**MP (Mana)**|Azul Ciano|Pisca suavemente em branco quando a **Ressonância Arcana** (Cajado) ativa e devolve mana.|
|**Estamina**|Amarelo Limão / Verde Claro|Fica cinza e treme levemente se o jogador tentar atacar/esquivar sem estamina suficiente. Ao dar **Parry Perfeito**, ela dá um brilho dourado rápido (`+15`).|
|**Postura do Chefe (_Stagger_)**|Dourado / Laranja|Preenche da esquerda para a direita. Quando chega a **100%**, a barra estoura em partículas douradas e vira uma contagem regressiva de **4 segundos** (`STAGGERED!`).|

### 3. Avisos Visuais de Combate (Diegéticos — No Centro da Tela)

Em vez de textos grandes no canto, os sinais críticos aparecem **junto ao personagem e ao chefe**:

- **Sinal de _Parry_ (Aviso do Chefe):**
    
    - **0.3s a 0.5s antes do golpe:** Um pequeno flash/estrela **dourada ou branca** brilha na arma do chefe acompanhado de um som metálico agudo.
        
    - **Ao acertar o _Parry Perfeito_:** Aparece um anel de choque ciano/dourado no ponto do impacto, a tela dá um **hitstop** (pausa dramática de 3 frames) e um texto curto `PARRY!` sobe rapidamente.
        
- **Sinal de _Skill Chain_ (SAO):**
    
    - Assim que uma habilidade termina, a arma do personagem e os ícones das **próximas skills compatíveis na Quickbar** ganham uma borda brilhante pulsante por **0.5s**.
        
    - Enquanto o combo continua, um contador discreto aparece ao lado do personagem: **`CHAIN x2`**, **`CHAIN x3`** (mudando de azul para laranja no máximo).
        
- **Sinal de _Swap Cancel_ (TKA):**
    
    - Quando o jogador usa uma skill com tag `[Swap Cancel]`, o ícone da arma secundária na Quickbar dá um pulo/brilho verde rápido indicando que a troca instantânea está disponível sem _delay_.
        

### 4. Regras de Ouro de UI / UX (Para Prototipar em 2D)

1. **Opacidade Inteligente:** Quando o jogador está fora de combate por mais de 5 segundos, as barras e ícones reduzem a opacidade para `60%` para valorizar o cenário. Ao atacar ou levar dano, voltam a `100%` instantaneamente.
    
2. **Números de Dano Diferenciados:**
    
    - **Ataque normal:** Branco, tamanho padrão.
        
    - **Crítico / Costas:** Amarelo/Laranja, 30% maior, com um leve salto para cima.
        
    - **Dano em _Stagger_ (2.0x):** Vermelho dourado em negrito, com contorno escuro para leitura rápida.
        
3. **Resolução e Escala:** Desenhe os ícones em grade modular (ex: `32x32` ou `48x48` pixels se for pixel art) ancorados nos cantos da tela para funcionar tanto em monitor `16:9` quanto em telas menores sem cortar informações.

### 5. Teclas

|**Ação**|**Tecla**|
|---|---|
|Andar|`W` `A` `S` `D`|
|Mirar|Mouse|
|Ataque básico|Botão esquerdo|
|Ataque pesado|Segurar o botão esquerdo|
|Parry|Botão direito|
|Esquiva|`Espaço`|
|Habilidades da arma|`E`, `R`, `F`|
|Escolher arma / próxima arma|`1`, `2`, `3` / `Q`|
|Mudar a forma da arma transformável _(adiada)_|`X`|
|Consumíveis|`4`, `5`, `6`|
|Falar, abrir, pegar|`G`|
|Menu e inventário|`Tab`|

> No arco, segurar o botão esquerdo puxa a corda (_Perfect Draw_).