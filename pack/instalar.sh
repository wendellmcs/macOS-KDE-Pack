#!/bin/bash
# ============================================================================================
#  macOS-KDE-Pack — deixa o KDE Plasma 6 com o visual e o jeito do macOS 27 (modo escuro).
#  Uso:  ./instalar.sh            (instala tudo; faz backup antes)
#        ./instalar.sh --sem-apple (não instala as fontes SF e os sons do Mac)
#  Desfazer: ./desinstalar.sh
# ============================================================================================
set -u
AQUI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
A="$AQUI/arquivos"
S="$HOME/.local/share"; C="$HOME/.config"; L="$S/mac-layout"
BK="$HOME/macOS-KDE-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
SEM_APPLE=0; [ "${1:-}" = "--sem-apple" ] && SEM_APPLE=1
PAPEIS=0

azul(){ printf '\n\033[1;34m▸ %s\033[0m\n' "$*"; }
ok(){ printf '  \033[32m✓\033[0m %s\n' "$*"; }
aviso(){ printf '  \033[33m!\033[0m %s\n' "$*"; }
erro(){ printf '\n\033[1;31m✗ %s\033[0m\n' "$*"; }

cat <<'EOF'

   macOS-KDE-Pack
   Visual do macOS 27 (escuro) para KDE Plasma 6
   ---------------------------------------------
EOF

# ---------------------------------------------------------------- 0. conferências
azul "Conferindo o sistema"
if ! command -v plasmashell >/dev/null || ! plasmashell --version 2>/dev/null | grep -qE ' 6\.'; then
  erro "Precisa do KDE Plasma 6 (o Plasma 5 não é suportado)."; exit 1
fi
[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] || { erro "Rode de dentro da sessão gráfica do KDE (não por SSH/TTY)."; exit 1; }
for b in kwriteconfig6 kreadconfig6 python3 gdbus dbus-send; do command -v $b >/dev/null || { erro "Falta o comando $b"; exit 1; }; done
ok "Plasma $(plasmashell --version | awk '{print $2}')"
# Versão em que o pack foi testado. Em outra, o que depende de detalhes internos do Plasma se confere
# sozinho (aqui e depois de cada atualização) e, se não carregar, dá lugar ao do KDE.
PLASMA_TESTADO="6.8"
PV=$(plasmashell --version | awk '{print $2}')
case "$PV" in
  "$PLASMA_TESTADO"|"$PLASMA_TESTADO".*) ;;
  *) aviso "Testado no Plasma $PLASMA_TESTADO; aqui é o $PV. O que pode variar:"
     echo "     - tela de bloqueio e alerta de sair do Mac: testados agora e a cada atualização; se não carregarem, ficam os do KDE"
     echo "     - widgets próprios (maçã, Central de Controle, Apps, relógio…): conferidos agora e a cada atualização;"
     echo "       o que não carregar é trocado pelo do KDE (ou fica de fora), com aviso"
     echo "     - barra de menus e Dock: são criadas mesmo assim; medidas e detalhes podem mudar" ;;
esac

# Pastas de plugins do Qt 6: mudam por distro (Fedora/openSUSE /usr/lib64, Arch /usr/lib,
# Debian/Ubuntu /usr/lib/<arquitetura>). O qtpaths6 nem sempre está no PATH (Arch: /usr/lib/qt6/bin).
plugins_qt() {
  local q d
  for q in qtpaths6 /usr/lib/qt6/bin/qtpaths6 /usr/lib64/qt6/bin/qtpaths6 /usr/lib/qt6/bin/qtpaths qtpaths-qt6; do
    command -v "$q" >/dev/null 2>&1 && d=$("$q" --query QT_INSTALL_PLUGINS 2>/dev/null) && [ -d "$d" ] && echo "$d"
  done
  for d in /usr/lib64/qt6/plugins /usr/lib/qt6/plugins /usr/lib/*-linux-gnu*/qt6/plugins; do [ -d "$d" ] && echo "$d"; done
}
tem_plugin() { local d; while read -r d; do [ -e "$d/$1" ] && return 0; done < <(plugins_qt); return 1; }

