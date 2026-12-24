# BeyondWorld

RPG de ação em pixel art feito no **Godot 4.8** para jogar sozinho ou em grupo de até **4 pessoas**, com **crossplay entre PC (Windows) e celular (Android)** no mesmo mundo.

---

## 📱 Download (Android)

> **[⬇️ Baixar BeyondWorld.apk (Android)](https://github.com/SEU-USUARIO/SEU-REPOSITORIO/releases/latest/download/BeyondWorld.apk)**
>
> *Ou acesse a aba **[Releases](https://github.com/SEU-USUARIO/SEU-REPOSITORIO/releases)** para ver todas as versões.*

- **Arquivo:** `BeyondWorld.apk` (~61,8 MB)
- **Requisitos:** Android `arm64-v8a` (maioria dos celulares atuais) — orientação paisagem (horizontal)
- **Versão do jogo:** mantenha a mesma versão no PC e no celular para jogar em grupo

### Como instalar no celular

1. Abra o link de download acima no navegador do seu celular.
2. Quando o download terminar, toque no arquivo **`BeyondWorld.apk`**.
3. Se o Android avisar sobre fonte desconhecida, toque em **Configurações** e ative **Permitir desta fonte** para o navegador.
4. Toque em **Instalar** e depois em **Abrir**.

> **Dica:** durante a partida multiplayer no celular, evite minimizar o jogo — o Android pausa o app em segundo plano e a conexão pode cair (seu personagem é salvo automaticamente antes de pausar).

---

## 🎮 Jogar com amigos (PC + Android)

1. Um jogador escolhe **Abrir meu mundo para amigos**. O IP dele aparece em **Tab > Grupo** (ou no botão de menu no celular).
2. Os outros jogadores digitam esse IP na tela inicial e clicam/tocam em **Entrar no mundo do amigo**.

Cada jogador usa o próprio personagem, salvo no próprio aparelho. Itens, nível e habilidades vão e voltam com você; o progresso das regiões abertas é o do dono do mundo.

- **Mesma rede Wi-Fi / LAN:** use o IP local que começa com `192.168.`. Se o celular não encontrar a sala no PC, libere o jogo no **Firewall do Windows** (porta **`7777 UDP`**).
- **Pela internet:** use **Tailscale** (funciona no PC e no Android) ou **Radmin VPN** (PC), ou libere a porta **`7777 UDP`** no roteador de quem abriu o mundo.

---

## 🕹️ Controles

### No celular (toque)

| Onde | Ação |
|---|---|
| Lado esquerdo da tela | Andar (joystick virtual aparece sob o dedo) |
| Botão grande | Atacar. Segure para golpe pesado ou puxar o arco; arraste para mirar |
| Escudo / bota | Parry (pisca na hora certa) / Esquiva |
| Três botões acima | Habilidades (em áreas, arraste para mirar ou solte no inimigo mais perto) |
| Frascos / armas | Poções / Trocar de arma (pisca em verde na hora do Swap) |
| Placa contextual | Falar, descansar ou segurar para levantar um amigo caído |
| Botões ao lado do mapa | Mochila e menu |
| Botão Voltar do Android | Fecha o menu aberto ou abre as opções |

Sem arrastar, a mira vai automaticamente no inimigo mais perto. Em **Opções** você pode escolher **Toque: Automático / Ligado / Desligado**, além de ajustar o **tamanho** e a **opacidade** dos botões.

### No PC (teclado e mouse)

| Tecla | Ação |
|---|---|
| `WASD` / Mouse | Andar / Mirar |
| Botão esquerdo | Atacar (segure para golpe pesado ou puxar o arco) |
| Botão direito | Parry |
| `Espaço` | Esquiva |
| `E`, `R`, `F` | Habilidades da arma |
| `1`, `2`, `3` ou `Q` | Trocar de arma |
| `4`, `5`, `6` | Poções |
| `G` | Falar; segure para levantar um amigo |
| `Tab` / `Esc` | Menu / Opções |
| Arrastar (mouse ou dedo) | Na mochila: equipar, trocar, guardar, desmontar, dar ou jogar fora |

---

## 💻 Rodar pelo código-fonte

1. Instale o **Godot 4.8**.
2. Abra o arquivo `project.godot` e aperte **F5**.
3. Para gerar o APK novamente: **Projeto > Exportar > Android** (o preset já está configurado em `export_presets.cfg`).

Para detalhes de código, pastas, testes automáticos e balanceamento, consulte o [LEIA-ME.md](LEIA-ME.md).

---

## 📜 Créditos e avisos

- **Personagens e base do mundo:** Pixel Crawler - Free Pack, de Anokolisa.
- **Monstros, masmorras, ícones e efeitos:** Assets by Nika Studio (itch.io).
- **Catacumbas:** Szadi art.
- **Floresta:** TopDownFantasy-Forest (sem arquivo de licença incluso).
- **Interface (ícones):** pacote `FREE VERSION` (sem arquivo de licença incluso).
- **Mordekaiser:** arte feita por fã (`Dreadnought_Mordekaiser_1.0`), inspirada em League of Legends — **uso apenas não comercial**.
