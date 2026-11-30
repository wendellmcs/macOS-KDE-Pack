#!/bin/bash
# Nomes como no macOS (pt-BR), sem mexer no sistema: gera cópias ajustadas dos catálogos de tradução em
# ~/.local/share/locale (o KDE usa essas antes das do sistema). Refeito a cada login para acompanhar
# atualizações do KDE.
#   - Finder (lateral): "Locais" → "Favoritos", "Dispositivos" → "Localizações"   (kio6)
#   - Menus dos apps:  "Exibir" → "Visualizar"                                       (kxmlgui6)
# Reverter: traducoes-mac.sh --remover
DST="$HOME/.local/share/locale/pt_BR/LC_MESSAGES"
SYS=/usr/share/locale/pt_BR/LC_MESSAGES
if [ "${1:-}" = "--remover" ]; then rm -f "$DST/kio6.mo" "$DST/kxmlgui6.mo"; exit 0; fi
command -v msgunfmt >/dev/null && command -v msgfmt >/dev/null || exit 0
mkdir -p "$DST"; t=$(mktemp -d)

ajusta() {  # catálogo, depois pares "msgctxt|msgid|novo" (msgctxt vazio = sem contexto)
  local cat=$1; shift
  [ -f "$SYS/$cat.mo" ] || return
  msgunfmt "$SYS/$cat.mo" -o "$t/$cat.po" 2>/dev/null || return
  python3 -I - "$t/$cat.po" "$@" <<'PY'
import sys, re
p = sys.argv[1]; s = open(p).read()
for par in sys.argv[2:]:
    ctx, mid, novo = par.split("|")
    cab = (f'msgctxt "{ctx}"\n' if ctx else "") + f'msgid "{mid}"\nmsgstr "'
    i = s.find(("\n" if not ctx else "") + cab) if not ctx else s.find(cab)
    if i < 0:
        continue
    i = s.index('msgstr "', i) + len('msgstr "')
    j = s.index('"\n', i)
    s = s[:i] + novo + s[j:]
open(p, "w").write(s)
PY
  msgfmt "$t/$cat.po" -o "$DST/$cat.mo" 2>/dev/null
}
ajusta kio6 "@item|Places|Favoritos" "@item|Devices|Localizações"
ajusta kxmlgui6 "|&View|&Visualizar"
rm -rf "$t"
