# macOS-KDE-Pack

Deixa o **KDE Plasma 6** com o visual e o jeito de usar do **macOS 27 (modo escuro)**.
Foi feito e testado no **Bazzite (Fedora Atomic) com Plasma 6.8**, em Wayland, em português do Brasil.
Em outra versão do Plasma 6 o instalador avisa, e o pacote se protege sozinho:
- a tela de bloqueio e o alerta de sair do Mac são **testados antes de entrar** (a cada login em que o Plasma mudou);
  se não carregarem, ficam os do KDE e o motivo vai para `~/.local/share/mac-layout/shell-lockscreen.log`;
- cada widget do Mac também é testado; se algum não carregar, aparece um aviso, o motivo vai para
  `~/.local/share/mac-layout/widgets.log` e, ao recriar as barras, ele é trocado pelo equivalente do KDE.
Plasma 5 não é suportado (os widgets e a tela de bloqueio usam APIs do Plasma 6).

Não traz nenhum dado pessoal: não inclui fotos, histórico, contas, nomes nem o papel de parede de ninguém. Os caminhos são preenchidos na hora da instalação com a pasta pessoal de quem instala.

## Sistemas compatíveis

Precisa de **KDE Plasma 6** (de preferência 6.8, a versão testada). O instalador reconhece o sistema e sabe instalar as
dependências (Kvantum, efeito de cantos arredondados, ImageMagick, Pillow) com o gerenciador de pacotes de cada um,
sempre mostrando o comando e pedindo confirmação.

| Sistema | Instalação das dependências | Cantos arredondados das janelas | Tela de login | Situação |
|---|---|---|---|---|
| **Bazzite, Kinoite, Aurora** (Fedora Atomic) | `rpm-ostree` (reinicie e abra o `.run` de novo) | COPR `matinlotfali/KDE-Rounded-Corners` | Plasma Login | **testado de ponta a ponta** |
| **Fedora KDE** (Workstation/KDE Spin) | `dnf` | COPR `matinlotfali/KDE-Rounded-Corners` | Plasma Login | mesma base do Bazzite; o caminho com `dnf` não foi testado à parte |
| **Arch, EndeavourOS, CachyOS** | `pacman` | sem pacote oficial: AUR `kwin-effect-rounded-corners-git` (o instalador explica e segue sem) | Plasma Login | dependências testadas em container |
| **openSUSE Tumbleweed** | `zypper` (`kvantum-qt6`) | sem pacote: o instalador segue sem | SDDM ou Plasma Login | dependências testadas em container |
| **Kubuntu, KDE neon** | `apt` | PPA `ppa:matinlotfali/kde-rounded-corners` (oferecido à parte) | SDDM | dependências testadas em container (Ubuntu 26.04) |
| **Debian 13** | `apt` | sem pacote: o instalador segue sem | SDDM | dependências testadas em container |

- "Testado em container" quer dizer: o instalador reconheceu o sistema, instalou as dependências e achou o Kvantum,
  o ImageMagick e o Pillow nos caminhos daquele sistema. A sessão gráfica completa só foi testada no Bazzite.
- Sem o efeito de cantos, tudo funciona; só as janelas ficam com os cantos do tema (menos arredondados).
- **Wayland** é o recomendado. No **X11** quase tudo vale igual, mas não foi testado (o instalador avisa).
- **Tela de login:** onde for SDDM, dá para levar tema, fontes e cursor pelas Configurações (ver "Passos manuais").
  O Plasma Login não aceita temas.

---

## Instalar (um clique)

1. Copie **`macOS-KDE-Pack.run`** para o computador novo (é um arquivo só).
2. Dê **clique duplo** nele. Se o Dolphin perguntar, escolha "Executar".
   - Abre um terminal com este LEIA-ME; role com as setas e tecle **q** para seguir.
   - Responda **S** para instalar. Tudo é feito com backup antes.
   - Se o clique duplo não fizer nada (a permissão de execução se perde em alguns pen drives e downloads):
     clique com o botão direito → *Propriedades* → *Permissões* → marque *É executável*.
     Ou, no terminal: `bash macOS-KDE-Pack.run`
3. Se faltar o **Kvantum**, o efeito de **cantos arredondados**, o **ImageMagick** ou o **Pillow**, o instalador mostra o
   comando (dnf, pacman, zypper ou apt) e oferece instalar; pede a senha de administrador.
   No Bazzite, Kinoite ou Aurora isso usa `rpm-ostree`: reinicie e abra o `.run` de novo.
4. No fim, **saia da sessão e entre de novo**.

Só extrair, sem instalar: `bash macOS-KDE-Pack.run --extrair PASTA`.
Opção: `bash macOS-KDE-Pack.run --sem-apple` (ou `./instalar.sh --sem-apple`) não instala as fontes SF, os sons nem os papéis de parede do Mac.

