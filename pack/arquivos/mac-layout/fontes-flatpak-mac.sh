#!/bin/bash
# Apps Flatpak (Edge, Chrome, Firefox…) não leem ~/.config/fontconfig: cada um lê a própria pasta
# ~/.var/app/<app>/config/fontconfig/conf.d. Copia para lá os apelidos de fonte do Mac (60-mac-sf.conf),
# para páginas com -apple-system / BlinkMacSystemFont / Helvetica Neue saírem em SF, como no Safari.
# Roda na instalação e a cada login (pega apps instalados depois). Uso: fontes-flatpak-mac.sh [--remover]
CONF="$HOME/.config/fontconfig/conf.d/60-mac-sf.conf"
command -v flatpak >/dev/null || exit 0
n=0
for app in $(flatpak list --app --columns=application 2>/dev/null); do
  d="$HOME/.var/app/$app/config/fontconfig/conf.d"
  if [ "${1:-}" = --remover ]; then
    [ -f "$d/60-mac-sf.conf" ] && rm -f "$d/60-mac-sf.conf" && n=$((n + 1))
  elif [ -f "$CONF" ] && ! cmp -s "$CONF" "$d/60-mac-sf.conf"; then
    mkdir -p "$d" && cp -f "$CONF" "$d/" && n=$((n + 1))
  fi
done
echo "$n"
