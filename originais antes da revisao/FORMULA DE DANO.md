Para manter o combate com a sensação de **habilidade acima do nível** (estilo _SAO_, _Shangri-La Frontier_ e _The King's Avatar_), as fórmulas precisam evitar que o dano exploda para números infinitos no _late game_, mas ainda assim recompensar brutalmente quem encaixa um **Parry Perfeito**, uma **Skill Chain** ou um **Stagger**.

Aqui está o conjunto completo de equações balanceadas e prontas para ir para o código.

### 1. Poder de Ataque Bruto ($A_{\text{bruto}}$)

Combina o dano da arma forjada com os atributos do jogador e a **Qualidade da Forja**.

$$A_{\text{bruto}} = (D_{\text{arma}} + (\text{FOR} \times E_{\text{for}}) + (\text{AGI} \times E_{\text{agi}}) + (\text{DES} \times E_{\text{des}})) \times Q_{\text{forja}}$$

- **$D_{\text{arma}}$:** Dano base da lâmina/arma equipada.
    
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

- **$M_{\text{skill}}$:** Multiplicador da habilidade (Ataque básico = `1.0`, _Weapon Skill_ leve = `1.3`, pesada = `2.2`).
    
- **$M_{\text{chain}}$ (Bônus _Skill Chain_ de SAO):**
    
    $$M_{\text{chain}} = 1 + (0.15 \times \text{Nível}_{\text{chain}})$$
    
    _(Ex: 1º hit = `1.0x`, 2º = `1.15x`, 3º = `1.30x`, 4º = `1.45x` — trava em até 5 hits para não quebrar o jogo)._
    
- **$M_{\text{crit}}$ (Crítico por Habilidade / Sorte):**
    
    - Ataque normal: `1.0`
        
    - Crítico padrão (baseado em `DES`/`SOR`): `1.5 + (DES × 0.005)`
        
    - Crítico por **costas** ou **ponto fraco**: garante o multiplicador crítico sem depender de RNG.
        
- **$M_{\text{stagger}}$ (Chefe Atordoado):** `1.0` em estado normal; **`2.0`** quando o chefe está em estado `STAGGERED`.
    

> **Toque Final:** Multiplique o resultado por um ruído aleatório leve entre `0.95` e `1.05` para que os números flutuantes na tela não fiquem sempre idênticos.

### 4. Janela e Recompensa do _Parry Perfeito_

O _Parry_ não deve depender de sorte — ele depende do tempo de reação do jogador em **milissegundos** (ou _frames_ a 60 FPS).

$$J_{\text{parry}} = J_{\text{base}} + (\text{AGI} \times 0.001) + B_{\text{arma}}$$

- **$J_{\text{base}}$:** `0.15s` (~9 frames a 60 FPS).
    
- **Bônus de `AGI`:** A cada 50 pontos de `AGI`, ganha `+0.05s` (3 frames).
    
- **$B_{\text{arma}}$:** Bônus da empunhadura/escudo (ex: _Fragmento de Aegis Sombria_ dá `+20%` sobre a janela).
    
- **Trava de segurança (_Cap_):** Limite máximo de `0.30s` (18 frames) para o _Parry_ continuar exigindo reflexo.
    

**Ao acertar o Parry Perfeito:**

- Dano recebido: `0`
    
- Desgaste de durabilidade da arma: `0`
    
- Custo de estamina: `-15` _(recupera estamina em vez de gastar)_
    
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
    

### 6. Exemplo Rápido de Balanceamento (Contra _Kaelen_, 12.000 HP, `DEF = 120`)

Imagine um jogador usando as _Garras do Eclipse_ (`D_arma = 68`, `Forja S = 1.2x`, `AGI = 60` com escala `1.5`, `DES = 40` com escala `1.1`):

1. **Ataque Bruto:** $(68 + 90 + 44) \times 1.2 = \mathbf{242.4}$
    
2. **Defesa de Kaelen:** $100 / (100 + 120) = \mathbf{0.454}$
    
3. **Ataque Básico Simples:** $242.4 \times 0.454 = \mathbf{110}$ de dano.
    
4. **Combo em _Stagger_ (Skill 1.8x + Chain 3º hit 1.3x + Crítico 1.7x + Stagger 2.0x):**
    
    $$242.4 \times 0.454 \times 1.8 \times 1.3 \times 1.7 \times 2.0 \approx \mathbf{875 \text{ de dano em 1 único golpe!}}$$

Ou seja: batendo de forma descuidada, você precisa de mais de **100 golpes** para derrotar Kaelen. Jogando no ritmo de _SAO/SLF/TKA_ (_Parry → Stagger → Skill Chain_), você derruba o chefe em **pouco mais de 1 minuto**.