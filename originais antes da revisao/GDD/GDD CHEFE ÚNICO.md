Aqui está o **GDD (Game Design Document) completo e atualizado** do chefe único, já limpo e sem partes quebráveis — focado em **1 única hitbox**, **barra de Postura (Stagger)** e **drops por desempenho (Rank/Desafios)**.

### 1. Identidade e Cenário Único

- **Nome:** **Kaelen, o Vigia do Eclipse** _(Título: "Lâmina Que Não Conhece a Noite")_
    
- **Tipo:** Unique Monster (Humanoide / Autômato de Cristal Sombrio — 1 única hitbox centralizada, ideal para combate top-down 1v1 ou em grupo de até 4 jogadores).
    
- **Como Invocar (Unique Scenario):** Não aparece no mapa. Para ativá-lo, o jogador precisa ir ao _Altar do Relógio Quebrado_ nas ruínas **entre 00:00 e 00:15 do horário do jogo**, com a arma acima de 90% de durabilidade e **sem tocha ou lanterna equipada**.
    
- **Recompensa Global:** O primeiro jogador ou guilda a derrotá-lo ganha o título **"Desbravador do Crepúsculo"** (+10% de janela de _Parry_ contra chefes noturnos) e libera a Região 2 para o servidor.
    

### 2. Mecânica Principal: Barra de Postura (Stagger)

Em vez de partes quebráveis, Kaelen possui uma **Barra de Postura (0 a 100)** logo abaixo do HP:

- **Como encher a barra:**
    
    - Acertar um _Parry Perfeito_: **+25 Postura**
        
    - Encadear uma _Skill Chain_ completa: **+15 Postura**
        
    - Cancelar o ataque carregado (Fase 2): **+50 Postura**
        
    - Ataques básicos: **+2 Postura**
        
- **O que acontece ao encher (100/100):** Kaelen entra em estado **`STAGGERED`** por **4 segundos**, fica ajoelhado e recebe **2x de dano crítico**. Depois que ele se levanta, a barra reseta para 0.
    

### 3. Fases da Luta e Moveset

#### **Fase 1 (100% a 60% HP) — O Duelista Preciso**

Luta cadenciada para ensinar o ritmo de _Parry_ e _Perfect Dodge_.

- **Corte em Arco Duplo:** Dois cortes horizontais rápidos. O **2º corte brilha em dourado** (sinal claro de _Parry_).
    
- **Avanço Fantasma (_Dash Thrust_):** Recua a espada por 0.8s (_telegraph_) e cruza a arena em linha reta. _Resposta:_ **Perfect Dodge lateral** para ganhar velocidade e contra-atacar.
    
- **Postura de Espelho:** Cruza a arma na frente do corpo com brilho azul. Bater de frente gera _Counter_ imediato. _Resposta:_ Esperar passar (1.5s) ou usar habilidade de impacto para quebrar a guarda.
    

#### **Fase 2 (60% a 25% HP) — Quebra de Limite**

A arena escurece (fica visível apenas o brilho da arma dele e os efeitos visuais). Kaelen passa a alternar entre **Espada e Lança** (estilo _The King's Avatar_).

- **Combo de 4 Tempos (Lança → Espada):** Ataque rápido → varredura 360º → salto → estocada final. Cada golpe tem um aviso sonoro distinto.
    
- **Chuva de Lâminas:** Dispara 6 lâminas flutuantes em sequência. O jogador pode esquivar ou **aparar as lâminas de volta** para encher a barra de postura do chefe.
    
- **Pulso do Núcleo (Ataque Carregado):** Ele crava a arma no chão e carrega uma onda de choque por 4 segundos. Acertar uma _Skill Chain_ durante a carga cancela o golpe e enche **50% da barra de Postura**.
    

#### **Fase 3 (25% a 0% HP) — Fúria Silenciosa**

A defesa de Kaelen cai pela metade, mas sua velocidade de ataque sobe em 40%.

- **Dança do Crepúsculo:** 3 teletransportes curtos ao redor do jogador, atacando logo ao aparecer (um som agudo toca 0.3s antes de cada golpe).
    
- **Golpe Final (_Guillotine_):** Ataque vertical pesado com onda de choque. Aparar este golpe aplica _Stagger_ instantâneo com câmera lenta de 1 segundo para o _Finisher_.
    

### 4. Sistema de Drops por Desempenho (Sem Partes Quebráveis)

No fim da luta, o jogo checa as estatísticas da partida (`parries_acertados`, `dano_recebido`, `tempo_segundos`) e entrega o loot correspondente:

|**Condição de Vitória**|**Material / Recompensa**|**Uso na Forja Modular**|
|---|---|---|
|**Derrotar o chefe (Garantido)**|**Estilhaço de Cristal Sombrio**|Material base para Lâmina ou Núcleo.|
|**3 ou mais _Parries_ na luta**|**Fragmento de Aegis Sombria**|_Empunhadura/Núcleo:_ +20% na janela de frame de Parry.|
|**Vitória Rápida (menos de 2 min)**|**Fio de Sombra Cortante**|_Empunhadura:_ -25% de peso e acelera troca rápida de armas.|
|**Sem Tomar Dano (_No-Hit_)**|**Coração do Eclipse (Intacto)** + **Máscara do Vigia**|_Núcleo:_ Permite criar **Arma Transformável** com escala `S` em `AGI` e `DES`.|

### 5. Estrutura de Dados (State Machine Enxuta)
{
  "boss_id": "unique_kaelen_eclipse",
  "nome": "Kaelen, o Vigia do Eclipse",
  "fase_atual": 1,
  "hp_atual": 12000,
  "hp_max": 12000,
  "postura_atual": 0,
  "postura_max": 100,
  "estatisticas_luta": {
    "parries_acertados": 0,
    "dano_recebido": 0,
    "tempo_segundos": 0
  },
  "estados_ia": [
    "IDLE_CIRCLING",
    "COMBO_DOUBLE_SLASH",
    "TELEGRAPH_DASH_THRUST",
    "STANCE_MIRROR_GUARD",
    "CHANNEL_CORE_PULSE",
    "TELEPORT_FLURRY",
    "STAGGERED_VULNERABLE"
  ]
}