# Qual família de distro (para saber o gerenciador de pacotes e o nome de cada pacote)
# (lido num subshell: o os-release define NAME, VERSION… que não devem vazar para o instalador)
eval "$( . /etc/os-release 2>/dev/null; printf 'OS_ID=%q OS_LIKE=%q OS_NOME=%q' "${ID:-}" "${ID_LIKE:-}" "${PRETTY_NAME:-desconhecido}" )"
case " $OS_ID $OS_LIKE " in
  *" fedora "*|*" rhel "*) FAMILIA=fedora ;;
  *" arch "*)              FAMILIA=arch ;;
  *" suse "*|*opensuse*)   FAMILIA=suse ;;
  *" debian "*|*" ubuntu "*) FAMILIA=debian ;;
  *) FAMILIA=outra ;;
esac
ok "Sistema: $OS_NOME (sessão ${XDG_SESSION_TYPE:-?})"
[ "${XDG_SESSION_TYPE:-}" = x11 ] && aviso "Sessão X11: o pack foi feito e testado no Wayland; quase tudo vale igual, mas não foi testado no X11."

# o que falta, em nomes neutros: kvantum, cantos, imagemagick, pillow
falta=()
tem_plugin styles/libkvantum.so || falta+=(kvantum)
tem_plugin kwin/effects/plugins/kwin4_effect_shapecorners.so || falta+=(cantos)
# ícones automáticos dos apps novos usam ImageMagick (magick, ou convert no ImageMagick 6) e Pillow
command -v magick >/dev/null || command -v convert >/dev/null || falta+=(imagemagick)
python3 -c "import PIL" 2>/dev/null || falta+=(pillow)

# nome do pacote em cada família ("" = não há pacote pronto)
pacote() {
  case "$FAMILIA:$1" in
    fedora:kvantum) echo kvantum ;;            fedora:cantos) echo kwin-effect-roundcorners ;;
    fedora:imagemagick) echo ImageMagick ;;    fedora:pillow) echo python3-pillow ;;
    arch:kvantum) echo kvantum ;;              arch:cantos) echo "" ;;   # só no AUR: kwin-effect-rounded-corners-git
    arch:imagemagick) echo imagemagick ;;      arch:pillow) echo python-pillow ;;
    suse:kvantum) echo kvantum-qt6 ;;          suse:cantos) echo "" ;;
    suse:imagemagick) echo ImageMagick ;;      suse:pillow) echo python3-Pillow ;;
    debian:kvantum) apt-cache show qt-style-kvantum >/dev/null 2>&1 && echo qt-style-kvantum || echo qt6-style-kvantum ;;
    debian:cantos) echo "" ;;                  # Ubuntu/Kubuntu/neon: PPA do autor (oferecida abaixo); Debian: sem pacote
    debian:imagemagick) echo imagemagick ;;    debian:pillow) echo python3-pil ;;
  esac
}
explicar_cantos() {
  echo "     Cantos arredondados (KDE-Rounded-Corners) não têm pacote pronto aqui; o resto funciona sem eles."
  case "$FAMILIA" in
    arch) echo "     No Arch: pacote do AUR kwin-effect-rounded-corners-git (ex.: yay -S kwin-effect-rounded-corners-git)." ;;
    *)    echo "     Como instalar: https://github.com/matinlotfali/KDE-Rounded-Corners (compilar; refazer a cada atualização do KWin)." ;;
  esac
}

