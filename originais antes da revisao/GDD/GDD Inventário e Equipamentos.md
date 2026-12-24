Aqui está o **GDD (Game Design Document) do Sistema de Inventário e Equipamentos**, desenhado especificamente para conversar com o combate rápido, troca de armas e a filosofia _skill-based_ de **SAO**, **Shangri-La Frontier** e **The King's Avatar**.

### 1. Conceito e Filosofia do Inventário

Em vez de uma mochila realista e lenta que trava o jogador, o inventário funciona como uma **extensão tática do combate** (inspirado no menu holográfico rápido de SAO e na gestão de _loadout_ de TKA):

- **Sem Pausa em Combate (Modo Online/Boss):** Abrir a mochila não pausa o jogo. Por isso, o jogador depende do **Acesso Rápido (Loadout / Quickbar)** para sobreviver e trocar de arma no meio do combo.
    
- **Sistema Híbrido (Slots + Peso):** Os itens são divididos em abas organizadas por categoria, mas cada jogador tem um limite de **Carga (Peso)** baseado no atributo `FOR` (Força) ou em **Mochilas/Bolsas** equipadas.
    

### 2. Estrutura de Equipamentos (Paper Doll + Loadout Tático)

O personagem possui dois grupos de slots:

#### A. Loadout de Combate Ativo (Troca Rápida com `1`, `2`, `3` ou `Q`)

- **Slot de Arma Primária / Secundária / Terciária (3 Slots):** Permite alternar entre armas diferentes no meio do combo (ex: Adagas → Lança → Espada Grande) ou equipar uma **Arma Transformável** (que ocupa 1 slot mas tem 2 modos de ataque, estilo _Guarda-Chuva de Mil Chances_).
    
- **Slot de Mão Secundária (Off-hand):** Escudo leve (bônus de _Parry_), grimório, adaga de aparar ou aljava.
    

#### B. Equipamento de Corpo (6 Slots)

- **Cabeça:** Elmos, máscaras (ex: máscara de pássaro estilo SLF — pode dar bônus exóticos como _+Crítico_ e _-Defesa_).
    
- **Peitoral:** Armaduras leves, médias ou pesadas (impacta diretamente na velocidade de _Dash_ e custo de estamina).
    
- **Luvas:** Afeta velocidade de ataque e redução de _delay_ na troca de arma.
    
- **Botas:** Afeta velocidade de movimento e distância do _Perfect Dodge_.
    
- **Acessório 1 e 2 (Anéis / Amuletos / Capas):** Focados em passivas únicas (ex: _"Recupera 5% de estamina após um Parry perfeito"_).
    

### 3. Categorias (Abas da Mochila)

Para manter a interface limpa e fácil de codar:

1. **Armas:** Exibe Dano Base, Escala de Atributos (`FOR`/`AGI`/`DES`/`INT`), **Durabilidade**, **Peso** e as _Weapon Skills_ desbloqueadas.
    
2. **Armaduras & Acessórios:** Defesa, Peso, Bônus de Atributos e Efeitos Passivos.
    
3. **Consumíveis (Stackáveis):** Poções de HP/MP/Estamina, elixires de buff temporário e pedras de afiar (reparo rápido).
    
4. **Materiais & Drops de Chefe:** Partes quebradas de monstros (ex: _Garra do Lobo de Cristal_), minérios e relíquias para forja/upgrade.
    
5. **Itens Chave / Únicos:** Chaves de masmorra, mapas secretos e itens de _Unique Scenarios_ (não podem ser descartados nem vendidos).
    

### 4. Mecânicas Especiais (O toque SAO / SLF / TKA)

- **Durabilidade & Desgaste (SLF + TKA):**
    
    - Armas e armaduras perdem durabilidade conforme o uso e quando o jogador toma golpes diretos.
        
    - **Bônus de Parry Perfeito:** Aparar um golpe no frame exato **não consome durabilidade** da arma (recompensa habilidade).
        
    - **Estado "Quebrado":** O item não some do inventário, mas seus atributos caem em 70% até ser reparado por um ferreiro ou usando um _Kit de Reparo_.
        
- **Raridade vs. Qualidade de Forja:**
    
    - **Comum (Cinza) → Incomum (Verde) → Raro (Azul) → Épico (Roxo) → Lendário (Dourado) → Único / Relíquia (Ciano/Vermelho).**
        
    - Um item _Comum_ feito com material de chefe único e forjado com maestria pode superar um item _Épico_ padrão em builds específicas (ex: foco em _glass cannon_ ou velocidade de ataque).
        
- **Vinculação de Item (Soulbound):**
    
    - Equipamentos de _Unique Monsters_ ou recompensas de _Títulos_ ficam vinculados à conta do jogador, mas materiais e armas craftadas podem ser negociados entre jogadores/guildas.
        

### 5. Estrutura de Dados (Para quem vai prototipar/codar)

Se você for implementar isso em um protótipo (ex: Java, C#, Python ou Godot/Unity), a arquitetura base fica super limpa usando orientação a objetos / JSON:

```
{
  "item_id": "wpn_dagger_twin_01",
  "nome": "Presas da Sombra",
  "categoria": "ARMA",
  "raridade": "RARO",
  "subtipo": "ADAGAS",
  "peso": 1.8,
  "empilhavel": false,
  "max_stack": 1,
  "durabilidade_atual": 100,
  "durabilidade_max": 100,
  "status": {
    "dano_base": 24,
    "escala_agi": 1.4,
    "escala_des": 1.1,
    "velocidade_ataque": 1.6
  },
  "skills_associadas": ["skill_shadow_step", "skill_bleed_flurry"],
  "passiva": "+10% de dano crítico ao acertar pelas costas"
}
```

### 6. Regras de UX / Interface (UI)

- **Quickbar (Atalhos `1-3` para Armas, `4-7` para Consumíveis):** Sempre visível no canto inferior da tela.
    
- **Comparação Rápida (Tooltip):** Ao passar o mouse em uma arma/armadura na mochila, mostra automaticamente a diferença (`+5` em verde / `-3` em vermelho) comparada ao item equipado no mesmo slot.
    
- **Botão "Trancar Item" (Lock):** Impede que o jogador venda ou desmonte por engano uma arma rara ou de coleção.