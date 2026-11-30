#!/bin/bash
# Confere se os widgets do pack carregam nesta versão do Plasma / KDE Frameworks / Qt.
# Cada widget é aberto sem janela (plasmawindowed com QT_QPA_PLATFORM=offscreen) e com uma pasta de
# configuração temporária, sem tocar nas barras. Só roda quando o Plasma, as bibliotecas do KDE ou os
# widgets mudam (assinatura em widgets.estado).
# Se algum não carregar: registra o motivo em widgets.log, avisa por notificação, e o restaurar-barras.sh
# passa a usar a alternativa do KDE no lugar dele (ou deixa o espaço vazio) — o resto continua igual.
# Uso: conferir-widgets.sh [--agora]
#   (sem opção)  modo de login (~/.config/plasma-workspace/env/mac-widgets.sh): se algo mudou, espera o
#                Plasma subir e confere em segundo plano
#   --agora      confere já e mostra o resultado (instalador)
L="$HOME/.local/share/mac-layout"
W="$HOME/.local/share/plasma/plasmoids"
LOG="$L/widgets.log"
ESTADO="$L/widgets.estado"   # linha 1: assinatura; linha 2: widgets que não carregaram (separados por espaço)
WIDGETS="org.mac.applemenu org.mac.apps org.mac.clock org.mac.controlcenter org.mac.docksep org.mac.docktrash
         org.mac.forcequit org.mac.quicklook org.mac.spotlight
         com.github.antroids.application-title-bar luisbocanegra.panel.colorizer"
command -v plasmawindowed >/dev/null || exit 0
PV=$(plasmashell --version 2>/dev/null | awk '{print $2}')
registrar() { echo "$(date '+%F %T') Plasma ${PV:-?}: $*" >> "$LOG"; }

assinatura() {
  local qml w
  qml=$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null)
  { echo "v1 $PV $(qtpaths6 --qt-version 2>/dev/null)"
    # bibliotecas QML do KDE e do Qt: mudam a cada atualização, mesmo sem mudar a versão do Plasma
    [ -n "$qml" ] && find "$qml/org/kde" "$qml/QtQuick" -name '*.so' -printf '%s %P\n' 2>/dev/null | sort
    for w in $WIDGETS; do
      [ -d "$W/$w" ] && (cd "$W/$w" && find . -type f -print0 | sort -z | xargs -0 sha256sum)
    done
  } | sha256sum | cut -c1-64
}

avisar() {
  if command -v notify-send >/dev/null; then
    notify-send -a "macOS-KDE-Pack" -i dialog-warning "$1" "$2" && return
  fi
  gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications \
    --method org.freedesktop.Notifications.Notify "macOS-KDE-Pack" 0 dialog-warning "$1" "$2" [] {} 0 >/dev/null 2>&1
}

# Abre o widget $1 sem janela; devolve 1 e escreve o motivo se o Plasma não conseguir carregá-lo.
testar_widget() {
  local saida
  saida=$(cd "$HOME" && env XDG_CONFIG_HOME="$T" QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 \
          timeout 4 plasmawindowed "$1" 2>&1)
  if grep -q "error when loading applet" <<< "$saida"; then
    # a mensagem vem dentro de QList("…"), com as aspas internas escapadas
    grep -m1 -oE '[A-Za-z]+\.qml:[0-9]+:[0-9]+: .*' <<< "$saida" | sed 's/\\"/"/g; s/")*$//' | head -c 300
    return 1
  fi
  return 0
}

if command -v flock >/dev/null; then exec 9>"$L/.conferir-widgets.trava"; flock -w 120 9 || exit 0; fi

if [ "${1:-}" != "--agora" ]; then
  sig_ant=$(head -n1 "$ESTADO" 2>/dev/null)
  [ "$sig_ant" = "$(assinatura)" ] && exit 0
  exec 9>&-
  # no login o Plasma ainda está subindo: espera um pouco (as notificações precisam dele)
  nohup bash -c 'sleep 25; exec "$0" --agora' "$0" >/dev/null 2>&1 &
  exit 0
fi

T=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/mac-widgets.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
sig=$(assinatura)
falhos_ant=$(sed -n 2p "$ESTADO" 2>/dev/null)
falhos=""; nomes=""
for w in $WIDGETS; do
  [ -d "$W/$w" ] || continue
  if ! motivo=$(testar_widget "$w"); then
    falhos="$falhos $w"
    n=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"].get("Name",""))' "$W/$w/metadata.json" 2>/dev/null)
    nomes="$nomes${nomes:+, }${n:-$w}"
    registrar "o widget $w não carrega: ${motivo:-sem detalhe}"
  fi
done
falhos="${falhos# }"
printf '%s\n%s\n' "$sig" "$falhos" > "$ESTADO"

if [ -n "$falhos" ]; then
  echo "não carregam: $falhos"
  [ "$falhos" != "$falhos_ant" ] && avisar "Widget do Mac com problema" \
    "$nomes não carrega nesta versão do Plasma (${PV:-?}). O resto continua funcionando. Para trocar pela versão do KDE: ~/.local/share/mac-layout/restaurar-barras.sh — detalhes em ~/.local/share/mac-layout/widgets.log"
  exit 1
fi
[ -n "$falhos_ant" ] && registrar "todos os widgets voltaram a carregar"
echo ok