if [ ${#falta[@]} -gt 0 ]; then
  aviso "Faltam componentes do sistema: ${falta[*]}"
  echo "     (kvantum = estilo das janelas; cantos = cantos arredondados; imagemagick/pillow = ícones automáticos)"
  pkgs=(); sem_pacote=0; instalado=0
  for c in "${falta[@]}"; do p=$(pacote "$c"); if [ -n "$p" ]; then pkgs+=("$p"); elif [ "$c" = cantos ]; then sem_pacote=1; fi; done
  # Ubuntu/Kubuntu/KDE neon: o efeito de cantos vem da PPA do próprio autor (repositório de terceiro: pergunta à parte)
  ppa=0
  if [ $sem_pacote = 1 ] && [ "$FAMILIA" = debian ] && [[ " $OS_ID $OS_LIKE " == *" ubuntu "* || "$OS_ID" = neon ]] && command -v add-apt-repository >/dev/null; then
    echo "     Cantos arredondados: há a PPA do autor (ppa:matinlotfali/kde-rounded-corners, repositório de terceiro)."
    read -rp "     Adicionar essa PPA para instalar os cantos? [s/N] " r
    if [[ "$r" =~ ^[sS] ]]; then ppa=1; sem_pacote=0
      [ "$OS_ID" = neon ] && pkgs+=(kwin-effect-roundcorners-neon) || pkgs+=(kwin-effect-roundcorners); fi
  fi
  [ $sem_pacote = 1 ] && explicar_cantos
  if [ ${#pkgs[@]} -gt 0 ]; then
    copr=0; [[ " ${pkgs[*]} " == *" kwin-effect-roundcorners "* && $FAMILIA = fedora ]] && copr=1
    if [ $FAMILIA = fedora ] && command -v rpm-ostree >/dev/null && [ -e /run/ostree-booted ]; then
      echo "     Sistema imutável (Bazzite/Kinoite/Aurora): rpm-ostree install ${pkgs[*]}  (depois reinicie)"
      [ $copr = 1 ] && echo "     + repositório Copr matinlotfali/KDE-Rounded-Corners (dos cantos arredondados)"
      read -rp "     Instalar agora? (pede a senha de administrador) [s/N] " r
      if [[ "$r" =~ ^[sS] ]]; then
        if [ $copr = 1 ]; then
          v=$(rpm -E %fedora)
          sudo curl -fsSL -o /etc/yum.repos.d/_copr_matinlotfali-KDE-Rounded-Corners.repo \
            "https://copr.fedorainfracloud.org/coprs/matinlotfali/KDE-Rounded-Corners/repo/fedora-$v/matinlotfali-KDE-Rounded-Corners-fedora-$v.repo"
        fi
        sudo rpm-ostree install "${pkgs[@]}" && { echo; ok "Pacotes agendados. REINICIE o computador e rode o instalador de novo."; exit 0; }
        erro "Não consegui instalar os pacotes."; exit 1
      fi
    else
      case $FAMILIA in
        fedora) inst=(sudo dnf -y install) ;;
        arch)   inst=(sudo pacman -S --needed --noconfirm) ;;
        suse)   inst=(sudo zypper --non-interactive install) ;;
        debian) inst=(sudo apt-get install -y) ;;
        *)      inst=() ;;
      esac
      if [ ${#inst[@]} -gt 0 ]; then
        echo "     Comando: ${inst[*]} ${pkgs[*]}"
        [ $copr = 1 ] && echo "     + sudo dnf copr enable matinlotfali/KDE-Rounded-Corners (repositório dos cantos arredondados)"
        [ $ppa = 1 ] && echo "     + sudo add-apt-repository ppa:matinlotfali/kde-rounded-corners"
        read -rp "     Instalar agora? (pede a senha de administrador) [s/N] " r
        if [[ "$r" =~ ^[sS] ]]; then
          [ $copr = 1 ] && sudo dnf -y copr enable matinlotfali/KDE-Rounded-Corners
          [ $ppa = 1 ] && sudo add-apt-repository -y ppa:matinlotfali/kde-rounded-corners
          [ $FAMILIA = debian ] && sudo apt-get update
          "${inst[@]}" "${pkgs[@]}" || { erro "Falhou."; exit 1; }
          ok "Pacotes instalados."; instalado=1
        fi
      else
        echo "     Instale pelo gerenciador da sua distro: Kvantum (Qt 6), ImageMagick e Pillow (Python)."
      fi
    fi
  fi
  if [ $instalado = 0 ]; then
    read -rp "     Continuar mesmo assim (o que faltar fica de fora)? [s/N] " r
    [[ "$r" =~ ^[sS] ]] || exit 0
  fi
fi

# ---------------------------------------------------------------- 1. backup
azul "Backup do que vai mudar"
( cd "$HOME" && tar -czf "$BK" --ignore-failed-read \
    .config/kdeglobals .config/kwinrc .config/plasmarc .config/kcminputrc .config/ksplashrc .config/krunnerrc \
    .config/plasmanotifyrc .config/konsolerc .config/dolphinrc .config/kglobalshortcutsrc .config/kscreenlockerrc \
    .config/plasma-org.kde.plasma.desktop-appletsrc .config/plasmashellrc .config/Kvantum .config/fontconfig \
    .local/share/user-places.xbel .local/share/plasma .local/share/aurorae .local/share/color-schemes \
    .local/share/kwin .local/share/konsole .local/share/kxmlgui5 .local/share/dolphin/view_properties \
    .local/share/mime/packages .local/share/locale .local/share/mac-layout .local/share/applications/lixeira.desktop \
    .local/share/applications/mac-apps.desktop .local/bin/abrir-apps .local/bin/mac-quicklook-info 2>/dev/null )
echo "$BK" > "$HOME/.macOS-KDE-ultimo-backup"
ok "Backup: $BK  (ícones/fontes não entram: são só adicionados)"

# ---------------------------------------------------------------- 2. arquivos
azul "Copiando temas, widgets e scripts"
put(){ mkdir -p "$2"; cp -a "$1" "$2/"; }
for d in "$A"/plasmoids/*;      do rm -rf "$S/plasma/plasmoids/$(basename "$d")";      put "$d" "$S/plasma/plasmoids"; done
for d in "$A"/wallpapers/*;     do rm -rf "$S/plasma/wallpapers/$(basename "$d")";     put "$d" "$S/plasma/wallpapers"; done
for d in "$A"/desktoptheme/*;   do rm -rf "$S/plasma/desktoptheme/$(basename "$d")";   put "$d" "$S/plasma/desktoptheme"; done
for d in "$A"/look-and-feel/*;  do rm -rf "$S/plasma/look-and-feel/$(basename "$d")";  put "$d" "$S/plasma/look-and-feel"; done
for d in "$A"/aurorae/*;        do rm -rf "$S/aurorae/themes/$(basename "$d")";        put "$d" "$S/aurorae/themes"; done
put "$A/color-schemes/macOS27Dark.colors" "$S/color-schemes"
rm -rf "$C/Kvantum/KSilverGateDark"; put "$A/Kvantum/KSilverGateDark" "$C/Kvantum"; cp -f "$A/Kvantum/kvantum.kvconfig" "$C/Kvantum/"
mkdir -p "$S/kwin"; cp -a "$A/kwin/." "$S/kwin/"
mkdir -p "$S/konsole"; cp -a "$A/konsole/." "$S/konsole/"
mkdir -p "$S/kxmlgui5"; cp -a "$A/kxmlgui5/." "$S/kxmlgui5/"
mkdir -p "$S/icons"; cp -a "$A/icons/." "$S/icons/"
mkdir -p "$HOME/.icons"; for t in macOS-27-cursors WhiteSur-cursors; do [ -d "$S/icons/$t" ] && ln -sfn "$S/icons/$t" "$HOME/.icons/$t"; done
# cursor do Mac só na variante pessoal (é gerado das imagens da Apple); na pública fica o WhiteSur
CURSOR=WhiteSur-cursors; [ -d "$S/icons/macOS-27-cursors" ] && CURSOR=macOS-27-cursors
mkdir -p "$L"; cp -a "$A/mac-layout/." "$L/"
mkdir -p "$HOME/.local/bin"; cp -a "$A/bin/." "$HOME/.local/bin/"; ln -sfn "$L/icones-auto.py" "$HOME/.local/bin/icones-auto"
mkdir -p "$S/applications"; cp -a "$A/applications/." "$S/applications/"
mkdir -p "$S/dolphin/view_properties/global"; cp -f "$A/dolphin/global.directory" "$S/dolphin/view_properties/global/.directory"
mkdir -p "$S/mime/packages" "$C/fontconfig/conf.d" "$C/systemd/user"
cp -f "$A/config/mac-pasta.xml" "$S/mime/packages/"
cp -f "$A/config/60-mac-sf.conf" "$C/fontconfig/conf.d/"
cp -f "$A/config/icones-mac-auto.path" "$A/config/icones-mac-auto.service" "$C/systemd/user/"
cp -f "$A/config/mac-papel-dinamico.service" "$A/config/mac-papel-dinamico.timer" "$C/systemd/user/"
# troca @HOME@ pelo HOME de quem está instalando
for d in "$S/plasma/plasmoids" "$L" "$HOME/.local/bin" "$S/applications" "$S/konsole" "$S/kwin"; do
  grep -rlI "@HOME@" "$d" 2>/dev/null | while read -r f; do sed -i "s#@HOME@#$HOME#g" "$f"; done
done
chmod +x "$L"/*.sh "$L"/*.py "$HOME/.local/bin/abrir-apps" "$HOME/.local/bin/mac-quicklook-info" "$HOME/.local/bin/mac-abrir-widget" 2>/dev/null
ok "Arquivos copiados"

if [ $SEM_APPLE = 0 ] && [ -d "$AQUI/extras-apple" ]; then
  [ -d "$AQUI/extras-apple/fontes" ] && { mkdir -p "$S/fonts/mac"; cp -a "$AQUI/extras-apple/fontes/." "$S/fonts/mac/"; fc-cache -f >/dev/null 2>&1; ok "Fontes SF Pro / SF Mono"; }
  [ -d "$AQUI/extras-apple/sons" ] && { mkdir -p "$S/sounds/macOS"; cp -a "$AQUI/extras-apple/sons/." "$S/sounds/macOS/"; ok "Sons do macOS"; }
  if [ -d "$AQUI/extras-apple/papeis-de-parede" ]; then
    # aparecem no seletor do KDE; o Big Sur também vira o papel de parede dinâmico (mais abaixo)
    mkdir -p "$S/wallpapers" "$L/papel-dinamico"
    cp -a "$AQUI/extras-apple/papeis-de-parede/wallpapers/." "$S/wallpapers/"
    cp -a "$AQUI/extras-apple/papeis-de-parede/big-sur-dinamico/." "$L/papel-dinamico/"
    PAPEIS=1; ok "Papéis de parede do Mac ($(ls "$AQUI/extras-apple/papeis-de-parede/wallpapers" | wc -l), no seletor do KDE)"
  fi
fi
# versão pública: Big Sur de foto livre (CC0), com os mesmos 8 quadros do dia à noite
if [ $PAPEIS = 0 ] && [ -d "$AQUI/papeis-de-parede/big-sur-dinamico" ]; then
  mkdir -p "$S/wallpapers" "$L/papel-dinamico"
  cp -a "$AQUI/papeis-de-parede/wallpapers/." "$S/wallpapers/"
  cp -a "$AQUI/papeis-de-parede/big-sur-dinamico/." "$L/papel-dinamico/"
  PAPEIS=1; ok "Papel de parede Big Sur (foto livre, muda com a luz do dia)"
fi

# ---------------------------------------------------------------- 3. configurações
azul "Aplicando configurações"
w(){ local f=$1; shift; local args=(); while [ $# -gt 2 ]; do args+=(--group "$1"); shift; done; kwriteconfig6 --file "$f" "${args[@]}" --key "$1" "$2"; }
# aparência geral
w kdeglobals KDE LookAndFeelPackage com.github.vinceliuice.WhiteSurLiquid-dark
w kdeglobals KDE widgetStyle kvantum
w kdeglobals KDE ShowIconsInMenuItems false
w kdeglobals KDE ShowIconsOnPushButtons false
w kdeglobals KDE AnimationDurationFactor 0.8
w kdeglobals Icons Theme MacOS-Like-Dark
w kdeglobals Sounds Theme macOS
if fc-list | grep -q '\.SF NS'; then
  w kdeglobals General font ".SF NS,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General menuFont ".SF NS,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General toolBarFont ".SF NS,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General smallestReadableFont ".SF NS,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General fixed ".SF NS Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals WM activeFont ".SF NS,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
fi
w kdeglobals General XftAntialias true
w kdeglobals General XftHintStyle hintslight
w kdeglobals General XftSubPixel none
w ksplashrc KSplash Theme com.github.vinceliuice.WhiteSurLiquid-dark
w kcminputrc Mouse cursorTheme "$CURSOR"
w kcminputrc Mouse cursorSize 24
# janelas
w kwinrc org.kde.kdecoration2 library org.kde.kwin.aurorae.v2
w kwinrc org.kde.kdecoration2 theme __aurorae__svg__WhiteSurLiquid-dark
w kwinrc org.kde.kdecoration2 ButtonsOnLeft XIA
w kwinrc org.kde.kdecoration2 ButtonsOnRight ""
w kwinrc org.kde.kdecoration2 BorderSize None
w kwinrc org.kde.kdecoration2 BorderSizeAuto false
w kwinrc Plugins blurEnabled true
w kwinrc Plugins kwin4_effect_shapecornersEnabled true
w kwinrc Plugins magiclampEnabled true
w kwinrc Plugins squashEnabled false
w kwinrc Plugins scaleEnabled true
w kwinrc Effect-blur BlurStrength 2
for k in "ActiveCornerRadius 16" "InactiveCornerRadius 16" "Size 16" "UseSquircleShape true" "Squircleness 5" \
         "OutlineEnabled false" "ShadowSize 45" "InactiveShadowSize 35" "UseNativeDecorationShadows false" \
         "DisableRoundMaximize true" "DisableRoundFullScreen true" "DisableRoundTile false"; do
  set -- $k; w kwinrc Round-Corners "$1" "$2"
done
w kwinrc TabBox LayoutName mac_switcher
w kwinrc TabBox ShowTabBox true
w kwinrc Windows Placement Centered
# Spotlight / notificações / KRunner
w krunnerrc General FreeFloating true
w plasmanotifyrc Notifications PopupPosition TopRight
# Terminal
w konsolerc "Desktop Entry" DefaultProfile macOS.profile
w konsolerc TabBar TabBarVisibility ShowTabBarWhenNeeded
# Finder (Dolphin)
w dolphinrc General HomeUrl "$HOME"
w dolphinrc General ShowStatusBar FullWidth
w dolphinrc General ShowZoomSlider true
w dolphinrc General ShowSelectionToggle false
w dolphinrc General RememberOpenedTabs false
w dolphinrc General ViewPropsTimestamp "$(date +%Y,%-m,%-d,%-H,%-M,%-S.000)"
w dolphinrc MainWindow MenuBar Disabled
w dolphinrc IconsMode IconSize 64
w dolphinrc IconsMode PreviewSize 64
w dolphinrc DetailsMode IconSize 16
w dolphinrc DetailsMode PreviewSize 16
w dolphinrc DetailsMode ExpandableFolders true
w dolphinrc DetailsMode HighlightEntireRow true
w dolphinrc PlacesPanel IconSize 16
w kdeglobals "KFileDialog Settings" "Show Preview" false
# capturas como no Mac: direto na Mesa, "Captura de Tela AAAA-MM-DD às HH.MM.SS"
w spectaclerc ImageSave imageSaveLocation "file://$(xdg-user-dir DESKTOP)"
w spectaclerc ImageSave imageFilenameTemplate "Captura de Tela <yyyy>-<MM>-<dd> às <HH>.<mm>.<ss>"
w spectaclerc General autoSaveImage true
w spectaclerc General quitAfterSaveCopyExport true
w kdeglobals "KFileDialog Settings" "View Style" DetailTree
ok "Configurações gravadas"

# barra lateral do Finder: Favoritos / Localizações como no Mac
python3 -I "$AQUI/pack-lugares.py"
ok "Barra lateral do Dolphin"

# nomes como no Mac: lateral "Favoritos/Localizações", menu "Visualizar" (refeito a cada login)
mkdir -p "$C/plasma-workspace/env"
printf '#!/bin/sh\n# nomes como no macOS - macOS-KDE-Pack\n"$HOME/.local/share/mac-layout/traducoes-mac.sh" >/dev/null 2>&1\n' > "$C/plasma-workspace/env/mac-traducoes.sh"
chmod +x "$C/plasma-workspace/env/mac-traducoes.sh"
"$L/traducoes-mac.sh" && ok "Nomes como no Mac (Favoritos, Localizações, Visualizar)"
update-mime-database "$S/mime" >/dev/null 2>&1 && ok "Tipo \"Pasta\""

# tela de bloqueio e alerta de sair estilo Mac (refeito a cada login)
mkdir -p "$C/plasma-workspace/env"
printf '#!/bin/sh\n# tela de bloqueio / alerta de sair estilo Mac (macOS-KDE-Pack)\n"$HOME/.local/share/mac-layout/shell-lockscreen-mac.sh" >/dev/null 2>&1\n' > "$C/plasma-workspace/env/mac-lockscreen.sh"
chmod +x "$C/plasma-workspace/env/mac-lockscreen.sh"
if r=$("$L/shell-lockscreen-mac.sh" --agora); then ok "Tela de bloqueio e alerta de sair (testados nesta versão do Plasma)"
else aviso "A tela de bloqueio e o alerta de sair do Mac não carregam nesta versão do Plasma: ficam os do KDE (${r:-sem detalhe})"; fi

# ícones estilo Mac automáticos para apps novos
systemctl --user daemon-reload 2>/dev/null
systemctl --user enable --now icones-mac-auto.path >/dev/null 2>&1 && ok "Vigia de apps novos ligado"
# converte já os apps instalados que não têm ícone no tema (os próximos são convertidos sozinhos)
if { command -v magick >/dev/null || command -v convert >/dev/null; } && python3 -c "import PIL" 2>/dev/null; then
  n=$("$L/icones-auto.py" --todos >/dev/null 2>&1; "$L/icones-auto.py" --listar 2>/dev/null | wc -l)
  ok "Ícones no formato do Mac para os apps já instalados ($n gerados)"
  echo "    padronizando e deixando nítidos os ícones dos apps (alguns minutos)…"
  "$L/icones-nitidos.py" --instalados >/dev/null 2>&1 && ok "Ícones nítidos no Dock e nos menus"
fi

# aplica temas na sessão
plasma-apply-desktoptheme WhiteSurLiquid-dark >/dev/null 2>&1
plasma-apply-colorscheme macOS27Dark >/dev/null 2>&1
plasma-apply-cursortheme "$CURSOR" >/dev/null 2>&1
# plasma-changeicons fica em pasta diferente por distro (Fedora/openSUSE /usr/libexec, Arch /usr/lib,
# Debian/Ubuntu /usr/lib/<arquitetura>/libexec); sem ele, o tema de ícones vai pelo kdeglobals (já gravado)
for d in /usr/libexec /usr/lib/libexec /usr/lib/*/libexec /usr/lib64/libexec /usr/lib /usr/local/libexec; do
  [ -x "$d/plasma-changeicons" ] && { "$d/plasma-changeicons" MacOS-Like-Dark >/dev/null 2>&1; break; }
done
kbuildsycoca6 >/dev/null 2>&1
ok "Temas aplicados"
# papel de parede da mesa e da tela de bloqueio = Big Sur, que muda com a posição do sol (como no Mac)
if [ $PAPEIS = 1 ]; then
  if r=$(python3 -I "$L/papel-dinamico-mac.py" --ligar 2>&1); then ok "Papel de parede dinâmico do Big Sur (mesa e tela de bloqueio)"
  else aviso "Papel de parede dinâmico não aplicado: $r"; fi
fi

# atalhos do macOS (⌘ = Meta), somados aos do KDE
python3 -I "$L/atalhos-mac.py" >/dev/null 2>&1 && ok "Atalhos do Mac (Ctrl+↑, Meta+Q, Meta+Shift+3/4/5…)"

# botões à esquerda também nos apps Chromium/Electron (refeito a cada login)
printf '#!/bin/sh\n# botões à esquerda também em apps Chromium/Electron (macOS-KDE-Pack)\n"$HOME/.local/share/mac-layout/barras-titulo-mac.py" >/dev/null 2>&1\n' > "$C/plasma-workspace/env/mac-barras-titulo.sh"
chmod +x "$C/plasma-workspace/env/mac-barras-titulo.sh"
python3 -I "$L/barras-titulo-mac.py" >/dev/null 2>&1; ok "Botões à esquerda em todos os apps"

# páginas feitas para o Mac (-apple-system, Helvetica Neue…) em SF também nos navegadores Flatpak (refeito a cada login)
printf '#!/bin/sh\n# apelidos de fonte do Mac nos apps Flatpak (macOS-KDE-Pack)\n"$HOME/.local/share/mac-layout/fontes-flatpak-mac.sh" >/dev/null 2>&1\n' > "$C/plasma-workspace/env/mac-fontes-flatpak.sh"
chmod +x "$C/plasma-workspace/env/mac-fontes-flatpak.sh"
n=$("$L/fontes-flatpak-mac.sh" 2>/dev/null); ok "Fontes do Mac nas páginas da web, inclusive em navegadores Flatpak (${n:-0} apps)"

# KRunner sai do Alt+Espaço (o Spotlight fica no Meta+Espaço); KRunner = Alt+F2
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
  --method org.kde.KGlobalAccel.setForeignShortcut \
  "['org.kde.krunner.desktop', '_launch', 'KRunner', 'KRunner']" "[150994993]" >/dev/null 2>&1 && ok "KRunner em Alt+F2"

# ---------------------------------------------------------------- 4. barras (barra de menus + Dock)
azul "Montando a barra de menus e o Dock"
# confere se os widgets carregam nesta versão do Plasma (de novo no login, depois de cada atualização)
printf '#!/bin/sh\n# confere os widgets do Mac depois de atualizações do Plasma (macOS-KDE-Pack)\n"$HOME/.local/share/mac-layout/conferir-widgets.sh" >/dev/null 2>&1\n' > "$C/plasma-workspace/env/mac-widgets.sh"
chmod +x "$C/plasma-workspace/env/mac-widgets.sh"
echo "    conferindo se os widgets carregam nesta versão do Plasma (cerca de 1 minuto)…"
if r=$("$L/conferir-widgets.sh" --agora); then ok "Widgets conferidos: todos carregam"
else aviso "Não carregam nesta versão do Plasma: ${r#não carregam: } (no lugar, a versão do KDE ou nada; detalhes em $L/widgets.log)"; fi
python3 -I "$AQUI/pack-dock.py" "$L/layout-mac.js"
bash "$L/restaurar-barras.sh"
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null

# ---------------------------------------------------------------- 5. apps essenciais (opcional, pergunta antes)
if [ -t 0 ]; then
  azul "Apps para um computador novo (opcional)"
  bash "$L/apps-essenciais.sh"
fi

cat <<EOF

PRONTO!  Saia da sessão e entre de novo para tudo assumir (cursor, fontes, tela de bloqueio).

Atalhos como no Mac:
  Meta+Espaço ........ Spotlight         Ctrl+Espaço (no Dolphin) .. Visualização rápida
  Ctrl+Meta+L ........ Apps              Alt+Meta+Esc .............. Forçar Encerrar
  Alt+Tab ............ trocar de app     Meta+W .................... Mission Control
  clique no relógio .. Central de Notificações

Falta só (precisa de senha de administrador):
  Configurações do sistema → Tela de login → "Configurar a aparência…" → escolha o papel de parede,
  e "Aplicar configurações do Plasma".
Papel de parede: clique direito na mesa → Configurar papel de parede (os do Mac estão na lista, se instalados).
Para desfazer: ./desinstalar.sh   (backup em $BK)
EOF
