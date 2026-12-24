Para fechar o balanceamento do jogador e garantir que as builds funcionem bem — desde um _glass cannon_ focado em velocidade (estilo _Sunraku_ de SLF) até um duelista equilibrado (estilo _Kirito_ / _Ye Xiu_) — os atributos base precisam dar sobrevivência mínima no início, enquanto os **pontos livres** permitem especializar o personagem.

### 1. Fórmulas Base dos Recursos do Jogador

Estes valores são calculados dinamicamente a cada nível ou quando o jogador distribui pontos:

- **HP Máximo:** $150 + (\text{Nível} \times 18) + (\text{VIT} \times 12)$
    
- **MP Máximo:** $50 + (\text{Nível} \times 6) + (\text{INT} \times 8)$
    
- **Estamina Máxima:** $100 + (\text{Nível} \times 2) + (\text{AGI} \times 1.5)$
    
    _(Cresce devagar de propósito: força o jogador a gerenciar esquivas, combos e recuperar estamina com **Parry Perfeito**)._
    
- **Pontos Livres por Nível:** **+5 pontos** por nível normal (e um bônus de **+10 pontos** nos marcos de nível: 10, 20, 30, 40 e 50).
    

### 2. Tabela de Progressão do Jogador (Nível 1 ao 50)

_Os valores abaixo consideram um **jogador equilibrado** (dividindo parte dos pontos em `VIT`/`AGI`/`INT`). Uma build **Glass Cannon** terá cerca de 35% menos HP, mas bem mais `AGI`/`DES`._

|**Nível**|**Pontos Livres Acumulados**|**HP Base (Sem VIT)**|**HP Equilibrado (Com VIT)**|**MP Equilibrado**|**Estamina Máxima**|**Custo de XP p/ Próx. Nível**|
|---|---|---|---|---|---|---|
|**1**|`0` _(Início: 10 em cada)_|`168`|`288`|`136`|`117`|`200 XP`|
|**10**|`55`|`330`|`570`|`230`|`150`|`1.450 XP`|
|**20**|`115`|`510`|`930`|`340`|`188`|`4.200 XP`|
|**30**|`175`|`690`|`1.350`|`455`|`225`|`9.800 XP`|
|**40**|`235`|`870`|`1.830`|`570`|`262`|`18.500 XP`|
|**50**|`295`|`1.050`|`2.400`|`700`|`300`|_(Nível Máx.)_|

> **Como isso conversa com os Chefes?**
> 
> No Nível 30 (enfrentando _Kaelen_), um jogador equilibrado tem **`~1.350 HP`**. Um ataque leve tira `~300` (22%), e uma _Guillotine_ tira `~850` (63%) — exatamente a janela de tensão ideal que definimos antes.

### 3. Tabela de Custo de Estamina e Recuperação (Ritmo do Combate)

Para evitar que o jogador role infinitamente pela tela (_dodge spam_) ou bata sem parar:

|**Ação**|**Custo / Efeito na Estamina**|**Observação**|
|---|---|---|
|**Ataque Básico (Leve)**|`-8` _(espada)_|Rápido, sustenta pressão.|
|**Ataque Pesado**|`-20`|Bom para encher barra de _Stagger_.|
|**Weapon Skill (SAO)**|`-15` a `-30` (ou MP)|Cai em **50%** se acertar no _timing_ da _Skill Chain_.|
|**Esquiva / Dash**|`-18`|_Perfect Dodge_ devolve **`+12`** de estamina.|
|**Parry (Tentativa)**|`-10`|Custo de risco se errar o tempo. O Parry Perfeito devolve esse custo.|
|**Parry Perfeito**|**`+15` (Recupera)**|Premia o jogador que joga no tempo certo.|
|**Regeneração Passiva**|`+22 / segundo`|Só começa **0.6s** após parar de atacar/esquivar.|

### 4. Referência Rápida de Builds (Nível 30)

_São 235 pontos no total: 60 iniciais (10 em cada atributo) + 175 livres. As builds abaixo usam 185. Contando 10 de `INT` e 10 de `SOR`, sobram 30 para distribuir._

- **Build "Sombra / Glass Cannon" (Sunraku):** `AGI 85` | `DES 65` | `FOR 20` | `VIT 15` (`~870 HP`, `288 Estamina` — morre em 1 ou 2 erros, mas dá combos insanos).
    
- **Build "Duelista Equilibrado" (Kirito / Ye Xiu):** `AGI 55` | `DES 50` | `FOR 45` | `VIT 35` (`~1.110 HP`, `243 Estamina` — aguenta erros e aproveita troca rápida de armas).
    
- **Build "Quebra-Postura / Tanque Ágil":** `FOR 70` | `VIT 65` | `AGI 30` | `DES 20` (`~1.470 HP`, `205 Estamina` — focado em armas de impacto e _Stagger_).