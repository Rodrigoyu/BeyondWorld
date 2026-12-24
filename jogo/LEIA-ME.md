# A Torre dos Labirintos

RPG de ação em vista de cima. Para jogar, abra o `index.html` com dois cliques.

## Pastas

| Pasta | O que tem |
|---|---|
| `js/dados` | Números e textos do jogo: classes, elementos, inimigos, itens, bênçãos, história |
| `js/nucleo` | Configuração, estado, progresso gravado, som, controles e laço principal |
| `js/mundo` | Vila, torre, geração dos labirintos, paredes e busca de caminho |
| `js/combate` | Golpes, magias, invocações, monstros, projéteis e regras de dano |
| `js/visual` | Desenho do cenário, personagens, efeitos e informações na tela |
| `js/telas` | Menus, lojas, pausa e escolhas |
| `css` | Aparência dos menus |
| `assets` | Imagens que o jogo usa, já recortadas e comprimidas |
| `arte-original` | Pacote de sprites completo e as folhas dos três magos |
| `documentos` | Anotações do jogo (Obsidian) |
| `ferramentas` | Scripts de apoio |
| `versao-para-enviar` | O jogo em um arquivo só (gerado) |
| `versoes-antigas` | As versões anteriores do jogo |

## Onde mudar as coisas

- **Dificuldade:** `js/dados/inimigos.js`. Vida, dano e velocidade ficam em `ENEMY_TYPES`; o aumento por andar, em `HP_PER_FLOOR` e `DMG_PER_FLOOR`.
- **Magos:** `js/dados/classes.js`.
- **Elemento em cada mago:** `ELEMENT_BONUS`, em `js/dados/elementos.js`.
- **Preços, itens e equipamentos:** `js/dados/itens.js`. Coloque itens novos sempre no fim da lista, porque o progresso grava a posição deles.
- **Monstros de cada labirinto e chefes:** `THEMES` e `FLOOR_BOSSES`, em `js/dados/inimigos.js`.
- **Vila:** `js/mundo/vila.js`. Prédios, caminhos, árvores, enfeites e o trajeto dos moradores são listas em blocos.
- **Labirinto novo:** acrescente um tema no fim de `THEMES`. Cada andar sorteia 5 dos temas da lista.
- **Textos da história:** `js/dados/historia.js`.

## Ferramentas (precisam do Node)

- `node ferramentas/gerar-arquivo-unico.js` cria o jogo em um HTML só, para mandar para alguém.
- `node ferramentas/preparar-sprites.js` refaz a pasta `assets` a partir de `arte-original`. Só é preciso ao trocar ou adicionar arte.

## Créditos

Monstros, masmorras, ícones e efeitos: **Assets by Nika Studio**, https://nikastudio.itch.io/fantasy-dungeon-top-down-pixel-rpg-asset-pack-unity-6-urp

Catacumbas: **Szadi art** (uso livre, crédito opcional). Floresta: pacote **TopDownFantasy-Forest**, que veio sem arquivo de licença. Confira a página onde foi baixado antes de publicar o jogo.

A licença do pacote está em `arte-original/FantasyDungeon_v1.4_PNG_Godot_GameMaker/LICENSE.txt` e pede que este crédito seja mantido.
