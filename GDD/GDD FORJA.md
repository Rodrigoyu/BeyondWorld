**Sistema de Forja, Crafting e Upgrade de Armas**, focado na criação de equipamentos personalizados (estilo _Guarda-Chuva de Mil Chances_ de **The King's Avatar**) e no uso de drops raros ganhos pela forma de lutar (estilo **Shangri-La Frontier**).

### 1. Conceito Central: "Forja Modular, Não Apenas +1"

Em vez do clichê de clicar em um botão para deixar a arma `+10` com risco de quebrar e sumir, a forja aqui é um **quebra-cabeça de engenharia**. O jogador (ou ferreiro) monta e evolui uma arma escolhendo **materiais** e **módulos** que alteram diretamente como ela funciona no combate.

- **Qualquer Arma Pode Virar "Prateada" (Customizada):** Inspirado em TKA, armas feitas do zero por jogadores usando o **Editor de Equipamentos** ganham a tag **Custom** (Equivalente às _Silver Weapons_), podendo ter formatos únicos, múltiplos modos e requisitos exatos para a build do dono.
    

### 2. Os 3 Pilares da Forja

#### A. Construção Modular (Os 4 Componentes)

Toda arma é formada por 4 slots internos. Trocar um material muda os status e passivas da arma:

1. **Lâmina / Ponta (Dano e Elemento):** Define o dano base, tipo de dano (Corte, Perfuração, Impacto) e efeitos elementais (ex: _Garra do Lobo de Cristal_ adiciona dano de gelo e sangramento).
    
2. **Núcleo / Cristal (Habilidade e Passiva):** Define a **Weapon Skill** especial e a escala de atributo (`FOR`, `AGI`, `DES`, `INT`).
    
3. **Empunhadura / Cabo (Controle e Peso):** Define a velocidade de ataque, custo de estamina e o tempo de janela para **Parry Perfeito**.
    
4. **Mecanismo de Transformação (Opcional - Estilo TKA) — _adiado_:** Um componente raro que permite fundir duas armas em uma só (ex: _Espada + Lança_), definindo qual estado é o modo rápido e qual é o modo pesado.
    

#### B. Minigame de Forja (Habilidade do Ferreiro) — _adiado_

> Fica para depois do protótipo. Até lá, toda arma sai com qualidade `B` (`1.00x`).

Para reforçar a filosofia _skill-based_, a qualidade final da arma depende de um **minigame de timing** na bigorna (em vez de pura sorte/RNG):

- **Controle de Temperatura:** Manter o minério na zona ideal (dourada) aumenta a **Pureza**.
    
- **Batidas de Martelo (Rhythm/Timing):** Acertar os pulsos de brilho no metal define a **Qualidade da Forja** (`C` → `B` → `A` → `S` → `S+`).
    
- **Resultado:** Uma arma feita com materiais simples, mas com forja `S+`, supera uma arma mal forjada (`C`) feita com materiais mais raros.
    

#### C. Evolução e Refino (Sem Destruir o Item)

Em vez de destruir a arma ao falhar um upgrade (mecânica frustrante):

- **Têmpera (Upgrade de Nível da Arma):** Usa **Minérios de Refino** + **Fragmentos de Monstro**. **Nunca falha:** o limite é conseguir os materiais. Cada nível dá **+6% de dano base**, até **+5** (+30%).
    

|**Têmpera**|**Dano base**|**Minérios de Refino**|**Fragmentos de Monstro**|
|---|---|---|---|
|**+1**|`+6%`|`3`|`2`|
|**+2**|`+12%`|`6`|`4`|
|**+3**|`+18%`|`10`|`7`|
|**+4**|`+24%`|`15`|`11`|
|**+5**|`+30%`|`22`|`16`|

_Quantidades iniciais, para testar._

    
- **Transferência de Alma / Reciclagem:** O jogador pode **desmontar** uma arma antiga para recuperar o **Núcleo** ou **Lâmina** e encaixá-los em uma nova base de nível mais alto (permitindo que o jogador mantenha sua arma favorita do início ao fim do jogo).
    

### 3. Economia e Materiais (O Fator Shangri-La Frontier)

Os materiais não caem de forma genérica de qualquer inimigo — eles vêm da **maneira como você luta**:

- **Drops Padrão:** Minérios coletados em veios pelo mapa e couros/ossos comuns.
    
- **Drops de Condição Especial:** Derrotar um monstro sem deixar ele acertar um golpe, ou usando apenas dano de impacto, gera um material com a tag **"Intacto"** (bônus de +15% nos atributos da forja).
    

### 4. Exemplo Prático de Arma Customizada

- **Nome:** _Garras do Eclipse (Custom / Rank S)_
    
    - **Lâmina:** _Presas de Wyvern Sombrio_ (Alto dano de corte + Sangramento)
        
    - **Núcleo:** _Coração de Golens de Mercúrio_ (Aumenta escala de `AGI` para `S`)
        
    - **Empunhadura:** _Fio de Seda de Aranha de Cristal_ (-20% de peso, acelera a troca de arma)
        
    - **Mecanismo:** _Articulação de Dupla Fase_ (Alterna entre **Adagas Duplas** para combo rápido e **Foice Curta** com alcance estendido ao apertar `X`).
        

### 5. Estrutura de Dados (Para Prototipar em Código)

Seguindo o padrão do inventário, você pode representar uma arma modular em JSON/POO assim:

```
{
  "arma_custom_id": "custom_001",
  "nome": "Garras do Eclipse",
  "criador": "Rodrigoyu",
  "qualidade_forja": "S",
  "nivel_tempera": 3,
  "componentes": {
    "lamina": "mat_wyvern_fang_intacto",
    "nucleo": "mat_mercury_core",
    "empunhadura": "mat_crystal_silk",
    "mecanismo": "mec_dual_phase_01"
  },
  "atributos_finais": {
    "dano_fisico": 68,
    "peso": 2.4,
    "velocidade_ataque": 1.85,
    "velocidade_troca": "+20%",
    "bonus_parry_frame": "+15%"
  },
  "passiva_unica": "Trocar de modo durante um combo reseta o custo de estamina do próximo golpe."
}
```

### 6. Regras de UI / UX da Bigorna

- **Pré-visualização em Tempo Real:** Antes de clicar em "Forjar", a tela mostra a silhueta/ícone da arma, o **gráfico de atributos** (Dano, Velocidade, Peso, Alcance) e a comparação direta com a arma que o jogador já está usando.
    
- **Receitas Descobertas (Blueprints) — _adiado_:** O jogador não vê todas as receitas do jogo de cara; combinar materiais inéditos na bigorna registra uma **Receita Secreta** no diário de forja.