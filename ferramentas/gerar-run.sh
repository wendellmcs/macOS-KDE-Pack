#!/bin/bash
# Gera o instalador de um arquivo só a partir de pack/ (fonte do pacote).
#   gerar-run.sh            variante pessoal, com o material da Apple  -> dist/macOS-KDE-Pack.run
#   gerar-run.sh --publico  variante pública: sem nada da Apple (ferramentas/origem/material-apple.txt),
#                           com substitutos livres (origem/publico/gerar-substitutos.py) -> dist/macOS-KDE-Pack-publico.run
# Cada .run sai com o .sha256 ao lado.
set -e
PR="$(cd "$(dirname "$0")/.." && pwd)"
PUB=0; [ "${1:-}" = "--publico" ] && PUB=1
NOME=macOS-KDE-Pack; [ $PUB = 1 ] && NOME=macOS-KDE-Pack-publico
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
P="$T/macOS-KDE-Pack"
cp -a "$PR/pack" "$P"
find "$T" -name __pycache__ -prune -exec rm -rf {} +

if [ $PUB = 1 ]; then
  while read -r c; do
    case "$c" in ''|'#'*) continue ;; esac
    for f in "$P"/$c; do { [ -e "$f" ] || [ -L "$f" ]; } && rm -rf "$f"; done
  done < "$PR/ferramentas/origem/material-apple.txt"
  python3 -I "$PR/ferramentas/origem/publico/gerar-substitutos.py" "$P"
  python3 -I "$PR/ferramentas/origem/publico/gerar-papel-livre.py" "$P"   # Big Sur de foto livre (CC0)
  # trava: o que é da Apple por inteiro não pode ter voltado
  for f in extras-apple arquivos/icons/macOS-27-cursors; do
    [ ! -e "$P/$f" ] || { echo "ERRO: $f ainda está na variante pública"; exit 1; }
  done
fi

python3 -I "$PR/ferramentas/origem/publico/limpar-metadados.py" "$P"   # anotações de texto/data dos PNGs

# trava de privacidade: nada com o nome do usuário nem com o nome da pasta do projeto de quem gera (revelam como
# o computador do autor é organizado); no CI o usuário e a pasta são genéricos: pula
if [ -z "${CI:-}" ]; then
  PASTA=$(basename "$PR"); [ "$PASTA" = macOS-KDE-Pack ] && PASTA=$(whoami)
  if grep -rIlF -e "$(whoami)" -e "$PASTA" "$P" | grep -v /extras-apple/; then
    echo "ERRO: nome do usuário ou da pasta do projeto nos arquivos acima"; exit 1
  fi
fi
# sem metadados de quem gerou: dono 0 sem nome, sem atributos estendidos/ACL (o Dolphin grava dados de vista
# neles), todos com a mesma data (a da geração) e em ordem fixa; gzip -n não grava nome nem data
DATA="${SOURCE_DATE_EPOCH:-$(date +%s)}"
tar -C "$T" --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$DATA" \
    --no-xattrs --no-acls --no-selinux --format=gnu -cf - macOS-KDE-Pack | gzip -n -9 > "$T/p.tgz"
mkdir -p "$PR/dist"
cat "$PR/ferramentas/origem/run-cabecalho.sh" "$T/p.tgz" > "$PR/dist/$NOME.run"
chmod +x "$PR/dist/$NOME.run"
( cd "$PR/dist" && sha256sum "$NOME.run" > "$NOME.run.sha256" )
echo "OK: $PR/dist/$NOME.run ($(du -sh "$PR/dist/$NOME.run" | cut -f1))"
