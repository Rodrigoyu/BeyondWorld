# BeyondWorld (Godot)

RPG de ação para jogar sozinho ou em grupos de até 4 pessoas, no PC (Windows) e no celular (Android), todos no mesmo mundo. Abra o `project.godot` no Godot 4.8 e aperte F5.
O plano do jogo está na pasta `GDD`, e os números em `tabelas de balanceamento`.

## Jogar com amigos

1. Um jogador clica em **Abrir meu mundo para amigos**. O IP dele aparece em Tab > Grupo.
2. Os outros escrevem esse IP e clicam em **Entrar no mundo do amigo**.

Cada um joga com o próprio personagem, salvo no próprio PC: itens, nível e habilidades vão e voltam com ele. As regiões abertas são as do dono do mundo.

Na mesma casa, use o IP que começa com 192.168. Pela internet, o mais fácil é todos usarem Radmin VPN ou Tailscale; sem isso, libere a porta 7777 UDP no roteador. Todos precisam da mesma versão do jogo.

Para mandar o jogo: **Projeto > Exportar > Windows** (o Godot pede para baixar os modelos de exportação na primeira vez). Para celular, veja **Android** mais abaixo.

No celular, não minimize o jogo durante a partida: o Android pausa o jogo e a conexão pode cair. O personagem é salvo antes. Se quem minimizar for o dono do mundo, todos voltam para a tela inicial.

## Controles

| Tecla | Ação |
|---|---|
| WASD / mouse | Andar / mirar |
| Botão esquerdo | Atacar. Segure para o golpe pesado, ou para puxar o arco |
| Botão direito | Parry |
| Espaço | Esquiva |
| E, R, F | Habilidades da arma |
| 1, 2, 3 ou Q | Trocar de arma |
| 4, 5, 6 | Poções |
| G | Falar; segure para levantar um amigo |
| Tab / Esc | Menu / opções |
| Arrastar (mouse ou dedo) | Na mochila: equipar, trocar, guardar, desmontar, dar ou jogar fora |

### No toque

| Onde | Ação |
|---|---|
| Lado esquerdo da tela | Andar (o joystick nasce embaixo do dedo) |
| Botão grande | Atacar. Segure para o golpe pesado ou para puxar o arco; arraste para mirar |
| Escudo / bota | Parry (pisca na hora certa) / esquiva |
| Três botões acima | Habilidades. As de área: arraste para escolher o lugar, ou solte para cair no inimigo mais perto |
| Frascos / armas | Poções / trocar de arma (pisca em verde na hora do Swap) |
| Placa que aparece perto de alguém | Falar, descansar, ou segurar para levantar um amigo |
| Quadradinhos ao lado do mapa | Mochila e menu |
| Voltar do Android | Fecha o menu, ou abre as opções |

Sem arrastar, a mira vai sozinha no inimigo mais perto. Em **Opções** dá para escolher **Toque: Automático, Ligado ou Desligado**, o tamanho e a opacidade dos botões. No PC, use **Ligado** para experimentar com o mouse. Num notebook com tela de toque, use **Desligado** para jogar com teclado e mouse.

## Onde mudar as coisas (`scripts/rpg`)

| Arquivo | O que tem |
|---|---|
| `regras.gd` | Todos os números: armas, habilidades, materiais, inimigos e golpes dos chefes |
| `ficha.gd` | O personagem: atributos, itens, forja e salvar |
| `jogador.gd` | Controles, combos, parry, esquiva e troca de arma |
| `inimigo.gd` | Inteligência dos inimigos e fases dos chefes |
| `campo.gd` | A partida: rede, prêmios, duelo, dia e noite |
| `chao.gd` | O mapa: rios, pontes, árvores, ruínas e o que fica em cada região |
| `clima.gd` | Vaga-lumes, folhas e almas no ar |
| `hud.gd`, `painel.gd` | Informações na tela e menu |
| `controles_toque.gd` | Botões de toque, joystick, mira automática e área segura da tela |
| `duelos.gd` | Duelos de 1 contra 1 e em times: convite, quem caiu, placar e resumo |
| `trocas.gd` | Troca segura entre dois jogadores |
| `tela_inicial.gd`, `titulo_pixel.gd` | Tela inicial (cena `cenas/tela_inicial.tscn`) |
| `jogo.gd` | Começa a partida: sozinho, host ou entrando no mundo de um amigo |
| `vaga.gd` | O quadradinho de item que se arrasta |
| `visual.gd` | Cores e molduras da interface |

Para deixar os monstros mais fáceis ou mais difíceis, mude os números do começo de `regras.gd`: `QUANTIDADE`, `RITMO_ATAQUE`, `AGILIDADE`, `XP_COMUM` e `RENASCER`. O valor 1.0 é o das tabelas de balanceamento.

## Teste automático

`godot --headless --path . res://cenas/jogo.tscn -- --teste=combate --perfil=teste`

Partes: combate, corrente, defesa, kaelen, mordekaiser, caminho, mundo, telas, teclas, novato, arrastes, calmos, inicial, dedos, dedos_ui, seis (atributos, som e ícones). `ouvir` grava as músicas geradas em .wav na pasta de dados. Estas precisam rodar ao mesmo tempo, cada uma com o seu `--perfil`: `host` e `amigo`; `trocar_a` e `trocar_b`; `time1`, `time2`, `time3` e `time4`; `chefe_a` e `chefe_b` (chefes em dupla).

Lutas inteiras contra os chefes, com um robô jogando: `luta_guardiao`, `luta_kaelen`, `luta_mordekaiser` e `luta_eco`. `escapar` confere se dá para sair dos golpes de área grande. Use `--fixed-fps 60` antes de `--path` para acelerar e `--semente=N` no fim para sortear outra luta.

