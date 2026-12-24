Para que o jogo mantenha o ritmo intenso de **habilidade acima do nível** do começo ao fim, o segredo da tabela de balanceamento é fazer com que:

1. O **HP dos monstros** cresça mais rápido que o dano básico (exigindo _Skill Chains_, _Parries_ e _Stagger_ conforme o nível sobe).
    
2. A **DEF** use a curva hiperbólica $\left(\frac{100}{100 + \text{DEF}}\right)$, nunca anulando o dano de quem enfrenta inimigos acima do próprio nível.
    
3. Um jogador bem equipado e habilidoso derrote um monstro comum em **3 a 6 segundos** e um _Unique Monster_ (como Kaelen) em **1,5 a 3 minutos**.
    

### 1. Tabela de Progressão e Balanceamento (Nível 1 ao 50)

|**Nível**|**Atributos do Jogador (Foco Principal + Sec.)**|**Dano Base da Arma (Darma​)**|**Ataque Bruto (Abruto​)***|**HP Monstro Comum**|**DEF Monstro Comum (Mdef​)**|**HP Chefe / Unique**|**DEF Chefe (Mdef​)**|**Dano Básico no Chefe**|**Combo em Stagger no Chefe**|**Tempo Médio vs. Chefe (Habilidade)**|
|---|---|---|---|---|---|---|---|---|---|---|
|**1**|`15` / `10`|`12`|`~34`|`90`|`15` (`87%`)|`1.200`|`25` (`80%`)|`~27`|`~215`|~45s – 1 min|
|**10**|`35` / `20`|`28`|`~92`|`280`|`40` (`71%`)|`3.800`|`60` (`62%`)|`~57`|`~455`|~1 min 10s|
|**20**|`60` / `35`|`48`|`~168`|`650`|`75` (`57%`)|`8.500`|`95` (`51%`)|`~86`|`~685`|~1 min 30s|
|**30**|`85` / `50`|`68`|`~242`|`1.200`|`100` (`50%`)|`12.000` _(Kaelen)_|`120` (`45%`)|`~110`|`~875`|~1 min 45s|
|**40**|`115` / `70`|`92`|`~338`|`2.100`|`135` (`42%`)|`22.000`|`160` (`38%`)|`~128`|`~1.020`|~2 min 15s|
|**50**|`150` / `90`|`120`|`~450`|`3.400`|`180` (`36%`)|`38.000`|`210` (`32%`)|`~144`|`~1.150`|~2 min 45s|

_*Considerando escala principal `A` (`1.2`), secundária `B` (`0.9`) e **Forja Rank B (`1.0x`)** no Nível 1-10, subindo para **Rank S (`1.2x`)** no Nível 30+._

_Considerando `Skill (1.8x)` + `Chain 3º hit (1.3x)` + `Crítico (1.7x)` + `Stagger (2.0x)`._

### 2. Regras de Ouro desse Balanceamento

- **O Teste "Nível 10 vs. Chefe Nível 30 (Kaelen)":**
    
    - Um jogador Nível 10 (`A_bruto = 92`) batendo no Kaelen (`DEF = 120`, `M_def = 0.45`) ainda dá **`~41` de dano básico** e **`~330` no combo em Stagger**.
        
    - Ele leva mais tempo (~4 a 5 minutos), mas se dominar os _Parries_ e não tomar dano, **consegue vencer** — exatamente a fantasia de _Shangri-La Frontier_ e _SAO_.
        
- **Por que o HP do Chefe cresce de `1.200` para `38.000` enquanto o dano básico cresce apenas `~5x`?**
    
    - Porque no nível 1 o jogador tem poucas habilidades e pouca estamina. No nível 50, ele já tem **armas transformáveis**, **Skill Chains mais longas**, **maior chance de crítico** (`DES` alta) e **mais estamina** (`AGI` alta), compensando o HP maior com mais combos por minuto (_APM_).
        
- **Dano dos Monstros:** usa os valores fixos da seção 4. Os objetivos abaixo são para um **jogador equilibrado do mesmo nível, com armadura média**:
    
    - **Monstro Comum:** Tira cerca de **8% a 12%** do HP máximo de um jogador do mesmo nível (punição leve).
        
    - **Ataque Leve de Chefe:** Tira **20% a 30%** do HP.
        
    - **Ataque Pesado / _Guillotine_ (Telegrafado):** Tira **50% a 75%** do HP (obriga a esquivar ou dar _Parry_ — e se for uma build _glass cannon_ como a de _Sunraku_, é _hit-kill_).
        

### 3. Como gerar esses números automaticamente no código

Se você não quiser digitar cada nível manualmente em um banco de dados, pode usar essas duas fórmulas geradoras simples:

- **HP do Monstro Comum:** `HP = 80 + (Nivel * Nivel) * 1.3`
    
- **DEF do Monstro Comum:** `DEF = 10 + (Nivel * 3.4)`
    
- **Dano Base da Arma:** `D_arma = 10 + (Nivel * 2.2)`

### 4. Ataque dos Inimigos, Defesa do Jogador e XP

|**Nível**|**DEF do Jogador (armadura média)**|**ATQ Monstro Comum**|**ATQ Leve de Chefe**|**ATQ Pesado de Chefe**|**XP Monstro Comum**|**XP Chefe**|
|---|---|---|---|---|---|---|
|**1**|`13`|`33`|`72`|`210`|`20`|`200`|
|**10**|`40`|`80`|`180`|`500`|`60`|`600`|
|**20**|`70`|`160`|`350`|`1.000`|`130`|`1.300`|
|**30**|`100`|`270`|`590`|`1.700`|`245`|`2.450`|
|**40**|`130`|`420`|`930`|`2.650`|`370`|`3.700`|
|**50**|`160`|`620`|`1.370`|`3.930`|`500`|`5.000`|

- **Armadura leve:** `60%` da defesa da média, com esquiva mais barata. **Pesada:** `140%`, com esquiva mais cara.
    
- **DEF do jogador (média):** `10 + (Nível × 3)`, somando todas as peças: peitoral `40%`, cabeça, luvas e botas `20%` cada.
    
- **Exemplo no nível 30:** a _Guillotine_ do Kaelen tira cerca de `850` de um jogador equilibrado e derruba uma build _Sombra_ (870 HP) com armadura leve em um golpe.
    

### 5. Chefes por Número de Jogadores

|**Jogadores**|**HP do Chefe**|**Barra de Postura**|
|---|---|---|
|**1**|`1.0x`|`1.0x`|
|**2**|`1.8x`|`1.4x`|
|**3**|`2.5x`|`1.7x`|
|**4**|`3.2x`|`2.0x`|

> Os valores das seções 4 e 5 são iniciais, para ajustar no protótipo.