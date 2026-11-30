# macOS-KDE-Pack

Deixa o **KDE Plasma 6** com o visual e o jeito de usar do **macOS 27 (modo escuro)**, num instalador de **um arquivo só**.
Barra de menus com menu da maçã, Dock de vidro, Spotlight, Central de Controle, Central de Notificações, Visualização
Rápida, ⌘Tab, tela de bloqueio e alerta de sair do Mac, atalhos do Mac (⌘ = tecla Meta), ícones no formato do Mac,
papel de parede do Big Sur que muda com a luz do dia (na mesa e na tela de bloqueio) e muito mais.

O instalador faz **backup antes** de mudar qualquer coisa, e `desinstalar.sh` volta tudo como estava.

![Mesa com a barra de menus, o Dock e o papel de parede do Big Sur de dia](.github/capturas/mesa-dia.jpg)

| Pôr do sol | Noite | Spotlight (⌘ Espaço) |
|---|---|---|
| ![O mesmo papel de parede no pôr do sol](.github/capturas/mesa-por-do-sol.jpg) | ![O mesmo papel de parede à noite](.github/capturas/mesa-noite.jpg) | ![Busca do Spotlight aberta no meio da tela](.github/capturas/spotlight.jpg) |

O papel de parede muda sozinho ao longo do dia, conforme a posição do sol. Capturas da versão pública, numa sessão de teste.

## Instalar

**Opção 1 — baixar o arquivo:** na página de [Releases](../../releases/latest), baixe `macOS-KDE-Pack-publico.run`,
dê clique duplo (ou rode `bash macOS-KDE-Pack-publico.run`). Ele mostra o LEIA-ME no terminal e pergunta antes de instalar.

**Opção 2 — pelo terminal:**

```bash
bash <(curl -fsSL https://github.com/wendellmcs/macOS-KDE-Pack/releases/latest/download/install.sh)
```

O `install.sh` baixa o `.run` da última versão, **confere o SHA-256** publicado junto e só então abre o instalador
(que ainda pergunta antes de mudar algo). Prefere conferir à mão? Compare `sha256sum macOS-KDE-Pack-publico.run` com o
valor da página da versão.

No fim, saia da sessão e entre de novo.

## Compatibilidade

Precisa de **Plasma 6** (testado no 6.8, Wayland). O instalador reconhece o sistema e instala as dependências
(Kvantum, cantos arredondados, ImageMagick, Pillow) com o gerenciador de cada um, sempre pedindo confirmação.

| Sistema | Situação |
|---|---|
| Bazzite, Kinoite, Aurora (Fedora Atomic) | testado de ponta a ponta |
| Fedora KDE | mesma base; caminho `dnf` não testado à parte |
| Arch, EndeavourOS, CachyOS | dependências testadas em container; cantos arredondados só pelo AUR |
| openSUSE Tumbleweed | dependências testadas em container; sem cantos arredondados |
| Kubuntu, KDE neon | dependências testadas em container (Ubuntu 26.04); cantos pelo PPA, opcional |
| Debian 13 | dependências testadas em container; sem cantos arredondados |

Plasma 5 não é suportado. Detalhes, limitações e a lista do que muda: [pack/LEIA-ME.md](pack/LEIA-ME.md).

## O que vem e o que não vem

Esta versão pública **não traz nada da Apple**: nem fontes SF, sons, cursores, papéis de parede, ícones de apps tirados
do Mac, nem os símbolos (SF Symbols) da barra. No lugar entram componentes livres (ícones Breeze do KDE, tema MacOS-Like,
cursores WhiteSur) e desenhos próprios. O papel de parede é uma **foto livre do Big Sur** (domínio público), com 8 versões
de luz, do amanhecer à noite, que trocam sozinhas conforme a posição do sol — como o papel dinâmico do Mac.
Material da Apple só pode ser usado por quem o tem, no próprio computador, e não é distribuído aqui.

## Desinstalar

Na pasta extraída (`bash macOS-KDE-Pack-publico.run --extrair PASTA`): `./desinstalar.sh`. Ele volta o backup
`~/macOS-KDE-backup-DATA.tar.gz` gravado na instalação.

## Perguntas frequentes

- **Mexe nas teclas Ctrl e Alt?** Não. O ⌘ do Mac é a tecla Meta (Windows/Super); Ctrl e Alt continuam como estão.
- **Precisa de senha de administrador?** Só para instalar dependências do sistema, se faltar alguma (o instalador
  mostra o comando antes). O resto fica na sua pasta pessoal.
- **E se o Plasma atualizar?** A tela de bloqueio, o alerta de sair e cada widget são testados a cada login em que o
  Plasma mudou; o que não carregar volta ao do KDE, com o motivo num log.
- **Apps essenciais?** No fim, o instalador oferece (opcional) LibreOffice, Okular, PDF Arranger, Kdenlive, Audacity,
  OBS Studio e VSCodium pelo Flathub, mostrando o tamanho antes.

## Limitações

A tela de login do Plasma Login não aceita tema; o Dolphin não tem colunas nem galeria; a dica do Dock mostra nome e
descrição; as Configurações do sistema não mudam de layout. Lista completa no LEIA-ME.

## Desenvolvimento

- `pack/` é o conteúdo do instalador; `ferramentas/gerar-run.sh --publico` gera `dist/macOS-KDE-Pack-publico.run` + `.sha256`.
- `ferramentas/origem/material-apple.txt` lista o que é da Apple (fica fora do git) e `ferramentas/origem/publico/`
  gera os substitutos livres e os 8 quadros do papel de parede (`gerar-papel-livre.py`).
- A instalação completa só deve ser testada num usuário novo (ela recria a barra de menus e o Dock).

## Créditos e licenças

Projeto sob **GPL-3.0** ([LICENSE](LICENSE)). Componentes de terceiros incluídos, cada um com a sua licença:

| Componente | Autor | Licença |
|---|---|---|
| WhiteSur KDE (tema Plasma, Aurorae, look-and-feel), WhiteSur cursors | Vince Liuice | GPL-3.0 |
| MacOS-Like icons (base MacTahoe) | Scrimas / Vince Liuice | GPL-3.0 |
| KSilverGate (Kvantum, base WhiteSur Kvantum) | Carel3DS / Vince Liuice | GPL-3.0 (base WhiteSur) |
| Application Title Bar | Anton Kharuzhy (antroids) | GPL-3.0+ |
| Panel Colorizer · Smart Video Wallpaper Reborn | Luis Bocanegra | GPL-3.0 · GPL-2.0+ |
| KDE-Rounded-Corners (instalado do repositório do autor, não incluído) | matinlotfali | GPL-3.0 |
| Ícones Breeze usados nos substitutos | KDE | LGPL-3.0 |
| Foto do papel de parede, ["Rocky coastline at Big Sur, CA"](https://commons.wikimedia.org/wiki/File:Rocky_coastline_at_Big_Sur,_CA_(Unsplash).jpg) | Thomas Marban | CC0 1.0 (domínio público) |
| Lógica da Central de Controle, baseada em macos-controlcentre-kde | Mkeays501 | GPL-3.0 |

macOS, Mac e Apple são marcas da Apple Inc. Este projeto não tem relação com a Apple.
