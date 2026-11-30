# Mudanças

Formato: uma seção por versão (tags `vX.Y.Z`). A versão pública sai pelo GitHub Actions a cada tag.

## [1.0.0] — 2026-11-29

Primeira versão pública.

### Novo
- Instalador reconhece Fedora/Atomic, Arch, openSUSE, Debian/Ubuntu e instala as dependências com o gerenciador de cada um.
- Proteção entre versões do Plasma: tela de bloqueio, alerta de sair e widgets testados antes de entrar; o que falhar
  volta ao do KDE, com log.
- Passo opcional de apps essenciais (Flathub) e ArtCraft experimental.
- Fontes do Mac nas páginas da web, também em navegadores Flatpak.
- Variante pública sem material da Apple (`gerar-run.sh --publico`), com substitutos livres e SHA-256.
- Instalação pelo terminal (`install.sh`) conferindo o SHA-256.
- Versão pública com papel de parede do Big Sur de foto livre (CC0): 8 versões de luz que trocam conforme o sol, na
  mesa e na tela de bloqueio, já configurado na instalação.
- Tela de abertura da versão pública sem maçã nem arte da Apple.

### Corrigido
- Maçã e lupa da barra de menus apareciam dentro de um ladrilho (ou como quadrado branco).
- Item "App Store" do menu da maçã com ícone quebrado; abre Bazaar ou Discover, o que existir.
- Alerta de sair ficava invisível com uma tela só.
- Relógio da tela de bloqueio mais claro que o do Mac.
- Ícones automáticos: 16 vezes mais rápidos, mesmo resultado.
- O instalador não guarda mais nome de usuário, datas nem atributos de arquivo de quem o gerou; PNGs sem anotações de texto.
