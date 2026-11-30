#!/bin/bash
# Instala o macOS-KDE-Pack pela última versão publicada, conferindo o SHA-256 antes de rodar.
# Uso (deixa o teclado livre para o instalador responder perguntas):
#   bash <(curl -fsSL https://github.com/wendellmcs/macOS-KDE-Pack/releases/latest/download/install.sh)
set -euo pipefail
REPO="${MKP_REPO:-wendellmcs/macOS-KDE-Pack}"    # outro repositório (fork): MKP_REPO=usuario/macOS-KDE-Pack
ARQ=macOS-KDE-Pack-publico.run
URL="https://github.com/$REPO/releases/latest/download"

command -v curl >/dev/null || { echo "Precisa do curl."; exit 1; }
command -v sha256sum >/dev/null || { echo "Precisa do sha256sum (coreutils)."; exit 1; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT

echo "Baixando $ARQ (última versão de github.com/$REPO)…"
curl -fL --proto '=https' --tlsv1.2 -o "$D/$ARQ" "$URL/$ARQ"
curl -fsSL --proto '=https' --tlsv1.2 -o "$D/$ARQ.sha256" "$URL/$ARQ.sha256"
if ! ( cd "$D" && sha256sum -c --quiet "$ARQ.sha256" ); then
  echo "O SHA-256 não confere: o arquivo veio corrompido ou alterado. Nada foi instalado."; exit 1
fi
echo "SHA-256 conferido: $(cut -d' ' -f1 "$D/$ARQ.sha256")"
echo "O instalador mostra o LEIA-ME e pergunta antes de mudar qualquer coisa (com backup)."
[ -t 0 ] || { echo "Rode com bash <(curl …) e não com curl | bash: o instalador precisa do teclado."; exit 1; }
bash "$D/$ARQ"