### Passos manuais (precisam de senha de administrador)
- **Tela de login:** abra *Configurações do sistema → Tela de login*. No Fedora KDE com SDDM, use *Tela de login (SDDM)* → *Aplicar configurações do Plasma*.
  1. Em *Configurar a aparência…*, escolha o papel de parede.
  2. Clique em *Aplicar configurações do Plasma* para levar o tema, as fontes e o cursor.
- **Papel de parede:** a instalação põe o **Big Sur dinâmico** na mesa e na tela de bloqueio (muda de quadro com a
  posição do sol, como no Mac). Na versão pública é uma foto livre do Big Sur (domínio público) com 8 versões de luz;
  na versão pessoal (com a pasta `extras-apple`), o original do Mac, e os outros papéis do Mac (Sonoma, iMac, cores
  sólidas…) ficam no seletor do KDE: botão direito na mesa → *Configurar papel de parede*. Se você escolher outro, o
  dinâmico para de mexer na mesa sozinho.
  Vídeo também funciona, pelo plugin "Smart Video Wallpaper Reborn", que já vem incluído.
- **Tela de bloqueio:** usa o papel de parede escolhido em *Configurações → Tela de bloqueio*.

## Apps para um computador novo (opcional)
No fim, o instalador pergunta se você quer apps essenciais do **Flathub**: LibreOffice (escritório), Okular e PDF Arranger
(PDF), Kdenlive (vídeo), Audacity (áudio), OBS Studio (gravar a tela) e VSCodium (criar programas). Mostra o que já está
instalado e o tamanho de cada um, e você escolhe quais; nada é baixado sem confirmação. Eles entram só na sua conta
(`flatpak --user`, sem senha) e ganham ícone no formato do Mac; não são fixados no Dock.
- **ArtCraft** (getartcraft.com) é oferecido à parte, como **experimental**: os apps estão em fase alfa, vários usam IA com
  conta e créditos, e vêm do repositório Flatpak da própria empresa (`artcraft-oci`), não do Flathub.
  Fixar a versão: `flatpak mask --user ai.storyteller.artcraft-launcher` · remover:
  `flatpak uninstall --user ai.storyteller.artcraft-launcher && flatpak remote-delete --user artcraft-oci`.
- **Atualizações:** no Bazzite e no Aurora, o atualizador do sistema (`uupd`) atualiza esses apps todo dia. Nos outros
  sistemas, o Discover atualiza quando você abre; o passo oferece ligar uma atualização diária
  (`mac-flatpak-atualizar.timer`).
- Para rodar o passo de novo: `~/.local/share/mac-layout/apps-essenciais.sh`

## Desfazer
`./desinstalar.sh` restaura o backup que o instalador grava em `~/macOS-KDE-backup-DATA.tar.gz` e remove as peças extras.

---

## O que muda

