Para manter o combate com a sensação de **habilidade acima do nível** (estilo _SAO_, _Shangri-La Frontier_ e _The King's Avatar_), as fórmulas precisam evitar que o dano exploda para números infinitos no _late game_, mas ainda assim recompensar brutalmente quem encaixa um **Parry Perfeito**, uma **Skill Chain** ou um **Stagger**.

Aqui está o conjunto completo de equações balanceadas e prontas para ir para o código.

### 1. Poder de Ataque Bruto ($A_{\text{bruto}}$)

Combina o dano da arma forjada com os atributos do jogador e a **Qualidade da Forja**.

$$A_{\text{bruto}} = (D_{\text{arma}} + (\text{FOR} \times E_{\text{for}}) + (\text{AGI} \times E_{\text{agi}}) + (\text{DES} \times E_{\text{des}}) + (\text{INT} \times E_{\text{int}})) \times Q_{\text{forja}}$$

- **$D_{\text{arma}}$:** Dano base da lâmina/arma equipada.
    
- **`INT`:** só entra em armas com escala de INT, como o cajado. Armas sem escala em um atributo usam `E = 0`.
    
- **$E$:** Escala de atributo da arma (ex: `S = 1.5`, `A = 1.2`, `B = 0.9`, `C = 0.5`).
    
- **$Q_{\text{forja}}$:** Multiplicador de qualidade do minigame de forja (`C = 0.90`, `B = 1.00`, `A = 1.10`, `S = 1.20`, `S+ = 1.30`).
    

### 2. Redução de Defesa (Curva Hiperbólica — _Sem Dano Zero_)

Nunca use subtração simples ($\text{Ataque} - \text{Defesa}$), porque um jogador nível 10 daria `0` de dano em um chefe nível 40. Use uma **curva hiperbólica** (o mesmo modelo usado em _League of Legends_ e _Elden Ring_):

$$M_{\text{def}} = \frac{100}{100 + \text{DEF}_{\text{alvo}}}$$

- **Por que funciona?**
    
    - Se o chefe tiver `DEF = 100`, ele recebe `50%` do dano.
        
    - Se o chefe tiver `DEF = 300`, ele ainda recebe `25%` do dano (a luta fica mais longa e técnica, mas **nunca impossível** para um jogador habilidoso).
        

### 3. Fórmula de Dano Final ($D_{\text{final}}$)

Junta o ataque bruto, a habilidade usada, a defesa do chefe e os bônus de execução do jogador:

$$D_{\text{final}} = A_{\text{bruto}} \times M_{\text{def}} \times M_{\text{skill}} \times M_{\text{chain}} \times M_{\text{crit}} \times M_{\text{stagger}}$$

- **$M_{\text{skill}}$:** Multiplicador da habilidade (Ataque básico = `1.0`, _Weapon Skills_ = valor da Árvore de Habilidades).
    
- **$M_{\text{chain}}$ (Bônus _Skill Chain_ de SAO):**
    
    $$M_{\text{chain}} = 1 + (0.15 \times \text{Nível}_{\text{chain}})$$
    
    _(Ex: 1º hit = `1.0x`, 2º = `1.15x`, 3º = `1.30x`, 4º = `1.45x` — 5º em diante = `1.60x`, que é o limite)._
    
- **$M_{\text{crit}}$ (Crítico por Habilidade / Sorte):**
    
    - Ataque normal: `1.0`
        
    - Crítico padrão (baseado em `DES`/`SOR`): `1.5 + (DES × 0.005)`
        
    - Chance de crítico: `5% + (DES × 0.15%) + (SOR × 0.10%)`, com limite de `50%`
        
    - Crítico pelas **costas**: garante o multiplicador crítico sem depender de RNG.
        
- **$M_{\text{stagger}}$ (Chefe Atordoado):** `1.0` em estado normal; **`2.0`** quando o chefe está em estado `STAGGERED`.
    

> **Toque Final:** Multiplique o resultado por um ruído aleatório leve entre `0.95` e `1.05` para que os números flutuantes na tela não fiquem sempre idênticos.

### 4. Janela e Recompensa do _Parry Perfeito_

O _Parry_ não deve depender de sorte — ele depende do tempo de reação do jogador em **milissegundos** (ou _frames_ a 60 FPS).

$$J_{\text{parry}} = J_{\text{base}} + B_{\text{equip}}$$

- **$J_{\text{base}}$:** `0.15s` (~9 frames a 60 FPS).
    
- **Atributos não mudam a janela:** ela é igual para todos, porque habilidade vale mais que nível.
    
- **$B_{\text{equip}}$:** Bônus pequenos de equipamento e título (ex: _Fragmento de Aegis Sombria_ dá `+20%`, ou `+0.03s`).
    
- **Trava de segurança (_Cap_):** Limite máximo de `0.20s` (12 frames) para o _Parry_ continuar exigindo reflexo.
    

**Ao acertar o Parry Perfeito:**

- Dano recebido: `0`
    
- Estamina: recupera `+15` e devolve o custo da tentativa (`10`)
    
- **Stagger aplicado no chefe:** `+25` (ou `+35` no contra-ataque imediato).
    

### 5. Preenchimento da Barra de Postura (_Stagger_)

A barra vai de `0` a `100` (ou escalona com a dificuldade do chefe).

$$\Delta S = S_{\text{base}} \times \left(1 + \frac{\text{FOR}}{200}\right) \times M_{\text{tipo}}$$

|**Ação do Jogador**|**Sbase​**|**Mtipo​**|**Efeito Prático**|
|---|---|---|---|
|**Ataque Básico**|`2`|`1.0`|Mantém a pressão.|
|**Arma de Impacto (Martelo/Maça)**|`4`|`1.5`|Especialista em quebrar postura.|
|**Skill Chain Completa (3+ hits)**|`15`|`1.0`|Recompensa combo limpo.|
|**Parry Perfeito**|`25`|`1.0`|4 parries quebram um chefe comum.|
|**Cancelar Ataque Carregado (Fase 2)**|`50`|`1.0`|Enche metade da barra na hora.|

- **Decaimento de Postura (evita jogo passivo):** Se o jogador passar mais de `4.0 segundos` sem acertar o chefe nem dar _Parry_, a barra começa a esvaziar em `5 pontos/segundo`.
    
- **Resistência crescente:** a cada atordoamento, a barra do inimigo fica `30` pontos maior (`100 → 130 → 160...`). Ela não enche enquanto ele está atordoado.
    

### 6. Exemplo Rápido de Balanceamento (Contra _Kaelen_, 12.000 HP, `DEF = 120`)

Imagine um jogador usando as _Garras do Eclipse_ (`D_arma = 68`, `Forja S = 1.2x`, `AGI = 60` com escala `1.5`, `DES = 40` com escala `1.1`):

1. **Ataque Bruto:** $(68 + 90 + 44) \times 1.2 = \mathbf{242.4}$
    
2. **Defesa de Kaelen:** $100 / (100 + 120) = \mathbf{0.454}$
    
3. **Ataque Básico Simples:** $242.4 \times 0.454 = \mathbf{110}$ de dano.
    
4. **Combo em _Stagger_ (Skill 1.8x + Chain 3º hit 1.3x + Crítico 1.7x + Stagger 2.0x):**
    
    $$242.4 \times 0.454 \times 1.8 \times 1.3 \times 1.7 \times 2.0 \approx \mathbf{875 \text{ de dano em 1 único golpe!}}$$

Ou seja: batendo de forma descuidada, você precisa de mais de **100 golpes** para derrotar Kaelen. Jogando no ritmo de _SAO/SLF/TKA_ (_Parry → Stagger → Skill Chain_), você derruba o chefe em **pouco mais de 1 minuto**.

### 7. Esquiva Perfeita

- **Janela:** `0.15s` no começo da esquiva, igual para todos. O resto da esquiva (até `0.25s`) evita o dano, mas não conta como perfeita.
    
- **Efeito:** só o inimigo que errou fica `50%` mais lento por `1.5s`, e o próximo golpe do jogador nele é crítico garantido.
    
- **Estamina:** recupera `+12`.
    

### 8. Sangramento

- Cada acúmulo causa `10%` do Ataque Bruto (reduzido pela defesa) ao longo de `5s`. Máximo de `5` acúmulos.
    
- _Vendaval de Lâminas_ consome os acúmulos e causa na hora o dano que faltava, com `+50%`.
    

### 9. Dano Recebido pelo Jogador

$$D_{\text{recebido}} = ATQ_{\text{inimigo}} \times \frac{100}{100 + \text{DEF}_{\text{jogador}}}$$

O ataque do inimigo é um valor fixo por nível (veja a Tabela de Balanceamento), nunca uma porcentagem da vida. Assim, `VIT` e armadura sempre valem a pena.

### 10. Velocidade das Armas (Ataque Básico)

|**Arma**|**Golpes por segundo**|**Dano por golpe**|**Estamina**|**Postura ($S_{base}$)**|
|---|---|---|---|---|
|**Adagas Duplas**|`2.4`|`0.65x`|`5`|`1`|
|**Espada**|`1.6`|`1.00x`|`8`|`2`|
|**Lança**|`1.3`|`1.20x`|`10`|`3`|
|**Arco Longo**|`1.2`|`1.15x`|`9`|`2`|
|**Cajado Mágico**|`1.4`|`0.90x`|`5`|`2`|

### 11. Duelos

- Todo dano entre jogadores é multiplicado por `0.25`. Sem isso, um combo derrubaria o outro em 2 ou 3 golpes.
    
- O atordoamento em duelo dura `1.5s`, em vez de `4s`.
    

> Os valores das seções 7 a 11 são iniciais, para ajustar no protótipo.