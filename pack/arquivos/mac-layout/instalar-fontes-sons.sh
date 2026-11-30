#!/bin/bash
# Instala SF Pro / SF Mono e os sons do Mac a partir de uma pasta copiada do seu Mac.
# Uso: instalar-fontes-sons.sh /caminho/da/pasta
#   A pasta pode conter (em qualquer subpasta):
#     - fontes: SF-Pro*.otf/ttf, SF-Mono*.otf, SFNS*.ttf, SFNSMono*.ttf  (do Mac: /System/Library/Fonts)
#     - sons:   *.aiff  (do Mac: /System/Library/Sounds)
# Para reverter: rm -rf ~/.local/share/fonts/mac ~/.local/share/sounds/macOS
#   e volte as fontes/sons em Configurações do sistema (ou rode com --reverter).
set -e
if [ "$1" = "--reverter" ]; then
  rm -rf "$HOME/.local/share/fonts/mac" "$HOME/.local/share/sounds/macOS"
  fc-cache -f >/dev/null
  kwriteconfig6 --file kdeglobals --group General --key font "Inter Variable,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key menuFont "Inter Variable,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key toolBarFont "Inter Variable,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "Inter Variable,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group WM --key activeFont "Inter Variable,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key fixed "Fira Code,10,-1,5,50,0,0,0,0,0"
  kwriteconfig6 --file kdeglobals --group Sounds --key Theme --delete
  sed -i 's/^Font=.*/Font=Adwaita Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1/' "$HOME/.local/share/konsole/macOS.profile"
  echo "Revertido. Saia e entre de novo na sessão."; exit 0
fi

SRC="${1:?Informe a pasta com as fontes/sons copiados do Mac}"
[ -d "$SRC" ] || { echo "Pasta não encontrada: $SRC"; exit 1; }

# ---------- Fontes ----------
FD="$HOME/.local/share/fonts/mac"; mkdir -p "$FD"
n=$(find "$SRC" -type f \( -iname 'SF-Pro*' -o -iname 'SF-Mono*' -o -iname 'SFNS*' -o -iname 'SF-Compact*' -o -iname 'SFCompact*' -o -iname 'NewYork*' -o -iname 'Menlo*' \) \
      \( -iname '*.otf' -o -iname '*.ttf' -o -iname '*.ttc' \) -exec cp -f {} "$FD/" \; -print | wc -l)
echo "Fontes copiadas: $n"
fc-cache -f "$FD" >/dev/null

UI=$(fc-list : family | tr ',' '\n' | grep -m1 -xE 'SF Pro|SF Pro Text|\.SF NS' || true)
MONO=$(fc-list : family | tr ',' '\n' | grep -m1 -xE 'SF Mono|\.SF NS Mono' || true)

if [ -n "$UI" ]; then
  echo "Fonte da interface: $UI"
  f="$UI,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key font "$f"
  kwriteconfig6 --file kdeglobals --group General --key menuFont "$f"
  kwriteconfig6 --file kdeglobals --group General --key toolBarFont "$f"
  kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "$UI,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group WM --key activeFont "$UI,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
  # apps GTK/Flatpak
  gsettings set org.gnome.desktop.interface font-name "$UI 10" 2>/dev/null || true
else
  echo "SF Pro não encontrada na pasta (mantendo Inter)."
fi
if [ -n "$MONO" ]; then
  echo "Fonte monoespaçada: $MONO"
  kwriteconfig6 --file kdeglobals --group General --key fixed "$MONO,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  sed -i "s/^Font=.*/Font=$MONO,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1/" "$HOME/.local/share/konsole/macOS.profile"
  gsettings set org.gnome.desktop.interface monospace-font-name "$MONO 10" 2>/dev/null || true
fi

# ---------- Sons ----------
SD="$HOME/.local/share/sounds/macOS"; ST="$SD/stereo"
mapfile -t AIFF < <(find "$SRC" -type f -iname '*.aiff' -o -type f -iname '*.aif' -o -type f -iname '*.caf')
if [ ${#AIFF[@]} -gt 0 ]; then
  mkdir -p "$ST"
  pick() { # primeiro som disponível da lista
    for n in "$@"; do for f in "${AIFF[@]}"; do
      b=$(basename "${f%.*}"); [ "${b,,}" = "${n,,}" ] && { echo "$f"; return; }
    done; done
  }
  map() { # evento  sons-preferidos...
    ev=$1; shift; s=$(pick "$@" || true)
    if [ -n "$s" ]; then ffmpeg -loglevel error -y -i "$s" -c:a libvorbis -q:a 6 "$ST/$ev.oga" && echo "  $ev <- $(basename "$s")"; fi; return 0
  }
  echo "Sons:"
  map bell                 Funk Tink Boop
  map bell-window-system   Funk Tink Boop
  map dialog-warning       Funk Sosumi Boop
  map dialog-error         Basso Funk
  map dialog-error-critical Basso
  map dialog-error-serious Basso
  map dialog-information   Glass Ping
  map dialog-question      Ping Glass
  map message-new-instant  Glass Ping Tink
  map message-new-email    Glass
  map message-attention    Glass
  map completion-success   Glass Hero
  map complete-media-burn  Glass
  map completion-fail      Basso
  map trash-empty          "Empty Trash" "dragToTrash" Pop
  map device-added         Pop Tink
  map device-removed       Purr Bottle
  map power-plug           Hero Pop
  map power-unplug         Purr
  map battery-low          Sosumi Funk
  map battery-caution      Sosumi Funk
  map audio-volume-change  Pop Tink "Volume Mount"
  map screen-capture       "Grab" "Screen Capture" Shutter
  map camera-shutter       "Grab" Shutter
  map desktop-login        Hero Glass
  map alarm-clock-elapsed  Radar Ping
  cat > "$SD/index.theme" <<EOF
[Sound Theme]
Name=macOS
Comment=Sons do macOS
Inherits=ocean,freedesktop
Directories=stereo

[stereo]
OutputProfile=stereo
EOF
  kwriteconfig6 --file kdeglobals --group Sounds --key Theme macOS
  gsettings set org.gnome.desktop.sound theme-name macOS 2>/dev/null || true
else
  echo "Nenhum som .aiff encontrado (mantendo sons do KDE)."
fi

echo "Pronto. Saia e entre de novo na sessão para tudo pegar a fonte nova."