## Duelos, trocas e atributos

- **Duelo:** Tab > Grupo. Com 3 ou 4 pessoas aparece **Duelo em times**: toque nos nomes para montar o Time A e o Time B. Todos precisam aceitar em 30 segundos. Em times, um parceiro pode levantar o outro uma vez. Perder não tira nada.
- **Troca:** Tab > Grupo > **Trocar itens**, ou arraste um item até **Oferecer a** na mochila. Mudar a oferta desmarca as duas confirmações. Se alguém cair bem na hora de concluir, os itens dele ficam guardados e a troca se resolve quando ele voltar **para o mesmo mundo**.
- **Redistribuir atributos:** no Treinador ou na aba Personagem. Grátis na primeira vez e antes do nível 10; depois custa 100 + nível x 25 de ouro (`custo_respec` em `regras.gd`).

## Som e música

Tudo é gerado em código por `scripts/nucleo/som.gd`. Para usar um arquivo seu, ponha com o mesmo nome em uma destas pastas (.ogg, .mp3 ou .wav); ele toma o lugar sozinho:

- `assets/audio/musica`: acampamento, floresta, mata, ruinas, morte, guardiao, kaelen, mordekaiser
- `assets/audio/ambiente`: vento, fogo, agua, eco, grilos
- `assets/audio/efeitos`: golpe, acerto, passo, moeda e os outros da lista `SONS`

## Android

O preset **Android** já está pronto em `export_presets.cfg`: nome BeyondWorld, ícone próprio, paisagem, `arm64-v8a`, permissões `INTERNET` e `ACCESS_NETWORK_STATE`, e sem as pastas de trabalho (`jogo`, `FREE VERSION`, `GDD`, `testes` e outras).

1. Abra **Projeto > Exportar > Android**. Se aparecer um aviso, clique no link dele: o Godot 4.8 baixa e instala o Java e o Android SDK. Instale também os modelos de exportação quando ele pedir.
2. Em **Version**, aumente o **Code** a cada APK novo. O **Unique Name** está como `com.rodrigo`: se mudar, o celular instala como outro jogo, sem o progresso.
3. Clique em **Exportar projeto**, deixe **Exportar com depuração** marcado e salve o `BeyondWorld.apk`.
4. Passe o `.apk` para o celular (cabo, Drive...), abra e permita instalar dessa origem.

Celular antigo de 32 bits: marque também `armeabi-v7a`.

Para jogar com o PC: os dois na mesma rede Wi-Fi e com a mesma versão do jogo. No PC, **Abrir meu mundo para amigos** e veja o IP em Tab > Grupo; no celular, escreva esse IP e toque em **Entrar no mundo do amigo**. Se não conectar, permita o jogo no Firewall do Windows (porta 7777 UDP).

Para publicar numa loja é preciso criar a sua própria chave de assinatura. Guarde a chave e a senha fora do projeto.

Se o jogo ficar lento no celular, comece por `assets/mundo/chao.gdshader` (chão e água) e pelas `PointLight2D` criadas em `campo.gd`.

O nome da pasta de dados continua `rpgLabirintos` de propósito (`custom_user_dir_name` no `project.godot`): é lá que está o progresso já salvo.

## Arte do mundo e do chefe

`node jogo/ferramentas/mundo/criar.js` recorta e recolore os pacotes originais e grava em `assets/mundo` e `assets/chefe`. As cores de cada região ficam nesse arquivo (objetos) e em `assets/mundo/chao.gdshader` (chão e água).

O Mordekaiser vem do pacote `Dreadnought_Mordekaiser_1.0`, feito por fã e inspirado em League of Legends: **só pode ser usado sem fins comerciais**. Se um dia o jogo for vendido ou tiver anúncios, esse chefe precisa sair.

## Ícones

`node jogo/ferramentas/interface/icone.js` gera o ícone do jogo (`icon.svg` e `assets/icones/app`). `node jogo/ferramentas/interface/habilidades.js` gera os 25 ícones de habilidade em `assets/interface/skills`; para trocar um, basta substituir o PNG de 24x24.

## Arte da interface

`node jogo/ferramentas/interface/criar.js` monta `assets/interface` a partir da pasta `FREE VERSION` (precisa do ffmpeg). O pacote veio sem arquivo de licença: confira no site de onde ele foi baixado antes de publicar o jogo.

As placas da tela inicial, dos menus e das informações da partida (tipo `Hud`) ficam em `assets/interface/tema_retro.tres`. Da `FREE VERSION` o jogo usa os ícones. A fonte pixel é gerada por `node jogo/ferramentas/interface/fonte.js`; use tamanhos múltiplos de 12.

## O jogo antigo

A versão dos magos continua em `cenas/principal.tscn` (abra e aperte F6). A pasta `jogo` guarda a primeira versão, em JavaScript.

## Créditos

Monstros, masmorras, ícones e efeitos: **Assets by Nika Studio**, https://nikastudio.itch.io/fantasy-dungeon-top-down-pixel-rpg-asset-pack-unity-6-urp. Catacumbas: **Szadi art**. Floresta: **TopDownFantasy-Forest**, que veio sem licença: confira antes de publicar o jogo.

## Personagens novos

- Para ver: abra `cenas/provador.tscn` no Godot e aperte **F6**.
- Para mudar cores e roupas: edite `jogo/ferramentas/personagens/visuais.js`. Cabelos ficam em `cabelos.js`.
- Para gerar as imagens de novo: `node jogo/ferramentas/personagens/criar.js` (precisa do Node e do ffmpeg).
- Arte de base: Pixel Crawler - Free Pack, de Anokolisa. Pode ser alterada e usada em jogos, mas a arte não pode ser vendida sozinha.