| Mac | Aqui | Como |
|---|---|---|
| Menu da maçã | Sobre Este Computador, Ajustes do Sistema…, App Store, Itens Recentes ›, Forçar Encerrar… ⌥⌘⎋, Repousar, Reiniciar…, Desligar…, Bloquear Tela ⌃⌘Q, Finalizar Sessão… ⇧⌘Q | `org.mac.applemenu` |
| Barra de menus | barra superior transparente de 30 px: maçã, nome do app, menu global e, à direita, bandeja, lupa, Central de Controle e relógio "Dom. 29 de nov.  12:00" | `layout-mac.js` + widgets `org.mac.*` |
| Dock | Dock flutuante de vidro, com reflexo na borda, separador e Lixeira (vazia ou cheia) | painel nativo + `panel-background.svgz` gerado (`vidro-dock-reflexo.py`) |
| Spotlight | **Meta+Espaço**: cápsula de vidro centralizada; ao digitar, aparecem os resultados (apps, arquivos, contas, configurações) | `org.mac.spotlight` (usa o KRunner/Milou por baixo) |
| Apps (antigo Launchpad) | **Ctrl+Meta+L** ou ícone "Apps" do Dock: grade com busca e categorias | `org.mac.apps` |
| Central de Controle | módulos de vidro: Wi‑Fi, Bluetooth, som, tela, mídia… | `org.mac.controlcenter` |
| Central de Notificações | clique no relógio: cartões de vidro e "Limpar" | `org.mac.clock` |
| Visualização Rápida | **Ctrl+Espaço** no Dolphin: imagem, vídeo, PDF, texto; as setas passam de arquivo | `org.mac.quicklook` + `~/.local/bin/mac-quicklook-info` |
| Forçar Encerrar | **Alt+Meta+Esc** (⌥⌘Esc) | `org.mac.forcequit` |
| ⌘Tab | **Alt+Tab**: faixa de vidro com ícones grandes | `kwin/tabbox/mac_switcher` |
| Mission Control | **Meta+W** (Visão geral do KDE) | nativo |
| Janelas | botões vermelho, amarelo e verde à esquerda em **todos** os apps (inclusive Edge, Chrome, Brave, VS Code, que ganham a barra de título do sistema a cada login); cantos de 16 px (squircle); sombra do Mac; efeito gênio ao minimizar | Aurorae WhiteSurLiquid-dark (ajustado) + KDE-Rounded-Corners + magiclamp |
| Finder | Dolphin em lista com setinhas, linhas alternadas, botões em cápsula, lateral "Favoritos/Localizações" (Aplicativos, Mesa, Documentos, Downloads, usuário, Macintosh HD, Rede, Recentes), tipo "Pasta" | Kvantum + `dolphinrc` + `pack-lugares.py` + `kio6.mo` |
| Tela de bloqueio | data e relógio grandes no topo; iniciais (ou foto), nome e cápsula "Digite a Senha" embaixo | `mac-layout/lockscreen-mac` |
| Alerta de sair | painel pequeno de vidro com contagem de 60 s e botões em cápsula | `mac-layout/logout-mac` |
| Terminal | perfil "Clear Dark" (fundo azul-escuro), SF Mono, abas só quando há mais de uma | `konsole/macOS.profile` |
| Menus, alertas e botões | vidro translúcido, destaque azul #0A84FF, botões em cápsula sem ícone | Kvantum `KSilverGateDark` (ajustado) |
| Cores, fontes, cursor e sons | esquema `macOS27Dark`, SF Pro e SF Mono, cursor do Mac, sons do Mac | `extras-apple/` + `macOS-27-cursors` |
| Fontes nas páginas da web | páginas que pedem `-apple-system`, `BlinkMacSystemFont`, `Helvetica Neue` ou `SFMono-Regular` saem em SF, também nos navegadores Flatpak (Edge, Chrome, Firefox…) | `60-mac-sf.conf` + `fontes-flatpak-mac.sh` (a cada login) |
| Papel de parede | Big Sur dinâmico (8 quadros conforme o sol, pela hora e pelo fuso horário) na mesa e na tela de bloqueio; na versão pessoal, demais papéis do Mac no seletor | `papel-dinamico-mac.py` + timer `mac-papel-dinamico` (a cada 10 min) |
| Ícones | todos no formato do Mac em **Tom escuro**: ladrilho squircle 206/256, fundo escuro e símbolo na cor da marca; **nítidos** no Dock (PNGs reduzidos com Lanczos em vez do PNG embutido serrilhado). Apps instalados depois ganham ícone no formato do Mac e a versão nítida, sozinhos | `icones-auto.py` + `icones-nitidos.py` + serviço `icones-mac-auto.path` |

### Atalhos
| Ação | Atalho |
|---|---|
| Spotlight | Meta+Espaço |
| Apps | Ctrl+Meta+L |
| Visualização rápida (no Dolphin) | Ctrl+Espaço |
| Forçar Encerrar | Alt+Meta+Esc |
| Trocar de app | Alt+Tab |
| Mission Control | Meta+W |
| Menu da maçã | Alt+F1 |
| KRunner (busca clássica do KDE) | Alt+F2 |
| Mission Control | Ctrl+↑ (ou Meta+W) |
| Janelas do app | Ctrl+↓ |
| Fechar app (⌘Q) | Meta+Q |
| Minimizar (⌘M / ⌘H) | Meta+M / Meta+H |
| Tela cheia (⌃⌘F) | Meta+Ctrl+F |
| Bloquear a tela (⌃⌘Q) | Meta+Ctrl+Q ou Meta+L |
| Finalizar sessão (⇧⌘Q) | Meta+Shift+Q |
| Captura: tela inteira / seleção / ferramenta (⌘⇧3/4/5) | Meta+Shift+3 / 4 / 5 (salva na Mesa como "Captura de Tela …") |
| Emojis (⌃⌘Espaço) | Meta+Ctrl+Espaço |

⌘ = tecla Meta (a do Windows). Os atalhos do KDE continuam funcionando. Ctrl+←/→ (trocar de mesa no Mac)
não foi usado: no Linux esse atalho pula palavras ao digitar. Para voltar os atalhos do KDE: `atalhos-mac.py --reverter`.

---

