#!/bin/bash
# =====================================================================================
#  macOS-KDE-Pack — instalador em um arquivo só.
#  Clique duplo (ou ./macOS-KDE-Pack.run). Mostra o LEIA-ME, pergunta e instala.
#  Opções: --sem-apple   não instala fontes/sons da Apple
#          --extrair DIR  só extrai os arquivos em DIR (não instala)
# =====================================================================================
EU="$(readlink -f "$0")"

# aberto por clique duplo (sem terminal): reabre dentro do Konsole
if [ ! -t 0 ] && [ -z "${MACPACK_NO_TERMINAL:-}" ] && [ "${1:-}" != "--extrair" ]; then
  for t in konsole kgx gnome-terminal xterm; do
    if command -v $t >/dev/null; then
      case $t in
        konsole) exec konsole --hold -e bash "$EU" "$@" ;;
        gnome-terminal) exec gnome-terminal -- bash "$EU" "$@" ;;
        *) exec $t -e bash "$EU" "$@" ;;
      esac
    fi
  done
fi

LINHA=$(awk '/^__PACOTE_ABAIXO__$/ { print NR + 1; exit 0 }' "$EU")
extrair() { tail -n +"$LINHA" "$EU" | tar -xz -C "$1"; }

if [ "${1:-}" = "--extrair" ]; then
  mkdir -p "${2:?pasta}"; extrair "$2" && echo "Extraído em $2"; exit $?
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/macOS-KDE-Pack.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
printf '\n  Preparando o macOS-KDE-Pack…\n'
extrair "$TMP" || { echo "Arquivo corrompido (baixe/copie de novo)."; exit 1; }
cd "$TMP/macOS-KDE-Pack" || exit 1

# LEIA-ME formatado para o terminal (q fecha)
python3 -I - LEIA-ME.md > "$TMP/leia-me.txt" <<'PY'
import re, sys, shutil
W = min(shutil.get_terminal_size((100, 30)).columns, 110)
B, D, C, Y, R = "\033[1m", "\033[2m", "\033[36m", "\033[33m", "\033[0m"
def inline(s):
    s = re.sub(r"\*\*(.+?)\*\*", B + r"\1" + R, s)
    s = re.sub(r"`([^`]+)`", C + r"\1" + R, s)
    return s
dentro_codigo = False
for ln in open(sys.argv[1]):
    ln = ln.rstrip("\n")
    if ln.startswith("```"):
        dentro_codigo = not dentro_codigo; continue
    if dentro_codigo:
        print("   " + D + ln + R); continue
    if ln.startswith("# "):
        t = ln[2:]; print("\n" + B + Y + t.center(W) + R); print(Y + ("═" * W) + R); continue
    if ln.startswith("## "):
        print("\n" + B + Y + "▌ " + ln[3:] + R); continue
    if ln.startswith("### "):
        print("\n" + B + ln[4:] + R); continue
    if ln.strip() == "---":
        print(D + "─" * W + R); continue
    if ln.startswith("|"):
        cel = [c.strip() for c in ln.strip("|").split("|")]
        if all(re.fullmatch(r":?-+:?", c) for c in cel):
            continue
        if len(cel) >= 2:
            print("  " + B + inline(cel[0]) + R + "  →  " + "  ·  ".join(inline(c) for c in cel[1:]))
        continue
    print(inline(ln))
PY
if command -v less >/dev/null && [ -t 0 ] && [ -t 1 ]; then
  less -R -P "LEIA-ME  —  setas/espaço para rolar, q para continuar" "$TMP/leia-me.txt"
else
  cat "$TMP/leia-me.txt"
fi

echo
read -rp "Instalar agora o visual macOS? (faz backup antes) [S/n] " r
if [[ "$r" =~ ^[nN] ]]; then
  echo "Nada foi alterado. (Para só extrair os arquivos: bash $(basename "$EU") --extrair PASTA)"
  exit 0
fi
bash ./instalar.sh "$@"
st=$?
echo
read -rp "Tecle Enter para fechar…" _
exit $st
__PACOTE_ABAIXO__