## Estrutura do pacote
```
instalar.sh / desinstalar.sh / Instalar (clique duplo).desktop
pack-lugares.py      barra lateral do Dolphin (gerada para quem instala)
pack-dock.py         Dock só com os apps que existem no computador
arquivos/
  plasmoids/         widgets org.mac.* + Application Title Bar + Panel Colorizer
  wallpapers/        Smart Video Wallpaper Reborn
  desktoptheme/      WhiteSurLiquid-dark (Dock de vidro, realces zerados)
  look-and-feel/     WhiteSurLiquid-dark (defaults corrigidos)
  aurorae/           moldura das janelas (botões do Mac, sem a faixa de baixo)
  color-schemes/     macOS27Dark
  Kvantum/           KSilverGateDark (menus translúcidos, cápsulas, acento azul)
  icons/             MacOS-Like-Dark, cursores, SF Symbols da barra (hicolor/mac-*)
  kwin/tabbox/       Alt+Tab estilo ⌘Tab
  konsole/, kxmlgui5/ Terminal e barras do Dolphin/Konsole
  mac-layout/        scripts: layout-mac.js (barras), restaurar-barras.sh, ajustar-bandeja.py,
                     vidro-dock*.py, shell-lockscreen-mac.sh, conferir-widgets.sh, lockscreen-mac/, logout-mac/, icones-auto.py,
                     papel-dinamico-mac.py, fontes-flatpak-mac.sh, apps-essenciais.sh
  bin/               abrir-apps, mac-quicklook-info
  dolphin/, config/  vista em lista, tipo "Pasta", fontconfig, serviços de ícones e do papel de parede dinâmico
extras-apple/        fontes SF, sons e papéis de parede do macOS (só na versão pessoal; pule com --sem-apple)
papeis-de-parede/    Big Sur de foto livre, 8 quadros (só na versão pública; créditos em CREDITOS.txt)
```
Depois de instalado, tudo fica em `~/.local/share/mac-layout/`.

## Manutenção
- **Recriar as barras** (se algo sumir): `~/.local/share/mac-layout/restaurar-barras.sh`
- **Tela de bloqueio e alerta de sair:** o Plasma lê esses arquivos do pacote do *shell*. Por isso existe uma cópia em `~/.local/share/plasma/shells/`, refeita a cada login por `~/.config/plasma-workspace/env/mac-lockscreen.sh`, então atualizações do Plasma continuam chegando. Antes de entrar, o QML é testado sem abrir janela (`shell-lockscreen-mac.sh --testar` mostra o resultado). Para remover: `shell-lockscreen-mac.sh --remover`.
- **Conferir os widgets** (depois de atualizar o Plasma): `~/.local/share/mac-layout/conferir-widgets.sh --agora` (leva cerca de 45 s; diz "ok" ou quais não carregam).
- **Ícones de apps novos:** `icones-auto --listar | --aplicar ID | --reverter ID`
- **Ícones nítidos:** `icones-nitidos.py --instalados` (refaz para todos os apps) · `--reverter [NOME]`
- **Papel de parede dinâmico:** `papel-dinamico-mac.py --estado` (local, posição do sol e quadro) · `--ligar` (põe o Big Sur
  de novo na mesa e no bloqueio) · `--desligar` (para o timer). A localização vem do fuso horário; para mais precisão, crie
  `~/.config/mac-papel-dinamico.conf` com `lat=-23.55` e `lon=-46.63` (exemplo).
- **Fontes do Mac nos Flatpak:** `fontes-flatpak-mac.sh` (copia os apelidos de fonte para apps novos) · `--remover`
- **Vidro do Dock:** `vidro-dock-reflexo.py <panel-background.svgz.orig> <destino> 0.02 1.625`
- **Montar o pacote de novo** (na máquina de origem): `~/.local/share/mac-layout/montar-pack.sh`

## Limitações conhecidas
- **Tela de login e troca de usuário:** o Plasma Login (gerenciador de login do Bazzite/Fedora) não aceita temas; dá para trocar só o papel de parede. A tela de bloqueio (Meta+L) é a do Mac.
- O Dolphin não tem visualização em **colunas** nem **galeria**. A lista com setinhas é a mais próxima.
- **Configurações do sistema** não muda de layout como os Ajustes do Mac.
- A dica do Dock mostra nome e descrição, em vez de só o nome.
- O rodapé do Dolphin pode mostrar "0 B livres" em sistemas imutáveis. É um erro do Dolphin.

## Créditos (componentes de terceiros incluídos)
WhiteSur KDE (vinceliuice, GPL), MacOS-Like icons (Scrimas), KSilverGate Kvantum (Carel3DS), Application Title Bar (antroids, GPL), Panel Colorizer e Smart Video Wallpaper Reborn (luisbocanegra, GPL), KDE-Rounded-Corners (matinlotfali, GPL).
Foto do papel de parede da versão pública: "Rocky coastline at Big Sur, CA", Thomas Marban, CC0 1.0 (Wikimedia Commons).
Fontes SF, sons e papéis de parede do macOS (só na versão pessoal) são da Apple. Use apenas em computadores seus.
